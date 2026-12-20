# ClassTrack — Smart Mobile Attendance & Quiz System

> **Mobile Programming – Level 2 | Assignment 2**  
> **Instructor:** Dr. Amany  
> **Tech Stack:** Flutter (Dart 3.14+), Firebase Authentication, Cloud Firestore, BLoC / Cubit, Geolocator, Groq & Gemini REST APIs

---

## Overview

**ClassTrack** is a single Flutter mobile application serving both **Teachers** and **Students** (role selected at registration/login). It prevents proxy attendance by combining **2-minute timed sessions**, **GPS proximity verification (Haversine + mock-location rejection)**, and **server-side Firestore Security Rules validation**:

- **Mode 1 — Location Punch-In:** Teacher starts a 2-minute session with a configurable radius (`25m–150m`). Enrolled students inside the permitted radius punch in with a single tap; out-of-range attempts are rejected.
- **Mode 2 — Location-Restricted Quiz:** Teacher starts a 2-minute session with 5 multiple-choice questions stored in Firestore (generated via Groq AI / Gemini AI with automatic failover and deterministic offline fallback). Students must be enrolled, inside the radius, answer all 5 questions, and submit before expiry.

---

## Architecture

The project follows **Clean Architecture (Domain → Data → Presentation)** with constructor Dependency Injection (`AppDependencies`) and **BLoC / Cubit** state management:

```text
lib/
├── app/
│   ├── di/            # AppDependencies composition root
│   └── router/        # AppRoutes + AppRouter with Teacher/Student role guards
├── core/
│   ├── constants/     # Colors & spacing tokens
│   ├── services/      # LocationService (Haversine + GeolocatorLocationService)
│   ├── theme/         # Material 3 light/dark theme & typography
│   ├── utils/         # JoinCodeGenerator (collision-free 6-char codes)
│   └── widgets/       # Shared navigation bars, StatusPill, ClassTrackLogo
└── features/
    ├── intro/         # Splash & Onboarding screens
    ├── auth/          # Firebase Auth, Firestore user profiles, role navigation
    ├── classes/       # Class creation, join codes, enrollment verification
    ├── attendance/    # Session lifecycle, 2-min countdown, Punch-In, Live Monitor
    ├── quiz/          # Quiz briefing, 5-question active quiz & scoring
    ├── dashboard/     # Teacher & Student home dashboards
    ├── profile/       # Shared & Teacher profile views
    └── teacher/       # AiQuizGeneratorService (Groq & Gemini AI + offline fallback)
```

---

## Firebase / Cloud Firestore Structure

Security rules are enforced in [`firestore.rules`](firestore.rules) with strict authentication, role immutability, single-record-per-session enforcement, active session & expiry window checks, enrollment verification, and radius validation.

| Collection | Document ID | Key Fields |
|---|---|---|
| `users` | `{uid}` | `uid`, `email`, `name`, `role` (`"teacher"` \| `"student"`), `createdAt` |
| `classes` | `{classId}` | `classId`, `name`, `code`, `courseCode`, `description`, `joinCode`, `teacherId`, `teacherName`, `room`, `schedule`, `term`, `isActive`, `enrolledStudentIds[]`, `createdAt` |
| `sessions` | `{sessionId}` | `sessionId`, `classId`, `classCode`, `className`, `room`, `teacherId`, `teacherName`, `mode` (`"punch_in"` \| `"quiz"`), `radiusMeters`, `durationSeconds`, `teacherLat`, `teacherLng`, `status` (`"active"` \| `"closed"`), `startTime`, `endTime`, `endedAt`, `totalEnrolledCount`, `gpsAccuracyMeters`, `questions[]` |
| `attendance` | `{sessionId}_{studentId}` | `sessionId`, `classId`, `studentId`, `studentName`, `status` (`"present"` \| `"rejected"` \| `"absent"`), `distanceMeters`, `quizScore`, `submittedAt` |

For the complete technical report (R1–R10), see [`REPORT_R1_R10.md`](REPORT_R1_R10.md).

---

## Setup & Running Locally

### Prerequisites
- Flutter SDK `3.50.3+` (Dart `3.14+`)
- Android Studio / Android SDK `36` (and Windows Developer Mode enabled on Windows)
- Configured Firebase project (`lib/firebase_options.dart` & `android/app/google-services.json`)

### Steps
```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis
flutter analyze lib test

# 3. Run unit & widget tests
flutter test

# 4. Run on an Android emulator or physical device
flutter run

# (Optional) Enable live free AI quiz generation (Groq &/or Gemini):
# Windows PowerShell:
copy dart_defines.example.json dart_defines.json
# Add your GROQ_API_KEY and/or GEMINI_API_KEY inside dart_defines.json (gitignored), then run:
flutter run --dart-define-from-file=dart_defines.json

# Or pass a single key directly:
flutter run --dart-define=GROQ_API_KEY=YOUR_GROQ_KEY
flutter run --dart-define=GEMINI_API_KEY=YOUR_GEMINI_KEY
```

---

## Known Limitations & Production Hardening

- **Client-Side Quiz Grading (Firebase Spark Plan):** `questions[].correctIndex` is stored in `sessions/{sessionId}` and graded on the student client because server-side grading requires Cloud Functions (Firebase Blaze plan). Production hardening would move answer keys to a teacher-only subcollection and compute scores inside a callable Cloud Function.
- **Offline-First Student Class List:** `StudentClassesPage` initializes from `initialClasses` plus any classes joined during the current session; adding a Firestore `arrayContains` query to hydrate previously enrolled classes on startup is a straightforward next iteration.

---

## Team Members & Contributions

| # | Name | Student ID | Assigned Module & Contribution |
|---|---|---|---|
| 1 | *(Add Name)* | *(Add ID)* | **Module A — Auth, Onboarding & Role Routing:** Splash, Intro, Sign-In, Register, Reset Password, Firebase Auth + Firestore Users, `AppRouter` Role Guards, Profile |
| 2 | **Youssef** *(Update full name)* | *(Add ID)* | **Module B — Classes Management & Enrollment:** `ClassEntity`/`ClassModel`, `JoinCodeGenerator`, UseCases, `ClassesCubit`, `TeacherClassesPage`, `ClassDetailsPage`, `StudentClassesPage`, `StudentClassDetailsPage` |
| 3 | *(Add Name)* | *(Add ID)* | **Module C — Attendance Mode 1 & GPS:** `AttendanceSessionCubit` (2-min timer), `LocationService` (Haversine + Geolocator), `StartSessionPage`, `LocationPunchInPage`, `AttendanceConfirmationPage`, `SessionHistoryPage` |
| 4 | *(Add Name)* | *(Add ID)* | **Module D — Attendance Mode 2 & AI Quiz:** `QuizQuestion`, `QuizBriefingPage`, `ActiveQuizPage` (5-answer guard & scoring), `AiQuizGeneratorService` (Gemini + fallback) |
| 5 | *(Add Name)* | *(Add ID)* | **Modules E & F — Dashboards, Live Monitoring & Security:** `TeacherDashboardPage`, `StudentDashboardPage`, `LiveSessionPage`, `AppTheme`, `AppDependencies`, `firestore.rules`, Technical Report |
