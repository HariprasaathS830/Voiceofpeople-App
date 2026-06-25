# Environment Variables Template

Copy this to `.env` and fill in your credentials:

```env
# Server Configuration
PORT=3000
NODE_ENV=production

# Gmail Configuration (REQUIRED)
EMAIL_USER=your-email@gmail.com
EMAIL_PASS=xxxx xxxx xxxx xxxx

# Twilio Configuration (OPTIONAL - for SMS)
TWILIO_ACCOUNT_SID=your_account_sid
TWILIO_AUTH_TOKEN=your_auth_token
TWILIO_PHONE_NUMBER=+1234567890
```

## How to Get These Credentials

### Gmail App Password
1. Enable 2FA on Google Account: https://myaccount.google.com/security
2. Go to App Passwords: https://myaccount.google.com/apppasswords
3. Select "Mail" and "Windows Computer"
4. Copy the 16-character password

### Twilio Credentials
1. Sign up: https://www.twilio.com
2. Go to Console
3. Get Account SID and Auth Token
4. Get a Twilio phone number

## Never Commit This File
- `.env` is gitignored for security
- Never share your credentials
- Never paste credentials in GitHub issues
- Keep `.env` file locally only
