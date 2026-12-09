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
  