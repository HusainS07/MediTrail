# MediTrail
## Project Architecture and Technical Requirements Document

**Version:** 1.0  
**Prepared for:** Academic/technical evaluation and implementation reference  
**Platform:** Flutter mobile and desktop application  
**Document date:** November 18, 2026

---

## Table of Contents

1. [Introduction](#1-introduction)
2. [Problem Statement](#2-problem-statement)
3. [Proposed Solution](#3-proposed-solution)
4. [Objectives](#4-objectives)
5. [Scope](#5-scope)
6. [Requirements](#6-requirements)
7. [Use Case](#7-use-case)
8. [Functional Requirements](#8-functional-requirements)
9. [Non-Functional Requirements](#9-non-functional-requirements)
10. [Technology Stack](#10-technology-stack)
11. [System Architecture](#11-system-architecture)
12. [Database Design](#12-database-design)
13. [Core Logic](#13-core-logic)
14. [Deployment Details](#14-deployment-details)
15. [Conclusion](#15-conclusion)
16. [References](#16-references)

## 1. Introduction

### 1.1 Background

Personal health information is commonly distributed across paper prescriptions, laboratory portals, hospital applications, memory, and physical storage. A patient may need to recall medicines, allergies, blood pressure trends, previous diagnoses, or a recent investigation during an emergency or appointment. Family members may also manage records on behalf of a parent or dependent, but existing solutions often fail to keep these records private, organized, and easy to retrieve.

MediTrail is a cross-platform Flutter application designed to create a profile-centered health record. It uses Firebase Authentication and Cloud Firestore for account and structured-record management, Supabase Storage for private medical documents, and a Supabase Edge Function for controlled access to a Gemini-powered health-information assistant. The repository currently provides Android, iOS, web, Windows, macOS, and Linux platform scaffolding, with the primary implemented experience based on Flutter.

### 1.2 Purpose

The purpose of MediTrail is to provide users with a centralized, owner-controlled health record that supports:

- a primary personal profile and optional family profiles;
- profile-scoped visits, measurements, and uploaded documents;
- retrieval of recent health information;
- private document sharing for a limited duration;
- general, cautious health guidance informed only by approved profile fields; and
- a consistent interface across supported Flutter platforms.

The system is intended to improve record continuity while keeping vault files, chat history, and identifying information out of AI prompts.

### 1.3 Importance

Health information is time-sensitive. A unified timeline can reduce repeated data entry, prevent important history from being forgotten, and help users prepare for a consultation. Controlled cloud storage also makes records available when the user changes or loses a device. MediTrail is important not because it replaces a clinician, but because it organizes reliable user-maintained information and makes a clinician-facing handoff possible through a temporary signed link.

### 1.4 Documented Assumptions

- “User” and “patient” refer to the authenticated account owner; a family profile represents a person whose records are controlled by that owner.
- The implemented authentication method is email/password using Firebase Authentication.
- Firestore is the operational database for profiles, visits, measurements, and document metadata.
- Supabase is used only for private document objects and the AI Edge Function.
- The system is a health-information and record-management tool, not a diagnosis, triage, emergency, prescribing, or medical-appointment system.
- The repository’s Phase 1 UI and backend services are the baseline. A sharing-session registry and persistent chat history are documented design features but are not both fully represented in the current application code.
- The exact cloud provider, region, and quota limits should be finalized during deployment and are therefore stated as configurable deployment targets.

## 2. Problem Statement

### 2.1 Real-World Problem

People need medical records and health measurements across repeated consultations, hospitals, laboratories, pharmacies, and family-care situations. Documents and measurements are often stored in disconnected places. Users may not remember exact dates, medicine lists, allergies, or measurements. During an urgent event or clinic visit, these gaps can delay accurate discussion.

Family caregivers face an additional problem: one account must manage the medical information of several people without mixing their records or exposing sensitive information.

### 2.2 Affected Users

| User group | Effect of the problem |
|---|---|
| Individual patients | Difficult retrieval of prescriptions, reports, visit history, and trends |
| Family caregivers | Manual separation of records for spouses, children, parents, or dependants |
| Elderly users | Need for relatives or caregivers to maintain a complete health context |
| People with chronic conditions | Requirement to track regular measurements and previous advice |
| Doctors and clinicians receiving records | Incomplete context when a patient cannot supply historical information promptly |

### 2.3 Limitations of Existing Approaches

- Camera roll and local file storage lack ownership checks, structured categorization, and cross-device synchronization.
- Messaging applications duplicate documents and do not enforce automatic expiry.
- Generic cloud folders permit over-broad sharing and make profile-specific access difficult to audit.
- Standalone visit diaries rarely retain documents or measurements together.
- Chatbots without profile controls can confuse personal context or expose unrelated health data.
- Many personal health applications mix a patient’s family records or require separate accounts for every family member.

MediTrail addresses these limitations by combining private storage, profile-level ownership, structured timelines, and limited AI context. It does not claim to replace certified electronic health-record systems or interoperability mandates.

## 3. Proposed Solution

MediTrail provides an authenticated, profile-centered application with five connected modules:

1. **Account and profile management:** Firebase email/password authentication, primary profile setup, family-profile management, and profile archiving.
2. **Health timeline:** visits and measurements organized under a selected active profile.
3. **Medical vault:** document metadata in Firestore and private objects in the Supabase `medical-vault` bucket.
4. **Temporary sharing:** owner-approved signed URLs valid for 15 minutes for a specifically selected document.
5. **MediTrail AI:** an authenticated Edge Function that forwards sanitized question/profile context to Gemini, while excluding names, contact details, chat history, and document content.

The solution is better than a collection of ad hoc folders or notebooks because every record belongs to a medical profile and the profile belongs to an authenticated owner. The client validates ownership and storage paths; Firestore rules enforce ownership server-side; Supabase storage policies validate Firebase issuer, audience, and UID. The UI also distinguishes primary and family profiles and prevents primary-profile archival.

```mermaid
flowchart LR
    U[Account Owner] --> A[Authentication]
    U --> P[Primary and Family Profiles]
    P --> V[Visits]
    P --> M[Measurements]
    P --> D[Medical Documents]
    D -->|Private, 15-minute link| DR[Doctor or Clinician]
    P --> AI[Approved Health Profile Context]
    AI --> EF[Supabase AI Edge Function]
    EF --> GEM[Gemini]
```

**Diagram 1 — MediTrail solution overview.** The diagram shows the user at the center of a profile-controlled system. It separates protected document access and AI processing from normal profile-record workflows.

## 4. Objectives

1. Enable account registration, login, password reset, authenticated routing, and logout with at least 95% successful execution for valid credentials in integration testing.
2. Allow the owner to create one primary profile and at least 10 active family profiles, with required identity and ownership fields validated before save.
3. Store visits and measurements under the selected profile and retrieve new entries in under 3 seconds for 95% of requests with a test dataset of 1,000 records.
4. Allow users to upload, list, download, and delete supported documents no larger than the configured 20 MB limit, with storage and metadata remaining synchronized.
5. Restrict document access to the profile owner and prevent access or mutation when the Firebase UID differs from the stored owner UID.
6. Generate a valid temporary document-sharing link that expires after 15 minutes and contains no account password or reusable owner credentials.
7. Return an AI response for valid authenticated requests with a configured provider in no more than 10 seconds for 95% of normal requests, while sending no vault documents or chat history.

## 5. Scope

### 5.1 In Scope

- Email/password account lifecycle.
- Primary-profile onboarding and editing.
- Family-profile creation, editing, active display, archival, and restoration.
- Medical visit entry and removal.
- Measurements for blood pressure, blood glucose, weight, heart rate, and HbA1c.
- Medical-document metadata and private Supabase Storage operations.
- Download and 15-minute signed-sharing-link creation.
- Profile completion calculation.
- Health-profile-filtered AI queries.
- Firebase and Supabase backend authorization.
- Material 3 responsive UI and platform build configuration.

### 5.2 Out of Scope

- Clinical diagnosis, prescription generation, and medication dosing.
- Emergency response dispatch or ambulance integration.
- OCR, PDF parsing, barcode scanning, or AI analysis of uploaded documents.
- Medical-device Bluetooth acquisition.
- Insurance claims, billing, appointments, and hospital-system integration.
- Direct cross-institution EHR exchange or FHIR certification.
- Persistent AI chat storage in the current implementation.
- A complete public doctor portal or persistent sharing-session UI.
- Production certification for HIPAA, GDPR, DISHA, or other regulation sets; legal compliance must be performed separately.
- End-to-end encryption of files on the client.

### 5.3 Future Enhancements

1. A server-side sharing-session registry with revoke operations and selected-record access.
2. End-to-end encryption for document objects and recovery-key management.
3. Reminders for medication, appointments, and measurement schedules.
4. Encrypted, user-controlled export in PDF or FHIR format.
5. Offline caching with conflict resolution and resumable synchronization.
6. Two-factor authentication and passkey support.
7. Caregiver invitation and role-based consent workflows.
8. Bluetooth and HealthKit/Health Connect integration.
9. Multi-language interfaces and multilingual AI response support.

## 6. Requirements

### 6.1 Hardware Requirements

| Component | Minimum recommendation | Recommended |
|---|---|---|
| Mobile device | Android 8 or iOS 13; 2 GB RAM; 100 MB free storage | Android 12+ or iOS 16+; 4 GB RAM |
| Desktop | 4 GB RAM; dual-core processor; 200 MB free storage | 8 GB RAM; quad-core processor; SSD |
| Network | Stable 1 Mbps connection | 5 Mbps or faster for document upload/download |
| Camera/file source | Device file provider for document selection | Camera and PDF scanner support in future releases |

Browser support for the web build should include current Chrome, Edge, Safari, and Firefox releases.

### 6.2 Software Requirements

| Software | Requirement |
|---|---|
| Dart SDK | 3.12.2 or compatible |
| Flutter SDK | 3.44 or later |
| Firebase project | Authentication and Cloud Firestore enabled |
| Supabase project | Storage and Edge Functions enabled |
| Gemini API | `GEMINI_API_KEY` stored as a Supabase secret |
| Android build | Android SDK and Java toolchain configured by Flutter |
| Windows build | Visual Studio 2022 C++ desktop workload and CMake |
| Supabase CLI | Required for linking and Edge Function deployment |
| Firebase CLI | Required to deploy Firestore rules |

### 6.3 User Requirements

- Users need a valid email address and an internet connection.
- Users must understand that profile information is user-maintained and may be incomplete or outdated.
- Users must obtain consent before adding another person’s medical information.
- Users must not upload illegal, irrelevant, or unauthorized documents.
- Users should verify that AI guidance is general information and consult a qualified clinician for individual medical decisions.
- Document recipients must have the signed URL and use it before expiry.

## 7. Use Case

### 7.1 Actor Table

| Actor | Role |
|---|---|
| Account Owner | Registers, signs in, manages profiles and all owned records |
| Primary Profile Owner | Uses the account’s primary personal profile and records |
| Family-Profile Manager | Represents the account owner managing a dependent or relative |
| Doctor/Clinician Recipient | Receives a selected document through a temporary link |
| Firebase Auth | Verifies account identity and issues ID tokens |
| Cloud Firestore | Stores metadata and structured records |
| Supabase Storage | Stores private document objects |
| Supabase Edge Function | Validates AI requests and invokes Gemini |
| Gemini Provider | Generates general health-information text |

### 7.2 Use Case Diagram

```mermaid
flowchart LR
    U[Account Owner]
    D[Doctor or Clinician]

    subgraph Med[MediTrail System]
        UC1[Register / Sign In]
        UC2[Reset Password]
        UC3[Create / Edit Profile]
        UC4[Manage Family Profiles]
        UC5[Add Visits]
        UC6[Add Measurements]
        UC7[Upload Medical Document]
        UC8[View / Download Document]
        UC9[Create 15-minute Share Link]
        UC10[Ask MediTrail AI]
        UC11[Sign Out]
    end

    U --> UC1
    U --> UC2
    U --> UC3
    U --> UC4
    U --> UC5
    U --> UC6
    U --> UC7
    U --> UC8
    U --> UC9
    U --> UC10
    U --> UC11
    UC9 --> D
```

**Diagram 2 — MediTrail use case diagram.** It illustrates the account owner’s interactions with all major user-facing modules and the recipient’s consumption of a temporary document link.

### 7.3 Detailed Use Cases

#### UC-1: Register and Sign In

| Field | Description |
|---|---|
| Name | Register and sign in |
| Primary actor | Account owner |
| Preconditions | Internet access is available; Firebase Authentication is configured |
| Main flow | 1. The actor opens the login or registration screen. 2. The actor supplies email and password. 3. The system validates the form. 4. Firebase creates or authenticates the account. 5. The router loads the owned profiles. 6. A new user is sent to onboarding; an existing user is sent to home |
| Alternate flow | Invalid credentials produce an authentication error. A password-reset request sends Firebase a reset email. |
| Postcondition | A valid Firebase user session exists, or no authenticated state has changed |

#### UC-2: Create or Edit a Medical Profile

| Field | Description |
|---|---|
| Name | Create or update a medical profile |
| Primary actor | Account owner |
| Preconditions | The actor is authenticated |
| Main flow | 1. The actor opens onboarding or profile management. 2. The actor enters name, date of birth, blood group, and optional health fields. 3. The system removes surrounding whitespace and computes age/completion. 4. The system verifies the owner UID. 5. Firestore stores or merges the profile |
| Alternate flow | Missing name, date of birth, or blood group blocks save. |
| Postcondition | A primary or family profile is available in the account’s profile list |

#### UC-3: Manage Family Profiles

| Field | Description |
|---|---|
| Name | Manage family member profiles |
| Primary actor | Account owner |
| Preconditions | The actor is authenticated |
| Main flow | 1. The actor opens Family Profiles. 2. The actor selects add, edit, archive, or restore. 3. The system validates relationship and primary/family rules. 4. The profile is saved or its archive state is updated |
| Alternate flow | A primary profile cannot be archived. A family profile requires a relationship. Archived profiles remain in storage but are excluded from active selection. |
| Postcondition | Active and archived family profiles reflect the selected state |

#### UC-4: Record a Visit

| Field | Description |
|---|---|
| Name | Add, update, or delete a visit |
| Primary actor | Account owner |
| Preconditions | An active profile is selected |
| Main flow | 1. The actor opens Visits. 2. The actor chooses an active profile. 3. The actor enters date, doctor, facility, reason, diagnosis, medicines, and notes. 4. The system validates the record shape. 5. Firestore writes the visit under the profile |
| Alternate flow | An unauthenticated or non-owner request is denied. Invalid data is not saved. |
| Postcondition | The visit appears in descending consultation-date order |

#### UC-5: Record a Measurement

| Field | Description |
|---|---|
| Name | Add, update, or delete a measurement |
| Primary actor | Account owner |
| Preconditions | An active profile is selected |
| Main flow | 1. The actor opens Measurements. 2. The actor chooses a measurement type and unit. 3. The actor enters value, optional secondary value, date/time, and notes. 4. The system checks ownership and numeric fields. 5. Firestore writes the measurement under the profile |
| Alternate flow | Blood pressure requires a secondary diastolic value for complete display. Invalid or non-numeric values are rejected. |
| Postcondition | The measurement appears in descending recorded-time order |

#### UC-6: Upload a Medical Document

| Field | Description |
|---|---|
| Name | Upload and classify a document |
| Primary actor | Account owner |
| Preconditions | The profile is active; Supabase vault configuration exists; file exists locally |
| Main flow | 1. The actor selects a file and enters title, category, date, and optional doctor/description. 2. The system validates owner UID and storage path identifiers. 3. The file is uploaded to `medical-vault`. 4. Firestore metadata is written. 5. The document appears in the vault |
| Alternate flow | If metadata fails, the newly uploaded object is removed. Invalid or empty files are rejected. |
| Postcondition | One private object and one Firestore metadata record exist |

#### UC-7: Download or Share a Document

| Field | Description |
|---|---|
| Name | Download or create a temporary share link |
| Primary actor | Account owner |
| Secondary actor | Doctor/clinician recipient |
| Preconditions | The owner owns the profile and the document metadata matches the owner-derived storage path |
| Main flow | 1. The owner chooses Download or Doctor Share. 2. The system verifies ownership. 3. For download, Supabase returns the private bytes. 4. For sharing, Supabase creates a signed URL valid for 900 seconds. 5. The owner copies or sends the link |
| Alternate flow | Invalid storage paths are rejected. Expired links cannot be used; recipients receive no owner credentials. |
| Postcondition | The document is downloaded or a temporary link exists for 15 minutes |

#### UC-8: Ask MediTrail AI

| Field | Description |
|---|---|
| Name | Obtain general health guidance |
| Primary actor | Account owner |
| Preconditions | The owner is signed in and AI configuration is deployed |
| Main flow | 1. The actor enters a question. 2. The client obtains a Firebase ID token. 3. The client sends the question and approved profile fields. 4. The Edge Function verifies the token and sanitizes input. 5. Gemini receives the sanitized context and a clinical-safety system instruction. 6. The answer is returned |
| Alternate flow | Missing configuration, invalid token, invalid profile, excessive body size, provider outage, or provider error returns a specific error |
| Postcondition | No vault document, name, contact detail, or chat history was transmitted |

## 8. Functional Requirements

### Authentication Module

| ID | Short description |
|---|---|
| FR-1 | The system shall allow a user to register with email and password through Firebase Authentication. |
| FR-2 | The system shall authenticate existing users with email and password. |
| FR-3 | The system shall send a password-reset email to a valid registered email address. |
| FR-4 | The system shall protect non-authentication routes and redirect unauthenticated users to login. |
| FR-5 | The system shall sign out the current user and clear the authenticated route state. |

### Profile Module

| ID | Short description |
|---|---|
| FR-6 | The system shall require name, date of birth, and blood group for a complete primary profile. |
| FR-7 | The system shall calculate age from date of birth. |
| FR-8 | The system shall calculate profile completion from populated tracked fields. |
| FR-9 | The system shall store allergies, conditions, medications, height, weight, and dietary preferences. |
| FR-10 | The system shall create a family profile with a relationship label and `isPrimary=false`. |
| FR-11 | The system shall exclude archived profiles from active profile selection. |
| FR-12 | The system shall permit restoration of archived family profiles but shall prohibit primary-profile archival. |

### Timeline Module

| ID | Short description |
|---|---|
| FR-13 | The system shall allow an owner to select an active profile for record viewing. |
| FR-14 | The system shall create, update, and delete visits under the selected profile. |
| FR-15 | The system shall store visit date, doctor, facility, reason, diagnosis, medications, and notes. |
| FR-16 | The system shall create, update, and delete supported measurements under the selected profile. |
| FR-17 | The system shall support blood pressure, blood glucose, weight, heart rate, and HbA1c types. |
| FR-18 | The system shall sort visits and measurements newest first. |

### Medical Vault Module

| ID | Short description |
|---|---|
| FR-19 | The system shall let an owner select a document from the device and upload it to a private bucket. |
| FR-20 | The system shall store document title, category, original filename, MIME type, size, document date, doctor, description, and storage path. |
| FR-21 | The system shall list documents for the active owner-controlled profile newest first. |
| FR-22 | The system shall verify that the selected document storage path equals `{ownerUid}/{profileId}/{documentId}`. |
| FR-23 | The system shall download a selected document for an authorized owner. |
| FR-24 | The system shall delete both the private object and metadata when the owner authorizes deletion. |
| FR-25 | If metadata deletion after object removal fails, the system shall expose a specific synchronization error. |
| FR-26 | The system shall create a signed link lasting exactly 900 seconds for a selected document. |

### AI Module

| ID | Short description |
|---|---|
| FR-27 | The system shall require a non-empty question of no more than 2,000 characters. |
| FR-28 | The system shall send only age, gender, blood group, height, weight, allergies, conditions, medications, and dietary preferences as profile context. |
| FR-29 | The system shall reject unauthenticated or invalid Firebase tokens. |
| FR-30 | The system shall reject invalid or oversized profile/question payloads. |
| FR-31 | The system shall call Gemini only from the server-side Edge Function using `GEMINI_API_KEY`. |
| FR-32 | The system shall return usable answer text or a structured error. |
| FR-33 | The system shall instruct the provider not to diagnose, prescribe, change medicines, or claim to be a doctor. |

## 9. Non-Functional Requirements

| Quality attribute | Measurable requirement |
|---|---|
| Performance | 95% of profile loads and Firestore timeline queries complete in ≤3 seconds on a 10 Mbps connection. 95% of AI responses complete in ≤10 seconds where Gemini and Supabase are healthy. |
| Security | No public Supabase vault bucket; no service-role key in the Flutter app. All protected operations require Firebase authentication. Share links expire at 15 minutes. |
| Scalability | Design must support 100 simultaneous active users and scale to 10,000 profiles without redesign of profile subcollections. |
| Availability | Target monthly backend availability of 99.5% excluding provider outages. The UI shall show recoverable loading, empty, and error states. |
| Usability | Core account/profile/task flows are operable in no more than five taps after onboarding. Key destructive actions require confirmation. |
| Reliability | Failed Firestore metadata save after upload shall trigger a best-effort object cleanup. Stream updates shall recover on provider reconnection. |
| Maintainability | Feature code shall remain separated into core, feature, application, presentation, and model directories. Static analysis shall have no unignored error-level warnings. |
| Compatibility | The app shall support Android, iOS, web, Windows, macOS, and Linux targets represented in the repository, subject to platform plugin support. |
| Auditability | Provider and storage operations shall return identifiable exceptions or HTTP/status error codes in logs. |

## 10. Technology Stack

| Layer | Technology | Reason for choosing it |
|---|---|---|
| Cross-platform client | Flutter 3.44+ | One Dart codebase for mobile, desktop, and web |
| Language | Dart 3.12+ | Strongly typed null-safety, async support, and native Flutter integration |
| State management | Flutter Riverpod 3.5 | Provider-scoped streams and services with testable dependency injection |
| Navigation | GoRouter 18.1 | Declarative routes and authenticated redirects |
| UI | Material 3 and Material widgets | Consistent components and platform-adaptive theming |
| Authentication | Firebase Authentication | Email/password session management and issued ID tokens |
| Structured database | Cloud Firestore | Real-time streams, subcollections, server timestamps, and security rules |
| Private file storage | Supabase Storage | Private bucket support and signed URLs independent of Firebase Storage |
| API backend | Supabase Edge Functions on Deno | Server-side Firebase token verification and secret-controlled Gemini calls |
| AI provider | Google Gemini | Generates constrained general health-information responses |
| Identity/JWT validation | jose 5.9.6 | Verifies Firebase RS256 ID tokens against issuer/audience and remote JWKs |
| File selection | file_picker | Cross-platform local file selection |
| HTTP utilities | http | Provider-independent HTTP support |
| Identifiers | uuid | Generates profile and record identifiers on the client |
| Formatting | intl | Date and text localization utilities |
| Firebase SDK | firebase_core, firebase_auth, cloud_firestore | Integrates the configured Firebase project |
| Supabase SDK | supabase_flutter | Storage and Edge Function invocation |

## 11. System Architecture

### 11.1 Architecture Style

MediTrail uses a layered, modular client-server architecture. The Flutter client is divided into `core`, `models`, and feature modules. Feature modules separate application/controllers from presentation/UI. Controllers and services communicate with cloud backends; UI widgets do not embed database or storage authorization logic.

The backend is hybrid:

- Firebase owns account identity and structured Firestore data.
- Supabase owns private document object storage and server-side AI orchestration.
- Gemini supplies AI text generation but receives no direct document or chat-history access.

```mermaid
flowchart TB
    subgraph Client[Flutter Client]
        UI[Presentation Screens]
        AP[Application Controllers and Providers]
        MD[Domain Models]
        CFG[Router, Theme, App Config]
    end

    subgraph Firebase[Firebase]
        FA[Firebase Authentication]
        FS[Cloud Firestore]
        FR[Firestore Security Rules]
    end

    subgraph Supabase[Supabase]
        SV[Private Storage - medical-vault]
        SP[Storage Policies]
        EF[AI Edge Function]
    end

    GEM[Google Gemini API]

    UI --> AP
    AP --> MD
    AP --> FA
    AP --> FS
    AP --> SV
    AP --> EF
    FA --> FR
    FS --> FR
    SV --> SP
    EF --> GEM
```

**Diagram 3 — High-level system architecture.** The UI and application layers route operations to appropriate providers. Firebase enforces identity and data access, while Supabase separately protects document objects and AI requests.

### 11.2 Component Diagram

```mermaid
classDiagram
    class AppRouter
    class AuthController
    class ProfileController
    class HealthRecordsController
    class SupabaseVaultService
    class AiService
    class FirebaseService
    class MedicalProfile
    class MedicalVisit
    class HealthMeasurement
    class MedicalDocument
    class FirebaseAuth
    class Firestore
    class SupabaseStorage
    class AiEdgeFunction
    class Gemini

    AppRouter --> AuthController
    AppRouter --> FirebaseService
    AuthController --> FirebaseService
    ProfileController --> FirebaseService
    HealthRecordsController --> FirebaseService
    SupabaseVaultService --> FirebaseAuth
    SupabaseVaultService --> Firestore
    SupabaseVaultService --> SupabaseStorage
    AiService --> FirebaseAuth
    AiService --> AiEdgeFunction
    AiEdgeFunction --> Gemini
    FirebaseService --> FirebaseAuth
    FirebaseService --> Firestore
    FirebaseService --> MedicalProfile
    FirebaseService --> MedicalVisit
    FirebaseService --> HealthMeasurement
    SupabaseVaultService --> MedicalDocument
```

**Diagram 4 — Component diagram.** The diagram identifies the main application services and their backend dependencies. It emphasizes separation between profile/timeline operations and private vault/AI operations.

### 11.3 Sequence Diagram: Authentication and Onboarding

```mermaid
sequenceDiagram
    actor User
    participant Login as Login/Register Screen
    participant Router as GoRouter
    participant Auth as AuthController
    participant FAuth as Firebase Authentication
    participant FService as FirebaseService
    participant FS as Cloud Firestore

    User->>Login: Enter email and password
    Login->>Auth: register/signIn(email, password)
    Auth->>FAuth: createUser/signInWithEmailAndPassword
    FAuth-->>Auth: UserCredential or error
    Auth-->>Login: Result or error
    Login->>Router: Auth state changed
    Router->>FService: fetchCurrentMedicalProfile
    FService->>FS: Query owned medicalProfiles
    FS-->>FService: Profile collection or empty result
    FService-->>Router: Primary profile or null
    alt Profile exists
        Router-->>User: Redirect to /home
    else Profile does not exist
        Router-->>User: Redirect to /onboarding
    end
```

**Diagram 5 — Authentication and onboarding sequence.** Every redirect decision is driven by the authenticated Firebase user and the presence of an active primary profile.

### 11.4 Sequence Diagram: Document Upload

```mermaid
sequenceDiagram
    actor Owner
    participant UI as Records Screen
    participant Vault as SupabaseVaultService
    participant Auth as Firebase Authentication
    participant FS as Cloud Firestore
    participant Storage as Supabase Storage

    Owner->>UI: Select file and enter metadata
    UI->>Vault: saveDocument(ownerUid, profileId, document, sourcePath)
    Vault->>Auth: Read currentUser.uid
    Auth-->>Vault: Owner UID
    Vault->>Vault: Validate owner UID and identifiers
    Vault->>FS: Get medicalProfiles/profileId
    FS-->>Vault: Profile with ownerUserId
    Vault->>Vault: Verify ownerUserId and derive storage path
    Vault->>Storage: uploadBinary(ownerUid/profileId/documentId)
    Storage-->>Vault: Upload result or error
    alt Upload succeeds
        Vault->>FS: Set document metadata
        FS-->>Vault: Metadata saved
        Vault-->>UI: Upload complete
        UI-->>Owner: Show success
    else Metadata save fails
        Vault->>Storage: remove(uploaded object)
        Storage-->>Vault: Cleanup result
        Vault-->>UI: Metadata or cleanup error
        UI-->>Owner: Show synchronization error
    end
```

**Diagram 6 — Document upload sequence.** The sequence includes ownership verification, private-object upload, metadata persistence, and compensation cleanup if metadata cannot be saved.

### 11.5 Sequence Diagram: AI Health Question

```mermaid
sequenceDiagram
    actor User
    participant AI as AI Screen
    participant Service as AiService
    participant Auth as Firebase Authentication
    participant Edge as Supabase ai-chat Edge Function
    participant JWKS as Google Firebase JWKS
    participant Gemini as Google Gemini

    User->>AI: Enter health question
    AI->>AI: Trim question and select profile
    AI->>Service: askQuestion(question, profile)
    Service->>Service: Check configuration and question
    Service->>Auth: getIdToken
    Auth-->>Service: Firebase ID token
    Service->>Edge: POST question and filtered profile with Bearer token
    Edge->>Edge: Check method, body size, question length, and profile
    Edge->>JWKS: Retrieve/verify Firebase signing keys
    JWKS-->>Edge: JWK verification result
    Edge->>Edge: Verify issuer, audience, and subject
    alt Valid request
        Edge->>Gemini: System instruction and filtered context
        Gemini-->>Edge: Generated answer
        Edge-->>Service: HTTP 200 with answer
        Service-->>AI: Answer text
        AI-->>User: Display answer and general-guidance notice
    else Invalid request
        Edge-->>Service: 400/401/413/503 error
        Service-->>AI: State or format error
        AI-->>User: Show specific error
    end
```

**Diagram 7 — AI health-question sequence.** The diagram shows JWT verification, profile sanitization, provider invocation, and separate success/error paths.

## 12. Database Design

### 12.1 ER Diagram

MediTrail uses Firebase documents and subcollections rather than a traditional normalized SQL engine. The conceptual entity model is represented below.

```mermaid
erDiagram
    USER ||--o{ MEDICAL_PROFILE : owns
    MEDICAL_PROFILE ||--o{ MEDICAL_DOCUMENT : has
    MEDICAL_PROFILE ||--o{ MEDICAL_VISIT : has
    MEDICAL_PROFILE ||--o{ HEALTH_MEASUREMENT : has
    MEDICAL_PROFILE ||--o{ CHAT_SESSION : has
    CHAT_SESSION ||--o{ CHAT_MESSAGE : contains
    USER ||--o{ SHARING_SESSION : creates
    SHARING_SESSION }o--o{ MEDICAL_DOCUMENT : shares

    USER {
        string uid PK
        string email
        string name
        timestamp createdAt
    }
    MEDICAL_PROFILE {
        string id PK
        string ownerUserId FK
        string name
        timestamp dateOfBirth
        string gender
        string bloodGroup
        number height
        number weight
        string_array allergies
        string_array conditions
        string_array medications
        string dietaryPreferences
        string emergencyContact
        string relationship
        bool isPrimary
        bool isArchived
        timestamp createdAt
        timestamp updatedAt
    }
    MEDICAL_DOCUMENT {
        string id PK
        string profileId FK
        string title
        string category
        string originalFileName
        string storagePath
        string mimeType
        number fileSizeBytes
        timestamp uploadedAt
        timestamp documentDate
        string doctorName
        string description
    }
    MEDICAL_VISIT {
        string id PK
        string profileId FK
        timestamp consultationDate
        string doctorName
        string facilityName
        string reasonForVisit
        string diagnosis
        string_array prescribedMedications
        string doctorNotes
        timestamp updatedAt
    }
    HEALTH_MEASUREMENT {
        string id PK
        string profileId FK
        string type
        number value
        number secondaryValue
        string unit
        timestamp recordedAt
        string notes
    }
    CHAT_SESSION {
        string id PK
        string profileId FK
        timestamp createdAt
        timestamp updatedAt
        string title
    }
    CHAT_MESSAGE {
        string id PK
        string sessionId FK
        string role
        string content
        timestamp createdAt
    }
    SHARING_SESSION {
        string id PK
        string ownerUserId FK
        string profileId FK
        string tokenHash
        string_array selectedRecordIds
        timestamp createdAt
        timestamp expiresAt
        timestamp revokedAt
        string status
    }
```

**Diagram 8 — Entity relationship diagram.** It expresses logical ownership and containment. In Firestore, profile subcollections implement the one-to-many relationships.

### 12.2 Table-Wise Schema

Although Firestore is schemaless, the following logical table/view describes the fields managed by the application.

#### `users/{uid}`

| Table/Collection | Column/Field | Data type | Constraints |
|---|---|---|---|
| users | uid | String | Primary key; equals Firebase Auth UID |
| users | email | String | Required |
| users | name | String | Optional |
| users | createdAt | Timestamp | Server timestamp |

#### `medicalProfiles/{profileId}`

| Table/Collection | Column/Field | Data type | Constraints |
|---|---|---|---|
| medicalProfiles | id | String | Primary key |
| medicalProfiles | ownerUserId | String | Required, foreign key to `users.uid` |
| medicalProfiles | name | String | Required for primary profile |
| medicalProfiles | dateOfBirth | Timestamp/null | Optional for family profile |
| medicalProfiles | gender | String/null | Optional |
| medicalProfiles | bloodGroup | String | Required for primary profile |
| medicalProfiles | height | Number/null | Positive; ≤300 cm in AI validation |
| medicalProfiles | weight | Number/null | Positive; ≤700 kg in AI validation |
| medicalProfiles | allergies | String[] | Maximum 20 entries for AI context |
| medicalProfiles | conditions | String[] | Maximum 20 entries for AI context |
| medicalProfiles | medications | String[] | Maximum 20 entries for AI context |
| medicalProfiles | dietaryPreferences | String | Maximum 240 characters in AI payload |
| medicalProfiles | emergencyContact | String/null | Optional |
| medicalProfiles | relationship | String/null | Required for family profile |
| medicalProfiles | isPrimary | Boolean | Default `true`; family profiles `false` |
| medicalProfiles | isArchived | Boolean | Default `false` |
| medicalProfiles | createdAt | Timestamp | Server timestamp |
| medicalProfiles | updatedAt | Timestamp | Server timestamp |

#### `medicalProfiles/{profileId}/documents/{documentId}`

| Table/Collection | Column/Field | Data type | Constraints |
|---|---|---|---|
| documents | id | String | Primary key; matches document ID |
| documents | profileId | String | Required; matches parent profile |
| documents | title | String | Required by UI |
| documents | category | String | Required enum-like value |
| documents | originalFileName | String | Required |
| documents | storagePath | String | Exact owner/profile/document path |
| documents | mimeType | String | Required |
| documents | fileSizeBytes | Integer | Must be non-negative |
| documents | uploadedAt | Timestamp | Required |
| documents | documentDate | Timestamp/null | Optional |
| documents | doctorName | String/null | Optional |
| documents | description | String/null | Optional |

#### `medicalProfiles/{profileId}/visits/{visitId}`

| Table/Collection | Column/Field | Data type | Constraints |
|---|---|---|---|
| visits | consultationDate | Timestamp | Required |
| visits | doctorName | String | Optional |
| visits | facilityName | String | Optional |
| visits | reasonForVisit | String | Optional |
| visits | diagnosis | String | Optional |
| visits | prescribedMedications | String[] | Required list |
| visits | doctorNotes | String | Optional |
| visits | updatedAt | Timestamp | Server timestamp |

#### `medicalProfiles/{profileId}/measurements/{measurementId}`

| Table/Collection | Column/Field | Data type | Constraints |
|---|---|---|---|
| measurements | type | String | One of five supported type IDs |
| measurements | value | Number | Required |
| measurements | secondaryValue | Number/null | Required for complete blood-pressure display |
| measurements | unit | String | Required |
| measurements | recordedAt | Timestamp | Required |
| measurements | notes | String | Optional |

#### `sharingSessions/{sessionId}`

| Table/Collection | Column/Field | Data type | Constraints |
|---|---|---|---|
| sharingSessions | ownerUserId | String | Required; matches Firebase UID |
| sharingSessions | profileId | String | Required; owned by caller |
| sharingSessions | tokenHash | String | Hash of sharing secret, not raw secret |
| sharingSessions | selectedRecordIds | String[] | Records must belong to the profile |
| sharingSessions | createdAt | Timestamp | Server timestamp |
| sharingSessions | expiresAt | Timestamp | 15 minutes after creation |
| sharingSessions | revokedAt | Timestamp/null | Optional |
| sharingSessions | status | String | `active`, `expired`, or `revoked` |

### 12.3 Normalization and Indexing

Document metadata is denormalized only for its retrieval context, but it is not duplicated into the actual document object. Profile IDs form containment boundaries. Subcollections prevent record categories for one profile from becoming mixed with those of another profile.

Normalization decisions:

- Allergies, conditions, and medications are arrays in the profile document because the current UI does not require independent entity-level search.
- Visit medicines are stored as an array where a relation table would add unnecessary joins.
- Document objects and metadata are separated because Firestore is not suitable for large binary storage.
- Sharing session fields and selected record identifiers are kept together so expiry and revoke state can be evaluated atomically.

Recommended indexes:

- `medicalProfiles`: composite index on `ownerUserId`, `isArchived`, and `name`.
- `documents`: composite index on `profileId` and `uploadedAt`.
- `visits`: composite index on `profileId` and `consultationDate`.
- `measurements`: composite index on `profileId`, `type`, and `recordedAt`.
- `sharingSessions`: index on `ownerUserId`, `expiresAt`, and `status`.

Firestore currently relies on the profile-ownership query and ordered subcollection queries. Composite indexes should be created in Firebase Console or `firestore.indexes.json` when real query behavior reports missing index errors.

## 13. Core Logic

### 13.1 Authentication and Route Guard

```mermaid
flowchart TD
    A[Start] --> B{Firebase user exists?}
    B -- No --> C{Route is login/register?}
    C -- Yes --> D[Allow auth route]
    C -- No --> E[Redirect to login]
    B -- Yes --> F{Route is login/register?}
    F -- No --> G[Allow requested route]
    F -- Yes --> H[Fetch owned profiles]
    H --> I{Active primary profile exists?}
    I -- Yes --> J[Redirect to home]
    I -- No --> K[Redirect to onboarding]
```

**Diagram 9 — Authentication routing flowchart.** It defines the redirect logic for unauthenticated users and signed-in users entering authentication routes.

Pseudocode:

```text
FUNCTION resolveRoute(authState, requestedLocation):
    user = authState.currentUser

    IF user is null:
        IF requestedLocation is login OR register:
            RETURN requestedLocation
        RETURN "/login"

    IF requestedLocation is login OR register:
        profiles = fetchOwnedProfiles(user.uid)
        primary = first profile
                  where isPrimary == true
                  and isArchived == false
        IF primary exists:
            RETURN "/home"
        RETURN "/onboarding"

    RETURN null
```

### 13.2 Profile Completion and Validation

```mermaid
flowchart TD
    A[Start profile save] --> B[Trim text fields]
    B --> C{Name present?}
    C -- No --> D[Return Full name is required]
    C -- Yes --> E{Blood group present?}
    E -- No --> F[Return Blood group is required]
    E -- Yes --> G{Date of birth present?}
    G -- No --> H[Return Date of birth is required]
    G -- Yes --> I[Validate UID ownership]
    I --> J{Family profile?}
    J -- Yes --> K{Relationship present?}
    K -- No --> L[Reject family profile]
    K -- Yes --> M[Set isPrimary false]
    J -- No --> N[Set primary flags]
    M --> O[Save profile]
    N --> O
```

**Diagram 10 — Profile validation flowchart.** It shows required profile fields and the additional rules for family profiles.

Pseudocode:

```text
FUNCTION validateProfile(profile, currentUid):
    errors = []

    IF trim(profile.name) is empty:
        errors.add("Full name is required.")
    IF trim(profile.bloodGroup) is empty:
        errors.add("Blood group is required.")
    IF profile.dateOfBirth is null:
        errors.add("Date of birth is required.")
    IF profile.ownerUserId != currentUid:
        errors.add("Profile owner UID mismatch.")
    IF profile.isPrimary == false AND trim(profile.relationship) is empty:
        errors.add("Family relationship is required.")
    IF profile.isPrimary == true AND profile.relationship is not null:
        LOG warning for inconsistent legacy data

    IF errors is not empty:
        RETURN error(errors)

    RETURN success()

FUNCTION calculateAge(dateOfBirth):
    today = current local date
    age = today.year - dateOfBirth.year
    IF today is before dateOfBirth anniversary:
        age = age - 1
    RETURN age

FUNCTION calculateCompletion(profile):
    fields = [
        name is filled,
        blood group is filled,
        date of birth exists,
        gender is filled,
        allergies is not empty,
        conditions is not empty,
        medications is not empty,
        dietary preferences is filled,
        emergency contact is filled
    ]
    RETURN round(countTrue(fields) / count(fields) * 100)
```

### 13.3 Document Upload and Deletion

```mermaid
flowchart TD
    A[Start document operation] --> B{Authenticated owner UID matches argument?}
    B -- No --> C[Reject unauthenticated/UID mismatch]
    B -- Yes --> D{Identifiers and path format valid?}
    D -- No --> E[Reject invalid identifier]
    D -- Yes --> F[Load parent profile]
    F --> G{Parent owner UID matches caller?}
    G -- No --> H[Reject profile access]
    G -- Yes --> I{Operation}
    I -- Upload --> J[Read local file]
    J --> K{File exists and not empty?}
    K -- No --> L[Return file error]
    K -- Yes --> M[Upload to private bucket]
    M --> N{Upload succeeds?}
    N -- No --> O[Return storage error]
    N -- Yes --> P[Save Firestore metadata]
    P --> Q{Metadata succeeds?}
    Q -- Yes --> R[Complete]
    Q -- No --> S[Remove uploaded object]
    S --> R
    I -- Delete --> T[Load metadata]
    T --> U[Remove private object]
    U --> V[Delete Firestore metadata]
    V --> R
```

**Diagram 11 — Medical-vault operation flowchart.** It covers UID/path validation, upload, deletion, and compensating cleanup after metadata failure.

Pseudocode:

```text
FUNCTION saveDocument(ownerUid, profileId, document, sourcePath):
    REQUIRE signedInUid == ownerUid
    REQUIRE validIdentifier(profileId)
    REQUIRE validIdentifier(document.id)
    REQUIRE profileExists(profileId)
    REQUIRE profile.ownerUserId == ownerUid

    source = open(sourcePath)
    bytes = read(source)
    IF source missing:
        RETURN "Selected document could not be found"
    IF bytes empty:
        RETURN "Selected document is empty"

    storagePath = ownerUid + "/" + profileId + "/" + document.id
    REQUIRE storagePath matches /^[A-Za-z0-9_-]+/.../

    uploadResult = privateBucket.uploadBinary(
        storagePath,
        bytes,
        contentType = document.mimeType,
        upsert = false
    )
    IF upload failed:
        RETURN storageError

    TRY:
        saveFirestoreMetadata(document.profileId, document.id,
                               document.withStoragePath(storagePath))
    CATCH metadataError:
        cleanup = privateBucket.remove(storagePath)
        IF cleanup failed:
            RETURN combinedMetadataAndCleanupError
        RETURN metadataError

FUNCTION deleteDocument(ownerUid, profileId, documentId):
    REQUIRE owner, profile, and path validation
    metadata = getDocumentMetadata(profileId, documentId)
    IF metadata missing:
        RETURN success(no-op)
    REQUIRE metadata.storagePath == derived expected path
    privateBucket.remove(metadata.storagePath)
    TRY deleteFirestoreMetadata(profileId, documentId)
    CATCH error:
        RETURN "Cloud file removed; metadata could not be deleted"
```

### 13.4 AI Request Processing

```mermaid
flowchart TD
    A[Receive AI request] --> B{Method POST?}
    B -- No --> C{OPTIONS?}
    C -- Yes --> D[Return CORS response]
    C -- No --> E[405 Method not allowed]
    B -- Yes --> F{Bearer token present?}
    F -- No --> G[401 Authentication required]
    F -- Yes --> H[Verify Firebase token signature issuer audience]
    H --> I{Valid token and subject?}
    I -- No --> J[401 Invalid or expired token]
    I -- Yes --> K{Body size ≤16 KB?}
    K -- No --> L[413 Payload too large]
    K -- Yes --> M[Parse JSON]
    M --> N{Question 1 to 2000 chars?}
    N -- No --> O[400 or 413]
    N -- Yes --> P[Sanitize profile]
    P --> Q{Profile valid?}
    Q -- No --> R[400 Invalid profile]
    Q -- Yes --> S{Gemini secret exists?}
    S -- No --> T[503 Service not configured]
    S -- Yes --> U[Call Gemini with safety instruction]
    U --> V{Provider HTTP success and answer text?}
    V -- Yes --> W[200 Return answer]
    V -- No --> X[502 Provider error]
```

**Diagram 12 — AI request-processing flowchart.** The Edge Function performs authentication and payload validation before any provider call.

Pseudocode:

```text
FUNCTION handleAiRequest(request):
    IF request.method == OPTIONS:
        RETURN corsOk()
    IF request.method != POST:
        RETURN 405

    token = parseBearer(request.Authorization)
    IF token missing:
        RETURN 401

    claims = verifyFirebaseRs256Token(
        token,
        issuer = securetoken.google.com/meditrail-70a6c,
        audience = meditrail-70a6c
    )
    IF claims invalid OR claims.sub empty:
        RETURN 401

    body = parseJsonWithLimit(request.body, 16KB)
    question = body.question
    IF question empty:
        RETURN 400
    IF length(question) > 2000:
        RETURN 413

    profile = sanitizeProfile(body.profile)
    IF profile invalid:
        RETURN 400

    apiKey = environment.GEMINI_API_KEY
    IF apiKey empty:
        RETURN 503

    answer = gemini.generate(
        systemInstruction = "General health information only",
        profileContext = profile,
        question = question,
        temperature = 0.3,
        maxOutputTokens = 700
    )

    IF answer empty:
        RETURN 502
    RETURN 200(answer)
```

### 13.5 Validation Rules and Error Handling

| Area | Rule | Error response |
|---|---|---|
| Email/password | Email and password are supplied; password length is governed by Firebase | Firebase error shown through screen-level snackbar/dialog |
| Primary profile | Name, DOB, and blood group are required | Field-specific or complete validation error |
| Family profile | Relationship is required; profile cannot be primary | Form or service error |
| Profile ownership | Current Firebase UID must equal `ownerUserId` | `StateError: signed-in user does not own profile` |
| Visit/measurement | Parent profile exists and caller owns it | Access state error |
| Measurement | Type must be recognized; value/unit/timestamp must be present | Firestore rules reject malformed create/update |
| Document IDs | Allowed characters are letters, numbers, `_`, and `-` | `ArgumentError`/`FormatException` |
| Storage path | Exact owner/profile/document hierarchy | Format exception |
| Upload size | Empty files rejected; product limit should be ≤20 MB | Error before or after selection |
| AI question | 1–2,000 characters | HTTP 400/413 |
| AI body | ≤16 KB | HTTP 413 |
| AI token | Valid Firebase RS256 token, issuer, audience, and subject | HTTP 401 |
| AI profile | Age 0–130; height 1–300; weight 1–700; limits on lists/text | HTTP 400 |
| AI provider | API key, network, HTTP status, and answer usability | HTTP 502/503 |

## 14. Deployment Details

### 14.1 Deployment Diagram

```mermaid
flowchart LR
    subgraph Clients[Client Devices]
        MOB[Android / iOS]
        DESK[Windows / macOS / Linux]
        WEB[Web Browser]
    end

    subgraph App[Application Distribution]
        STORE[Platform Store / Installer]
        HOST[Static Web Hosting]
    end

    subgraph Cloud[Backend Cloud]
        subgraph FB[Firebase]
            AUTH[Firebase Authentication]
            FS[(Cloud Firestore)]
        end
        subgraph SB[Supabase]
            ST[(Private medical-vault Bucket)]
            EDGE[ai-chat Edge Function]
        end
        API[Google Gemini API]
    end

    MOB --> AUTH
    MOB --> FS
    MOB --> ST
    MOB --> EDGE
    DESK --> AUTH
    DESK --> FS
    DESK --> ST
    DESK --> EDGE
    WEB --> AUTH
    WEB --> FS
    WEB --> ST
    WEB --> EDGE
    STORE --> MOB
    STORE --> DESK
    HOST --> WEB
    EDGE --> API
```

**Diagram 13 — Deployment diagram.** It shows platform-specific distribution and the application’s logical cloud dependencies. HTTPS must protect every client-to-backend connection.

### 14.2 Hosting Environment

- Flutter mobile applications are distributed through APK/IPA or platform app stores.
- Flutter web is hosted on Firebase Hosting or equivalent HTTPS static hosting.
- Windows, macOS, and Linux desktop artifacts are distributed as signed installers or platform archives.
- Firebase Authentication and Firestore use the `meditrail-70a6c` project identified in the repository.
- Supabase Storage and Edge Functions use the project reference documented in the README.
- Gemini is invoked only from the Edge Function.

### 14.3 CI/CD Pipeline

A recommended pipeline is:

1. Developer pushes to a feature branch.
2. CI runs `flutter pub get`, `dart format --set-exit-if-changed`, `flutter analyze`, and tests.
3. CI builds Android, web, Windows, or other target artifacts according to branch/tag policy.
4. Firestore rules are validated and deployed with `firebase deploy --only firestore:rules`.
5. Supabase storage policies are applied through a reviewed SQL migration.
6. The `ai-chat` function is deployed with:
   `npx supabase functions deploy ai-chat --project-ref <ref> --no-verify-jwt`.
7. The deployment stage requires environment and secret verification.
8. Release tags trigger signed mobile builds and web/static-host deployment.

### 14.4 Setup Steps

1. Install Flutter 3.44+, Dart 3.12.2+, Firebase CLI, Supabase CLI, and platform build tools.
2. Run `flutter pub get`.
3. Configure Firebase for `meditrail-70a6c` using the existing generated options or a maintained environment-specific configuration.
4. Deploy `firestore.rules` with Firebase CLI.
5. Create the private Supabase bucket named `medical-vault`.
6. Configure Firebase as a third-party authentication provider in Supabase.
7. Execute `supabase/storage-policies.sql`.
8. Set the Supabase URL and publishable key in `AppConfig`; never use a service-role key.
9. Create a Gemini API key and store it as `GEMINI_API_KEY` in Supabase secrets.
10. Deploy `ai-chat` with JWT verification disabled at the gateway, because the function validates Firebase tokens itself.
11. Run `flutter analyze` and `flutter test`.
12. Launch the app with `flutter run`.

### 14.5 Configuration and Secrets

Required Flutter configuration:

- Firebase project options.
- Supabase project URL.
- Supabase publishable key.
- Supabase bucket name.

Required server configuration:

- `GEMINI_API_KEY`.
- Firebase issuer and audience values.
- Supabase project reference.

No private key or provider secret should be committed to source control. CI/CD secret variables must be unavailable to application bundles. Release logs must redact authorization headers, tokens, file paths with UID fragments, and provider secrets.

### 14.6 Security Measures

- HTTPS/TLS is required for all network operations.
- Firebase ID-token verification is required for protected application routes and Edge Function AI calls.
- Firestore rules deny unmatched document writes and reads.
- Supabase policies require matching Firebase UID folder prefixes.
- Storage policies validate issuer and audience.
- Vault buckets remain private.
- Signed document links are valid for 900 seconds.
- Supabase service-role keys are not embedded in the client.
- Gemini receives filtered profile fields, never vault objects or chat history.
- Backups:
  - Firestore point-in-time recovery and scheduled export should be enabled.
  - Supabase bucket objects require provider backup or a tested export/restore plan.
  - Database recovery procedures must be tested at least quarterly.
- Incident response should disable the API key or Edge Function if abuse is detected.

### 14.7 Monitoring and Maintenance Plan

| Area | Target/check | Response |
|---|---|---|
| Firebase Authentication | Failed-login and account-error trends | Investigate spikes and abuse patterns |
| Firestore | Latency, denied operations, missing-index alerts | Optimize queries and rules |
| Supabase Storage | Upload failures, quota, bandwidth, and access-policy denies | Notify owner and throttle uploads as needed |
| Edge Function | 401/413/502/503 rate and execution duration | Roll back/configure provider and alert maintainers |
| Gemini | Quota use and provider latency | Rotate or restrict key and switch fallback state |
| Application | Crash-free session rate | Target 99.5%; triage critical crashes before releases |
| Data | Daily integrity sampling and monthly restore test | Repair and document any reconciliation failure |
| Dependencies | Monthly package and SDK audit | Patch security updates by severity |

Maintenance releases should include an update log, migration/rollback instructions, configuration-delta review, and a post-deployment smoke test for login, profile load, timeline load, vault upload, and AI response.

## 15. Conclusion

MediTrail provides a practical health-record baseline that reduces fragmentation while preserving profile-level privacy. It combines Firebase identity and structured records with private Supabase document storage and a controlled AI integration. The implementation separates account, profile, timeline, vault, and AI responsibilities, making each module easier to test and evolve.

The system is suitable for organizing user-maintained health information and preparing a selected document for a clinician, but it is not a certified clinical system. Production use will require stronger compliance review, security testing, end-to-end encryption evaluation, complete sharing-session enforcement, and formal privacy controls. Within those boundaries, the documented architecture demonstrates measurable goals, server-enforced ownership, limited AI context, and recoverable cloud operations.

## 16. References

1. Flutter documentation: https://docs.flutter.dev/
2. Dart language documentation: https://dart.dev/
3. Flutter Riverpod documentation: https://riverpod.dev/
4. GoRouter package documentation: https://pub.dev/packages/go_router
5. Firebase Authentication documentation: https://firebase.google.com/docs/auth
6. Cloud Firestore documentation: https://firebase.google.com/docs/firestore
7. Firestore security rules documentation: https://firebase.google.com/docs/firestore/security/get-started
8. Supabase Storage documentation: https://supabase.com/docs/guides/storage
9. Supabase Edge Functions documentation: https://supabase.com/docs/guides/functions
10. Supabase Storage policies documentation: https://supabase.com/docs/guides/storage/security/access-control
11. Google Gemini API documentation: https://ai.google.dev/gemini-api/docs
12. Firebase ID token verification documentation: https://firebase.google.com/docs/auth/admin/verify-id-tokens
13. Firebase Authentication ID token issuer/audience concepts: `https://securetoken.google.com/<project-id>`
14. Project README: `README.md`
15. Project database schema: `docs/database-schema.md`
16. Project security architecture: `docs/security-architecture.md`
17. Project Firestore rules: `firestore.rules`
18. Project Supabase storage policies: `supabase/storage-policies.sql`
