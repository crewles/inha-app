# University Portals, Services & AI Review

## 1. Direct-Client & Network Rules

- **No third-party proxy**: All connections to `eclass.inha.ac.kr`, `ins.inha.uz`, and `iut.edupage.org` run directly from the user's device.
- **Manual Redirect Hop Handling (`lib/services/http_redirects.dart`)**: Use `requestWithRedirects` (`followRedirects: false`, max 10 hops) instead of Dio auto-redirects whenever session cookies are needed, because `dart:io` `HttpClient` swallows intermediate `Set-Cookie` headers on `301/302/303/307/308` hops. `requestWithRedirects` also preserves same-origin `Referer` headers and switches `POST` → `GET` on `303`/`301`/`302`.
- **Fail-Fast Offline Detection**: Use `EclassService.isConnectionError` and `EclassService.isTransientSocketAbort` to classify offline and transient socket states cleanly without hanging startup.

---

## 2. `eClass` (`lib/services/eclass_service.dart`)

Target: `https://eclass.inha.ac.kr` (Moodle 3.2.2 + Ubion plugins).

### WAF & Session Requirements
- **Desktop Chrome `User-Agent`**: Requests must carry the desktop Chrome UA (`_userAgent`); non-browser UAs trigger WAF connection resets. Keep the identical UA in `android/app/src/main/kotlin/uz/inha/inhahub/EclassSyncWorker.kt`.
- **Dual Transport**:
  - Prefer Moodle Mobile WebService APIs where available (`core_webservice_get_site_info`, `core_enrol_get_users_courses`, `mod_assign_get_assignments`, `mod_assign_get_submission_status`, `core_course_get_contents`, `gradereport_overview_get_course_grades`, `webservice/upload.php`, `mod_assign_save_submission`, `mod_assign_submit_for_grading`).
  - Fall back to authenticated cookie HTML scraping for Ubion plugins (`local/ubattendance`), per-course grade tables, and course syllabi.
- **Multilingual Status Classification**: Assignment status strings come back in English, Russian, and Korean (`draft`/`черновик`/`초안`, `submitted`/`сдано`/`제출 완료`, `graded`/`оценено`/`채점 완료`, etc.). Keep status parsing aligned between `EclassService` and `WidgetDbHelper.kt`.
- **Current-Semester Filtering**: Global assignment lists and the Android Deadlines widget restrict to `courses.is_current = 1` whenever at least one current course exists.

---

## 3. `INS Portal` (`lib/services/ins_service.dart`)

Target: `ins.inha.uz` (`/ITIS/Start.aspx`).

- **HTTPS → HTTP Fallback**: Connects to `https://ins.inha.uz` first and falls back to `http://ins.inha.uz` on socket failure; configures `badCertificateCallback` on `IOHttpClientAdapter` strictly for `ins.inha.uz` (`InsService.isTrustedInsHost`) to tolerate campus certificate quirks without bypassing TLS for other hosts.
- **Encoding & Fallback**: Decodes `EUC-KR` XML responses via `package:charset` with HTML parsing fallback.
- **Credentials**: Uses the eClass password by default unless an explicit `ins_password` is saved in `credentials`.

---

## 4. `EduPage Timetable` (`lib/services/timetable_service.dart`)

Target: `https://iut.edupage.org`.

- **Two-Step RPC**:
  1. `POST /timetable/server/ttviewer.js?__func=getTTViewerData` (`__gsh = '00000000'`) → resolves current `tt_num` and `label`.
  2. `POST /timetable/server/regulartt.js?__func=regularttGetData` → fetches raw timetable tables (`dbiAccessorRes.tables`).
- **Tashkent Timezone Contract (`UTC+5`)**: Always compare schedule entries using `TimetableService.nowTashkent()` (wall-clock `DateTime` in `Asia/Tashkent`). `NotificationService` (`lib/services/notification_service.dart`) likewise pins `tz.getLocation('Asia/Tashkent')`. Never compare raw UTC or device-local `DateTime` directly against period start/end times.
- **Timetable Customizations**: User add/edit/hide overrides are stored in `timetable_customizations` and matched by `target_card_id` first, then fallback `signature`. Any change to matching or sorting semantics must be mirrored in `WidgetDbHelper.kt`.

---

## 5. `AI Review` (`lib/services/ai_review_service.dart`)

BYOK pre-submission homework review supporting Google Gemini, OpenAI, OpenRouter, Groq, and custom OpenAI-compatible endpoints.

- **Attachment Limits (`AiAttachment`)**:
  - `maxTextChars = 40000` (with `maxRawTextReadBytes = 2 MB` raw read cap)
  - `maxImageBytes = 4 MB` (only when `supportsImages` is enabled)
  - `maxPdfBytes = 8 MB` (only when `supportsPdf` is enabled; non-Gemini providers flag `pdf_requires_gemini` / `pdf_unsupported`)
  - `maxArchiveBytes = 10 MB`
- **Resilience**: Keep fallback-model retries inside `try/catch` blocks (`await`ed) and preserve truncated-JSON recovery when responses hit output token limits.

---

## 6. Parser & Service Testing Rules

- Use strictly anonymized or synthetic HTML, XML, and JSON fixtures (`test/`).
- Cover transient socket/HTTP error paths, redirect cookie preservation, multilingual status labels, empty/malformed payloads, and `Asia/Tashkent` boundary cases.
