# MediTrail database schema

## Collections

### `users/{uid}`
- `uid`: Firebase Auth user id
- `email`: user email
- `name`: user display name
- `createdAt`: server timestamp

### `medicalProfiles/{profileId}`
- `ownerUserId`: owner Firebase Auth UID
- `name`: patient full name
- `dateOfBirth`: patient DOB
- `gender`: optional string
- `bloodGroup`: required string
- `height`: optional number
- `weight`: optional number
- `allergies`: string[]
- `conditions`: string[]
- `medications`: string[]
- `emergencyContact`: optional string
- `relationship`: optional relationship to the account owner; absent for the primary profile
- `isPrimary`: whether this is the account's primary profile (legacy profiles default to true)
- `isArchived`: archived family profiles are hidden from active record selection but retained
- `createdAt`: server timestamp
- `updatedAt`: server timestamp

### `medicalProfiles/{profileId}/documents/{documentId}`
- `title`: document title
- `category`: enum (`Prescription`, `Blood Report`, `Lab Report`, `Radiology`, `Discharge Summary`, `Other`)
- `originalFileName`: source filename
- `storagePath`: private Supabase Storage object path (`{ownerUid}/{profileId}/{documentId}`)
- `mimeType`: file MIME type
- `fileSizeBytes`: number
- `uploadedAt`: upload timestamp
- `documentDate`: optional date
- `doctorName`: optional string
- `description`: optional string

Firestore stores document metadata; the actual files are stored in the private Supabase `medical-vault` bucket. Supabase Storage policies validate the Firebase token issuer, audience, and UID folder.

### `medicalProfiles/{profileId}/visits/{visitId}`
- `consultationDate`: date
- `doctorName`: string
- `facilityName`: string
- `reasonForVisit`: string
- `diagnosis`: string
- `prescribedMedications`: string[]
- `doctorNotes`: string
- `attachmentIds`: document references

### `medicalProfiles/{profileId}/measurements/{measurementId}`
- `type`: `bloodPressure`, `bloodGlucose`, `weight`, `heartRate`, `hbA1c`
- `value`: number (systolic for blood pressure)
- `secondaryValue`: optional number (diastolic for blood pressure)
- `unit`: string
- `recordedAt`: timestamp
- `notes`: optional string

Family member records are additional `medicalProfiles` documents with the same account `ownerUserId`, `isPrimary: false`, and a relationship label. Each profile has its own visits, measurements, and document metadata subcollections.

### `medicalProfiles/{profileId}/chatSessions/{sessionId}`
- `createdAt`: timestamp
- `updatedAt`: timestamp
- `title`: optional chat title

### `medicalProfiles/{profileId}/chatSessions/{sessionId}/messages/{messageId}`
- `role`: `user` | `assistant`
- `content`: string
- `createdAt`: timestamp

### `sharingSessions/{sessionId}`
- `ownerUserId`: owner UID
- `profileId`: selected profile
- `tokenHash`: hash of the sharing secret
- `selectedRecordIds`: selected record ids
- `createdAt`: timestamp
- `expiresAt`: timestamp
- `revokedAt`: optional timestamp
- `status`: `active` | `expired` | `revoked`

## Design principles
- Each record is scoped to the active profile.
- Firestore stores profiles and document metadata; Supabase Storage stores private document files.
- All writes use server timestamps and authenticated user ownership.
- The account owner manages the primary and family profiles; all are isolated by Firebase UID (`ownerUserId`) and `profileId`.
