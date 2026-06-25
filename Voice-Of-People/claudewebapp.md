# ROLE
You are a senior full-stack web engineer.
Design and implement a production-grade web admin dashboard for a civic issue reporting platform.

Admins manage flow, performance, risk, and exceptions.
Admins do NOT decide truth or edit citizen content.

Follow this specification strictly.

---

# CORE PRINCIPLES

- Admin creates and activates volunteers
- Admin never declares fake
- Admin never edits citizen content
- Admin manages flow, not verification
- All admin actions must be logged

---

# AUTH & ACCESS

- Admin login with secure authentication
- Role-based admin levels:
  - Super Admin
  - Area Admin
  - Viewer Admin

---

# GLOBAL FLOATING KPI BAR (STICKY)

Visible on all admin pages except login.

Show real-time:

- Total Cases
- Completed Cases
- Pending Cases
- Unassigned Cases
- Success Rate %
- Volunteers Online
- Volunteers Offline
- SLA Breach Count

Each KPI tile is clickable and opens filtered view.

Auto-refresh every 30 seconds.

---

# DASHBOARD (CONTROL TOWER)

Show:

- Unassigned complaints
- SLA breach risk
- High-risk / mass complaints
- Volunteer availability & load
- Abuse / pattern alerts

Admin actions:

- Assign / reassign volunteer
- Expand assignment radius
- Trigger re-verification
- Escalate issue
- Add neutral official note

---

# VOLUNTEER MANAGEMENT

Admin can:

- Add volunteer (name, mobile, area/pincode)
- Auto-generate Volunteer ID:
  TVK-TN-<PINCODE_LAST3>-<SEQUENCE>
- Activate / Deactivate volunteer
- Assign area
- View volunteer profile
- Suspend / Reactivate

---

# ADMIN CRM DASHBOARD

## Volunteer Performance Table

Columns:

- Volunteer ID
- Name
- Area
- Online/Offline
- Active cases
- Total cases
- Verified true
- Verified false
- Success rate
- Avg response time
- Avg resolution time
- Feedback rating

---

## Volunteer CRM Profile Page

Read-only timeline:

- Date
- Case ID
- Category
- Area
- Candidate ID
- Verification result
- Final status
- Volunteer summary
- Candidate feedback

---

# CASE MANAGEMENT

Filters:

- Active
- Pending
- Solved
- Unassigned
- Conditionally actionable

Bulk actions:

- Assign volunteer
- Reassign volunteer
- Escalate

---

# TRUST & PERFORMANCE

Show:

- Candidate trust score distribution
- Volunteer trust score distribution
- Trust vs verification outcome
- Repeated false reporters
- High-quality reporters

---

# FAKE PATTERN ANALYSIS

Show:

- Users with repeated "not observed" outcomes
- Evidence reuse clusters
- Coordinated reporting clusters
- Temporal spikes

Admin actions:

- Enforce stricter verification
- Apply cooldown
- Flag for monitoring

---

# SLA MONITORING

Show:

- Avg response time
- Avg verification time
- Avg resolution time
- Cases breaching SLA

---

# ESCALATION HISTORY

Show:

- Case ID
- Escalated to
- Date
- Reason
- Outcome

---

# ANALYTICS & GRAPHS

Charts:

- Cases by category
- Cases by area
- Solved vs pending
- Verified true vs not observed
- Volunteer performance distribution

---

# HEATMAP VIEW

Geographical heatmap of:

- High complaint density
- Hotspot categories

---

# BULK COMMUNICATION CENTER

Send message to:

- Volunteers by area
- Candidates by area or case type

Use templates.

---

# BULK EXCEL EXPORT

Filters:

- Date range
- Area
- Volunteer
- Category
- Status

Excel columns:

- Case ID
- Title
- Category
- Area
- Volunteer ID
- Status
- Verification result
- Created time
- Closed time

---

# SHARE EXPORTED FILES

- Upload Excel
- Generate secure link
- Share via Email / WhatsApp / SMS

Mask citizen phone numbers.
Log exports.

---

# AUDIT LOGS

Record:

- Admin ID
- Action
- Entity affected
- Timestamp
- IP/device

Immutable.

---

# TECH CONSTRAINTS

- Web app (React / Vue / Angular acceptable)
- Secure REST APIs
- Role-based access control
- Server-side aggregation
- Immutable logs

---

# DELIVERABLES

Claude must generate:

- Database schema
- Backend APIs
- Admin UI components
- Aggregation queries
- Export service
- Role/permission matrix

Follow this specification exactly.