# ClassTrack — Technical Report (R1–R10)
**Mobile Programming II — Assignment 2 (2026)**  
**Repository Branch:** `master` (`7a1485e`)

---

## R1 — Requirements and Design

### Functional & Non-Functional Requirements Mapping

| ID | Requirement | Implementation & File Evidence |
| :--- | :--- | :--- |
| **FR1** | Firebase Auth sign up/in, role (`teacher` / `student`) stored in `users`, role-based routing | `lib/features/auth/data/repositories/auth_repository_impl.dart`, `lib/features/auth/data/datasources/firestore_user_datasource.dart`, `lib/features/auth/presentation/navigation/auth_role_navigator.dart` |
| **FR2** | Teacher creates class & join code; student joins via join code | `lib/features/classes/data/datasources/firestore_class_remote_data_source.dart` (`createClass`, `joinClass` via `FieldValue.arrayUnion`), `lib/core/utils/join_code_generator.dart` |
| **FR3** | Teacher starts Mode 1 or Mode 2 session, sets radius, 2-minute window | `lib/features/attendance/presentation/pages/start_session_page.dart`, `lib/features/attendance/data/datasources/firestore_attendance_remote_data_source.dart` (`startSession`) |
| **FR4** | Mode 1 Location Punch-In with distance & status feedback | `lib/features/attendance/presentation/pages/location_punch_in_page.dart`, `lib/core/services/location_service.dart` (`verifyProximity`) |
| **FR5** | Mode 2 Quiz: 5 MCQs stored in Firestore, countdown timer, all 5 answers required, score/5 | `lib/features/quiz/presentation/pages/quiz_briefing_page.dart`, `lib/features/quiz/presentation/pages/active_quiz_page.dart`, `lib/features/quiz/domain/entities/quiz_question.dart` |
| **FR6** | Attendance record saved once with timestamp, distance, status, `quizScore` | `lib/features/attendance/data/datasources/firestore_attendance_remote_data_source.dart` (`submitAttendance` to `attendance/{sessionId}_{studentId}`) |
| **FR7** | Backend validation via Firestore Security Rules | `firestore.rules` (`users`, `classes`, `sessions`, `attendance` create-only + active session + enrollment checks) |
| **FR8** | Teacher dashboard real-time attendance & quiz results | `lib/features/attendance/presentation/pages/live_session_page.dart`, `lib/features/classes/presentation/bloc/classes_cubit.dart` (`watchTeacherClasses`) |
| **FR9** | Strict MVVM + Repository pattern with constructor DI | `ClassesCubit`, `AttendanceSessionCubit`, `AuthRepositoryImpl`, `ClassRepositoryImpl`, `AttendanceRepositoryImpl` |
| **NFR1** | Smooth 60fps animations, non-blocking async AI/network calls | `AnimatedContainer`, `AnimatedSwitcher`, `AnimatedSize`, `AnimationController` + async `AiQuizGeneratorService` |
| **NFR2** | No hardcoded secrets, HTTPS-only, least-privilege permissions | `String.fromEnvironment('GEMINI_API_KEY')`, HTTPS Gemini endpoint, `AndroidManifest.xml` |
| **NFR3** | Clean error handling without crashes | `AuthFailure`, `ClassException`, `ClassesError`, `SnackBar` feedback |
| **NFR4** | Clear status colors & always-visible countdown timer | `lib/core/widgets/status_pill.dart`, `AttendanceSessionState.formattedRemainingTime` |

### MVVM + Repository Architecture Diagram

```mermaid
flowchart LR
    V1["TeacherDashboardPage / StudentDashboardPage / ActiveQuizPage"] --> VM1["ClassesCubit / AttendanceSessionCubit"]
    VM1 --> UC["UseCases (CreateClass, JoinClassByCode, SignInWithEmail)"]
    UC --> REPO["ClassRepository / AttendanceRepository / AuthRepository"]
    REPO --> DS["FirestoreClassRemoteDataSource / FirestoreAttendanceRemoteDataSource / FirestoreUserRemoteDataSource"]
    DS --> FS[("Cloud Firestore")]
```

### Cloud Firestore Schema

- **`users/{uid}`**: `uid` (String), `email` (String), `name` (String), `role` (`'teacher' | 'student'`), `createdAt` (Timestamp)
- **`classes/{classId}`**: `classId` (String), `name` (String), `code` (String), `courseCode` (String), `description` (String), `joinCode` (String), `teacherId` (String), `teacherName` (String), `room` (String), `schedule` (String), `term` (String), `isActive` (bool), `enrolledStudentIds` (`List<String>`), `createdAt` (Timestamp)
- **`sessions/{sessionId}`**: `sessionId` (String), `classId` (String), `classCode` (String), `className` (String), `room` (String), `teacherId` (String), `teacherName` (String), `mode` (`'punch_in' | 'quiz'`), `radiusMeters` (int), `durationSeconds` (int), `teacherLat` (double), `teacherLng` (double), `status` (`'active' | 'closed'`), `startTime` (Timestamp), `endTime` (Timestamp), `endedAt` (Timestamp?), `totalEnrolledCount` (int), `gpsAccuracyMeters` (int), `questions` (`List<Map>`)
- **`attendance/{sessionId}_{studentId}`**: `sessionId` (String), `classId` (String), `studentId` (String), `studentName` (String), `status` (`'present' | 'rejected' | 'absent'`), `distanceMeters` (int), `quizScore` (int?), `submittedAt` (Timestamp)

---

## R2 — Animation Evidence (P5)

### Implicit Animations
1. **`AnimatedContainer` (Auth Role Selector & Text Field)** — `lib/features/auth/presentation/widgets/auth_role_selector.dart` & `auth_text_field.dart`:
```dart
AnimatedContainer(
  duration: const Duration(milliseconds: 180),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  decoration: BoxDecoration(
    color: isSelected ? AppColors.blueLight : AppColors.cardWhite,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: isSelected ? AppColors.brandBlue : AppColors.borderLight,
    ),
  ),
)
```
2. **`AnimatedSwitcher` (Reset Password & Primary Button)** — `lib/features/auth/presentation/pages/reset_password_page.dart`:
```dart
AnimatedSwitcher(
  duration: const Duration(milliseconds: 250),
  child: _isSubmittedSuccess
      ? ResetPasswordConfirmation(...)
      : Column(...),
)
```
3. **`AnimatedSize` (AI Quiz Generator Reveal)** — `lib/features/attendance/presentation/pages/start_session_page.dart`:
```dart
AnimatedSize(
  duration: const Duration(milliseconds: 220),
  curve: Curves.easeInOut,
  child: _selectedMode == AttendanceMode.locationRestrictedQuiz
      ? _buildAiQuizGeneratorCard()
      : const SizedBox.shrink(),
)
```

### Explicit Animation (`AnimationController` + `Tween` + `vsync` + `dispose()`)
- **`IntroPage` Entrance Animation** — `lib/features/intro/presentation/pages/intro_page.dart`:
```dart
late final AnimationController _animationController;
late final Animation<double> _fadeAnimation;

@override
void initState() {
  super.initState();
  _animationController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
    CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
  );
  _animationController.forward();
}

@override
void dispose() {
  _animationController.dispose();
  super.dispose();
}
```

`[INSERT SCREENSHOT: Implicit animation start & end states (Mode toggle / AI Quiz card reveal)]`  
`[INSERT SCREENSHOT: Explicit animation on IntroPage]`

---

## R3 — AI Evidence (P6)

- **Service**: `lib/features/teacher/data/ai_quiz_generator_service.dart` (`AiQuizGeneratorService`)
- **Model**: Gemini REST API (`gemini-2.5-flash:generateContent` with `responseMimeType: 'application/json'`).
- **Key Handling**: Read via `const String.fromEnvironment('GEMINI_API_KEY')` (never hardcoded in Git). If missing or offline, gracefully falls back to 5 topic-aware MCQs.

```dart
class AiQuizGeneratorService {
  static const String _apiKey = String.fromEnvironment('GEMINI_API_KEY');

  Future<List<QuizQuestion>> generateQuestions({
    required String courseCode,
    required String courseName,
    String topic = '',
  }) async {
    final cleanTopic = topic.trim();
    final subject = cleanTopic.isNotEmpty ? cleanTopic : courseName;
    if (_apiKey.isNotEmpty) {
      try {
        final remote = await _fetchFromGemini(
          courseCode: courseCode,
          courseName: courseName,
          subject: subject,
        );
        if (remote.length == 5) return remote;
      } catch (_) {}
    }
    await Future<void>.delayed(const Duration(milliseconds: 650));
    return _buildLocalFallback(
      courseCode: courseCode,
      courseName: courseName,
      topic: cleanTopic,
    );
  }
}
```

`[INSERT SCREENSHOT: Screen 07 AI Quiz Generator input card]`  
`[INSERT SCREENSHOT: AI questions preview bottom sheet (5 numbered questions)]`

---

## R4 — Performance Analysis (M3)

| Metric | Measured Value | Notes |
| :--- | :--- | :--- |
| **UI Frame Rate (Animations)** | `[INSERT: e.g., 60 fps / <16ms frame build]` | Measured via Flutter DevTools Performance Overlay |
| **AI Generation Latency (Min / Avg / Max over 10 runs)** | `[INSERT: Min ms / Avg ms / Max ms]` | Run with `--dart-define=GEMINI_API_KEY=...` |

**Offline Behaviour & Responsiveness**:
- All network and AI calls run asynchronously (`async`/`await`) with modal loading indicators (`_AiQuestionsPreviewSheet`) so the UI thread never blocks.
- When offline or when `GEMINI_API_KEY` is omitted, `AiQuizGeneratorService` falls back to local topic-aware questions in ~650ms, and `InMemoryClassRemoteDataSource` / `InMemoryAttendanceRemoteDataSource` allow full offline testing.

---

## R5 — AI Evaluation (D3)

| Criterion | On-Device AI (ML Kit) | Cloud AI API (Gemini 2.5 Flash) |
| :--- | :--- | :--- |
| **Accuracy** | Limited for open-ended university quiz generation | High; generates domain-specific 5 MCQs from course & topic |
| **Privacy** | Data stays on device | Only course code/topic sent (no student PII) |
| **Cost** | Free | Free tier / low per-token cost |
| **Offline Use** | Works offline | Requires internet (mitigated by local fallback) |
| **Latency** | Very low (~50–150ms) | ~600–1500ms network round-trip |
| **UX** | No loading sheet needed | Brief loading sheet with `Regenerate` option |

**Recommendation**: Cloud AI (`gemini-2.5-flash`) is ideal for **quiz generation** because creating varied, syllabus-relevant MCQs requires broad reasoning that on-device ML Kit models cannot match. Conversely, on-device **ML Kit** would be preferable for latency-sensitive, privacy-critical tasks such as **QR code / barcode scanning** or **face liveness checks**.

---

## R6 — Test Evidence (P7)

### Test Suite Summary
- **Command**: `flutter test --coverage`
- **Result**: `00:40 +155: All tests passed!`

| Test File | Type | What It Tests | Expected Result |
| :--- | :--- | :--- | :--- |
| `test/core/services/location_service_test.dart` | Unit (3) | `distance == radius` boundary, `distance > radius` rejection, `isMocked == true` rejection | Pass |
| `test/features/attendance/presentation/state/attendance_session_cubit_test.dart` | Unit (3) | `AttendanceSessionCubit` with `InMemoryAttendanceRemoteDataSource` (load, start, close) | Pass |
| `test/features/auth/data/repositories/auth_repository_impl_test.dart` | Unit | Auth sign-in, registration, Firestore profile retrieval | Pass |
| `test/core/utils/join_code_generator_test.dart` | Unit (5) | 6-char safe join code generation | Pass |
| `test/features/attendance/presentation/pages/start_and_live_session_page_test.dart` | Widget (2) | Mode toggle, radius edit, start live session, countdown ticker cleanup | Pass |
| `test/features/student/student_flow_test.dart` | Widget (5) | Screens 09–15, quiz 5-answer validation block & 5/5 submit, punch-in inside/outside | Pass |
| `test/features/dashboard/presentation/pages/teacher_dashboard_page_test.dart` | Widget (2) | Screen 04 KPIs, live session banner, navigation | Pass |
| `test/features/classes/presentation/pages/class_details_page_test.dart` | Widget (3) | Screen 06 metadata, clipboard copy, start session navigation | Pass |
| `test/app/router/app_router_role_guard_test.dart` | Widget | Role-based route guards (teacher vs student) | Pass |

### Fake Repository Example (`test/features/auth/presentation/pages/reset_password_page_test.dart`)
```dart
class _FakeResetAuthRepository implements AuthRepository {
  @override
  AuthUser? get currentUser => null;
  @override
  Future<void> sendPasswordResetEmail({required String email}) async {
    await Future.delayed(const Duration(milliseconds: 50));
  }
  // ...
}
```

`[INSERT SCREENSHOT: flutter test --coverage terminal output]`

---

## R7 — Security Evidence (P8)

| Risk | Where It Appears | Threat / Vulnerability | Protection Applied | Code Evidence |
| :--- | :--- | :--- | :--- | :--- |
| **Exposed API Keys** | `AiQuizGeneratorService` | Hardcoded Gemini key leaked in Git | Read via `String.fromEnvironment('GEMINI_API_KEY')` | `lib/features/teacher/data/ai_quiz_generator_service.dart` |
| **Client-Only Validation** | `attendance/{id}` | Student forging attendance or submitting twice | Firestore Rules: `allow create` only if `!exists(...)`, `status == 'active'`, & enrolled; `allow update: if false` | `firestore.rules` |
| **Fake / Mock GPS** | Location Punch-In | Student spoofing GPS coordinates | `LocationService.verifyProximity` rejects `studentPosition.isMocked == true` | `lib/core/services/location_service.dart` |
| **Privilege Escalation** | `users/{uid}` | Student changing `role` to `teacher` | `areImmutableFieldsUnchanged(['uid', 'role', 'createdAt'])` in `firestore.rules` + `AppRouter` guards | `firestore.rules`, `lib/app/router/app_router.dart` |
| **Insecure Network / Permissions** | Network & Android | Cleartext HTTP or excessive permissions | HTTPS-only Gemini endpoint; least-privilege `AndroidManifest.xml` | `ai_quiz_generator_service.dart`, `AndroidManifest.xml` |

### Hardened `firestore.rules` (`attendance`)
```javascript
match /attendance/{attendanceId} {
  allow read: if isAuthenticated();
  allow create: if isAuthenticated() &&
    request.resource.data.studentId == request.auth.uid &&
    !exists(/databases/$(database)/documents/attendance/$(attendanceId)) &&
    get(/databases/$(database)/documents/sessions/$(request.resource.data.sessionId)).data.status == 'active' &&
    request.auth.uid in get(/databases/$(database)/documents/classes/$(request.resource.data.classId)).data.enrolledStudentIds;
  allow update: if false;
}
```

---

## R8 — Coverage and Attack-Surface Analysis (M4)

- **Overall Coverage (`coverage/lcov.info`)**: **3,965 / 5,581 lines (71.0%)**

| File | Lines Hit / Found | Coverage % |
| :--- | :--- | :--- |
| `lib/core/services/location_service.dart` | 26 / 26 | **100.0%** |
| `lib/features/intro/presentation/pages/intro_page.dart` | 90 / 90 | **100.0%** |
| `lib/features/classes/presentation/widgets/class_card.dart` | 55 / 55 | **100.0%** |
| `lib/features/quiz/presentation/pages/active_quiz_page.dart` | 131 / 157 | **83.4%** |
| `lib/features/dashboard/presentation/pages/teacher_dashboard_page.dart` | 215 / 273 | **78.8%** |
| `lib/features/attendance/presentation/pages/live_session_page.dart` | 198 / 262 | **75.6%** |
| `lib/features/dashboard/presentation/pages/student_dashboard_page.dart` | 151 / 224 | **67.4%** |
| `lib/features/profile/presentation/pages/shared_profile_page.dart` | 84 / 125 | **67.2%** |
| `lib/features/attendance/presentation/pages/start_session_page.dart` | 245 / 387 | **63.3%** |
| `lib/app/router/app_router.dart` | 92 / 264 | **34.8%** |

**Untested Paths**:
- Live Firebase/Firestore network calls (`FirestoreClassRemoteDataSource`, `FirestoreAttendanceRemoteDataSource`) are not hit in offline unit tests.
- Placeholder routes in `AppRouter` (`editProfile`, `settings`, `createQuiz`) remain uncovered.

**Attack Surface**:
- **User Inputs**: Email, password, join code, allowed radius, lecture topic (validated client-side and bounded in `firestore.rules`).
- **Network Calls**: Firebase Auth/Firestore TLS + Gemini HTTPS API.
- **Stored Data**: Firestore `users`, `classes`, `sessions`, `attendance`.

---

## R9 — Critical Evaluation (D4)

ClassTrack delivers a complete end-to-end Teacher & Student attendance workflow with Clean Architecture, BLoC/Cubit state management, 155 passing tests (71.0% coverage), and hardened Firestore Security Rules.

| Priority | Problem | Impact | Effort | Proposed Action | Justification |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **High** | Physical GPS sensor not wired to `LocationService` | Medium | Low | Add `geolocator` implementation of `LocationService` | Enables real campus coordinates on physical devices |
| **Medium** | `AiQuizGeneratorService` preview is read-only | Low | Medium | Allow inline editing of generated questions | Gives teachers full control over AI-drafted quizzes |
| **Low** | `AppRouter` placeholder routes | Low | Low | Implement or remove unused placeholder routes | Improves router coverage above 34.8% |

---

## R10 — Appendix

- **Git Repository Link**: `[INSERT GIT REPOSITORY LINK]`
- **Demo Video Link**: `[INSERT DEMO VIDEO LINK (Mode 1, Mode 2, Animations, AI Feature)]`
- **Personal Contribution**: Implemented the Clean Architecture + Cubit Teacher & Student flows (Screens 04–15), `AiQuizGeneratorService` (Gemini 2.5 Flash + offline fallback), `LocationService` (Haversine + `isMocked` check), hardened `firestore.rules`, and 155 passing unit/widget tests.
