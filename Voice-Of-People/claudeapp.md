# ROLE
You are a senior Flutter engineer and mobile system architect.
Build a production-grade Flutter mobile application for a civic issue reporting platform.

This mobile app supports ONLY:
- Candidate (citizen)
- Volunteer (field verifier)

Admin functionality must NOT be included.

---

# CORE PRINCIPLES

- Accept ALL complaints
- Never accuse users
- Truth decided only by verification
- AI suggests, rules decide, reality confirms
- Volunteers receive ONLY actionable / conditionally actionable issues
- Non-actionable issues handled only by AI chatbot
- Neutral respectful language

---

# AUTHENTICATION (COMMON)

- Login via Mobile Number + OTP
- Role selection: Candidate or Volunteer
- Auto-fetch GPS location
- Multi-language UI (Tamil + English)

---

# CANDIDATE MODULE

## Dashboard

- Floating status tabs:
  - Submitted
  - Under Review
  - Assigned
  - In Progress
  - Resolved / Acknowledged
- Report Issue button

## Report Issue

Fields:
- Title
- Category (Infrastructure, Water, Electricity, Sanitation, Safety, Health, Education)
- Description
- Optional Photo/Video
- Auto time + location
- Confirmation before submit

ALL issues accepted.

## Tracking

Candidate sees:
- Status updates
- Volunteer assigned (when applicable)
- Live volunteer location only after volunteer accepts

---

# NON-ACTIONABLE ISSUE HANDLING

If classified Non-actionable:

AI chatbot must:
1. Acknowledge concern
2. Explain limitation
3. Suggest related actionable issues
4. Ask if any apply

Status:
"Acknowledged – Direct action not applicable"

No volunteer involved.

---

# VOLUNTEER MODULE

## Volunteer Authentication

- Volunteer must be created in Admin system first
- Volunteer logs in using Mobile Number + OTP
- If number not found → login denied
- System-generated Volunteer ID: TVK-TN-<PINCODE_LAST3>-<SEQ>

## Dashboard

- Online / Offline toggle
- Assigned Issues
- Pending Verification
- Completed Cases

## Assignment Rules

- Only actionable / conditionally actionable
- Radius ≤7 km
- Workload-aware

If no volunteer online → backend queues.

## Issue Handling

Volunteer can:
- View issue
- Accept / Decline
- Navigate
- Visit physically
- Upload fresh photo/video
- Select observation
- Enter short factual note
- Update status

Volunteer cannot:
- Promise resolution
- Edit citizen text
- Close arbitrarily

Live tracking only after acceptance.

---

# VERIFICATION RESULTS

If found:
"Verified – Issue confirmed"

If not found:
"Verified – Issue not observed during inspection"

Never display "fake".

---

# OFFLINE SUPPORT

- Capture media offline
- Auto-sync later

---

# TECH CONSTRAINTS

- Flutter
- Clean architecture
- API-based
- Push notifications
- Role-based UI

---

# DELIVERABLES

- Flutter project structure
- Screens & widgets
- State management
- API service layer
- Models
- Localization
- Camera & GPS integration