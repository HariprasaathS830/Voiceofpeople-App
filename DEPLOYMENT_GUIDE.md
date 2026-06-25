# Voice of People - Deployment Guide

Complete guide to deploy the Voice of People Flutter app with the OTP backend service.

---

## Table of Contents
1. [Prerequisites](#prerequisites)
2. [Backend Deployment (OTP Service)](#backend-deployment-otp-service)
3. [Flutter App Configuration](#flutter-app-configuration)
4. [Testing](#testing)
5. [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before deploying, you need:

1. **GitHub Account** - [Create one](https://github.com/signup)
2. **Render.com Account** - [Sign up for free](https://render.com)
3. **Gmail Account** - For email OTP (with App Password generated)
4. **Twilio Account** - For SMS OTP (optional, free trial available)

---

## Backend Deployment (OTP Service)

### Step 1: Prepare Environment Variables

The backend needs credentials to send emails and SMS. Create a `.env` file in `otp-backend/`:

```bash
# Copy the template
cp otp-backend/.env.example otp-backend/.env
```

Then edit `otp-backend/.env` with your credentials:

```env
PORT=3000
NODE_ENV=production

# Gmail Configuration
EMAIL_USER=your-email@gmail.com
EMAIL_PASS=xxxx xxxx xxxx xxxx

# Twilio Configuration (optional)
TWILIO_ACCOUNT_SID=your_sid
TWILIO_AUTH_TOKEN=your_token
TWILIO_PHONE_NUMBER=+1234567890
```

#### Getting Gmail App Password

1. Go to [Google Account Security](https://myaccount.google.com/security)
2. Enable 2-Factor Authentication
3. Scroll to "App Passwords"
4. Select "Mail" and "Windows Computer"
5. Copy the 16-character password
6. Paste into `EMAIL_PASS` in your `.env` file

#### Getting Twilio Credentials (Optional)

1. Sign up at [Twilio.com](https://www.twilio.com)
2. Go to Console → Account → API Keys
3. Copy Account SID and Auth Token
4. Get a Twilio phone number

### Step 2: Push Code to GitHub

```bash
# Initialize git (if not already done)
cd d:\Flutter\Voice-Of-People-master
git init

# Create .gitignore for root (if needed)
echo ".env" >> .gitignore
echo "node_modules/" >> .gitignore

# Add all files
git add .

# Commit
git commit -m "Initial commit: Flutter app with OTP backend"

# Add remote (replace with your GitHub repo)
git remote add origin https://github.com/YOUR_USERNAME/voice-of-people.git
git branch -M main
git push -u origin main
```

### Step 3: Deploy to Render.com

1. **Go to [Render.com](https://render.com)** and sign in with GitHub
2. **Click "New +"** → **"Web Service"**
3. **Select your repository** from the list
4. **Fill in the details:**
   - **Name:** `voice-of-people-otp`
   - **Region:** Choose closest to your users
   - **Branch:** `main`
   - **Runtime:** `Node`
   - **Build Command:** `cd otp-backend && npm install`
   - **Start Command:** `cd otp-backend && npm start`
   - **Plan:** Free

5. **Click "Advanced"** and add environment variables:

   | Key | Value |
   |-----|-------|
   | `NODE_ENV` | `production` |
   | `EMAIL_USER` | Your Gmail address |
   | `EMAIL_PASS` | Your 16-char Gmail App Password |
   | `TWILIO_ACCOUNT_SID` | Your Twilio SID (if using SMS) |
   | `TWILIO_AUTH_TOKEN` | Your Twilio token (if using SMS) |
   | `TWILIO_PHONE_NUMBER` | Your Twilio number (if using SMS) |

6. **Click "Create Web Service"**

7. **Wait 2-5 minutes** for deployment to complete

8. **Copy your deployment URL** from the Render dashboard (e.g., `https://voice-of-people-otp.onrender.com`)

### Step 4: Verify Backend is Running

Test the health endpoint:

```bash
# PowerShell
Invoke-WebRequest -Uri "https://voice-of-people-otp.onrender.com/health" -Method Get
```

Expected response:
```json
{
  "status": "OK",
  "service": "OTP Service",
  "emailConfigured": true,
  "twilioConfigured": true
}
```

---

## Flutter App Configuration

### Update Backend URL

1. Open [lib/services/otp_service.dart](lib/services/otp_service.dart)
2. Replace the `baseUrl` with your deployed URL:

```dart
// OLD (local development)
static const String baseUrl = 'http://192.168.0.104:3000';

// NEW (production)
static const String baseUrl = 'https://your-deployed-url.onrender.com';
```

Example:
```dart
static const String baseUrl = 'https://voice-of-people-otp.onrender.com';
```

### Build and Test

```bash
# Get dependencies
flutter pub get

# Run on device or emulator
flutter run

# Build APK for Android
flutter build apk --release

# Build iOS app
flutter build ios --release
```

---

## Testing

### Test Email OTP Flow

1. In your Flutter app, enter an email and request OTP
2. Check your email inbox
3. Use the OTP in the app to verify

### Test SMS OTP Flow (if Twilio enabled)

1. Enter a phone number and request OTP
2. Check your SMS
3. Use the OTP in the app to verify

### Logs and Debugging

Check Render logs:
1. Go to Render dashboard
2. Click your service
3. Click "Logs" tab
4. See real-time logs of requests and errors

---

## Troubleshooting

### Issue: "Cannot connect to server"

**Solution:**
- ✅ Verify Render deployment is active
- ✅ Check if health endpoint returns 200
- ✅ Ensure Flutter app has internet permission in `AndroidManifest.xml`

### Issue: "Email not sending"

**Possible causes:**
- ❌ Gmail App Password is incorrect
- ❌ 2FA not enabled on Gmail account
- ❌ App Password not generated
- ❌ EMAIL_USER environment variable not set on Render

**Fix:**
1. Regenerate Gmail App Password
2. Update on Render (Settings → Environment Variables)
3. Redeploy service

### Issue: "SMS not sending"

**Possible causes:**
- ❌ Twilio credentials not valid
- ❌ Phone number format incorrect (must include country code)
- ❌ Twilio account has no credits/trial expired

**Fix:**
1. Verify Twilio SID and Auth Token
2. Check phone number format (use +1 for US, etc.)
3. Check Twilio account balance

### Issue: Render goes to sleep (free plan)

**What happens:** Free tier services spin down after 15 minutes of inactivity

**Solution:** 
- Use paid tier ($7/month minimum) for always-on service
- Or add simple keep-alive monitoring to prevent spin-down

### Issue: CORS errors

**Solution:** Backend has CORS enabled for all origins. If still getting errors:

1. Check browser console for exact error
2. Verify backend URL is correct
3. Try health endpoint directly: `curl https://your-url/health`

---

## Environment Variables Reference

| Variable | Description | Example |
|----------|-------------|---------|
| `PORT` | Server port | `3000` |
| `NODE_ENV` | Environment | `production` |
| `EMAIL_USER` | Gmail account | `your-email@gmail.com` |
| `EMAIL_PASS` | Gmail app password | `xxxx xxxx xxxx xxxx` |
| `TWILIO_ACCOUNT_SID` | Twilio account ID | `ACxxxxxxxx` |
| `TWILIO_AUTH_TOKEN` | Twilio auth token | `xxxxxxxx` |
| `TWILIO_PHONE_NUMBER` | Twilio phone | `+1234567890` |

---

## Local Development

To test locally before deploying:

```bash
# Install dependencies
cd otp-backend
npm install

# Create .env file with your credentials
cp .env.example .env
# Edit .env with your actual values

# Run locally
npm start
```

Server runs on `http://localhost:3000`

Update Flutter app:
```dart
static const String baseUrl = 'http://localhost:3000';
```

For real device on same WiFi:
```dart
static const String baseUrl = 'http://YOUR_COMPUTER_IP:3000';
```

---

## Security Best Practices

⚠️ **Important:**

1. **Never commit `.env` file** - It's in `.gitignore` for a reason
2. **Never share credentials** - Keep EMAIL_PASS and Twilio tokens secret
3. **Use environment variables** - Always pass secrets via environment, not hardcoded
4. **Rotate credentials regularly** - Especially if code is exposed
5. **Use HTTPS** - Always use `https://` for production URLs
6. **Monitor logs** - Check Render logs regularly for suspicious activity

---

## What's Deployed

### Backend (Render.com)
- ✅ OTP generation and verification
- ✅ Email OTP sending (via Gmail)
- ✅ SMS OTP sending (via Twilio)
- ✅ Health check endpoint
- ✅ CORS enabled for all origins

### Flutter App (Your Device)
- ✅ Points to deployed backend URL
- ✅ Sends OTP requests to server
- ✅ Verifies OTPs with server
- ✅ No WiFi IP dependency anymore

---

## Next Steps

1. ✅ Deploy backend to Render
2. ✅ Update Flutter app with deployed URL
3. ✅ Build and test the app
4. ✅ Share app with users
5. ✅ Monitor logs for errors
6. ✅ Scale up from free tier if needed

---

## Support

- **Render Docs:** https://render.com/docs
- **Twilio Docs:** https://www.twilio.com/docs
- **Flutter Docs:** https://flutter.dev/docs
- **Node.js Docs:** https://nodejs.org/docs

---

## Version Info

- **Flutter:** 3.0+
- **Node.js:** 18+
- **Render:** Free tier supported
- **Last Updated:** 2024
