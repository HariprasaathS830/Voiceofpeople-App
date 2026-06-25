# Quick Start - Python FastAPI OTP Service

## Setup (One-time)

```bash
# Navigate to project
cd /Users/vijais/Downloads/Voiceofpeople-App/otp-backend

# Create virtual environment
python3 -m venv .venv

# Activate virtual environment
source .venv/bin/activate  # On Windows: .venv\Scripts\activate

# Upgrade pip
pip install --upgrade pip setuptools

# Install dependencies
pip install -r requirements.txt
```

## Running the Service

### Development Mode
```bash
source .venv/bin/activate
cd /Users/vijais/Downloads/Voiceofpeople-App/otp-backend
python3 main.py
```

The server will start at: **http://localhost:8000**

### Test the Service
```bash
# Health check
curl http://localhost:8000/health

# Send Email OTP
curl -X POST http://localhost:8000/send-email-otp \
  -H "Content-Type: application/json" \
  -d '{"email": "test@example.com", "userName": "John"}'

# Send SMS OTP
curl -X POST http://localhost:8000/send-sms-otp \
  -H "Content-Type: application/json" \
  -d '{"phone": "+1234567890", "userName": "John"}'

# Verify OTP
curl -X POST http://localhost:8000/verify-otp \
  -H "Content-Type: application/json" \
  -d '{"identifier": "test@example.com", "otp": "123456"}'
```

## Environment Configuration

Copy `.env.example` to `.env` and update with your credentials:

```bash
cp .env.example .env
```

Edit `.env`:
```env
PORT=8000
NODE_ENV=development

# Gmail App Password (get from: https://support.google.com/accounts/answer/185833)
EMAIL_USER=your-email@gmail.com
EMAIL_PASS=xxxx xxxx xxxx xxxx

# Twilio (get from: https://www.twilio.com/console)
TWILIO_ACCOUNT_SID=your_account_sid
TWILIO_AUTH_TOKEN=your_auth_token
TWILIO_PHONE_NUMBER=+1234567890
```

## Docker

### Build
```bash
docker build -t otp-service:latest .
```

### Run
```bash
docker run -p 8000:8000 \
  -e EMAIL_USER=your-email@gmail.com \
  -e EMAIL_PASS="your_app_password" \
  -e TWILIO_ACCOUNT_SID=your_sid \
  -e TWILIO_AUTH_TOKEN=your_token \
  -e TWILIO_PHONE_NUMBER=+1234567890 \
  otp-service:latest
```

## Key Differences from Node.js Version

| Aspect | Node.js | Python |
|--------|---------|--------|
| Framework | Express | FastAPI |
| Port | 3000 | 8000 |
| Package Manager | npm | pip |
| Virtual Env | - | .venv |
| Start Command | `npm start` | `python3 main.py` |
| SMTP | Nodemailer | smtplib |
| Async Style | Callbacks | async/await |

## Project Structure

```
otp-backend/
├── main.py                 # FastAPI application
├── requirements.txt        # Python dependencies
├── .env.example           # Environment template
├── .env                   # Your configuration (create from .env.example)
├── Dockerfile             # Docker configuration (updated for Python)
├── README.md              # Original documentation
├── README_PYTHON.md       # Python-specific documentation
└── .venv/                 # Virtual environment (auto-created)
```

## Features Preserved from Node.js

✅ Email OTP via Gmail SMTP  
✅ SMS OTP via Twilio  
✅ OTP Verification with attempt limiting  
✅ 10-minute OTP expiration  
✅ Max 3 failed attempts before invalidation  
✅ Health check endpoint  
✅ Request logging  
✅ Automatic cleanup of expired OTPs  
✅ CORS enabled for all origins  
✅ Same API endpoints and response format  

## API Compatibility

All endpoints are identical to the Node.js version:
- `POST /send-email-otp`
- `POST /send-sms-otp`
- `POST /verify-otp`
- `GET /health`
- `GET /`

Response format is 100% compatible with existing Flutter app.

## Troubleshooting

### Port already in use
```bash
PORT=8001 python3 main.py
```

### Module not found
```bash
source .venv/bin/activate
pip install -r requirements.txt
```

### Email not sending
- Ensure Gmail App Password is used (16 characters)
- Enable 2FA on Gmail account
- Check `.env` has correct EMAIL_USER and EMAIL_PASS

### SMS not sending
- Verify Twilio credentials
- Check phone number format (+country_code...)
- Ensure Twilio account has SMS credits

## Next Steps

1. Set up `.env` with your email and SMS credentials
2. Run `python3 main.py` to start the service
3. Update your Flutter app to use `http://localhost:8000` (or your server URL)
4. Test with the curl commands above

For detailed API documentation, see [README_PYTHON.md](README_PYTHON.md)
