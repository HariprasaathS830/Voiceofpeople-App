"""
FastAPI OTP Service - Python Backend for Voice of People App
Rewritten from Node.js Express service
"""

import os
import re
import uuid
import logging
from datetime import datetime, timedelta
from typing import Optional, Dict
from contextlib import asynccontextmanager
import asyncio

from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import JSONResponse
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, EmailStr
import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from twilio.rest import Client as TwilioClient
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)

# Configuration
PORT = int(os.getenv('PORT', 8080))
NODE_ENV = os.getenv('NODE_ENV', 'development')

# Email configuration
EMAIL_USER = os.getenv('EMAIL_USER')
EMAIL_PASS = os.getenv('EMAIL_PASS')

# Twilio configuration
TWILIO_ACCOUNT_SID = os.getenv('TWILIO_ACCOUNT_SID')
TWILIO_AUTH_TOKEN = os.getenv('TWILIO_AUTH_TOKEN')
TWILIO_PHONE_NUMBER = os.getenv('TWILIO_PHONE_NUMBER')

# OTP Configuration
OTP_EXPIRATION_TIME = 10 * 60  # 10 minutes in seconds
MAX_ATTEMPTS = 3

# OTP Store - using a dictionary to store OTP data
# In production, use Redis or a database
otp_store: Dict = {}
store_lock = asyncio.Lock()


# Pydantic Models
class SendEmailOTPRequest(BaseModel):
    email: str
    userName: Optional[str] = None


class SendSMSOTPRequest(BaseModel):
    phone: str
    userName: Optional[str] = None


class VerifyOTPRequest(BaseModel):
    identifier: str
    otp: str


# Email and SMS clients
email_transporter = None
twilio_client = None


def initialize_email_transporter():
    """Initialize email transporter using Gmail"""
    global email_transporter
    try:
        if EMAIL_USER and EMAIL_PASS:
            # For Gmail, we use SMTP
            email_transporter = {
                'configured': True,
                'user': EMAIL_USER,
                'pass': EMAIL_PASS,
            }
            logger.info('✅ Email server is ready to send messages')
            return True
        else:
            logger.warning('❌ Email credentials not configured')
            return False
    except Exception as error:
        logger.error(f'❌ Failed to initialize email transporter: {error}')
        return False


def initialize_twilio_client():
    """Initialize Twilio client for SMS"""
    global twilio_client
    try:
        if TWILIO_ACCOUNT_SID and TWILIO_AUTH_TOKEN:
            twilio_client = TwilioClient(TWILIO_ACCOUNT_SID, TWILIO_AUTH_TOKEN)
            logger.info('✅ Twilio client initialized')
            return True
        else:
            logger.warning('❌ Twilio credentials not configured')
            return False
    except Exception as error:
        logger.error(f'❌ Failed to initialize Twilio client: {error}')
        return False


def generate_otp() -> str:
    """Generate a 6-digit OTP"""
    import random
    return str(random.randint(100000, 999999))


async def store_otp(identifier: str, otp: str):
    """Store OTP with expiration time (10 minutes)"""
    async with store_lock:
        expiration_time = datetime.now() + timedelta(seconds=OTP_EXPIRATION_TIME)
        otp_store[identifier] = {
            'otp': otp,
            'expiresAt': expiration_time,
            'attempts': 0
        }
    logger.info(f'✅ OTP stored for {identifier}: {otp} (expires in 10 min)')


async def verify_otp(identifier: str, otp: str) -> Dict:
    """Verify OTP and return result"""
    async with store_lock:
        stored_data = otp_store.get(identifier)
        
        if not stored_data:
            return {'success': False, 'message': 'OTP not found or expired'}
        
        if datetime.now() > stored_data['expiresAt']:
            del otp_store[identifier]
            return {'success': False, 'message': 'OTP has expired'}
        
        if stored_data['attempts'] >= MAX_ATTEMPTS:
            del otp_store[identifier]
            return {'success': False, 'message': 'Maximum attempts exceeded'}
        
        if stored_data['otp'] != otp:
            stored_data['attempts'] += 1
            return {
                'success': False,
                'message': 'Invalid OTP',
                'attemptsLeft': MAX_ATTEMPTS - stored_data['attempts']
            }
        
        # OTP is valid, remove it from store
        del otp_store[identifier]
        return {'success': True, 'message': 'OTP verified successfully'}


async def send_email_otp(email: str, user_name: Optional[str], otp: str) -> bool:
    """Send OTP via email using Gmail"""
    if not email_transporter:
        logger.error('❌ Email transporter not configured')
        return False
    
    try:
        subject = 'Your OTP for Login - Voice of People'
        html_content = f"""
        <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
          <div style="background: linear-gradient(135deg, #4CAF50, #45a049); color: white; padding: 20px; border-radius: 10px 10px 0 0; text-align: center;">
            <h1 style="margin: 0; font-size: 24px;">🗳️ Voice of People</h1>
            <p style="margin: 10px 0 0 0; opacity: 0.9;">Secure Login Verification</p>
          </div>
          
          <div style="background: #f9f9f9; padding: 30px; border-radius: 0 0 10px 10px;">
            <h2 style="color: #333; margin-top: 0;">Hello {user_name or 'User'}!</h2>
            
            <p style="color: #666; font-size: 16px; line-height: 1.5;">
              You requested to log in to your account. Please use the following OTP to complete your login:
            </p>
            
            <div style="background: white; border: 2px dashed #4CAF50; border-radius: 10px; padding: 20px; text-align: center; margin: 20px 0;">
              <h1 style="color: #4CAF50; font-size: 36px; letter-spacing: 8px; margin: 0; font-family: 'Courier New', monospace;">
                {otp}
              </h1>
            </div>
            
            <div style="background: #fff3cd; border: 1px solid #ffeaa7; border-radius: 5px; padding: 15px; margin: 20px 0;">
              <p style="margin: 0; color: #856404; font-size: 14px;">
                <strong>⚠️ Important:</strong> This OTP will expire in 10 minutes. Do not share this code with anyone.
              </p>
            </div>
            
            <p style="color: #666; font-size: 14px; line-height: 1.5;">
              If you didn't request this OTP, please ignore this email and ensure your account is secure.
            </p>
            
            <hr style="border: none; border-top: 1px solid #eee; margin: 20px 0;">
            
            <p style="color: #999; font-size: 12px; text-align: center;">
              This is an automated message from Voice of People. Please do not reply to this email.
            </p>
          </div>
        </div>
        """
        
        # Create email message
        msg = MIMEMultipart('alternative')
        msg['Subject'] = subject
        msg['From'] = f'"Voice of People" <{EMAIL_USER}>'
        msg['To'] = email
        
        # Attach HTML content
        msg.attach(MIMEText(html_content, 'html'))
        
        # Send email via Gmail SMTP
        logger.info(f'📤 Sending email to: {email}')
        with smtplib.SMTP_SSL('smtp.gmail.com', 465) as server:
            server.login(EMAIL_USER, EMAIL_PASS)
            server.send_message(msg)
        
        logger.info('✅ Email sent successfully')
        return True
        
    except Exception as error:
        logger.error(f'❌ Email sending error: {error}')
        return False


async def send_sms_otp(phone: str, user_name: Optional[str], otp: str) -> bool:
    """Send OTP via SMS using Twilio"""
    if not twilio_client:
        logger.error('❌ Twilio client not configured')
        return False
    
    try:
        message_body = (
            f"Hello {user_name or 'User'}!\n\n"
            f"Your OTP for Voice of People login is: {otp}\n\n"
            f"This code will expire in 10 minutes. Do not share this code with anyone.\n\n"
            f"- Voice of People Team"
        )
        
        logger.info(f'📤 Sending SMS to: {phone}')
        twilio_client.messages.create(
            body=message_body,
            from_=TWILIO_PHONE_NUMBER,
            to=phone
        )
        
        logger.info('✅ SMS sent successfully')
        return True
        
    except Exception as error:
        logger.error(f'❌ SMS sending error: {error}')
        return False


async def cleanup_expired_otps():
    """Cleanup expired OTPs every 5 minutes"""
    while True:
        await asyncio.sleep(5 * 60)  # 5 minutes
        async with store_lock:
            now = datetime.now()
            expired_keys = [
                identifier for identifier, data in otp_store.items()
                if now > data['expiresAt']
            ]
            for key in expired_keys:
                del otp_store[key]
            if expired_keys:
                logger.info(f'🧹 Cleaned {len(expired_keys)} expired OTP(s)')


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Handle startup and shutdown events"""
    # Startup
    logger.info('\n' + '=' * 70)
    logger.info('✅ OTP SERVICE IS RUNNING')
    logger.info('=' * 70)
    logger.info(f'🌐 Local Access:   http://localhost:{PORT}')
    logger.info(f'🔧 Environment:    {NODE_ENV}')
    logger.info('=' * 70)
    logger.info('📋 SERVICE STATUS:')
    logger.info(f'   📧 Email Service:  {"✅ Configured" if email_transporter else "❌ Not Configured"}')
    logger.info(f'   📱 SMS Service:    {"✅ Configured" if twilio_client else "❌ Not Configured"}')
    logger.info('=' * 70)
    logger.info('🔗 API ENDPOINTS:')
    logger.info(f'   POST http://localhost:{PORT}/send-email-otp')
    logger.info(f'   POST http://localhost:{PORT}/send-sms-otp')
    logger.info(f'   POST http://localhost:{PORT}/verify-otp')
    logger.info(f'   GET  http://localhost:{PORT}/health')
    logger.info('=' * 70)
    logger.info('💡 TIPS:')
    logger.info('   • Connect your phone to the same WiFi network')
    logger.info('   • Use the Network URL in your Flutter app')
    logger.info('   • Check /health endpoint to verify server status')
    logger.info('=' * 70 + '\n')
    
    # Start cleanup task
    cleanup_task = asyncio.create_task(cleanup_expired_otps())
    
    yield
    
    # Shutdown
    logger.info('👋 Shutting down server gracefully...')
    cleanup_task.cancel()
    try:
        await cleanup_task
    except asyncio.CancelledError:
        pass
    logger.info('✅ Server closed successfully')


# Create FastAPI app
app = FastAPI(title='OTP Service', version='1.0.0', lifespan=lifespan)

# Add CORS middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=['*'],
    allow_credentials=True,
    allow_methods=['GET', 'POST', 'OPTIONS', 'PUT', 'DELETE'],
    allow_headers=['Content-Type', 'Accept', 'Authorization'],
    expose_headers=['Content-Length', 'X-Request-Id'],
    max_age=86400  # 24 hours
)


# Request logging middleware
@app.middleware('http')
async def log_requests(request: Request, call_next):
    """Log all incoming requests"""
    logger.info(f'{request.method} {request.url.path} from {request.client.host if request.client else "unknown"}')
    response = await call_next(request)
    return response


# Routes

@app.post('/send-email-otp')
async def send_email_otp_endpoint(request: SendEmailOTPRequest):
    """Send OTP via email"""
    logger.info('\n📧 === EMAIL OTP REQUEST ===')
    logger.info(f'Request: email={request.email}, userName={request.userName}')
    
    try:
        # Validate email format
        email_regex = r'^[^\s@]+@[^\s@]+\.[^\s@]+$'
        if not re.match(email_regex, request.email):
            logger.error(f'❌ Invalid email format: {request.email}')
            raise HTTPException(status_code=400, detail='Invalid email format')
        
        # Check if email service is configured
        if not email_transporter:
            logger.error('❌ Email transporter not configured')
            raise HTTPException(
                status_code=503,
                detail='Email service is not configured. Please check server environment variables.'
            )
        
        # Generate and store OTP
        otp = generate_otp()
        await store_otp(request.email, otp)
        
        # Send email
        success = await send_email_otp(request.email, request.userName, otp)
        if not success:
            raise HTTPException(status_code=500, detail='Failed to send OTP email. Please try again.')
        
        return {
            'success': True,
            'message': 'OTP sent successfully to your email',
            'expiresIn': '10 minutes'
        }
        
    except HTTPException:
        raise
    except Exception as error:
        logger.error(f'❌ Email OTP error: {error}')
        raise HTTPException(status_code=500, detail=str(error))


@app.post('/send-sms-otp')
async def send_sms_otp_endpoint(request: SendSMSOTPRequest):
    """Send OTP via SMS"""
    logger.info('\n📱 === SMS OTP REQUEST ===')
    logger.info(f'Request: phone={request.phone}, userName={request.userName}')
    
    try:
        if not request.phone:
            logger.error('❌ Phone number missing in request')
            raise HTTPException(status_code=400, detail='Phone number is required')
        
        # Check if SMS service is configured
        if not twilio_client:
            logger.error('❌ Twilio client not configured')
            raise HTTPException(
                status_code=503,
                detail='SMS service is not configured. Please check server environment variables.'
            )
        
        # Generate and store OTP
        otp = generate_otp()
        await store_otp(request.phone, otp)
        
        # Send SMS
        success = await send_sms_otp(request.phone, request.userName, otp)
        if not success:
            raise HTTPException(status_code=500, detail='Failed to send OTP SMS. Please try again.')
        
        return {
            'success': True,
            'message': 'OTP sent successfully to your phone',
            'expiresIn': '10 minutes'
        }
        
    except HTTPException:
        raise
    except Exception as error:
        logger.error(f'❌ SMS OTP error: {error}')
        raise HTTPException(status_code=500, detail=str(error))


@app.post('/verify-otp')
async def verify_otp_endpoint(request: VerifyOTPRequest):
    """Verify OTP"""
    logger.info('\n🔍 === OTP VERIFICATION REQUEST ===')
    logger.info(f'Request: identifier={request.identifier}')
    
    try:
        if not request.identifier or not request.otp:
            logger.error('❌ Missing identifier or OTP')
            raise HTTPException(status_code=400, detail='Identifier and OTP are required')
        
        result = await verify_otp(request.identifier, request.otp)
        
        if result['success']:
            logger.info(f'✅ OTP verified successfully for: {request.identifier}')
            return result
        else:
            logger.error(f'❌ OTP verification failed: {result["message"]}')
            raise HTTPException(status_code=400, detail=result)
        
    except HTTPException:
        raise
    except Exception as error:
        logger.error(f'❌ OTP verification error: {error}')
        raise HTTPException(status_code=500, detail='Failed to verify OTP')


@app.get('/health')
async def health_check():
    """Health check endpoint"""
    logger.info('🏥 Health check requested')
    return {
        'status': 'OK',
        'timestamp': datetime.now().isoformat(),
        'service': 'OTP Service',
        'environment': NODE_ENV,
        'emailConfigured': email_transporter is not None,
        'twilioConfigured': twilio_client is not None,
        'activeOTPs': len(otp_store)
    }


@app.get('/')
async def root():
    """Root endpoint"""
    logger.info('📱 Root endpoint accessed')
    return {
        'message': 'OTP Service is running',
        'status': 'active',
        'endpoints': {
            'sendEmailOTP': 'POST /send-email-otp',
            'sendSMSOTP': 'POST /send-sms-otp',
            'verifyOTP': 'POST /verify-otp',
            'health': 'GET /health'
        },
        'configuration': {
            'emailConfigured': email_transporter is not None,
            'twilioConfigured': twilio_client is not None
        }
    }


@app.exception_handler(HTTPException)
async def http_exception_handler(request: Request, exc: HTTPException):
    """Custom HTTP exception handler"""
    logger.error(f'❌ HTTP Exception: {exc.detail}')
    return JSONResponse(
        status_code=exc.status_code,
        content={'success': False, 'message': exc.detail}
    )


@app.exception_handler(Exception)
async def general_exception_handler(request: Request, exc: Exception):
    """Handle general exceptions"""
    logger.error(f'❌ Unhandled error: {exc}')
    detail = exc.__str__() if NODE_ENV == 'development' else 'Internal server error'
    return JSONResponse(
        status_code=500,
        content={'success': False, 'message': detail}
    )


if __name__ == '__main__':
    # Initialize services
    initialize_email_transporter()
    initialize_twilio_client()
    
    # Run the server
    import uvicorn
    uvicorn.run(
        app,
        host='0.0.0.0',
        port=PORT,
        log_level='info'
    )
