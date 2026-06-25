# Deployment Checklist

Complete this checklist before deploying to production.

## Pre-Deployment Setup

### Backend Preparation
- [ ] Created `.env` file in `otp-backend/` with all required variables
- [ ] Added `.env` to `.gitignore` (never commit credentials)
- [ ] Verified `package.json` has all dependencies
- [ ] Tested backend locally: `npm run dev`
- [ ] Health check works: `curl http://localhost:3000/health`
- [ ] Email OTP sending works
- [ ] SMS OTP sending works (if using Twilio)

### GitHub Preparation
- [ ] Created GitHub account
- [ ] Created new repository `voice-of-people` (or similar)
- [ ] Initialized git: `git init`
- [ ] Added all files: `git add .`
- [ ] Created initial commit: `git commit -m "Initial commit"`
- [ ] Set remote: `git remote add origin https://github.com/USERNAME/voice-of-people.git`
- [ ] Pushed to main: `git push -u origin main`
- [ ] Verified files are on GitHub (check github.com)

### Credentials Setup
- [ ] Gmail 2FA enabled
- [ ] Gmail App Password generated and copied
- [ ] Twilio Account created (if using SMS)
- [ ] Twilio Account SID copied
- [ ] Twilio Auth Token copied
- [ ] Twilio Phone Number obtained

## Render Deployment

### Create Render Account
- [ ] Signed up at render.com with GitHub
- [ ] Connected GitHub account to Render

### Deploy Service
- [ ] New Web Service created
- [ ] Repository selected from GitHub
- [ ] Build Command: `cd otp-backend && npm install`
- [ ] Start Command: `cd otp-backend && npm start`
- [ ] Environment variables added:
  - [ ] `NODE_ENV`: `production`
  - [ ] `EMAIL_USER`: Your Gmail
  - [ ] `EMAIL_PASS`: Your Gmail App Password
  - [ ] `TWILIO_ACCOUNT_SID`: Your SID (if using SMS)
  - [ ] `TWILIO_AUTH_TOKEN`: Your Auth Token (if using SMS)
  - [ ] `TWILIO_PHONE_NUMBER`: Your Twilio number (if using SMS)
- [ ] Service deployed and running
- [ ] Copied deployment URL

### Verify Deployed Backend
- [ ] Health endpoint works: `https://YOUR_URL/health`
- [ ] Can see JSON response with service status
- [ ] `emailConfigured: true` shown in health response
- [ ] Logs accessible in Render dashboard

## Flutter App Configuration

### Update Hardcoded URL
- [ ] Opened `lib/services/otp_service.dart`
- [ ] Updated `baseUrl` constant with deployed URL
- [ ] Example: `https://voice-of-people-otp.onrender.com`
- [ ] Removed localhost/WiFi IP references

### Testing on Device
- [ ] Connected device or started emulator
- [ ] Ran `flutter pub get`
- [ ] Ran `flutter run`
- [ ] App started successfully
- [ ] Requested email OTP - received email
- [ ] Verified OTP - authentication successful
- [ ] Requested SMS OTP - received SMS (if enabled)
- [ ] Verified SMS OTP - authentication successful

## Production Deployment

### Build APK
- [ ] Ran `flutter build apk --release`
- [ ] APK created in `build/app/outputs/apk/release/`
- [ ] APK size reasonable (< 100MB)

### Build iOS (Optional)
- [ ] Ran `flutter build ios --release`
- [ ] iOS build successful
- [ ] Ready for App Store submission

### Final Testing
- [ ] Tested all OTP flows on production URL
- [ ] Error messages clear and helpful
- [ ] No hardcoded local URLs remaining
- [ ] No console errors on app startup

## Documentation

- [ ] Updated `DEPLOYMENT_GUIDE.md` with actual URLs
- [ ] Documented any custom changes made
- [ ] Created team documentation if needed
- [ ] Backed up `.env` file securely (password manager)

## Security Checklist

- [ ] `.env` file NOT committed to GitHub
- [ ] Credentials NOT hardcoded in code
- [ ] HTTPS enabled (Render handles this automatically)
- [ ] CORS properly configured
- [ ] Rate limiting considered for future
- [ ] Logs monitored for suspicious activity
- [ ] Backup credentials stored securely

## Monitoring & Maintenance

- [ ] Set up log monitoring in Render
- [ ] Subscribed to Render notifications
- [ ] Verified email alerts work
- [ ] Created monitoring schedule
- [ ] Documented support contacts
- [ ] Scheduled credential rotation (quarterly)

## Go Live Checklist

- [ ] All tests passed
- [ ] All checklists completed
- [ ] Team reviewed deployment
- [ ] Backup plan documented
- [ ] Support team informed
- [ ] Users notified of new deployment

---

## Quick Links

- **Render Dashboard:** https://dashboard.render.com
- **GitHub Repository:** https://github.com/YOUR_USERNAME/voice-of-people
- **Deployment Guide:** [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)
- **Backend README:** [otp-backend/README.md](otp-backend/README.md)

---

## If Something Goes Wrong

1. Check [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) Troubleshooting section
2. View Render logs for error messages
3. Verify environment variables are set correctly
4. Check GitHub for latest code
5. Roll back to previous version if needed

---

**Status:** [ ] Ready for Production
**Date Deployed:** ________________
**Deployed By:** ________________
**Notes:** ________________________________________________
