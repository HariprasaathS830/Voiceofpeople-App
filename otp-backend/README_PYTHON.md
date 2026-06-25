# OTP Service - FastAPI (Python)

A Python/FastAPI rewrite of the OTP (One-Time Password) service for the Voice of People App. This service handles sending and verifying OTPs via email and SMS.

## Features

- 📧 **Email OTP**: Send 6-digit OTPs via Gmail SMTP
- 📱 **SMS OTP**: Send OTPs via Twilio
- ✅ **OTP Verification**: Verify OTPs with attempt limits and expiration
- 🔒 **Security**: 10-minute expiration, max 3 attempts per OTP
- 🏥 **Health Check**: Monitor service status
- 📊 **Request Logging**: Track all incoming requests
- 🧹 **Auto Cleanup**: Automatic cleanup of expired OTPs every 5 minutes

## Requirements

- Python 3.11+
- pip (Python package manager)

## Installation

### 1. Clone/Navigate to the project
```bash
cd /Users/vijais/Downloads/Voiceofpeople-App/otp-backend
```

### 2. Create a Virtual Environment
```bash
python3 -m venv .venv
source .venv/bin/activate  # On Windows: .venv\Scripts\activate
```

### 3. Install Dependencies
```bash
pip install -r requirements.txt
```

### 4. Configure Environment Variables
Copy `.env.example` to `.env` and fill in your credentials:
```bash
cp .env.example .env
```

Edit `.env`:
```env
PORT=8000
NODE_ENV=development

# Gmail Configuration
EMAIL_USER=your-email@gmail.com
EMAIL_PASS=xxxx xxxx xxxx xxxx  # Use Gmail App Password (16 characters)

# Twilio Configuration
TWILIO_ACCOUNT_SID=your_twilio_account_sid
TWILIO_AUTH_TOKEN=your_twilio_auth_token
TWILIO_PHONE_NUMBER=+1234567890
```

#### Getting Gmail App Password
1. Enable 2-Factor Authentication on your Google account
2. Go to https://support.google.com/accounts/answer/185833
3. Generate an App Password for Mail
4. Use the 16-character password in `EMAIL_PASS`

#### Getting Twilio Credentials
1. Create an account at https://www.twilio.com/
2. Get your Account SID and Auth Token from the console
3. Get a phone number from Twilio for sending SMS

## Running the Service

### Development Mode
```bash
python main.py
```

The server will start on `http://localhost:8000`

### Production Mode
```bash
PORT=8000 NODE_ENV=production python main.py
```

Or with Gunicorn:
```bash
pip install gunicorn
gunicorn -w 4 -k uvicorn.workers.UvicornWorker main:app --bind 0.0.0.0:8000
```

## Docker

### Build Docker Image
```bash
docker build -t otp-service:latest .
```

### Run Docker Container
```bash
docker run -p 8000:8000 \
  -e EMAIL_USER=your-email@gmail.com \
  -e EMAIL_PASS="your_app_password" \
  -e TWILIO_ACCOUNT_SID=your_sid \
  -e TWILIO_AUTH_TOKEN=your_token \
  -e TWILIO_PHONE_NUMBER=+1234567890 \
  otp-service:latest
```

## API Endpoints

### 1. Send Email OTP
**POST** `/send-email-otp`

Request:
```json
{
  "email": "user@example.com",
  "userName": "John Doe"
}
```

Response:
```json
{
  "success": true,
  "message": "OTP sent successfully to your email",
  "expiresIn": "10 minutes"
}
```

### 2. Send SMS OTP
**POST** `/send-sms-otp`

Request:
```json
{
  "phone": "+1234567890",
  "userName": "John Doe"
}
```

Response:
```json
{
  "success": true,
  "message": "OTP sent successfully to your phone",
  "expiresIn": "10 minutes"
}
```

### 3. Verify OTP
**POST** `/verify-otp`

Request:
```json
{
  "identifier": "user@example.com",
  "otp": "123456"
}
```

Response (Success):
```json
{
  "success": true,
  "message": "OTP verified successfully"
}
```

Response (Failure):
```json
{
  "success": false,
  "message": "Invalid OTP",
  "attemptsLeft": 2
}
```

### 4. Health Check
**GET** `/health`

Response:
```json
{
  "status": "OK",
  "timestamp": "2024-01-15T10:30:00.123456",
  "service": "OTP Service",
  "environment": "development",
  "emailConfigured": true,
  "twilioConfigured": true,
  "activeOTPs": 5
}
```

### 5. Service Info
**GET** `/`

Response:
```json
{
  "message": "OTP Service is running",
  "status": "active",
  "endpoints": {
    "sendEmailOTP": "POST /send-email-otp",
    "sendSMSOTP": "POST /send-sms-otp",
    "verifyOTP": "POST /verify-otp",
    "health": "GET /health"
  },
  "configuration": {
    "emailConfigured": true,
    "twilioConfigured": false
  }
}
```

## OTP Storage

By default, OTPs are stored in memory using a dictionary. This is suitable for development and small deployments. For production with multiple instances, consider:

1. **Redis**: Fast, in-memory data store
2. **PostgreSQL**: Persistent database
3. **MongoDB**: NoSQL database

## Error Handling

The service returns appropriate HTTP status codes:

- `200` - Success
- `400` - Bad Request (missing fields, invalid format)
- `500` - Internal Server Error
- `503` - Service Unavailable (email/SMS not configured)

## Logging

Logs are printed to stdout with timestamp and log level. All requests, email sends, SMS sends, and OTP verifications are logged.

Example log output:
```
2024-01-15 10:30:00,123 - INFO - 📧 === EMAIL OTP REQUEST ===
2024-01-15 10:30:00,124 - INFO - ✅ Email sent successfully
```

## Security Considerations

1. **OTP Expiration**: 10 minutes
2. **Max Attempts**: 3 incorrect attempts before OTP is invalidated
3. **CORS**: Allows all origins (configure as needed)
4. **Rate Limiting**: Consider adding rate limiting for production
5. **HTTPS**: Use HTTPS in production
6. **Environment Variables**: Never commit `.env` file

## Differences from Node.js Version

| Feature | Node.js | Python |
|---------|---------|--------|
| Framework | Express | FastAPI |
| Runtime | Node.js 18 | Python 3.11 |
| Port | 3000 | 8000 |
| SMTP | Nodemailer | Python smtplib |
| Async | Callback-based | async/await |
| Performance | Good | Better (async-first) |

## Troubleshooting

### Email not sending
- Check `EMAIL_USER` and `EMAIL_PASS` in `.env`
- Ensure Gmail App Password is set (not regular password)
- Verify 2FA is enabled on Gmail account

### SMS not sending
- Check Twilio credentials
- Verify phone number format (international format)
- Check Twilio account has SMS credits

### Port already in use
```bash
PORT=8001 python main.py
```

### Module not found
```bash
source .venv/bin/activate
pip install -r requirements.txt
```

## Development

### Adding new endpoints

```python
@app.post('/new-endpoint')
async def new_endpoint(request: YourRequestModel):
    logger.info('Processing request...')
    # Your code here
    return {'success': True, 'message': 'Done'}
```

### Running tests
```bash
pip install pytest pytest-asyncio httpx
pytest
```

## License

MIT

## Support

For issues or questions, please check the logs first using:
```bash
curl http://localhost:8000/health
```
