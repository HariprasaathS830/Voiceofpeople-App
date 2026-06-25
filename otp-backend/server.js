// server.js - Fixed Node.js Backend for OTP Service
const express = require('express');
const nodemailer = require('nodemailer');
const twilio = require('twilio');
const cors = require('cors');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Enhanced CORS configuration
app.use(cors({
  origin: '*',
  methods: ['GET', 'POST', 'OPTIONS', 'PUT', 'DELETE'],
  credentials: true,
  allowedHeaders: ['Content-Type', 'Accept', 'Authorization'],
  exposedHeaders: ['Content-Length', 'X-Request-Id'],
  maxAge: 86400 // 24 hours
}));

// Handle preflight for all routes
app.options('*', cors());

// Increase payload limit
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true, limit: '10mb' }));

// Request logging middleware
app.use((req, res, next) => {
  console.log(`${new Date().toISOString()} - ${req.method} ${req.path} from ${req.ip}`);
  next();
});

// Store OTPs temporarily (in production, use Redis or database)
const otpStore = new Map();

// Email configuration using nodemailer
let emailTransporter = null;
try {
  if (process.env.EMAIL_USER && process.env.EMAIL_PASS) {
    emailTransporter = nodemailer.createTransport({
      service: 'gmail',
      auth: {
        user: process.env.EMAIL_USER,
        pass: process.env.EMAIL_PASS,
      },
      pool: true,
      maxConnections: 5,
      maxMessages: 10,
    });
    
    // Verify email configuration
    emailTransporter.verify((error, success) => {
      if (error) {
        console.error('❌ Email configuration error:', error);
      } else {
        console.log('✅ Email server is ready to send messages');
      }
    });
  }
} catch (error) {
  console.error('❌ Failed to initialize email transporter:', error);
}

// Twilio configuration for SMS
let twilioClient = null;
try {
  if (process.env.TWILIO_ACCOUNT_SID && process.env.TWILIO_AUTH_TOKEN) {
    twilioClient = twilio(
      process.env.TWILIO_ACCOUNT_SID,
      process.env.TWILIO_AUTH_TOKEN
    );
    console.log('✅ Twilio client initialized');
  }
} catch (error) {
  console.error('❌ Failed to initialize Twilio client:', error);
}

// Generate 6-digit OTP
function generateOTP() {
  return Math.floor(100000 + Math.random() * 900000).toString();
}

// Store OTP with expiration (10 minutes)
function storeOTP(identifier, otp) {
  const expirationTime = Date.now() + 10 * 60 * 1000; // 10 minutes
  otpStore.set(identifier, {
    otp: otp,
    expiresAt: expirationTime,
    attempts: 0
  });
  console.log(`✅ OTP stored for ${identifier}: ${otp} (expires in 10 min)`);
}

// Verify OTP
function verifyOTP(identifier, otp) {
  const storedData = otpStore.get(identifier);
  
  if (!storedData) {
    return { success: false, message: 'OTP not found or expired' };
  }
  
  if (Date.now() > storedData.expiresAt) {
    otpStore.delete(identifier);
    return { success: false, message: 'OTP has expired' };
  }
  
  if (storedData.attempts >= 3) {
    otpStore.delete(identifier);
    return { success: false, message: 'Maximum attempts exceeded' };
  }
  
  if (storedData.otp !== otp) {
    storedData.attempts++;
    return { success: false, message: 'Invalid OTP', attemptsLeft: 3 - storedData.attempts };
  }
  
  // OTP is valid, remove it from store
  otpStore.delete(identifier);
  return { success: true, message: 'OTP verified successfully' };
}

// Send OTP via Email
app.post('/send-email-otp', async (req, res) => {
  console.log('\n📧 === EMAIL OTP REQUEST ===');
  console.log('Request body:', JSON.stringify(req.body, null, 2));
  
  try {
    const { email, userName } = req.body;
    
    if (!email) {
      console.log('❌ Email missing in request');
      return res.status(400).json({ 
        success: false, 
        message: 'Email is required' 
      });
    }
    
    // Validate email format
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(email)) {
      console.log('❌ Invalid email format:', email);
      return res.status(400).json({ 
        success: false, 
        message: 'Invalid email format' 
      });
    }
    
    // Check if email transporter is configured
    if (!emailTransporter) {
      console.log('❌ Email transporter not configured');
      return res.status(503).json({
        success: false,
        message: 'Email service is not configured. Please check server environment variables.'
      });
    }
    
    const otp = generateOTP();
    storeOTP(email, otp);
    
    const mailOptions = {
      from: `"Voice of People" <${process.env.EMAIL_USER}>`,
      to: email,
      subject: 'Your OTP for Login - Voice of People',
      html: `
        <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
          <div style="background: linear-gradient(135deg, #4CAF50, #45a049); color: white; padding: 20px; border-radius: 10px 10px 0 0; text-align: center;">
            <h1 style="margin: 0; font-size: 24px;">🗳️ Voice of People</h1>
            <p style="margin: 10px 0 0 0; opacity: 0.9;">Secure Login Verification</p>
          </div>
          
          <div style="background: #f9f9f9; padding: 30px; border-radius: 0 0 10px 10px;">
            <h2 style="color: #333; margin-top: 0;">Hello ${userName || 'User'}!</h2>
            
            <p style="color: #666; font-size: 16px; line-height: 1.5;">
              You requested to log in to your account. Please use the following OTP to complete your login:
            </p>
            
            <div style="background: white; border: 2px dashed #4CAF50; border-radius: 10px; padding: 20px; text-align: center; margin: 20px 0;">
              <h1 style="color: #4CAF50; font-size: 36px; letter-spacing: 8px; margin: 0; font-family: 'Courier New', monospace;">
                ${otp}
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
      `
    };
    
    console.log('📤 Sending email to:', email);
    await emailTransporter.sendMail(mailOptions);
    
    console.log('✅ Email sent successfully');
    
    res.json({ 
      success: true, 
      message: 'OTP sent successfully to your email',
      expiresIn: '10 minutes'
    });
    
  } catch (error) {
    console.error('❌ Email sending error:', error.message);
    console.error('Stack:', error.stack);
    res.status(500).json({ 
      success: false, 
      message: error.message || 'Failed to send OTP email. Please try again.' 
    });
  }
});

// Send OTP via SMS
app.post('/send-sms-otp', async (req, res) => {
  console.log('\n📱 === SMS OTP REQUEST ===');
  console.log('Request body:', JSON.stringify(req.body, null, 2));
  
  try {
    const { phone, userName } = req.body;
    
    if (!phone) {
      console.log('❌ Phone number missing in request');
      return res.status(400).json({ 
        success: false, 
        message: 'Phone number is required' 
      });
    }
    
    // Check if Twilio is configured
    if (!twilioClient) {
      console.log('❌ Twilio client not configured');
      return res.status(503).json({
        success: false,
        message: 'SMS service is not configured. Please check server environment variables.'
      });
    }
    
    const otp = generateOTP();
    storeOTP(phone, otp);
    
    const message = `Hello ${userName || 'User'}!\n\nYour OTP for Voice of People login is: ${otp}\n\nThis code will expire in 10 minutes. Do not share this code with anyone.\n\n- Voice of People Team`;
    
    console.log('📤 Sending SMS to:', phone);
    await twilioClient.messages.create({
      body: message,
      from: process.env.TWILIO_PHONE_NUMBER,
      to: phone
    });
    
    console.log('✅ SMS sent successfully');
    
    res.json({ 
      success: true, 
      message: 'OTP sent successfully to your phone',
      expiresIn: '10 minutes'
    });
    
  } catch (error) {
    console.error('❌ SMS sending error:', error.message);
    console.error('Stack:', error.stack);
    res.status(500).json({ 
      success: false, 
      message: error.message || 'Failed to send OTP SMS. Please try again.' 
    });
  }
});

// Verify OTP
app.post('/verify-otp', (req, res) => {
  console.log('\n🔍 === OTP VERIFICATION REQUEST ===');
  console.log('Request body:', JSON.stringify(req.body, null, 2));
  
  try {
    const { identifier, otp } = req.body;
    
    if (!identifier || !otp) {
      console.log('❌ Missing identifier or OTP');
      return res.status(400).json({ 
        success: false, 
        message: 'Identifier and OTP are required' 
      });
    }
    
    const result = verifyOTP(identifier, otp);
    
    if (result.success) {
      console.log('✅ OTP verified successfully for:', identifier);
      res.json(result);
    } else {
      console.log('❌ OTP verification failed:', result.message);
      res.status(400).json(result);
    }
    
  } catch (error) {
    console.error('❌ OTP verification error:', error);
    res.status(500).json({ 
      success: false, 
      message: 'Failed to verify OTP' 
    });
  }
});

// Health check endpoint
app.get('/health', (req, res) => {
  console.log('🏥 Health check requested from:', req.ip);
  res.json({ 
    status: 'OK', 
    timestamp: new Date().toISOString(),
    service: 'OTP Service',
    environment: 'Local Development',
    emailConfigured: !!emailTransporter,
    twilioConfigured: !!twilioClient,
    activeOTPs: otpStore.size
  });
});

// Test endpoint
app.get('/', (req, res) => {
  console.log('📱 Root endpoint accessed from:', req.ip);
  res.json({ 
    message: 'OTP Service is running',
    serverIP: '192.168.0.104',
    status: 'active',
    endpoints: {
      sendEmailOTP: 'POST /send-email-otp',
      sendSMSOTP: 'POST /send-sms-otp',
      verifyOTP: 'POST /verify-otp',
      health: 'GET /health'
    },
    configuration: {
      emailConfigured: !!emailTransporter,
      twilioConfigured: !!twilioClient
    }
  });
});

// Error handling middleware
app.use((err, req, res, next) => {
  console.error('❌ Unhandled error:', err);
  res.status(500).json({
    success: false,
    message: 'Internal server error',
    error: process.env.NODE_ENV === 'development' ? err.message : undefined
  });
});

// Start server - Listen on all network interfaces
const server = app.listen(PORT, '0.0.0.0', () => {
  console.log('\n' + '='.repeat(70));
  console.log('✅ OTP SERVICE IS RUNNING');
  console.log('='.repeat(70));
  console.log(`🌐 Local Access:   http://localhost:${PORT}`);
  console.log(`📱 Network Access: http://192.168.0.104:${PORT}`);
  console.log(`🔧 Environment:    ${process.env.NODE_ENV || 'development'}`);
  console.log('='.repeat(70));
  console.log('📋 SERVICE STATUS:');
  console.log(`   📧 Email Service:  ${emailTransporter ? '✅ Configured' : '❌ Not Configured'}`);
  console.log(`   📱 SMS Service:    ${twilioClient ? '✅ Configured' : '❌ Not Configured'}`);
  console.log('='.repeat(70));
  console.log('🔗 API ENDPOINTS:');
  console.log(`   POST http://192.168.0.104:${PORT}/send-email-otp`);
  console.log(`   POST http://192.168.0.104:${PORT}/send-sms-otp`);
  console.log(`   POST http://192.168.0.104:${PORT}/verify-otp`);
  console.log(`   GET  http://192.168.0.104:${PORT}/health`);
  console.log('='.repeat(70));
  console.log('💡 TIPS:');
  console.log('   • Connect your phone to the same WiFi network');
  console.log('   • Use the Network URL in your Flutter app');
  console.log('   • Check /health endpoint to verify server status');
  console.log('='.repeat(70) + '\n');
});

// Keep-alive mechanism
server.keepAliveTimeout = 65000; // 65 seconds
server.headersTimeout = 66000; // 66 seconds

// Cleanup expired OTPs every 5 minutes
setInterval(() => {
  const now = Date.now();
  let cleanedCount = 0;
  for (const [identifier, data] of otpStore.entries()) {
    if (now > data.expiresAt) {
      otpStore.delete(identifier);
      cleanedCount++;
    }
  }
  if (cleanedCount > 0) {
    console.log(`🧹 Cleaned ${cleanedCount} expired OTP(s)`);
  }
}, 5 * 60 * 1000);

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('\n⚠️ SIGTERM signal received: closing HTTP server');
  server.close(() => {
    console.log('✅ HTTP server closed');
    process.exit(0);
  });
});

process.on('SIGINT', () => {
  console.log('\n👋 Shutting down server gracefully...');
  server.close(() => {
    console.log('✅ Server closed successfully');
    process.exit(0);
  });
});