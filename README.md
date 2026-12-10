# AnonCare - Anonymous Mobile Therapy & Peer Support platform

AnonCare is a privacy-first, evidence-based mobile therapy application built with **Flutter**, and **WebRTC**. It enables clients to access licensed therapists, anonymous peer support circles, and multistep self-guided  wellness programs under pseudonymous identities, while enforcing strict Know-Your-Customer(kyc) and credential  verification for practitioners.

---

## Key Features

### 1. Client Experience (zero -  PII Anonymity)
* **Anonymous onboarding**: Users sign up using only a custom pseudonym and avatar-no real names required.
* **Evidence-Based Therapy Tracks**: Match with government-verified practitioners across **CBT**(Cognitive Behavioral Therapy), **DBT**(Dialectical Behavior Therapy), and **Mindfulness Practices**, or join community-led **Peer Support Circles**.
  * **Live Multi-Modal Sessions**:
      * **Real-Time Encrypted chat**: Powered by supabase Realtime postgres streams (`session_messages`).
      * **Live Voice & Video Calls**: Peer-to-peer audio and video streaming powered by `flutter_webrtc`with supabase RealTime  Broadcast SDP/ICE signaling.
  * **Therapist-Authored Self-Guided Programs**: Interactive step-by-step workbooks(minimum 6 steps per program) with live progress tracking,sessions counters, and streak metrics.

### 2. Practitioner Portal & Credentials
* **Authenticated Sign In & Registration**:  Therapist sign up with their real credentials (kept strictly confidential for administrative review) alongside an anonymous public pseudonym.
* * **Real Device Passport Photo Upload**: Captures or selects a passport photo from the device gallery/camera via `image_picker` and uploads binary assets directly to Supabase Storage (`kyc-passports`).
* * **6+ Step Program Builder**: Approved therapists can author and publish structured self-guided therapy programs, dynamically configuring 6 or more sequential steps with full therapeutic exercises.

### 3. Admin Governance & Verification Console
* **Identity-Masked Admin Access**: Admins authenticate using their Real Name and Email via Supabase Auth, which automatically generates and displays an **Admin Pseudonym** (e.g., `Admin_Aegis74`) across governance sessions.
* * **Manual Government Verification Workflow**:
* * Inspects applicant Legal Name, Practitioner License Number, and uploaded Passport Photo.
* Requires explicit confirmation of manual verification against government licensing registries before enabling **Admin Approval**.
* * Supports application rejection with documented feedback.
* * **Real-Time Platform Access Controls**: Live toggles persisted to `platform_settings` to enable or pause anonymous client signups, therapist applications, peer circle creation, or activate platform maintenance lockdown.

---

## Tech Stack

* **Frontend**: Flutter (Material 3, Dart)
* * **Backend & Auth**: Supabase (`supabase_flutter` — Postgres, Auth, Storage, Realtime Streams & Broadcast)
* **Real-Time Audio/Video**: WebRTC (`flutter_webrtc` with Google STUN servers)
* * **Media Capture**: `image_picker`

---

## Project Structure

```text
lib/
├── main.dart                              # App entry point, Supabase initialization & route management
├── models/
│   └── app_models.dart                    # Data models (UserProfile, AdminProfile, Therapist, SelfGuidedProgram, PeerGroup, ChatMessage)
├── services/
│   ├── supabase_service.dart              # Supabase Auth, Storage uploads, Postgres CRUD & Realtime streams
│   └── webrtc_call_service.dart           # WebRTC peer connection, media tracks & Realtime Broadcast signaling
└── screens/
    ├── welcome_screen.dart                # Landing page with Anonymous Client Entry & Therapist Sign In
    ├── signup_flow_screen.dart            # Pseudonym & avatar selection for clients
    ├── dashboard_screen.dart              # Client hub, stats, therapy categories & 6+ step program viewer
    ├── therapy_matching_screen.dart       # Approved therapist matching & peer support circle creation/joining
    ├── session_workspace_screen.dart      # Live Realtime chat + WebRTC voice/video workspace
    ├── therapist_auth_screen.dart         # Practitioner login screen
    ├── therapist_register_screen.dart     # KYC registration with device passport photo upload
    ├── therapist_portal_screen.dart       # Verification status & 6+ step self-guided program builder
    ├── admin_auth_screen.dart             # Admin Real Name + Email login with automatic pseudonym masking
    └── admin_screen.dart                  # Government KYC verification queue & platform access switches
```

### Getting Started

Prerequisites
* Flutter SDK (>=3.2.0 <4.0.0)
* A Supabase project

* Supabase Database & Storage Setup
open the SQL Editor iin your supabase dashboard and execute the schema setup:

SQL

```text
--1.Platform Governance Settings

create table if not exists public.platform_settings (
id int primary key default 1,
allow_new_user_signups boolean not null default true,
allow_therapist_applications boolean not null default true,
allow_peer_circles boolean not null default true,
maintenance_mode boolean not null default false
);

insert into public.platform_settings (id) values (1) on conflict(id) do nothing;

--2. Admin Profiles (Real Name + Email mapped to Pseudonym)
create table if not exists public.admin_profiles (
id uuid primary key references auth.users(id) on delete cascade,
real_name text not null,
email text not null,
pseudonym text not null,
created_at timestamptz default now()
);

--3. Therapists (Confidential KYC + Public Anonymous Profile)
create table if not exists public.therapists (
id uuid primary key default gen_random_uuid(),
user_id uuid references auth.users(id) on delete cascade,
legal_name text not null,
license_number text not null,
passport_photo_url text not null,
govt_verified  boolean not  null default false,
verification_status text not null default 'pending',
rejection_reason text,
pseudonym text not null,
therapy_category text not null,
specialty text not null,
experience text not null,
rating numeric not null default 0.0,
reviews int not null default 0,
availability text not null default 'Available today',
session_types text[] not null default array['chat'],
bio text not null,
created_at timestamptz default now(),
);

--4. Therapist-Created Self-Guided programs (
create table if not exists public.self_guided_programs(
id uuid primary key default gen_random_uuid(),
therapist_id uuid references public.therapists(id) on delete cascade,
therapist_pseudonym text not null,
title text not null,
category text not  null,
steps jsonb not null,
created_at timestamptz default now()
);

--5. Peer Support Groups
create table if not exists public.peer_groups (
id uuid primary key default gen_random_uuid(),
name text not null,
created_by text not null,
members int not null default 1,
next_session text not null,
created_at timestamptz default now()
);

-- 6. Live Session Messages
create table if not exists public.session_messages (
id uuid primary key default gen_random_uuid(),
random_id text not null,
sender_name text not null,
is_user boolean not null,
content text not null,
created_at timestamptz default now()
);

-- Enable Realtime Publications
alter publication supabase_realtime add table public.session_message;
alter publication supabase_realtime add table public.therapists;
alter publication supabase_realtime add table public.platform_settings;

--Create storage Bucket for passport photos
insert into storage.buckets (id, name, public)
values ('kyc-passports', 'kyc-passport', true)
on conflict (id) do nothing;

create policy "Public Read Passports" on storage.objects
for select using (bucket_id = 'kyc-passports');

create policy "Authenticated Read Passports" on storage.objects
for insert with check (bucket_id = 'kyc-passports');
```

* Configure App Credential
Update **lib/main.dart** with your sSupabase Project URL and Anon Key:

```text

Dart


await Supabase.initiate(
url: 'https//YOUR_PROJECT_ID.supabase.co',
publishableKey: 'YOUR_PUBLISHABLE_KEY',
);
```

* Platform Permissions (Camera, Microphone & Gallery )
Android (**android/app/src/main/AndroidManifest.xml**):
```text

XML


<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />"
<uses-permission android:name="android.permission.INTERNET" />

```

iOS(**ios/Runner/info.plist**):
```text

XML

<key>NSMicrophoneUsageDescription</key>
<string>Allow AnonCare to access your microphone</string>
<key>NSCameraUsageDescription</key>
<string>Allow AnonCare to access your camera</string>
<key>NSLocationWhenInUseUsageDescription</key>
<string>Allow AnonCare to access your photo library for upload passport verification</string>
```

* Install Dependencies & Run
```text

Bash

flutter pub get
flutter run
```
