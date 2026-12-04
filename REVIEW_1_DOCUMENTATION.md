# ShopNexa — Graded Review-I Documentation

**Project Name:** ShopNexa — Modern E-Commerce Mobile Platform  
**Document Type:** Graded Review - I Project Report (10 Marks)  
**Evaluation Dates:** 14, 15, 16 October 2026  
**Department:** Computer Science & Engineering  
**Technology Stack:** Flutter (Dart), Google Firebase, Riverpod State Management  

---

## 1. Introduction

### 1.1 Existing System
The existing retail and e-commerce landscape is dominated by heavy, web-first platforms or legacy hybrid mobile apps. In traditional systems:
- Users encounter slow page transitions and heavy loading spinners.
- Authentication workflows are restricted to tedious email-password forms with inadequate inline validation.
- Cart and wishlist data frequently desynchronize between devices due to the lack of real-time cloud listeners.
- User profiles are rigid and difficult to update on mobile devices.
- High memory usage and poor frame rendering on budget Android smartphones lead to high user drop-off rates.

### 1.2 Need for the New System
With over 70% of digital retail transactions happening on mobile devices, modern consumers demand:
- **Instantaneous Responsiveness:** Sub-second response times and 60 FPS fluid micro-animations.
- **Single-Tap Multi-Channel Authentication:** Quick onboarding via Google (Gmail), Facebook, and LinkedIn alongside traditional credentials.
- **Real-Time Data Propagation:** Live updates of product stocks, shopping carts, and order statuses without requiring manual pull-to-refresh.
- **Client-Side Validation:** Immediate, descriptive feedback preventing failed server transactions.
- **Clean Scalable Architecture:** A modular architecture built with Flutter and Riverpod that scales gracefully for future e-commerce features.

### 1.3 Objective of the New System
1. To engineer a high-performance cross-platform mobile shopping application using Flutter and Dart.
2. To provide an enterprise-grade authentication module supporting Email/Password with strict validations, as well as Google, Facebook, and LinkedIn OAuth logins.
3. To deliver an intuitive, aesthetic onboarding flow and animated splash screen.
4. To allow end-users to manage and update their personal profiles, avatars, and contact details seamlessly.
5. To build a modular, scalable home dashboard showcasing promotional carousels, categorized catalogs, search utilities, and quick navigation.

### 1.4 Problem Definition
> *"Modern mobile e-commerce users frequently encounter fragmented onboarding experiences, slow state management, and rigid authentication mechanisms. ShopNexa resolves these limitations by delivering a production-grade Flutter application backed by Google Firebase, featuring multi-provider authentication (Email, Gmail, Facebook, LinkedIn), instant profile management, real-time database reactivity, and a modern, high-aesthetic user interface."*

### 1.5 Core Components
ShopNexa is engineered following **Feature-First Clean Architecture**:
1. **Presentation Layer:** Flutter Material 3 widgets, responsive layouts, animated transitions, custom theme management, and GoRouter declarative navigation.
2. **State Management Layer:** Riverpod StateNotifiers & AsyncNotifiers ensuring uni-directional data flow and fine-grained UI rebuilds.
3. **Domain Layer:** Abstract contracts, business rules, entities, and use cases decoupled from UI components.
4. **Data Layer:** Concrete repositories, remote data sources (Cloud Firestore & Firebase Auth), and local storage mechanisms (SharedPreferences & SecureStorage).
5. **Cloud Backend:** Google Firebase ecosystem providing authentication, NoSQL document storage, asset cloud storage, and push notifications.

### 1.6 Project Profile
- **Project Name:** ShopNexa
- **Application Category:** E-Commerce / M-Commerce Mobile Solution
- **Frontend Framework:** Flutter 3.x (Dart 3.x)
- **State Management:** Riverpod 2.x
- **Backend & Cloud:** Firebase Auth, Cloud Firestore, Firebase Storage
- **Target OS:** Android (v6.0+), iOS (v12.0+), Web
- **Current Version:** v1.0.1+2005

### 1.7 Assumptions and Constraints
- **Assumptions:**
  - The client device maintains an active internet connection (Wi-Fi, 4G, or 5G).
  - The end user possesses an active email account or valid social media accounts (Google, Facebook, or LinkedIn).
  - Devices satisfy the minimum hardware requirements to run Flutter applications smoothly (2GB+ RAM).
- **Constraints:**
  - Third-party social logins depend on the active uptime and API rate limits of external identity providers (Google Cloud, Meta Graph API, LinkedIn Developer API).
  - Cloud storage and Firestore operations are bounded by Firebase quota policies.
  - Image uploads for profile avatars are constrained to standard file formats (JPG, PNG, WebP) with client-side compression.

### 1.8 Advantages and Limitations of the Proposed System
- **Advantages:**
  - **Native Performance:** AOT (Ahead-Of-Time) compiled code delivers smooth 60 FPS transitions.
  - **Comprehensive Authentication:** Supports Email with comprehensive regex validation, alongside Gmail, Facebook, and LinkedIn.
  - **Live Cloud Sync:** Real-time listeners via Firestore automatically update the UI state.
  - **Aesthetic UI/UX:** High-contrast design system, dark mode compatibility, and micro-animations.
- **Limitations:**
  - Real-time catalog browsing and checkout necessitate active internet connectivity.
  - Certain social authentication methods require configured credentials in production developer portals.

---

## 2. Requirement Determination and Analysis

### 2.1 Requirement Determination
The system requirements have been grouped into Functional and Non-Functional categories:

#### A. Functional Requirements (FR)
- **FR-01 (Splash Screen):** Display brand logo and animated visuals for 1.5–2.5 seconds while checking local auth tokens and onboarding state.
- **FR-02 (Landing / Onboarding Page):** Multi-page interactive carousel highlighting app benefits with page indicators and skip/continue controls.
- **FR-03 (Authentication & Registration):**
  - Registration form collecting Full Name, Email, Phone, and Password.
  - Real-time client-side validations: Email regex verification, password strength enforcement (minimum 8 characters, capital letter, digit), and password confirmation matching.
- **FR-04 (Multi-Provider Login):**
  - Normal Email/Password login with secure credential handling and password visibility toggle.
  - Social login options for Gmail (Google OAuth), Facebook, and LinkedIn.
- **FR-05 (Profile Update):**
  - User profile viewing screen displaying current account information.
  - Profile edit screen allowing update of Full Name, Phone Number, and avatar image picked from Camera or Gallery.
- **FR-06 (Home Dashboard):**
  - Promotional carousel banners for ongoing sales and discounts.
  - Categorized browsing with active filter chips.
  - Product grid featuring price, discounts, ratings, and one-tap wishlist toggle.
  - Persistent bottom navigation bar connecting Home, Search, Cart, Orders, and Profile.

#### B. Non-Functional Requirements (NFR)
- **Performance:** Cold startup time under 2 seconds; zero jitter during list and grid scrolling.
- **Security:** Passwords never stored in plaintext; Firebase Authentication tokens securely cached using secure storage.
- **Scalability:** Modular architecture allowing addition of new product categories and payment gateways without architectural overhaul.
- **Usability:** Intuitive Material 3 navigation following ergonomic touch target standards (> 48x48 dp).

### 2.2 Targeted Users
1. **Primary Consumers (Online Shoppers):**
   - Everyday retail buyers looking for a fast, modern mobile app to discover, bookmark, and purchase items.
   - Users who prefer single-click social logins (Google, Facebook, LinkedIn) over filling out forms.
2. **Store Administrators & Merchandisers:**
   - Business managers managing inventory, updating promotional banners, and viewing customer orders via the administration layer.
3. **Support Agents:**
   - Helpdesk staff managing customer inquiries, order delivery states, and account verifications.

---

## 3. Review-I Implementation Status & Demo Walkthrough

| Feature Module | Implementation Status | Screen / Source Reference |
|---|:---:|---|
| **Splash Screen** | Completed | `lib/features/auth/presentation/screens/splash_screen.dart` |
| **Landing Page** | Completed | `lib/features/auth/presentation/screens/onboarding_screen.dart` |
| **Form Validations** | Completed | `lib/core/utils/validators.dart` |
| **Sign Up / Register** | Completed | `lib/features/auth/presentation/screens/register_screen.dart` |
| **Normal Login** | Completed | `lib/features/auth/presentation/screens/login_screen.dart` |
| **Social Login (Gmail)** | Completed | `lib/features/auth/presentation/screens/login_screen.dart` |
| **Social Login (FB & LinkedIn)** | UI Ready | `lib/features/auth/presentation/screens/login_screen.dart` |
| **Profile Update** | Completed | `lib/features/profile/presentation/screens/edit_profile_screen.dart` |
| **Home Dashboard** | Completed | `lib/features/home/presentation/screens/home_screen.dart` |
