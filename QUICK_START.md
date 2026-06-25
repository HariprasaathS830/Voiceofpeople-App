# Quick Start - Deploy Your App in 5 Steps

Complete this in 30 minutes to go live!

---

## Step 1: Get Your Credentials (5 min)

### Gmail Setup
1. Go to [Google Account Security](https://myaccount.google.com/security)
2. Enable **2-Factor Authentication** (if not done)
3. Go to **App Passwords** (search at top)
4. Select "Mail" and "Windows Computer"
5. Copy the 16-character password
6. Save it somewhere safe

### Twilio Setup (Optional - for SMS)
1. Go to [Twilio.com](https://www.twilio.com) - sign up
2. Go to Console, get:
   - Account SID
   - Auth Token
   - Phone Number
3. Save these values

---

## Step 2: Push Code to GitHub (5 min)

Open **PowerShell** in your project folder:

```powershell
cd d:\Flutter\Voice-Of-People-master

# Initialize git
git init
git add .
git commit -m "Initial commit: Ready for deployment"

# Add your GitHub repo (create one at github.com first!)
git remote add origin https://github.com/YOUR_USERNAME/voice-of-people.git
git branch -M main
git push -u origin main
```

---

## Step 3: Deploy to Render (10 min)

1. Go to [render.com](https://render.com)
2. **Sign up with GitHub** (click GitHub button)
3. Click **"New +"** → **"Web Service"**
4. Select your repository
5. Fill in:
   - **Name:** `voice-of-people-otp`
   - **Build Command:** `cd otp-backend && npm install`
   - **Start Command:** `cd otp-backend && npm start`
6. Click **"Advanced"**
7. Add environment variables:

```
NODE_ENV = production
EMAIL_USER = your-gmail@gmail.com
EMAIL_PASS = xxxx xxxx xxxx xxxx
TWILIO_ACCOUNT_SID = your-sid (if using SMS)
TWILIO_AUTH_TOKEN = your-token (if using SMS)
TWILIO_PHONE_NUMBER = +1234567890 (if using SMS)
```

8. Click **"Create Web Service"**
9. Wait 2-5 minutes for deployment
10. Copy your URL (e.g., `https://voice-of-people-otp.onrender.com`)

---

## Step 4: Update Flutter App (5 min)

1. Open `lib/services/otp_service.dart`
2. Find line 14: `static const String baseUrl = '...'`
3. Replace with your Render URL:

```dart
static const String baseUrl = 'https://voice-of-people-otp.onrender.com';
```

4. Save the file

---

## Step 5: Test & Deploy (5 min)

```powershell
# Get latest dependencies
flutter pub get

# Run on device/emulator
flutter run

# Or build APK
flutter build apk --release
```

Test in the app:
- ✅ Request email OTP
- ✅ Check your email
- ✅ Use OTP in app
- ✅ Should work from anywhere now!

---

## ✅ You're Done!

Your app no longer depends on WiFi IP! 🎉

**No more:**
- ❌ WiFi connection required
- ❌ Finding your computer IP
- ❌ Running backend locally
- ❌ Network port forwarding

**Now you have:**
- ✅ Cloud backend (always running)
- ✅ Works from anywhere
- ✅ Works on mobile data
- ✅ Share with real users

---

## Test Endpoint

Verify it's working:

```powershell
# Check backend is alive
Invoke-WebRequest -Uri "https://your-deployed-url/health" -Method Get
```

Should return:
```
Status: OK
Service: OTP Service
emailConfigured: true
```

---

## Need Help?

See [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) for:
- ✅ Detailed step-by-step instructions
- ✅ Troubleshooting common issues
- ✅ API endpoint documentation
- ✅ Security best practices
- ✅ Local development setup

---

**Congratulations! Your app is now live!** 🚀
