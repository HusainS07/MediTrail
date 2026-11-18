# MediTrail

MediTrail is a Flutter + Firebase healthcare platform for managing patient medical profiles, documents, timeline entries, and AI-powered general health guidance.

## Project status

This project currently includes the Phase 1 foundation and the core app shell:

- Flutter app bootstrap and Material 3 theme
- Firebase initialization configured for the `meditrail-70a6c` project
- GoRouter-based navigation
- Riverpod state management setup
- Firebase auth service layer for email/password sign-in and registration
- Primary profile onboarding flow
- Home dashboard with live documents and measurement summaries
- App smoke test validation
- Profile-scoped visits and measurements, plus owner-managed family profiles

## Stack

- Flutter 3.44+
- Dart 3.12+
- Firebase Auth
- Cloud Firestore
- Private Supabase cloud medical document vault
- Supabase Edge Functions and Gemini for AI chat
- Riverpod
- GoRouter

## Local setup

1. Install Flutter dependencies:
   ```bash
   flutter pub get
   ```
2. Ensure Firebase CLI is logged into an account with access to `meditrail-70a6c`.
3. Run the app:
   ```bash
   flutter run
   ```

For Windows desktop, install Visual Studio 2022 Build Tools with the Desktop
development with C++ workload and CMake tools. The bundled Firebase C++ SDK
does not link correctly with the VS 2019 toolchain.

## Firebase configuration

Firebase Authentication and Cloud Firestore use the configured `meditrail-70a6c` project. Firestore rules are deployed from `firestore.rules`.

Email/password is the current supported sign-in method.

The medical vault uses a private Supabase Storage bucket because Firebase Storage is not part of this Firebase Spark setup.

### Supabase cloud vault setup

1. Create a Supabase project and a **private** bucket named `medical-vault`.
2. In Supabase Authentication settings, add Firebase as a third-party auth provider using Firebase project ID `meditrail-70a6c`.
3. Run `supabase/storage-policies.sql` in the Supabase SQL Editor. The policies check Firebase token issuer, audience, and UID.
4. Add the Supabase project URL and publishable key to `AppConfig`. Never add a Supabase service-role key to the Flutter app.
5. Free-tier storage and bandwidth limits apply. Stay on the free Supabase plan; uploads can stop when its quotas are reached.

Do not upload real medical records until the private bucket, Firebase integration, and storage policies have been verified. Files use provider-side encryption at rest and HTTPS in transit; client-side end-to-end encryption is not enabled yet.

### AI chat setup

The Flutter app sends the current question and selected health-profile context (age, gender, blood group, height, weight, allergies, conditions, medications, and dietary preferences) to the `ai-chat` Supabase Edge Function. It excludes name, contact details, chat history, and vault documents. The function validates the profile fields, applies concise, India-aware health-guidance instructions without impersonating a clinician, verifies the Firebase ID token, and forwards the question and profile context to Google Gemini using a server-side secret.

1. Create a Gemini API key in Google AI Studio.
2. Add it to Supabase as the Edge Function secret `GEMINI_API_KEY`. Never add the key to Flutter, source control, or this repository.
3. From the project root, link the Supabase CLI to this project and deploy the function with gateway JWT verification disabled, because the function validates Firebase ID tokens itself:
   ```bash
   npx --yes supabase login
   npx --yes supabase link --project-ref mmmfzbdszuvggyrolewj
   npx --yes supabase functions deploy ai-chat --project-ref mmmfzbdszuvggyrolewj --no-verify-jwt
   ```
4. The AI screen will report an error until the secret is set and the function is deployed.

Gemini quotas and data-use terms apply. Avoid including names or other identifying details in questions. The assistant provides general education only, not diagnosis, prescriptions, or emergency care.

## Routing and architecture

The project is structured to align with the requested layered design:

- `lib/core` for configuration, theme, router, and shared services
- `lib/features` for authentication, onboarding, dashboard, records, timeline, AI, and profile modules
- `lib/models` for domain models such as `MedicalProfile`

### Health records

The Timeline tab stores visits and measurements under the selected medical profile. The Profile tab manages family profiles; archiving hides a family member from active selection while retaining their history. Deploy the updated Firestore rules after pulling these changes:

```bash
firebase deploy --only firestore:rules
```

## Phase 1 completion highlights

- Project foundation created in the repository
- Firebase and app shell configured
- Auth flow is prepared and integrated with a service layer
- Navigation and onboarding route flow established
- Validation passes using Flutter static analysis and widget tests

## Notes

Home shows live document and measurement data. Doctor sharing creates a user-approved 15-minute signed link for one selected document; anyone with that link can access the document until it expires. Profile owners can sign out and update their dietary preferences.
