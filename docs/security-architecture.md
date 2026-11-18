# Security architecture

## Authentication
- Firebase Authentication handles email/password sign-in.
- Every protected route must require a valid Firebase user session.
- Session persistence and route guards must be enforced on both the client and Firebase backend rules.

## Firestore rules
- Patients may read and write only their own `medicalProfiles` documents.
- Sharing sessions are restricted to the owner UID.
- Unrelated collections are denied by default.

## Medical document storage
- Files are stored in a private Supabase Storage bucket; public buckets and public URLs are not used.
- The Flutter client sends the signed-in Firebase ID token to Supabase.
- Storage policies restrict access to the configured Firebase project and the matching Firebase UID folder. They allow only the `anon`/`authenticated` database roles when the Firebase issuer and audience match; requests without a valid Firebase token are denied.
- The Supabase service-role key must never be embedded in the Flutter app.
- Files are protected by provider-side encryption at rest and HTTPS in transit; client-side end-to-end encryption is not currently enabled.
- Supabase free-tier quotas apply. Users should not upload sensitive records until the Firebase third-party integration and bucket policies are configured and tested.

## AI constraints
- The AI assistant uses only manually maintained profile fields.
- Uploaded PDFs, scans, and metadata are excluded from AI prompts.
- No OCR, PDF extraction, or document retrieval is allowed.

## Sharing workflow
- Sharing tokens are created server-side.
- Token expiry is enforced server-side.
- A revoked or expired token is rejected before any records are returned.
- The doctor-facing interface receives only selected records and no user credentials.
