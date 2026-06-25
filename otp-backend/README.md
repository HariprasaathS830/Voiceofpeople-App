# Voice of People - OTP Backend Service

Node.js backend service for sending and verifying One-Time Passwords (OTP) via Email and SMS.

## Features

- ✅ **Email OTP** - Send OTPs via Gmail using Nodemailer
- ✅ **SMS OTP** - Send OTPs via SMS using Twilio
- ✅ **OTP Verification** - Verify OTPs with automatic expiration (10 minutes)
- ✅ **Retry Logic** - Automatic retry with exponential backoff
- ✅ **Health Checks** - Monitor service status
- ✅ **CORS Enabled** - Accept requests from Flutter app
- ✅ **Error Handling** - Comprehensive error messages and logging

## Quick Start

### Prerequisites

- Node.js 18+
- npm or yarn
- Gmail account (with App Password)
- Twilio account (optional, for SMS)

### Installation

```bash
# Clone the repository
git clone https://github.com/YOUR_USERNAME/voice-of-people.git
cd voice-of-people/otp-backend

# Install dependencies
npm install

# Create .env file
cp .env.example .env

# Edit .env with your credentials
nano .env
```

### Configuration

Create a `.env` file based on `.env.example`:

```env
PORT=3000
NODE_ENV=development

# Gmail Configuration
EMAIL_USER=your-email@gmail.com
EMAIL_PASS=xxxx xxxx xxxx xxxx

# Twilio Configuration
TWILIO_ACCOUNT_SID=your_account_sid
TWILIO_AUTH_TOKEN=your_auth_token
TWILIO_PHONE_NUMBER=+1234567890
```

#### Get Gmail App Password

1. Enable 2-Factor Authentication on your Google account
2. Go to [Google Account → Security → App Passwords](https://myaccount.google.com/apppasswords)
3. Generate an app password for "Mail"
4. Copy the 16-character password to `EMAIL_PASS`

#### Get Twilio Credentials

1. Sign up at [Twilio.com](https://www.twilio.com)
2. Go to Console and get your Account SID and Auth Token
3. Get a Twilio phone number
4. Add to `.env` file

### Running Locally

```bash
# Development (with auto-reload)
npm run dev

# Production
npm start
```

Server runs on `http://localhost:3000`

## API Endpoints

### 1. Send Email OTP

```
POST /send-email-otp
Content-Type: application/json

{
  "email": "user@example.com",
  "userName": "John Doe"
}
```

**Response (Success):**
```json
{
  "success": true,
  "message": "OTP sent successfully to your email",
  "expiresIn": "10 minutes"
}
```

**Response (Error):**
```json
{
  "success": false,
  "message": "Invalid email format"
}
```

---

### 2. Send SMS OTP

```
POST /send-sms-otp
Content-Type: application/json

{
  "phone": "+1234567890",
  "userName": "John Doe"
}
```

**Response (Success):**
```json
{
  "success": true,
  "message": "OTP sent successfully to your phone",
  "expiresIn": "10 minutes"
}
```

---

### 3. Verify OTP

```
POST /verify-otp
Content-Type: application/json

{
  "identifier": "user@example.com",
  "otp": "123456"
}
```

**Response (Success):**
```json
{
  "success": true,
  "message": "OTP verified successfully"
}
```

**Response (Error):**
```json
{
  "success": false,
  "message": "Invalid OTP",
  "attemptsLeft": 2
}
```

---

### 4. Health Check

```
GET /health
```

**Response:**
```json
{
  "status": "OK",
  "timestamp": "2024-01-15T10:30:00Z",
  "service": "OTP Service",
  "emailConfigured": true,
  "twilioConfigured": true,
  "activeOTPs": 5
}
```

---

### 5. Root Endpoint

```
GET /
```

**Response:**
```json
{
  "message": "OTP Service is running",
  "status": "active",
  "endpoints": {
    "sendEmailOTP": "POST /send-email-otp",
    "sendSMSOTP": "POST /send-sms-otp",
    "verifyOTP": "POST /verify-otp",
    "health": "GET /health"
  }
}
```

## Development

### Project Structure

```
otp-backend/
├── server.js           # Main application
├── package.json        # Dependencies
├── .env.example        # Environment template
├── .env               # Environment variables (gitignored)
├── Dockerfile         # Docker configuration
└── README.md          # This file
```

### Available Scripts

```bash
# Start development server (auto-reload with nodemon)
npm run dev

# Start production server
npm start

# Install dependencies
npm install

# Check Node version
node --version

# Check npm version
npm --version
```

### Dependencies

- **express** - Web framework
- **cors** - Enable CORS
- **dotenv** - Environment variables
- **nodemailer** - Email sending
- **twilio** - SMS sending
- **nodemon** - Auto-reload (dev only)

## Deployment

### Deploy to Render.com

See [DEPLOYMENT_GUIDE.md](../DEPLOYMENT_GUIDE.md) for complete instructions.

**Quick deployment:**

1. Push code to GitHub
2. Connect Render to your GitHub repo
3. Set environment variables on Render
4. Deploy!

### Deploy with Docker

```bash
# Build image
docker build -t voice-of-people-otp .

# Run container
docker run -p 3000:3000 \
  -e EMAIL_USER=your-email@gmail.com \
  -e EMAIL_PASS="xxxx xxxx xxxx xxxx" \
  -e TWILIO_ACCOUNT_SID=your_sid \
  -e TWILIO_AUTH_TOKEN=your_token \
  voice-of-people-otp
```

## Testing

### Test with cURL

```bash
# Health check
curl http://localhost:3000/health

# Send email OTP
curl -X POST http://localhost:3000/send-email-otp \
  -H "Content-Type: application/json" \
  -d '{"email":"test@example.com","userName":"Test User"}'

# Send SMS OTP
curl -X POST http://localhost:3000/send-sms-otp \
  -H "Content-Type: application/json" \
  -d '{"phone":"+1234567890","userName":"Test User"}'

# Verify OTP
curl -X POST http://localhost:3000/verify-otp \
  -H "Content-Type: application/json" \
  -d '{"identifier":"test@example.com","otp":"123456"}'
```

### Test with Postman

1. Import the API endpoints above
2. Set base URL to `http://localhost:3000`
3. Test each endpoint

## Troubleshooting

### Email not sending

- ✅ Verify Gmail App Password is correct
- ✅ Check EMAIL_USER and EMAIL_PASS in `.env`
- ✅ Ensure 2FA is enabled on Gmail
- ✅ Check server logs for error messages

### SMS not sending

- ✅ Verify Twilio credentials
- ✅ Check phone number format (include country code)
- ✅ Ensure Twilio account has credits/active trial
- ✅ Check server logs for error messages

### Server won't start

- ✅ Check if port 3000 is already in use
- ✅ Verify Node.js is installed: `node --version`
- ✅ Install dependencies: `npm install`
- ✅ Check `.env` file exists and is properly formatted

### CORS errors

- ✅ Backend has CORS enabled for all origins
- ✅ Check that request headers include `Content-Type: application/json`
- ✅ Verify backend URL is accessible

## Logging

The server logs all requests with timestamps. Check logs in production:

**Render Dashboard:**
1. Go to your service
2. Click "Logs" tab
3. View real-time logs

**Local Development:**
Logs appear in terminal where you ran `npm start`

## Security

⚠️ **Important:**

- Never commit `.env` file containing credentials
- Use strong Gmail App Passwords
- Keep Twilio credentials secret
- Regenerate credentials if exposed
- Use HTTPS in production (handled by Render)
- Monitor logs for suspicious activity
- Implement rate limiting for production (future feature)

## Performance

- **OTP Expiration:** 10 minutes
- **Max Attempts:** 3 per OTP
- **Max Retries:** 2 automatic retries for failed requests
- **Connection Timeout:** 15 seconds
- **Free tier note:** Render free tier may have performance limitations

## Future Improvements

- [ ] Database integration for OTP history
- [ ] Redis caching for OTPs
- [ ] Rate limiting per IP/email
- [ ] OTP templates customization
- [ ] Webhook notifications
- [ ] Admin dashboard
- [ ] API key authentication

## License

MIT

## Support

- **GitHub Issues:** [Report bugs](https://github.com/YOUR_USERNAME/voice-of-people/issues)
- **Render Support:** https://render.com/support
- **Twilio Support:** https://www.twilio.com/help
- **Node.js Docs:** https://nodejs.org/docs

---

**Made with ❤️ for Voice of People**
