# ShopNexa — Comprehensive Project Documentation

---

## 01. Cover Page

```
====================================================================================================
                                      PROJECT DOCUMENTATION
====================================================================================================

                                            ShopNexa
               Next-Generation Cross-Platform E-Commerce Mobile Application &
                                  Cloud Administration Suite

                                        Version: 1.0.1+2005
                                      Build Status: Production
                                     Document Version: 1.0.0
                                      Date: October 2026

----------------------------------------------------------------------------------------------------
  Core Technology Stack:
    • Mobile Framework:       Flutter 3.x (Dart 3.x)
    • Architecture:           Feature-First Clean Architecture
    • State Management:       Riverpod 2.x (StateNotifier & StreamProvider)
    • Backend & Cloud:        Firebase (Auth, Cloud Firestore, Cloud Storage, FCM)
    • Routing & Navigation:   GoRouter 14.x (Deep-linking & Shell Routes)
    • Payment Gateway:        Razorpay / UPI / Cash on Delivery (COD)
    • Targeted Platforms:     Android, iOS, Web
----------------------------------------------------------------------------------------------------

  Project Category:           Enterprise Mobile Application / E-Commerce Solution
  Repository:                 ShopNexa Mobile & Admin Codebase
  Author / Developer:         Project Engineering Team / Student Developer
  Academic / Org Affiliate:   Department of Computer Science & Engineering
  Supervisor / Guide:         Project Coordinator & Faculty Advisor
====================================================================================================
```

---

## 02. Certificate

```
====================================================================================================
                                      CERTIFICATE OF APPROVAL
====================================================================================================

This is to certify that the project entitled:

                                  "ShopNexa — E-Commerce Application"

is a bona fide record of independent and collaborative engineering work carried out under supervision 
and guidance in partial fulfillment of the requirements for the award of Bachelor / Master of 
Technology / Science in Computer Science and Engineering.

The project encompasses a full-fledged cross-platform mobile shopping client, a reactive state-driven
architecture utilizing Flutter and Dart, a unified real-time administrative dashboard, and integration 
with Google Firebase Cloud infrastructure and modern payment mechanisms.

Date: ________________________                            Place: ________________________


_____________________________                             _____________________________
Internal Guide / Supervisor                               Head of Department
Designation:                                              Department of Computer Engineering
Department of CSE                                         College / University Seal


_____________________________                             _____________________________
External Examiner 1                                       External Examiner 2
====================================================================================================
```

---

## 03. Declaration

```
====================================================================================================
                                        STUDENT DECLARATION
====================================================================================================

I / We hereby declare that the project report entitled "ShopNexa — Comprehensive E-Commerce Mobile 
Application and Management Suite" submitted to the Department of Computer Science and Engineering is 
an original record of technical work executed by me / us.

The codebase, system architecture, database design, API integrations, and UI/UX screens documented 
herein have not been submitted previously to any other institution or university for the award of any 
degree, diploma, or certificate. All references and citations to open-source libraries, Flutter 
packages, and third-party resources have been acknowledged and credited appropriately.


Student Name(s):                                          Roll / Enrollment No:
1. _________________________________                      _________________________________
2. _________________________________                      _________________________________

Signature(s):
1. _________________________________
2. _________________________________

Date: ______________________________
====================================================================================================
```

---

## 04. Acknowledgement

The realization of the **ShopNexa** project has been an enriching engineering journey made possible through the support, guidance, and encouragement of several individuals and organizations:

1. **Faculty Guide and Mentors:** Sincere gratitude to our project guide for constructive critique, architecture reviews, and steadfast direction during every sprint of development.
2. **Department and Institution:** Heartfelt thanks to the Department of Computer Science and Engineering for providing the lab facilities, computing infrastructure, and academic ecosystem.
3. **Open-Source Community:** Special thanks to the Google Flutter, Dart, and Firebase teams, as well as the maintainers of packages such as `flutter_riverpod`, `go_router`, `fl_chart`, `cached_network_image`, and `flutter_dotenv`, whose work forms the bedrock of this application.
4. **Family and Peers:** Deep appreciation for our colleagues, friends, and family for their continuous moral support and patience during demanding development cycles.

---

## 05. Abstract / Executive Summary

Mobile commerce (M-Commerce) has become the primary medium through which consumers discover, evaluate, and purchase products worldwide. However, developing an e-commerce ecosystem that simultaneously guarantees rapid UI rendering, reliable offline-tolerant data synchronization, strict security, and simplified inventory and order administration remains a formidable engineering challenge.

**ShopNexa** is an enterprise-ready, cross-platform mobile application and administrative management system engineered using Google's **Flutter framework** and **Dart language**, backed by a scalable serverless architecture on **Google Firebase**. 

Key highlights of the ShopNexa implementation include:
- **Unified Single-Codebase Architecture:** Incorporates both the **Customer Shopping Application** and the **Comprehensive Administrative Panel** inside one repository, switching experiences seamlessly based on user role authentication.
- **Reactive State Management:** Employs **Riverpod 2.x** with declarative streams (`StreamProvider`, `StateNotifierProvider`) to synchronize user actions, shopping cart updates, stock counts, and order states with sub-second latency.
- **Atomic Transactional Integrity:** Leverages Cloud Firestore transactions to guarantee zero overselling during high-concurrency checkout sprints.
- **Enterprise-Grade Security:** Enforces strict role-based access control (RBAC), multi-layered Firestore security rules, client-side cryptographic token storage, and isolated environment-variable architecture (`.env`).
- **Rich User Experience:** Designed following **Material 3 (M3)** guidelines with a curated Deep Violet and Amber color palette, shimmer skeletons, smooth hero transitions, and responsive multi-device support.

---

## 06. Table of Contents

- [01. Cover Page](#01-cover-page)
- [02. Certificate](#02-certificate)
- [03. Declaration](#03-declaration)
- [04. Acknowledgement](#04-acknowledgement)
- [05. Abstract / Executive Summary](#05-abstract--executive-summary)
- [06. Table of Contents](#06-table-of-contents)
- [07. Introduction](#07-introduction)
- [08. Problem Statement](#08-problem-statement)
- [09. Project Objectives](#09-project-objectives)
- [10. Scope of the Project](#10-scope-of-the-project)
- [11. Existing System vs Proposed System](#11-existing-system-vs-proposed-system)
- [12. Proposed System Architecture Overview](#12-proposed-system-architecture-overview)
- [13. Functional Requirements Specification](#13-functional-requirements-specification)
- [14. Non-Functional Requirements Specification](#14-non-functional-requirements-specification)
- [15. Technology Stack](#15-technology-stack)
- [16. High-Level System Architecture](#16-high-level-system-architecture)
- [17. Flutter Layered Architecture](#17-flutter-layered-architecture)
- [18. Project Folder Structure](#18-project-folder-structure)
- [19. UI/UX Design System & Theme](#19-uiux-design-system--theme)
- [20. Screen-Wise Detailed Breakdown](#20-screen-wise-detailed-breakdown)
- [21. Navigation Flow & Deep Linking](#21-navigation-flow--deep-linking)
- [22. Database Design Strategy](#22-database-design-strategy)
- [23. Entity-Relationship (ER) Diagram](#23-entity-relationship-er-diagram)
- [24. Database Collections & Schema Definitions](#24-database-collections--schema-definitions)
- [25. Data Service Layer & API Specifications](#25-data-service-layer--api-specifications)
- [26. Authentication & Session Management](#26-authentication--session-management)
- [27. Authorization & Role-Based Access Control](#27-authorization--role-based-access-control)
- [28. Product Catalog & Search Module](#28-product-catalog--search-module)
- [29. Shopping Cart Module](#29-shopping-cart-module)
- [30. Wishlist Module](#30-wishlist-module)
- [31. Multi-Step Checkout Module](#31-multi-step-checkout-module)
- [32. Payment Integration Module](#32-payment-integration-module)
- [33. Order Management & Live Tracking Module](#33-order-management--live-tracking-module)
- [34. Customer Reviews & Ratings Module](#34-customer-reviews--ratings-module)
- [35. Push Notifications Module](#35-push-notifications-module)
- [36. End-to-End Business Flow](#36-end-to-end-business-flow)
- [37. Error Handling & Exception Architecture](#37-error-handling--exception-architecture)
- [38. Data Validation & Sanitization](#38-data-validation--sanitization)
- [39. Security Implementation](#39-security-implementation)
- [40. Testing Strategy](#40-testing-strategy)
- [41. Comprehensive Test Cases](#41-comprehensive-test-cases)
- [42. Performance Optimization Techniques](#42-performance-optimization-techniques)
- [43. Responsive Design & Adaptive Layouts](#43-responsive-design--adaptive-layouts)
- [44. Admin Management Suite](#44-admin-management-suite)
- [45. Build, Packaging & Deployment Guide](#45-build-packaging--deployment-guide)
- [46. Version Control & Git Strategy](#46-version-control--git-strategy)
- [47. Screen Visual Layout Specifications](#47-screen-visual-layout-specifications)
- [48. Engineering Challenges & Solutions](#48-engineering-challenges--solutions)
- [49. Future Scope & Roadmap](#49-future-scope--roadmap)
- [50. Conclusion](#50-conclusion)
- [51. References & Bibliographical Notes](#51-references--bibliographical-notes)

---

## 07. Introduction

### 7.1 Project Overview
**ShopNexa** is a modern, high-performance e-commerce platform delivered as a native mobile application for Android and iOS. Built from the ground up using Flutter, it features a dual-experience paradigm: an engaging customer-facing retail front and an administrative control backplane.

### 7.2 Background
E-Commerce has transformed consumer behavior, yet traditional mobile shopping solutions often suffer from high latency, inconsistent cross-platform experiences, and fragmented inventory systems. ShopNexa addresses these shortcomings by unifying customer engagement, real-time cloud data storage, instant push alerts, and inventory administration under a single architecture.

### 7.3 Problem Statement
Small-to-medium retail businesses face high development costs when building separate native apps for Android, iOS, and Web. In addition, legacy applications frequently struggle with:
1. Race conditions during checkout leading to stock inconsistencies.
2. Clunky user interfaces that drop frames and fail to cache network assets.
3. Decoupled admin portals that require separate web servers and complex synchronization.

### 7.4 Proposed Solution
ShopNexa resolves these issues by using:
- **Flutter & Dart:** Delivering 60–120 FPS compiled native performance across mobile operating systems.
- **Firebase Real-Time Ecosystem:** Cloud Firestore provides live document streams, ensuring that when an administrator updates a price or stock level, the customer's phone updates in real time.
- **Integrated Admin Experience:** Authorized administrators access their metrics, order queues, and inventory directly from the app via secure role-based routing.

### 7.5 Project Objectives
- Engineer a 100% responsive, high-fidelity mobile e-commerce client.
- Implement secure authentication with Email/Password and Google OAuth.
- Maintain atomic transactional consistency for inventory deduction.
- Deliver real-time order tracking with visual timeline states.
- Provide a feature-rich admin dashboard with revenue analytics.

### 7.6 Scope of the Project
- **In-Scope:** Full customer browsing, wishlist, dynamic cart, coupons, multi-address management, multi-gateway checkout, order tracking, reviews with photos, admin inventory, and sales charts.
- **Target Audience:** Modern digital shoppers looking for friction-free purchasing and retail business owners who require on-the-go inventory management.

### 7.7 Key Advantages
- Zero maintenance backend with Firebase Serverless.
- Lightning-fast search with debounced real-time Firestore queries.
- Modular code architecture ensuring clean feature additions.
- Offline-first caching with cached network images and local storage.

### 7.8 Limitations
- Requires active internet connection for transactional payment settlements.
- Initial build target is optimized for mobile touchscreens (Android/iOS), with web responsiveness in preview mode.

---

## 08. Problem Statement

Traditional and small-business e-commerce systems encounter five major operational bottlenecks:

```
[ Traditional E-Commerce Bottlenecks ]
  │── 1. Platform Inconsistency ──> High cost of maintaining separate iOS & Android codebases
  │── 2. Data Staleness ──────────> Periodic polling delays stock updates, causing overselling
  │── 3. Administrative Latency ──> Store managers cannot manage orders when away from desktop
  │── 4. Checkout Friction ───────> Multi-page slow loads causing 70%+ shopping cart abandonment
  └── 5. Fragile Security ────────> Unsanitized user inputs and insecure local token storage
```

ShopNexa solves every bottleneck through compiled cross-platform compilation, reactive real-time Firestore synchronization, unified mobile admin controls, single-page stateful checkout, and hardened client-side secure storage.

---

## 09. Project Objectives

| Category | Primary Objective | Key Result Indicator |
|---|---|---|
| **User Experience** | Sub-100ms UI interaction responsiveness | 60 FPS scrolling with zero jank using `ListView.builder` & cached images |
| **Data Integrity** | Zero inventory discrepancy during peak orders | 100% checkout execution handled inside Firestore atomic `runTransaction` blocks |
| **Authentication** | Multi-provider single-tap identity verification | Firebase Auth with automatic token refresh and Google Sign-In |
| **Operations** | Real-time administrative oversight from mobile | Full admin controls accessible via authenticated `/admin/dashboard` routes |
| **Code Quality** | Scalable, maintainable, modular codebase | 100% adherence to Feature-First Clean Architecture with zero code smell |

---

## 10. Scope of the Project

### 10.1 Architecture & Scope Overview Diagram

![Figure 1: Scope of the Project Diagram](assets/images/scope_of_project.jpg)
*Figure 1: ShopNexa E-Commerce Mobile App Ecosystem — Comprehensive Project Scope Diagram (Customer Mobile Application, Admin Management Suite & Cloud Backend Services)*

---

### 10.2 Operational Boundaries & Module Scopes

The operational perimeter of the ShopNexa platform is divided into three interconnected subsystems:

1. **Customer Mobile Application (Retail Front):**
   - **Authentication & Onboarding:** Dynamic walkthrough screens, standard email/password registration, password recovery, and 1-tap Google Sign-In with profile creation.
   - **Product Discovery & Exploration:** Dynamic auto-scrolling promotional banner carousels, nested category taxonomies, 350ms debounced search with query buffering, and multi-parameter filters (price slider, brand, rating).
   - **Interactive Shopping Cart & Wishlist:** Real-time quantity counters, instantaneous price recalculations, and cross-device synced wishlist items.
   - **Multi-Step Checkout & Orders:** Saved delivery address selector, promotional coupon engine, secure payment options (Razorpay, UPI, COD), and atomic Firestore transaction checkout.
   - **Post-Purchase Experience:** Historical order archive, vertical visual live status stepper, and verified-buyer reviews with photo uploads.

2. **Admin Management Suite (Operations Backplane):**
   - **Executive KPI Dashboard:** Real-time revenue counters, pending/dispatched order metrics, and sales charts powered by `fl_chart`.
   - **Inventory & Product Management:** Multi-image upload forms, variant matrix (colors/sizes), pricing and discount management, and low-stock warning threshold alerts.
   - **Order Processing Pipeline:** Status transitions (`pending` → `confirmed` → `packed` → `shipped` → `out_for_delivery` → `delivered`), cancellation handling, and courier tracking code assignment.
   - **Customer & Store Moderation:** Customer search, user account access locking (`isBlocked`), coupon voucher lifecycle, and home banner management.

3. **Cloud Infrastructure & Backend Services:**
   - **Firebase Serverless Ecosystem:** Cloud Firestore document clustering with real-time stream sync, Cloud Storage asset bucket hosting, and Firebase Authentication token issuance.
   - **Push Communications & Telemetry:** Automated Firebase Cloud Messaging (FCM) event dispatches and Firebase Crashlytics crash telemetry.
   - **Payment Gateway Services:** Razorpay API integration with secure client-side sheet launch and webhook status verification.

---

### 10.3 Mindmap of Functional Scope

```mermaid
mindmap
  root((ShopNexa Scope))
    Customer App
      Auth & Onboarding
      Product Discovery
        Dynamic Carousel Banners
        Category Taxonomies
        Debounced Full-text Search
        Brand & Price Filters
      Cart & Checkout
        Dynamic Quantity Updates
        Coupon Validation Engine
        Multi-address Management
        Razorpay & COD Payment
      Post-Purchase
        Order Lifecycle History
        Live Status Stepper Tracking
        Photo-enabled Reviews
    Admin Suite
      Executive Dashboard
        Revenue & Sales Analytics
        Low-stock Inventory Alerts
      Product CRUD Operations
      Order Status Transitions
      Customer Block/Unblock
      Banner & Coupon Controls
    Cloud Services
      Firestore Realtime Engine
      Firebase Cloud Storage
      FCM Push Notifications
      Firebase Crashlytics
```

---

## 11. Existing System vs Proposed System

| Feature Dimension | Traditional / Existing Systems | ShopNexa Proposed System |
|---|---|---|
| **Platform Target** | Web-only or separate Native Android/iOS apps | Single Flutter codebase for Android, iOS, and Web |
| **User Interface** | Server-side rendered HTML or basic WebView wrappers | Native 60–120 FPS compiled Material 3 UI with Flutter Animate |
| **Data Synchronization**| Manual refresh or polling every 30–60 seconds | Real-time WebSockets / Firestore Snapshot streaming (<200ms) |
| **Inventory Concurrency**| Prone to double-selling due to delayed database locks | Atomic transactions via Firestore `runTransaction` |
| **Search Mechanism** | Slow roundtrip SQL `LIKE` queries | Instant in-memory + Firestore debounced indexing |
| **Admin Operations** | Web-only desktop portal | Integrated mobile admin panel with role-based shell routing |
| **Image Delivery** | Unoptimized HTTP fetches causing high data usage | `cached_network_image` with disk caching and shimmer skeletons |
| **Push Notifications** | SMS or manual email dispatches | Automated Firebase Cloud Messaging (FCM) push alerts |
| **Configuration** | Hardcoded API keys in client code | Multi-environment `.env` driven config via `flutter_dotenv` |

---

## 12. Proposed System Architecture Overview

ShopNexa runs on a **Reactive 3-Tier Cloud Architecture** engineered for high-throughput mobile e-commerce:

### 12.1 System Architecture Diagram

![Figure 2: Proposed System Architecture Overview Diagram](assets/images/system_architecture_overview.jpg)
*Figure 2: ShopNexa E-Commerce Platform — Reactive 3-Tier Cloud Architecture Diagram (Presentation Layer, State Management Tier, Data & Service Layer, and Google Firebase Cloud Infrastructure)*

---

### 12.2 Layered System Decomposition

1. **Presentation Layer (Flutter Mobile Client):**
   - **Material 3 UI Widgets:** Responsive product cards, category carousels, sliver app bars, and order steppers rendered natively via Flutter's graphics engine (Impeller/Skia) at 60–120 FPS.
   - **Shimmer Skeletons:** Context-aware placeholder loading animations that enhance perceived performance during initial network fetches.
   - **GoRouter 14.x:** Declarative routing controller managing navigation history, deep linking (`/product-detail`, `/order-tracking`), and programmatic redirect guards based on user authorization.

2. **State Management Tier (Riverpod 2.x):**
   - **`authStateProvider`:** Tracks authentication state, token expiration, and user account profiles.
   - **`cartProvider` (`StateNotifierProvider`):** Manages local cart cache, quantity mutations, and triggers real-time price updates.
   - **`wishlistProvider`:** Manages user favorite items with sub-second reactivity.
   - **`orderNotifierProvider`:** Coordinates multi-step checkout state and active order status monitoring.
   - **`adminStatsProvider`:** Aggregates real-time store revenue, pending fulfillment counts, and inventory analytics for administrators.

3. **Data & Service Layer (Contracts & Abstractions):**
   - **`AuthService`:** Manages identity verification, Google Sign-In OAuth handshakes, and token persistence.
   - **`ProductService`:** Executes debounced Firestore queries, price range filtering, and inventory updates.
   - **`CartService`:** Handles CRUD operations on user cart subcollections (`/users/{uid}/cart`).
   - **`OrderService`:** Guarantees atomic transaction execution (`runTransaction`) during checkout to prevent concurrent inventory overselling.
   - **`StorageService`:** Handles multipart binary uploads to Cloud Storage buckets with automatic retry policies.

4. **Backend Cloud Infrastructure (Google Firebase Platform):**
   - **Firebase Authentication:** Handles password encryption, OAuth delegation, and cryptographic JWT issuance.
   - **Cloud Firestore:** Distributed NoSQL document database providing bidirectional WebSocket data streaming (`.snapshots()`).
   - **Cloud Storage:** Global CDN-backed storage for high-resolution product photography and customer review photos.
   - **Firebase Cloud Messaging (FCM):** Push notification gateway delivering real-time shipment updates to Android and iOS devices.
   - **Razorpay Payment Gateway:** Secure payment processing for UPI, Credit/Debit cards, and NetBanking transactions.

---

### 12.3 Data Flow Architecture

```mermaid
graph TD
    subgraph Presentation_Layer ["Presentation Layer (Flutter)"]
        UI_Widgets["Flutter UI & Screens\n(Material 3, Shimmer, Charts)"]
        Nav_Router["GoRouter 14.x\n(Auth Guards & Shell Routes)"]
    end

    subgraph State_Layer ["State Management Layer (Riverpod)"]
        Auth_State["authStateProvider"]
        Cart_State["cartProvider"]
        Wish_State["wishlistProvider"]
        Order_State["orderNotifierProvider"]
        Admin_State["adminStatsProvider"]
    end

    subgraph Data_Layer ["Service & Data Layer"]
        Auth_Svc["AuthService"]
        Product_Svc["ProductService"]
        Cart_Svc["CartService"]
        Order_Svc["OrderService (Transactions)"]
        Storage_Svc["StorageService"]
        Firestore_Svc["FirestoreService"]
    end

    subgraph Backend_Cloud ["Firebase Cloud Infrastructure"]
        FB_Auth["Firebase Auth\n(JWT & Google Sign-In)"]
        FB_Firestore["Cloud Firestore\n(NoSQL Realtime DB)"]
        FB_Storage["Cloud Storage\n(Media & Image Assets)"]
        FB_FCM["Cloud Messaging (FCM)"]
    end

    UI_Widgets --> Nav_Router
    UI_Widgets --> State_Layer
    State_Layer --> Data_Layer
    Data_Layer --> Backend_Cloud
```

---

## 13. Functional Requirements Specification

### 13.1 Authentication & User Identity
- **FR-01 (Sign-Up):** New users must be able to register with Full Name, Email, Password, and Phone Number with immediate client-side validation.
- **FR-02 (Sign-In):** Existing users can authenticate with Email/Password or 1-tap Google Sign-In.
- **FR-03 (Password Recovery):** Users can trigger password reset emails via Firebase Auth.
- **FR-04 (Role Attribution):** Upon login, user role (`user` vs `admin`) determines initial route dispatching.

### 13.2 Catalog & Product Discovery
- **FR-05 (Banner Showcase):** Dynamic carousel displaying active promotional banners with auto-scroll.
- **FR-06 (Category Navigation):** Interactive category grid filtering products by category ID.
- **FR-07 (Debounced Search):** Real-time search query filtering with 350ms debounce time to minimize unnecessary database reads.
- **FR-08 (Product Details):** Comprehensive product display including multi-image gallery, price, discount percentages, stock indicators, color choices, and size selection chips.

### 13.3 Shopping Cart & Wishlist
- **FR-09 (Cart Operations):** Ability to add products, adjust quantities, select variations (color/size), and delete items.
- **FR-10 (Real-Time Subtotal):** Instant calculation of cart subtotal, estimated tax (18% default GST), and delivery fee logic based on free-shipping thresholds.
- **FR-11 (Wishlist Sync):** Add/remove favorite items with instant cloud sync across user devices.

### 13.4 Checkout & Orders
- **FR-12 (Address Management):** Create, update, set default, and delete shipping addresses with pin-code and state verification.
- **FR-13 (Coupon Engine):** Apply promotional discount codes (Percentage or Flat off) with minimum cart value validation.
- **FR-14 (Payment Selection):** Support for Cash On Delivery (COD), UPI, Card, and Razorpay integration.
- **FR-15 (Order Placement):** Atomic stock decrement and order persistence with unique UUID generation.
- **FR-16 (Live Tracking):** Visual stepper showing order timeline (`pending` → `confirmed` → `packed` → `shipped` → `out_for_delivery` → `delivered`).

### 13.5 Reviews & Administration
- **FR-17 (Review Submission):** Verified buyers can submit star ratings (1–5) with text and up to 3 image uploads.
- **FR-18 (Admin Metrics):** Real-time display of total sales revenue, active orders, low-stock warnings, and customer counts.
- **FR-19 (Inventory CRUD):** Administrators can create, edit, upload photos for, and archive products directly from mobile.

---

## 14. Non-Functional Requirements Specification

```
[ Non-Functional Attributes ]
  ├── 1. Performance
  │     ├── 60 FPS smooth rendering across all UI screens
  │     ├── Cloud Firestore query response < 300ms on 4G networks
  │     └── In-memory disk caching for image assets using CachedNetworkImage
  ├── 2. Security
  │     ├── End-to-end TLS 1.3 encrypted network traffic
  │     ├── Role-based access control (RBAC) enforced via Firestore Security Rules
  │     ├── Zero sensitive secrets committed; all secrets loaded from .env
  │     └── FlutterSecureStorage for persistence of sensitive credentials
  ├── 3. Usability & Accessibility
  │     ├── Standardized Material 3 visual design
  │     ├── High contrast color ratios (WCAG 2.1 AA compliant)
  │     └── Intuitive visual status chips, toast feedback, and skeleton shimmer loaders
  ├── 4. Reliability & Fault Tolerance
  │     ├── Graceful offline exception handling via ConnectivityPlus
  │     ├── Transaction rollback on inventory depletion during checkout
  │     └── Crashlytics reporting for real-time unhandled exception logging
  └── 5. Scalability
        ├── Serverless auto-scaling on Google Firebase infrastructure
        └── Unidirectional modular feature-first architecture supporting infinite feature expansion
```

---

## 15. Technology Stack

### 15.1 Core Framework & Languages
- **Flutter SDK:** Version `^3.4.0` (Dart SDK `^3.4.0`)
- **Execution Target:** Native ARM64/x86_64 compiled binaries

### 15.2 State Management & Navigation
- **`flutter_riverpod: ^2.5.1` & `riverpod_annotation: ^2.3.5`:** Declarative, testable, compile-time safe state management.
- **`go_router: ^14.2.7`:** Declarative URL-based routing engine with redirection guards for authentication.

### 15.3 Cloud & Backend Services
- **`firebase_core: ^3.6.0`:** Firebase initialization.
- **`firebase_auth: ^5.3.1`:** User authentication and JWT management.
- **`cloud_firestore: ^5.4.4`:** NoSQL document database with real-time listeners.
- **`firebase_storage: ^12.3.2`:** Cloud media storage for product and review images.
- **`firebase_messaging: ^15.1.3`:** Cloud-to-device push notification dispatches.
- **`firebase_crashlytics: ^4.1.3`:** Real-time crash diagnostics and telemetry.

### 15.4 UI, Aesthetics & Utilities
- **`google_fonts: ^6.2.1`:** High-legibility modern typography (`Poppins`).
- **`cached_network_image: ^3.4.1`:** Multi-tiered memory and disk image cache.
- **`carousel_slider: ^5.0.0` & `smooth_page_indicator: ^1.2.0+3`:** Hero banner displays.
- **`shimmer: ^3.0.0`:** Polished content skeleton placeholders.
- **`fl_chart: ^0.68.0`:** Vector charts for administrative revenue reporting.
- **`flutter_animate: ^4.5.0` & `lottie: ^3.1.2`:** Micro-interactions and vector animations.
- **`flutter_dotenv: ^5.2.1`:** Environment variable isolation.
- **`flutter_secure_storage: ^9.2.2`:** Keychain / KeyStore encrypted data persistence.

---

## 16. High-Level System Architecture

ShopNexa employs an enterprise cloud architecture connecting cross-platform client frontends to distributed Google Firebase services through encrypted transport channels and secure payment gateways:

### 16.1 High-Level Architecture Blueprint

![Figure 3: High-Level System Architecture Diagram](assets/images/high_level_architecture.jpg)
*Figure 3: ShopNexa E-Commerce Platform Architecture (Client Tier, Network & Security Boundary, Firebase Cloud Backend Services, and External Third-Party APIs)*

---

### 16.2 Architectural Subsystems Breakdown

1. **Client Tier (Cross-Platform Flutter Application):**
   - **Multi-Platform Runtime:** Native client runtime compiled for Android (APK/AAB), iOS (IPA), and Web.
   - **Rendering Pipeline:** Utilizes Flutter's **Impeller** (on iOS/Modern Android) and **Skia** hardware-accelerated graphics pipelines, guaranteeing consistent 60–120 FPS frame delivery.
   - **Local Persistence & Cache Subsystems:**
     - **`SharedPreferences`:** Persists user interface preferences, theme states (Light/Dark mode), and onboarding status.
     - **`FlutterSecureStorage`:** Hardware KeyStore/Keychain encrypted storage for JWT bearer tokens and active user identity credentials.

2. **Network & Security Boundary:**
   - **TLS 1.3 Encrypted HTTPS Gateway:** All inbound and outbound telemetry, mutation requests, and asset queries are secured with TLS 1.3 encryption.
   - **GoRouter Role Verification & Navigation Guards:** Evaluates the authenticated user's role (`user` vs `admin`) and redirects unauthorized navigation attempts away from administrative routes.
   - **Cloud Security Rules Guard:** Direct client-to-cloud queries are evaluated against Firestore and Cloud Storage security rules before read/write execution.

3. **Cloud Backend Services (Google Firebase Platform):**
   - **Firebase Authentication (Identity Provider):** Issues, validates, and rotates cryptographically signed JSON Web Tokens (JWTs) and coordinates Google OAuth federated logins.
   - **Cloud Firestore (Multi-Region Database Cluster):** Hosts root collections (`users`, `products`, `orders`, `categories`, `coupons`, `banners`) with WebSocket live streams pushing instant document delta updates to subscribed mobile clients.
   - **Firebase Cloud Storage:** Distributed object storage for catalog photography and user review photo uploads with global CDN edge caching.
   - **Firebase Cloud Messaging (FCM):** Push notification routing gateway dispatching transactional order updates and promotional alerts across Apple Push Notification service (APNs) and Android notification managers.
   - **Firebase Crashlytics & Telemetry:** Monitors real-time crash reports, unhandled exceptions, and performance traces directly from production client devices.

4. **External Services & Third-Party APIs:**
   - **Razorpay Payment Gateway:** Secure payment orchestration supporting UPI intent, credit/debit cards, and NetBanking with cryptographic signature verification.
   - **Google OAuth 2.0 Identity Services:** Federated authentication service allowing one-tap Google login.

---

### 16.3 High-Level Component Topology

```mermaid
flowchart TB
    subgraph Client ["Client Device (Android / iOS / Web)"]
        App["ShopNexa Flutter Application"]
        subgraph Sub_Client ["Client Internal Subsystems"]
            Cache["Local Cache\n(SharedPreferences & SecureStorage)"]
            UI_Engine["Impeller / Skia\nRendering Engine"]
        end
    end

    subgraph Gateways ["Networking & Security Boundary"]
        HTTPS["TLS 1.3 Encrypted Gateway"]
        Auth_Guard["GoRouter Redirect Guard\n(Role Verification)"]
    end

    subgraph Firebase_Cloud ["Google Firebase Cloud Platform"]
        Auth_Svr["Firebase Authentication\n(Token Issuance & Verification)"]
        Firestore_Cluster["Cloud Firestore Multi-Region Cluster\n(Database Collections)"]
        Storage_Buckets["Firebase Cloud Storage\n(Media Asset Buckets)"]
        FCM_Server["Firebase Cloud Messaging\n(APNs & FCM Gateways)"]
        Crash_Analytics["Firebase Crashlytics & Analytics"]
    end

    subgraph External_APIs ["External Integrations"]
        Razorpay_Gateway["Razorpay Payment Gateway"]
        Google_OAuth["Google Identity Services"]
    end

    App --> HTTPS
    HTTPS --> Auth_Guard
    Auth_Guard --> Auth_Svr
    Auth_Guard --> Firestore_Cluster
    Auth_Guard --> Storage_Buckets
    App -.-> FCM_Server
    App -.-> Crash_Analytics
    App --> Razorpay_Gateway
    App --> Google_OAuth
    App --> Cache
    App --> UI_Engine
```

---

## 17. Flutter Layered Architecture

ShopNexa is engineered using a **Feature-First Clean Layered Pattern**, ensuring high cohesion within individual commerce features and loose coupling across system domains:

```
lib/
 ├── core/          ── Cross-cutting foundations (Themes, Routes, Utils, Errors, Config)
 ├── data/          ── Pure Domain Models, Service Contracts, and Firebase Data Layer
 ├── features/      ── Independent Functional Modules (Auth, Products, Cart, Orders, Admin)
 └── shared/        ── Reusable Atom Widgets (ProductCard, StatusBadge, ShimmerLoader)
```

### 17.1 Layered Architecture & Data Flow Diagram

![Figure 4: Flutter Feature-First Clean Layered Architecture Diagram](assets/images/flutter_layered_architecture.jpg)
*Figure 4: Flutter Feature-First Clean Layered Pattern & Unidirectional Data Flow for ShopNexa (Presentation Layer, State Layer, Data & Service Layer, and Cloud & Backend Layer)*

---

### 17.2 Architectural Layer Responsibilities

1. **Presentation Layer (`features/*/presentation/` & `shared/widgets/`):**
   - Renders declarative Flutter widgets following Material 3 guidelines.
   - Dispatches user intent and gestures (`User Action`) to Riverpod providers.
   - Listens to immutable state updates via `ref.watch()` to rebuild only the widgets whose dependencies have changed.

2. **State Management Tier (`features/*/providers/` & Riverpod 2.x):**
   - Encapsulates business logic, form validation states, and active data collections using `StateNotifierProvider` and `StreamProvider`.
   - Generates immutable state snapshots (`CartState`, `AuthState`, `OrderState`) preventing direct mutation side-effects.
   - Listens to reactive real-time streams from the service layer and triggers localized widget repaints.

3. **Data & Service Layer (`data/services/` & `data/models/`):**
   - **Service Contracts:** Houses business logic handlers (`OrderService`, `ProductService`, `CartService`, `AuthService`, `StorageService`).
   - **Data Serialization:** Serializes and deserializes NoSQL Firestore maps into strongly typed, immutable Dart data models (`fromMap()` and `toMap()`).
   - **Repository Abstraction:** Shields the user interface from backend Firebase implementation details.

4. **Cloud & Backend Layer (Google Firebase Infrastructure):**
   - **Cloud Firestore:** Executes database mutations, reads, and multi-document atomic transactions.
   - **Firebase Authentication & Storage:** Provides authentication sessions and CDN-accelerated asset downloads.

---

### 17.3 Unidirectional Data Propagation Lifecycle

Every transaction in ShopNexa adheres to a strict unidirectional flow:

```mermaid
flowchart LR
    Screen["1. Screen / Presentation Widget"] -->|User Action / Gesture| Provider["2. Riverpod Provider (StateNotifier)"]
    Provider -->|Async Mutation Request| Service["3. Service Layer (e.g. OrderService)"]
    Service -->|Atomic Transaction Commit| Cloud["4. Cloud Firestore / Firebase"]
    Cloud -->|WebSocket Stream Snapshot| Service
    Service -->|Parsed Immutable Model| Provider
    Provider -->|State Change Event| Screen
```

---

## 18. Project Folder Structure

### 18.1 Directory Architecture & Hierarchy Diagram

![Figure 4B: Project Folder Structure & Directory Hierarchy Diagram](assets/images/project_folder_structure.jpg)
*Figure 4B: ShopNexa Project Directory Architecture & Folder Hierarchy (Root Configs, Assets Catalog, Core Foundations, 11 Domain Models, 8 Data Services, 12 Modular Features, and Shared Atoms)*

---

### 18.2 Complete Codebase Directory Tree

```
shopnexa/
│
├── .env                                # Development configuration & API keys (Gitignored)
├── .env.example                        # Template config showing required keys
├── .env.production                     # Production environment keys (Gitignored)
├── firestore.rules                     # Cloud Firestore enterprise security rules
├── storage.rules                       # Firebase Storage access control rules
├── pubspec.yaml                        # Project metadata, dependencies & asset definitions
│
├── assets/
│   ├── icons/                          # Application launcher & category vector icons
│   └── images/                         # Static placeholders & onboarding illustrations
│
└── lib/
    ├── main.dart                       # App entry point: load .env -> Firebase.init -> runApp
    ├── firebase_options.dart           # Dynamic options generated from AppEnv getters
    │
    ├── core/
    │   ├── config/
    │   │   └── app_env.dart            # Strongly typed accessors for all .env environment keys
    │   ├── constants/
    │   │   └── app_constants.dart      # Global business constants (Tax rate, Status strings)
    │   ├── errors/
    │   │   └── app_exception.dart      # Custom exception hierarchy (Auth, Network, Server)
    │   ├── routes/
    │   │   ├── app_router.dart         # GoRouter setup, redirect guards, and ShellRoute trees
    │   │   └── route_names.dart        # Immutable path string constants for every screen
    │   ├── services/
    │   │   └── local_storage_service.dart # SharedPreferences wrapper for UI preferences
    │   ├── theme/
    │   │   ├── app_colors.dart         # Curated Deep Violet & Amber palette definition
    │   │   ├── app_text_styles.dart    # GoogleFonts Poppins typography hierarchy
    │   │   └── app_theme.dart          # Light and Dark Material 3 theme data configurations
    │   └── utils/
    │       ├── formatters.dart         # Currency (₹), date, and order status text formatters
    │       └── validators.dart         # Form validation rules (Email, Password, Phone)
    │
    ├── data/
    │   ├── models/                     # Serializable entity models with fromMap/toMap/copyWith
    │   │   ├── address_model.dart      # Shipping address entity
    │   │   ├── banner_model.dart       # Promotional carousel banner entity
    │   │   ├── cart_item_model.dart    # Active cart product entity with variations
    │   │   ├── category_model.dart     # Product category classification entity
    │   │   ├── coupon_model.dart       # Discount voucher & discount calculation entity
    │   │   ├── notification_model.dart # In-app notification alert entity
    │   │   ├── order_model.dart        # Complete purchase order and order item entity
    │   │   ├── product_model.dart      # Comprehensive product specification entity
    │   │   ├── review_model.dart       # User review and rating entity
    │   │   ├── user_model.dart         # User profile and role attributes entity
    │   │   └── wishlist_item_model.dart# Saved wishlist reference entity
    │   └── services/                   # Cloud data manipulation & Firebase business services
    │       ├── auth_service.dart       # Firebase Auth, Google Sign-in & Profile creation
    │       ├── cart_service.dart       # Firestore subcollection cart management
    │       ├── customer_service.dart   # Admin customer inspection & account status toggle
    │       ├── firestore_services.dart # Category, Banner, Coupon & Review cloud handlers
    │       ├── order_service.dart      # Atomic checkout transactions & status lifecycle updates
    │       ├── product_service.dart    # Product query filters, stock queries & mutations
    │       ├── storage_service.dart    # Firebase Storage multipart upload with retries
    │       └── wishlist_service.dart   # Wishlist toggle & stream listeners
    │
    ├── features/                       # Independent modular feature packages
    │   ├── admin/                      # Complete Administrative Suite
    │   │   ├── banners/                # Banner management & image uploader
    │   │   ├── categories/             # Category management with drag reordering
    │   │   ├── coupons/                # Coupon creation with discount constraints
    │   │   ├── customers/              # User management & customer blocking controls
    │   │   ├── dashboard/              # Executive KPI cards & FL Chart sales graphs
    │   │   ├── orders/                 # Order pipeline management & tracking code assignment
    │   │   └── products/               # Product catalog management with multi-image forms
    │   ├── auth/                       # Splash, Onboarding, Login, Register, Forgot Password
    │   ├── cart/                       # CartScreen with dynamic calculations & coupon entry
    │   ├── categories/                 # Category browser & category-specific product listings
    │   ├── checkout/                   # 4-stage checkout flow: Address -> Delivery -> Pay -> Done
    │   ├── home/                       # HomeScreen with banners, flash sales & MainNavigation
    │   ├── orders/                     # Order history, detailed itemization & tracking stepper
    │   ├── products/                   # Product grid, product detail, size/color selectors
    │   ├── profile/                    # User profile, edit photo, address book & settings
    │   ├── reviews/                    # Verified buyer review submission with image picker
    │   ├── search/                     # Debounced search screen with query suggestions
    │   └── wishlist/                   # Real-time saved favorites screen
    │
    └── shared/                         # Cross-feature atomic UI components
        └── widgets/
            ├── app_error_widget.dart   # Standardized network/server error screen
            ├── empty_state_widget.dart # Engaging empty illustration widget
            ├── product_card.dart       # Adaptive product tile with discount chip & favorite icon
            ├── section_header.dart     # Section title with "View All" action handler
            └── status_badge.dart       # Colored chip indicating order/inventory status
```

---

## 19. UI/UX Design System & Theme

### 19.1 Color Palette
The ShopNexa design system is rooted in **Deep Violet** (`#4F46E5`) representing trust and prestige, paired with **Amber Gold** (`#F59E0B`) to highlight actions and commerce offers.

| Color Token | Hex Code | Purpose & Application |
|---|---|---|
| `primary` | `#4F46E5` | Primary buttons, active tabs, navigation headers |
| `primaryDark` | `#3730A3` | Header gradients and dark mode primary container |
| `secondary` | `#F59E0B` | Badges, call-to-action buttons, sale indicators |
| `backgroundLight` | `#F8FAFC` | Light mode window background |
| `backgroundDark` | `#0F172A` | Dark mode window background |
| `surfaceLight` | `#FFFFFF` | Light mode card and dialog surfaces |
| `surfaceDark` | `#1E293B` | Dark mode card and dialog surfaces |
| `textPrimary` | `#0F172A` | High emphasis light mode text |
| `textSecondary` | `#64748B` | Secondary hints, captions, subtitles |
| `success` | `#10B981` | Order confirmed, payment verified, in-stock chip |
| `error` | `#EF4444` | Out-of-stock warning, payment failure, form error |

### 19.2 Typography Hierarchy (Google Fonts: Poppins)
- **Display Large:** `Poppins 28px, FontWeight.w700` — Hero banner headings
- **Headline Medium:** `Poppins 20px, FontWeight.w600` — Section headers & Screen titles
- **Title Medium:** `Poppins 16px, FontWeight.w600` — Product card titles
- **Body Medium:** `Poppins 14px, FontWeight.w400` — Product descriptions & addresses
- **Label Small:** `Poppins 11px, FontWeight.w500` — Badges, discounts, timestamp captions

---

## 20. Screen-Wise Detailed Breakdown

### 20.1 User Application Screens Flow & Journey Architecture Diagram

![Figure 4C: User Application Screens Flow Diagram](assets/images/user_application_screens_flow.jpg)
*Figure 4C: ShopNexa 24 Mobile Screens User Flow & Journey Architecture (Phase 1: Auth & Onboarding, Phase 2: Catalog Discovery, Phase 3: Cart & Checkout Pipeline, Phase 4: Order Logistics & Profile Hub)*

---

### 20.2 Complete 24-Screen Navigation State Flow

```
[ User Application Screens Flow ]
  01. SplashScreen ────────────> Checks Auth Token & Onboarding flag
  02. OnboardingScreen ────────> 3-step feature introduction with page indicator
  03. LoginScreen ─────────────> Email/Pass + Google Sign-In options
  04. RegisterScreen ──────────> User account registration with validation
  05. ForgotPasswordScreen ────> Password recovery link dispatcher
  06. MainNavigationScreen ────> Persistent bottom navigation shell (Home, Cat, Wish, Profile)
  07. HomeScreen ──────────────> Banner carousel, Flash sales, Featured products
  08. CategoriesScreen ────────> Full category grid navigation
  09. CategoryProductsScreen ──> Filtered product listing by category
  10. ProductDetailScreen ─────> Image gallery, Color/Size chips, Stock info, Reviews
  11. SearchScreen ────────────> Debounced search input with dynamic results
  12. WishlistScreen ──────────> Reactive saved products collection
  13. CartScreen ──────────────> Cart items list, coupon input, subtotal breakdown
  14. CheckoutScreen ──────────> Address picker, delivery option, payment method
  15. AddressSelectionScreen ──> Address selection and management
  16. AddEditAddressScreen ────> Address creation form with validation
  17. OrderSuccessScreen ──────> Animated celebration screen with order summary
  18. MyOrdersScreen ──────────> Tabbed order list (Active, Delivered, Cancelled)
  19. OrderDetailScreen ───────> Detailed order items, invoice calculations, actions
  20. OrderTrackingScreen ─────> Visual vertical stepper of delivery milestones
  21. ProfileScreen ───────────> Account overview, quick links, dark mode toggle
  22. EditProfileScreen ───────> Name, phone, and profile photo upload
  23. NotificationsScreen ─────> Push notifications history
  24. AddReviewScreen ─────────> Star rating input with multi-photo camera/gallery upload
```

---

## 21. Navigation Flow & Deep Linking

ShopNexa uses **GoRouter 14.x** with declarative routing, an internal authentication redirect listener, and dual `ShellRoute` navigation trees:

### 21.1 Navigation & Deep Linking Flow Diagram

![Figure 5: Navigation Flow & Deep Linking Architecture Diagram](assets/images/navigation_flow_diagram.jpg)
*Figure 5: ShopNexa Navigation Flow & Deep Linking Architecture with GoRouter 14.x (Auth Redirect Guards, Customer ShellRoute with Persistent Bottom Nav, and Admin ShellRoute with Navigation Rail)*

---

### 21.2 GoRouter Architecture & Route Structure

1. **Authentication Guard & Redirection Engine:**
   - **`refreshListenable`:** Connects directly to the Riverpod `authStateProvider`. Any authentication state mutation automatically triggers re-evaluation of the route guard.
   - **Route Traversal Logic:**
     - `Unauthenticated` → Redirects any restricted route request (`/checkout`, `/profile`, `/admin/*`) to `/login`.
     - `First-time User` → Redirects launch to `/onboarding`.
     - `Authenticated Customer` (`role: 'user'`) → Grants access to `/home`, blocks `/admin/*` routes.
     - `Authenticated Admin` (`role: 'admin'`) → Permits direct routing to `/admin/dashboard`.

2. **Customer Navigation Tree (`MainNavigationScreen` ShellRoute):**
   - Implements an persistent bottom navigation bar retaining tab scroll positions:
     - **Tab 1:** `/home` (Banners, flash sales, featured collections)
     - **Tab 2:** `/categories` (Category grid & `/category-products`)
     - **Tab 3:** `/wishlist` (Reactive saved products)
     - **Tab 4:** `/profile` (User profile, order history, address book, settings)
   - **Sub-Routes (Pushed on Top):**
     - `/search` — Full-text debounced catalog discovery
     - `/product-detail` — Product presentation with color/size pickers
     - `/cart` — Dynamic shopping cart
     - `/checkout` — 4-stage checkout flow
     - `/order-tracking` — Live visual delivery timeline

3. **Admin Navigation Tree (`AdminShellScreen` ShellRoute):**
   - Utilizes an adaptive navigation rail/drawer for administrative controls:
     - `/admin/dashboard` — Executive store KPIs & revenue charts
     - `/admin/products` — Product inventory listing & `/admin/add-product`
     - `/admin/orders` — Order status pipeline & tracking assignments
     - `/admin/customers` — User directory & account moderation
     - `/admin/coupons` — Promotional discount creation
     - `/admin/banners` — Carousel hero banner management

4. **Deep Linking Protocol & Custom Schemes:**
   - Configured with custom URI scheme `shopnexa://` and universal App Links (`https://shopnexa.com/`):
     - `shopnexa://detail/{productId}` → Opens target product directly
     - `shopnexa://tracking/{orderId}` → Opens live order delivery stepper
     - `shopnexa://category/{categoryId}` → Opens category product feed

---

### 21.3 Route Hierarchy Flowchart

```mermaid
flowchart TD
    Start([App Launch]) --> Splash["/ (Splash)"]
    Splash -->|First Run| Onboard["/onboarding"]
    Splash -->|Not Authenticated| Login["/login"]
    Splash -->|Authenticated as User| Home["/home"]
    Splash -->|Authenticated as Admin| AdminDash["/admin/dashboard"]

    Onboard --> Login
    Login --> Register["/register"]
    Login --> Forgot["/forgot-password"]
    Login -->|Success User| Home
    Login -->|Success Admin| AdminDash

    subgraph UserShell ["User MainNavigation Shell"]
        Home <--> Cats["/categories"]
        Home <--> Wish["/wishlist"]
        Home <--> Profile["/profile"]
    end

    Home --> Search["/search"]
    Home --> Detail["/product-detail"]
    Cats --> CatProds["/category-products"] --> Detail
    Detail --> Cart["/cart"]
    Cart --> Checkout["/checkout"]
    Checkout --> AddrSel["/address-selection"] --> AddAddr["/add-address"]
    Checkout --> OrderDone["/order-success"]
    Profile --> Orders["/my-orders"] --> OrderDetail["/order-detail"] --> Tracking["/order-tracking"]
    Profile --> AddrList["/my-addresses"]
```

---

## 22. Database Design Strategy

ShopNexa leverages **Cloud Firestore**, a scalable NoSQL document database:
- **Root Collections:** For high-volume global entities (`users`, `products`, `categories`, `orders`, `coupons`, `banners`, `reviews`).
- **User Subcollections:** For user-specific, private sub-entities (`users/{uid}/cart`, `users/{uid}/wishlist`, `users/{uid}/addresses`, `users/{uid}/notifications`).
- **Denormalization Strategy:** In e-commerce, order history must preserve the price, product name, and snapshot at the moment of purchase, regardless of future price changes. Thus, `orders.items` stores an array of denormalized `CartItemModel` maps.

---

## 23. Entity-Relationship (ER) Diagram

ShopNexa's data schema connects 11 relational entities across root collections and authenticated user subcollections:

### 23.1 Entity-Relationship Blueprint

![Figure 6: Entity-Relationship Diagram](assets/images/entity_relationship_diagram.jpg)
*Figure 6: ShopNexa E-Commerce Platform — Comprehensive Entity-Relationship (ER) Diagram (Users, Products, Variants, Categories, Orders, Order Items, Cart Items, Wishlist, Addresses, Reviews, Coupons, Banners, and Notifications)*

---

### 23.2 Complete Entity Dictionary & Field Specifications

Every entity matches the project's domain models under `lib/data/models/`:

| Entity | Collection Path | Keys | Key Attributes & Real Model Fields |
|---|---|---|---|
| **Users** | `/users/{uid}` | **PK:** `uid` | `fullName`, `email`, `phone`, `profileImage`, `role` (`'customer'`/`'admin'`), `isActive`, `fcmToken`, `createdAt`, `updatedAt` |
| **Products** | `/products/{id}` | **PK:** `id`<br>**FK:** `categoryId` | `name`, `description`, `categoryId`, `categoryName`, `subcategoryId`, `brand`, `sku`, `price`, `discountPrice`, `stock`, `minStock`, `images`, `colors`, `sizes`, `specifications`, `rating`, `reviewCount`, `isFeatured`, `isBestSeller`, `isNewArrival`, `isFlashSale`, `isActive`, `searchKeywords`, `createdAt`, `updatedAt` |
| **Product Variants** | Embedded in `/products/{id}.variants` | **PK:** `id` | `name`, `price`, `stock`, `sku` |
| **Categories** | `/categories/{id}` | **PK:** `id` | `name`, `description`, `image`, `icon`, `isActive`, `isFeatured`, `order`, `subcategories` |
| **Orders** | `/orders/{id}` | **PK:** `id`<br>**FK:** `userId` | `userId`, `userEmail`, `userName`, `subtotal`, `discount`, `couponDiscount`, `couponCode`, `tax`, `deliveryCharge`, `totalAmount`, `paymentMethod`, `paymentStatus`, `paymentId`, `transactionId`, `orderStatus`, `estimatedDelivery`, `trackingNumber`, `courierName`, `cancellationReason`, `statusHistory`, `createdAt`, `updatedAt` |
| **Order Items** | Embedded in `/orders/{id}.items` | **FK:** `productId`, `orderId` | `productId`, `productName`, `productImage`, `price`, `originalPrice`, `quantity`, `selectedSize`, `selectedColor`, `variantId`, `categoryId`, `isReviewed` |
| **Cart Items** | `/users/{uid}/cart/{id}` | **PK:** `id`<br>**FK:** `userId`, `productId` | `productId`, `name`, `image`, `price`, `originalPrice`, `quantity`, `selectedColor`, `selectedSize`, `stock`, `maxStock`, `categoryId` |
| **Addresses** | `/users/{uid}/addresses/{id}` | **PK:** `id`<br>**FK:** `userId` | `userId`, `name`, `phone`, `line1`, `line2`, `city`, `state`, `pincode`, `country`, `isDefault`, `type` (`'home'`/`'work'`/`'other'`) |
| **Wishlist Items**| `/users/{uid}/wishlist/{id}` | **PK:** `id`<br>**FK:** `userId`, `productId` | `productId`, `priceWhenAdded`, `addedAt` |
| **Reviews** | `/reviews/{id}` | **PK:** `id`<br>**FK:** `productId`, `userId`, `orderId` | `productId`, `orderId`, `userId`, `userName`, `userAvatar`, `rating` (1–5), `title`, `review`, `images`, `isVerifiedPurchase`, `isApproved`, `helpfulVotes`, `createdAt` |
| **Coupons** | `/coupons/{id}` | **PK:** `id` | `code`, `description`, `discountType` (`'percentage'`/`'flat'`), `discountValue`, `minOrderAmount`, `maxDiscount`, `usageLimit`, `usedCount`, `expiryDate`, `isActive`, `isFirstOrderOnly` |
| **Banners** | `/banners/{id}` | **PK:** `id` | `title`, `description`, `imageUrl`, `actionType`, `actionValue`, `categoryId`, `productId`, `externalUrl`, `isActive`, `order`, `startDate`, `endDate` |
| **Notifications**| `/users/{uid}/notifications/{id}` | **PK:** `id`<br>**FK:** `userId` | `userId`, `title`, `body`, `type`, `payload`, `imageUrl`, `isRead`, `createdAt` |

---

### 23.3 Database Relational Structure & Cardinality

```mermaid
erDiagram
    USERS ||--o{ ADDRESSES : "maintains (1:N)"
    USERS ||--o{ CART_ITEMS : "has in cart (1:N)"
    USERS ||--o{ WISHLIST_ITEMS : "saves (1:N)"
    USERS ||--o{ ORDERS : "places (1:N)"
    USERS ||--o{ REVIEWS : "writes (1:N)"
    USERS ||--o{ NOTIFICATIONS : "receives (1:N)"

    CATEGORIES ||--o{ PRODUCTS : "classifies (1:N)"
    PRODUCTS ||--o{ PRODUCT_VARIANTS : "has variants (1:N)"
    PRODUCTS ||--o{ REVIEWS : "receives (1:N)"
    ORDERS ||--|{ ORDER_ITEMS : "contains (1:N)"
    PRODUCTS ||--o{ ORDER_ITEMS : "referenced in (1:N)"
    PRODUCTS ||--o{ CART_ITEMS : "referenced in (1:N)"
    PRODUCTS ||--o{ WISHLIST_ITEMS : "referenced in (1:N)"

    USERS {
        string uid PK
        string fullName
        string email
        string phone
        string profileImage
        string role
        boolean isActive
        timestamp createdAt
    }

    ADDRESSES {
        string id PK
        string userId FK
        string name
        string phone
        string line1
        string city
        string state
        string pincode
        boolean isDefault
    }

    PRODUCTS {
        string id PK
        string name
        string brand
        string categoryId FK
        double price
        double discountPrice
        int stock
        int minStock
        array images
        double rating
        int reviewCount
        boolean isActive
    }

    ORDERS {
        string id PK
        string userId FK
        string userName
        string userEmail
        double subtotal
        double tax
        double deliveryCharge
        double discount
        double totalAmount
        string orderStatus
        string paymentMethod
        string paymentStatus
        string trackingNumber
        timestamp createdAt
    }

    ORDER_ITEMS {
        string productId FK
        string orderId FK
        string productName
        double price
        int quantity
        string selectedSize
        string selectedColor
    }

    CART_ITEMS {
        string id PK
        string userId FK
        string productId FK
        string name
        double price
        int quantity
    }

    WISHLIST_ITEMS {
        string id PK
        string userId FK
        string productId FK
        timestamp addedAt
    }

    COUPONS {
        string id PK
        string code
        string discountType
        double discountValue
        double minOrderAmount
        int usageLimit
        int usedCount
        timestamp expiryDate
        boolean isActive
    }

    REVIEWS {
        string id PK
        string productId FK
        string userId FK
        double rating
        string review
        array images
        boolean isApproved
        timestamp createdAt
    }

    BANNERS {
        string id PK
        string title
        string imageUrl
        string actionUrl
        int order
        boolean isActive
    }

    NOTIFICATIONS {
        string id PK
        string userId FK
        string title
        string body
        boolean isRead
        timestamp createdAt
    }
```

---

## 24. Database Collections & Schema Definitions

### 24.1 Collection: `users`
- **Document ID:** `uid` (Firebase Auth UID)

| Field Name | Data Type | Nullable | Description & Constraints |
|---|---|---|---|
| `uid` | `String` | No | Primary Unique Firebase Auth identifier |
| `fullName` | `String` | No | Full display name of the customer |
| `email` | `String` | No | Unique registered email address |
| `phone` | `String` | Yes | Contact phone number for delivery updates |
| `profileImage`| `String` | Yes | Download URL pointing to Firebase Storage asset |
| `role` | `String` | No | Access role: `'user'` or `'admin'` (Default: `'user'`) |
| `isBlocked` | `Boolean` | No | Status flag for blocking malicious users (Default: `false`) |
| `createdAt` | `Timestamp`| No | Server timestamp of account registration |

### 24.2 Collection: `products`
- **Document ID:** Auto-generated UUID / Firestore ID

| Field Name | Data Type | Nullable | Description & Constraints |
|---|---|---|---|
| `id` | `String` | No | Unique product ID |
| `name` | `String` | No | Title of the merchandise item |
| `description` | `String` | No | Markdown/HTML detailed product specification |
| `brand` | `String` | No | Manufacturer or brand label |
| `categoryId` | `String` | No | Foreign Key reference to `categories.id` |
| `price` | `Double` | No | Standard Maximum Retail Price (MRP) |
| `discountPrice`| `Double`| Yes | Special offer price (if on sale) |
| `stock` | `Integer` | No | Available units in inventory |
| `images` | `List<String>` | No | List of Firebase Storage image download URLs |
| `colors` | `List<String>` | Yes | Array of supported color hex codes or names |
| `sizes` | `List<String>` | Yes | Array of size labels (`'S'`, `'M'`, `'L'`, `'XL'`) |
| `isActive` | `Boolean` | No | Visibility switch in customer listings |
| `isFeatured` | `Boolean` | No | Display in home featured carousel |
| `isFlashSale` | `Boolean` | No | Display in home flash sale ticker |
| `rating` | `Double` | No | Aggregated mean customer review score (0.0–5.0) |
| `reviewCount` | `Integer` | No | Total number of approved reviews |

### 24.3 Collection: `orders`
- **Document ID:** Formatted Order ID (e.g. `ORD-UUID`)

| Field Name | Data Type | Nullable | Description & Constraints |
|---|---|---|---|
| `id` | `String` | No | Unique order tracking identifier |
| `userId` | `String` | No | Foreign Key reference to `users.uid` |
| `userName` | `String` | No | Recipient name at purchase time |
| `userEmail` | `String` | No | Recipient email for order receipts |
| `items` | `List<Map>` | No | Serialized list of purchased `CartItem` snapshots |
| `subtotal` | `Double` | No | Total sum of product base prices |
| `tax` | `Double` | No | Applied Goods and Services Tax (GST 18%) |
| `deliveryCharge`| `Double`| No | Shipping fee applied (₹0 if over threshold) |
| `discount` | `Double` | No | Price cut from applied promotional coupon |
| `totalAmount` | `Double` | No | Final payable amount: `(subtotal - discount) + tax + shipping` |
| `orderStatus` | `String` | No | `'pending'`, `'confirmed'`, `'packed'`, `'shipped'`, `'out_for_delivery'`, `'delivered'`, `'cancelled'` |
| `paymentMethod`| `String` | No | `'cod'`, `'upi'`, `'card'`, `'razorpay'` |
| `paymentStatus`| `String` | No | `'pending'`, `'paid'`, `'failed'`, `'refunded'` |
| `shippingAddress`| `Map` | No | Serialized snapshot of delivery address |
| `trackingNumber`| `String` | Yes | Courier/shipping partner consignment number |
| `createdAt` | `Timestamp`| No | Server timestamp of checkout completion |

---

## 25. Data Service Layer & API Specifications

Because ShopNexa uses Firebase's real-time engine, service operations act as reactive client-side SDK APIs.

### 25.1 Product Service (`ProductService`)
```dart
// Stream all active products for customer home and listings
Stream<List<ProductModel>> streamActiveProducts();

// Stream products filtered by category
Stream<List<ProductModel>> streamProductsByCategory(String categoryId);

// Query products with instant debounced search title matching
Future<List<ProductModel>> searchProducts(String query);

// Mutation: Add or update a product (Admin only)
Future<void> saveProduct(ProductModel product);

// Mutation: Remove product from database
Future<void> deleteProduct(String productId);
```

### 25.2 Order Service (`OrderService`) — Atomic Checkout Transaction
```dart
Future<String> placeOrder({
  required String userId,
  required List<CartItemModel> items,
  required AddressModel shippingAddress,
  required String paymentMethod,
  required String? couponCode,
}) async {
  // Executes inside Firestore.runTransaction
  // 1. Validates that current product.stock >= item.quantity
  // 2. Decrements product.stock atomically
  // 3. Increments coupon.usedCount if coupon was applied
  // 4. Writes order document into /orders/{orderId}
  // 5. Clears user cart subcollection /users/{uid}/cart
}
```

---

## 26. Authentication & Session Management

### 26.1 Architecture & Process Flow Diagram

![Figure 7: Authentication and Session Management Architecture](assets/images/auth_session_architecture.jpg)
*Figure 7: E-Commerce Mobile App Authentication & Session Management Architecture (Flutter Login Screen, Riverpod authNotifierProvider, Firebase Auth, Cloud Firestore, FlutterSecureStorage & GoRouter Redirection Guard)*

---

### 26.2 Authentication Architecture Breakdown

ShopNexa implements a multi-provider, token-based authentication and persistent session management architecture:

1. **Presentation Layer (Flutter UI):**
   - **`LoginScreen` & `RegisterScreen`:** Provides user input validation for standard Email & Password as well as 1-tap Google Sign-In with OAuth 2.0.
   - Triggers methods on `authNotifierProvider` and reacts to state transitions (`AuthInitial`, `AuthLoading`, `AuthAuthenticated`, `AuthError`).

2. **State Management & Session Orchestration (Riverpod 2.x):**
   - **`authNotifierProvider` (`StateNotifierProvider<AuthNotifier, AuthState>`):** Holds global user state.
   - Listens to Firebase Auth's `authStateChanges()` stream to handle automatic session restoration across application cold starts.

3. **Cloud Authentication & Database Layer (Firebase Platform):**
   - **Firebase Authentication:** Handles password hashing, credential verification, and issues signed JSON Web Tokens (ID Token & Refresh Token).
   - **Cloud Firestore (`/users/{uid}`):** Fetches the customer's persisted document to determine user roles (`'user'` or `'admin'`) and account status (`isBlocked: false`).

4. **Cryptographic Token Storage & Navigation Guard:**
   - **`FlutterSecureStorage`:** Persists JWT access tokens into Android KeyStore / iOS Keychain with hardware-backed AES-256 encryption.
   - **`GoRouter Redirection Guard`:** Inspects user authentication status and assigned role, automatically routing to `/home` for standard retail users or `/admin/dashboard` for store managers.

---

### 26.3 Detailed Sequence of Execution

```mermaid
sequenceDiagram
    autonumber
    actor User as Customer / Admin
    participant UI as LoginScreen
    participant Riverpod as authNotifierProvider
    participant AuthSvc as AuthService
    participant FB as Firebase Auth
    participant FS as Cloud Firestore
    participant Storage as FlutterSecureStorage
    participant Router as GoRouter Guard

    User->>UI: Enter Email & Password or Tap Google Sign-In
    UI->>Riverpod: signInWithEmail(email, password)
    Riverpod->>AuthSvc: signIn(email, password)
    AuthSvc->>FB: signInWithEmailAndPassword()
    FB-->>AuthSvc: UserCredential (returns JWT token & UID)
    AuthSvc->>FS: getDocument(/users/{uid})
    FS-->>AuthSvc: UserModel (role: 'user' | 'admin', isBlocked: false)
    AuthSvc->>Storage: write(key: 'auth_token', value: jwtToken)
    AuthSvc-->>Riverpod: Yield AuthSuccess(UserModel)
    Riverpod-->>UI: State updated to Authenticated
    UI->>Router: Route state evaluated
    alt Role == 'admin'
        Router-->>User: Navigate to /admin/dashboard
    else Role == 'user'
        Router-->>User: Navigate to /home
    end
```

---

## 27. Authorization & Role-Based Access Control

### 27.1 Route Guards (`AppRouter`)
Navigation is protected by an authorization guard in `lib/core/routes/app_router.dart`:
- If an unauthenticated user attempts to reach `/checkout`, `/profile`, `/my-orders`, or `/admin/*`, they are redirected to `/login`.
- If an authenticated non-admin user attempts to navigate to any `/admin/*` route, the router redirects them back to `/home`.

### 27.2 Firestore Cloud Security Rules (`firestore.rules`)
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Helper function: Check if requester is logged in
    function isAuthenticated() {
      return request.auth != null;
    }
    
    // Helper function: Check if requester is an administrator
    function isAdmin() {
      return isAuthenticated() && 
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }

    // Products: Anyone can read, only admin can write
    match /products/{productId} {
      allow read: if true;
      allow write: if isAdmin();
    }

    // Orders: Users can read their own orders; Admin can read and update all
    match /orders/{orderId} {
      allow create: if isAuthenticated();
      allow read: if isAuthenticated() && (resource.data.userId == request.auth.uid || isAdmin());
      allow update, delete: if isAdmin();
    }

    // User Private Subcollections (Cart, Wishlist, Addresses)
    match /users/{userId}/{document=**} {
      allow read, write: if isAuthenticated() && request.auth.uid == userId;
    }
  }
}
```

---

## 28. Product Catalog & Search Module

The product catalog module provides:
1. **Dynamic Filter Bar:** Filter by Brand, Price Range (Slider), Rating (4+ stars), and Stock Availability.
2. **Sort Options:** Price: Low to High, Price: High to Low, Customer Rating, and Newest Arrivals.
3. **Debounced Search:** Integrates the `debounce_throttle` library with a 350ms window. This buffers keystrokes so queries fire only after the user stops typing, preventing excessive database reads.

---

## 29. Shopping Cart Module

### 29.1 Architecture & Process Flow Diagram

![Figure 8: Shopping Cart Module Architecture and Process Flow](assets/images/cart_module_architecture.jpg)
*Figure 8: E-Commerce Shopping Cart Architecture & Process Flow Diagram (Flutter UI, Riverpod StateNotifier, Cloud Firestore, Inventory Stock Verification & Dynamic Pricing Engine)*

---

### 29.2 Shopping Cart Architecture Breakdown

The Shopping Cart module in ShopNexa is architected across three decoupled tiers ensuring sub-second response times, optimistic UI updates, and atomic transactional integrity:

1. **Flutter UI Layer (Presentation):**
   - **`CartScreen` & `ProductDetailScreen`:** Captures user actions (`Add to Cart`, `Increase/Decrease Quantity`, `Remove Item`, `Apply Promo Code`).
   - **`CartIcon` Widget:** Reactive badge displaying current cart item count across navigation headers.
   - **Optimistic State Rendering:** UI displays quantity changes immediately while asynchronous database persistence happens in the background.

2. **State Management Tier (Riverpod 2.x):**
   - **`CartStateNotifierProvider` (`cartProvider`):** Listens to Firestore snapshots and manages mutable local states (`CartState`).
   - Emits state updates containing full invoice breakdown: `List<CartItemModel>`, `subtotal`, `tax` (18% GST), `shippingFee`, `discount`, and `totalAmount`.
   - Re-renders `CartScreen`, badge counters, and bottom checkout action bars without unnecessary full-tree widget rebuilds.

3. **Backend Cloud & Micro-Services:**
   - **Cloud Firestore Subcollection (`/users/{uid}/cart/{itemId}`):** Stores active cart items scoped to each authenticated customer, enabling seamless multi-device synchronization.
   - **Inventory Service:** Checks real-time stock availability in the `/products/{productId}` collection to ensure items cannot be added beyond available inventory.
   - **Dynamic Pricing Engine:** 
     - Computes `Subtotal = Σ (item.price * item.quantity)`
     - Evaluates Free Shipping Threshold (Free delivery when Subtotal ≥ ₹999)
     - Applies GST Tax rate (`DEFAULT_TAX_RATE = 18.0%`) on taxable subtotal
     - Verifies and deducts active Promotional Coupon discounts

---

### 29.3 Detailed Sequence of Execution

```mermaid
sequenceDiagram
    autonumber
    actor User as Mobile User
    participant UI as Flutter CartScreen
    participant Riverpod as CartStateNotifierProvider
    participant Svc as CartService
    participant Inv as Inventory Check
    participant FS as Cloud Firestore (/users/uid/cart)
    participant Engine as Pricing Engine

    User->>UI: Tap "Add to Cart" / Change Quantity
    UI->>Riverpod: CartController.addItem(productId, selectedColor, selectedSize)
    Riverpod->>Inv: Validate current available stock
    alt Out of Stock / Exceeds Inventory
        Inv-->>Riverpod: Stock Insufficient
        Riverpod-->>UI: Trigger Error Snackbar ("Requested quantity exceeds stock")
    else Stock Available
        Inv-->>Riverpod: Stock Verified
        Riverpod->>FS: CartService.setCartItem(userId, cartItem)
        FS-->>Riverpod: Real-time Stream Snapshot Emitted (.snapshots())
        Riverpod->>Engine: Calculate: Subtotal, 18% GST, Shipping, Coupon Discount
        Engine-->>Riverpod: Computed Invoice Summary
        Riverpod-->>UI: Update CartState & Rebuild UI with Animated Transition
    end
```

---

### 29.4 Process Decision Flowchart

```mermaid
flowchart TD
    User([User taps 'Add to Cart']) --> CheckStock{Is Stock > 0?}
    CheckStock -- No --> ErrorToast[Show 'Out of Stock' Snackbar]
    CheckStock -- Yes --> InCart{Already in Cart?}
    InCart -- Yes --> IncQuantity[Increment Quantity in /users/uid/cart]
    InCart -- No --> AddNewItem[Create CartItem with selected Color & Size]
    IncQuantity --> StreamUpdate[Firestore emits new Snapshot]
    AddNewItem --> StreamUpdate
    StreamUpdate --> RecalcTotal[Dynamic Pricing Engine: Subtotal + Tax + Delivery - Coupon]
    RecalcTotal --> UIRebuild[Cart Badge & Cart Screen update instantly]
```

---

## 30. Wishlist Module

- Persisted under `/users/{uid}/wishlist/{productId}`.
- Allows immediate one-tap toggling directly from `ProductCard` widgets on the home screen, search screen, and product detail screens.
- Synchronized across all devices logged into the user's account.

---

## 31. Multi-Step Checkout Module

The checkout flow is segmented into four sequential stages to minimize cart abandonment:

```
[ Step 1: Address Selection ] 
       │ ──> Select active shipping address or create a new delivery location
       ▼
[ Step 2: Order Item & Coupon Review ] 
       │ ──> Enter discount coupon code (validated against minOrderAmount & expiryDate)
       ▼
[ Step 3: Payment Method Selection ] 
       │ ──> Select Cash on Delivery (COD), UPI Intent, Debit/Credit Card, or Razorpay
       ▼
[ Step 4: Final Confirmation & Atomic Order Placement ] 
       │ ──> Executes OrderService.placeOrder() transaction and navigates to OrderSuccessScreen
```

---

## 32. Payment Integration Module

### 32.1 Architecture & Payment Gateway Processing Diagram

![Figure 9: Payment Gateway Integration Architecture Diagram](assets/images/payment_integration_diagram.jpg)
*Figure 9: ShopNexa Payment Gateway Integration Architecture (Dual Flow: Cash on Delivery Direct Commit vs. Razorpay Native Checkout Sheet with Event Listeners & Atomic Order Commit)*

---

### 32.2 Supported Gateways & Technical Specifications

ShopNexa supports both offline and online electronic payment mechanisms with end-to-end status tracking:

1. **Cash on Delivery (COD):**
   - **Trigger:** Selected on `CheckoutScreen` when the customer chooses cash payment upon arrival.
   - **Transaction Handling:** Calls `OrderService.placeOrder()` without external gateway delays.
   - **Status Configuration:** Initializes with `paymentMethod = 'cod'` and `paymentStatus = 'pending'`.
   - **Fulfillment Transition:** Status is transitioned to `paid` by delivery agents upon physical package handover.

2. **Razorpay Payment Gateway:**
   - **Configuration:** Reads public API keys dynamically from environment configuration (`AppEnv.razorpayKeyId`).
   - **Sheet Orchestration:** Launches the native Android/iOS Razorpay checkout sheet pre-populated with customer metadata (Full Name, Email, Phone Number) and computed payable total in paise (`₹1 = 100 paise`).
   - **Multi-Rail Support:** Supports Unified Payments Interface (UPI Intent/Collect), Debit/Credit Cards (Visa, MasterCard, RuPay), NetBanking (50+ banks), and Digital Wallets.
   - **Event-Driven Stream Listeners:**
     - `PAYMENT_SUCCESS`: Captures `razorpay_payment_id`, `razorpay_order_id`, and `razorpay_signature`. Executes atomic Firestore order commitment with `paymentStatus = 'paid'` and navigates to `OrderSuccessScreen`.
     - `PAYMENT_ERROR`: Intercepts declined cards or network timeouts, displays localized error feedback, and retains the active cart so the customer can retry without re-adding items.
     - `EXTERNAL_WALLET`: Routes payments to third-party wallet providers (Paytm, Mobikwik, PhonePe).

---

### 32.3 Payment Gateway Sequence Execution

```mermaid
sequenceDiagram
    autonumber
    actor Customer as Retail Customer
    participant UI as CheckoutScreen
    participant RZ as Razorpay SDK
    participant Gateway as Razorpay Banking Server
    participant Svc as OrderService
    participant Cloud as Cloud Firestore

    Customer->>UI: Select Payment Method & Tap "Pay Now"
    alt Payment Method is COD
        UI->>Svc: placeOrder(paymentMethod: 'cod', paymentStatus: 'pending')
        Svc->>Cloud: Execute Atomic runTransaction
        Cloud-->>UI: Order Persisted (ID: ORD-xxxx)
        UI->>Customer: Navigate to OrderSuccessScreen
    else Payment Method is Razorpay
        UI->>RZ: open(options: {key, amount, currency: 'INR', prefill})
        RZ-->>Customer: Display Native Payment Sheet (UPI / Card / NetBanking)
        Customer->>Gateway: Authorize Payment via UPI PIN or OTP
        alt Payment Authorized
            Gateway-->>RZ: Success (returns razorpay_payment_id)
            RZ-->>UI: onPaymentSuccess(PaymentSuccessResponse)
            UI->>Svc: placeOrder(paymentMethod: 'razorpay', paymentStatus: 'paid', paymentId)
            Svc->>Cloud: Atomic Transaction Commit (Deduct stock + Write order)
            Cloud-->>UI: Order Persisted with Receipt
            UI->>Customer: Navigate to OrderSuccessScreen
        else Payment Declined / Cancelled
            Gateway-->>RZ: Error (Code: BAD_REQUEST / USER_CANCELLED)
            RZ-->>UI: onPaymentError(PaymentFailureResponse)
            UI->>Customer: Show Warning Snackbar ("Payment Failed. Please retry.")
        end
    end
```

---

## 33. Order Management & Live Tracking Module

ShopNexa incorporates an event-driven order processing state machine coupled with a visual real-time delivery tracking stepper:

### 33.1 Architecture & Order Lifecycle State Machine Diagram

![Figure 10: Order Lifecycle State Machine and Live Tracking Diagram](assets/images/order_lifecycle_tracking.jpg)
*Figure 10: ShopNexa Order Management & Live Tracking Architecture (7-Stage Order Lifecycle: Pending → Confirmed → Packed → Shipped → Out for Delivery → Delivered, with Cancellation/Return Branches and Mobile Stepper UI)*

---

### 33.2 Status Milestone Definitions & State Transitions

The lifecycle transitions sequentially through verified fulfillment stages:

| Milestone Index | Status Key | Trigger Event | System Actions & Customer Alerts |
|---|---|---|---|
| **1** | `pending` | Customer places order | Stock atomically decremented via Firestore transaction; order persisted with `paymentStatus`. |
| **2** | `confirmed` | Payment approved or COD accepted | Inventory allocation finalized; receipt generated; push alert sent via FCM. |
| **3** | `packed` | Warehouse finishes parcel prep | Order items verified against invoice; packaging label printed; state marked `packed`. |
| **4** | `shipped` | Handover to logistics courier | Consignment tracking number (`trackingNumber`) and courier partner assigned (`courierName`). |
| **5** | `out_for_delivery` | Arrival at customer's local hub | Delivery agent assigned; final leg dispatched; customer alerted with estimated delivery time. |
| **6** | `delivered` | Successful package handover | `paymentStatus` marked `paid` (if COD); customer account unlocked to submit verified reviews. |
| **Branch** | `cancelled` | Customer cancels or inventory out | Stock restored to catalog inventory; refund triggered (if paid electronically). |
| **Branch** | `returned` | Delivery failed or customer rejected | Package returned to fulfillment center; return reasoning recorded in `returnReason`. |

---

### 33.3 Mobile Live Tracking Stepper Interface

The `OrderTrackingScreen` visualizes this lifecycle using an animated vertical stepper:
- **Active State Node:** Displays pulsing glowing indicator with current status title.
- **Completed Nodes:** Display solid green checkmark badges with timestamp formatting (`dd MMM yyyy, hh:mm a`).
- **Upcoming Nodes:** Muted grey nodes indicating remaining steps.
- **Courier & Shipment Card:** Shows courier logo, tracking ID with 1-tap clipboard copy, and direct telephone call action to support.

---

### 33.4 Order State Machine Diagram

```mermaid
stateDiagram-v2
    [*] --> pending: Customer places order
    pending --> confirmed: Admin / System confirms order
    pending --> cancelled: Cancelled by user or out of stock
    confirmed --> packed: Warehouse marks items packed
    packed --> shipped: Courier partner picks up package
    shipped --> out_for_delivery: Local distribution hub dispatched
    out_for_delivery --> delivered: Package delivered to customer
    shipped --> returned: Delivery failed / Customer rejected
    delivered --> [*]
    cancelled --> [*]
    returned --> [*]
```

---

## 34. Customer Reviews & Ratings Module

1. **Verified Purchases Only:** Only accounts with an order in `delivered` status containing the target product ID can submit reviews.
2. **Review Elements:**
   - 1 to 5 Star Rating (`flutter_rating_bar`).
   - Detailed text feedback.
   - Up to 3 user-uploaded photo attachments via `image_picker` and `storage_service.dart`.
3. **Moderation Queue:** Reviews have an `isApproved` flag. Administrators can approve or reject reviews from the Admin Review Management panel.

---

## 35. Push Notifications Module

Built with **Firebase Cloud Messaging (FCM)** and `flutter_local_notifications`:
- **Foreground Notifications:** Formatted as heads-up notification banners with custom sound.
- **Background & Terminated State Notifications:** Handled by `@pragma('vm:entry-point') firebaseMessagingBackgroundHandler`.
- **Automated Lifecycle Triggers:**
  - Order status change (`packed`, `shipped`, `delivered`).
  - Promotional discount coupon broadcasts.
  - Flash sale alerts.

---

## 36. End-to-End Business Flow

ShopNexa executes an integrated 6-phase business and technological journey connecting customer interaction, cloud data persistence, and delivery fulfillment:

### 36.1 End-to-End Commerce Process Diagram

![Figure 11: End-to-End Business Flow Diagram](assets/images/end_to_end_business_flow.jpg)
*Figure 11: ShopNexa E-Commerce Platform — End-to-End Business Flow Diagram (Phase 1: Launch & Authentication, Phase 2: Product Discovery & Selection, Phase 3: Cart & Discount Evaluation, Phase 4: Multi-Step Checkout & Payment, Phase 5: Order Fulfillment & Atomic Persistence, and Phase 6: Post-Purchase Tracking & Feedback)*

---

### 36.2 Six-Phase Commerce Workflow Breakdown

1. **Phase 1: App Launch & Identity Authentication:**
   - App initializes environment variables from `.env` and connects to Firebase.
   - Evaluates onboarding status; if unauthenticated, launches `LoginScreen`.
   - Supports Email/Password validation and 1-tap Google Sign-In with cryptographic token persistence in `FlutterSecureStorage`.

2. **Phase 2: Product Discovery & Catalog Exploration:**
   - `HomeScreen` loads real-time promotional carousels, flash sales, and featured grids.
   - User navigates through category taxonomies or triggers the 350ms debounced full-text search.
   - User opens `ProductDetailScreen`, inspects multi-angle image galleries, selects custom color swatches and size options (`S`, `M`, `L`, `XL`), and verifies stock availability.

3. **Phase 3: Shopping Cart & Discount Evaluation:**
   - Item is added to `/users/{uid}/cart` subcollection with optimistic UI badge count updates.
   - Pricing Engine calculates subtotal, checks for free shipping eligibility (≥ ₹999), and applies 18% GST tax rate.
   - Promotional vouchers are validated against expiry date, minimum spend, and single-use limits via the coupon engine.

4. **Phase 4: Multi-Step Checkout & Payment Orchestration:**
   - User selects default delivery address or enters a new shipping location with pin-code verification.
   - User chooses between Cash on Delivery (COD) and Razorpay Gateway (UPI, Credit/Debit cards, NetBanking).
   - If electronic payment is selected, Razorpay native SDK processes the transaction and returns a cryptographically signed payment ID.

5. **Phase 5: Atomic Order Persistence & Fulfillment:**
   - `OrderService` initiates a Cloud Firestore atomic transaction (`runTransaction`):
     - Validates current product inventory.
     - Decrements catalog stock count.
     - Creates order record under `/orders/{orderId}`.
     - Clears user active cart subcollection.
   - Automated push notification is broadcast to the customer via FCM and device heads-up alert.

6. **Phase 6: Post-Purchase Tracking, Delivery & Verified Reviews:**
   - Customer tracks parcel progress in real time via `OrderTrackingScreen` with live status stepper updates (`pending` → `delivered`).
   - Upon physical delivery confirmation, the order unlocks the review module.
   - Verified buyer submits star ratings (1–5), detailed comments, and uploaded photos to Cloud Storage.

---

### 36.3 End-to-End Flowchart

```mermaid
flowchart TD
    A([User Opens App]) --> B{Has User Logged In?}
    B -- No --> C[Onboarding & Login Screens]
    C --> D[Successful Authentication]
    B -- Yes --> E[HomeScreen]
    D --> E

    E --> F[Browse Products / Banners]
    F --> G[Search / Category Filter]
    G --> H[ProductDetailScreen]
    H --> I[Select Color & Size]
    I --> J[Add to Shopping Cart]
    J --> K[Open CartScreen]
    K --> L[Apply Coupon Code]
    L --> M[Proceed to Checkout]
    M --> N[Select Delivery Address]
    N --> O[Select Payment Method]
    O --> P{Payment Approved?}
    P -- No --> Q[Display Error & Retry]
    P -- Yes --> R[Run Firestore Transaction]
    R --> S[Atomic Stock Deduction & Order Creation]
    S --> T[Empty Cart & Push Confirmation Alert]
    T --> U[OrderSuccessScreen]
    U --> V[Track Order in MyOrdersScreen]
    V --> W[Receive Delivery & Write Product Review]
```

---

## 37. Error Handling & Exception Architecture

ShopNexa implements a multi-tier error interception, centralized parsing, and user recovery architecture:

### 37.1 Error Handling & Recovery Architecture Diagram

![Figure 12: Error Handling & Exception Architecture Diagram](assets/images/error_handling_architecture.jpg)
*Figure 12: ShopNexa Mobile App Error Handling & Exception Architecture (Interception Layer, Centralized AppException Factory Parser, Classification Taxonomy, Presentation Recovery Widgets & Firebase Crashlytics Telemetry)*

---

### 37.2 Centralized Exception Parsing Model

Rooted in `lib/core/errors/app_exception.dart`, errors are caught at boundaries and transformed into strongly typed, human-friendly exceptions:

1. **Error Interception & Catching Layer:**
   - **Async Notifiers:** Wrapped in `try-catch` blocks within Riverpod providers (`ref.read(...)`).
   - **Service Layer Handlers:** Firebase Auth calls, Cloud Firestore operations, and image upload streams intercept low-level exceptions.
   - **Stream Listeners:** `.onError` handlers on Firestore real-time listeners prevent stream disconnection and crash loops.

2. **Centralized Exception Parser & Factory (`AppException`):**
   - **`AppException.fromFirebaseAuth(FirebaseAuthException e)`:** Maps Firebase error codes (`user-not-found`, `wrong-password`, `email-already-in-use`, `weak-password`, `invalid-email`) into actionable, non-cryptic messages.
   - **`AppException.fromFirestore(FirebaseException e)`:** Converts database errors (`permission-denied`, `unavailable`, `deadline-exceeded`, `not-found`) into user-understandable diagnostics.
   - **`AppException.fromException(dynamic e)`:** Fallback parser detecting low-level `SocketException` (offline), Google Sign-In setup issues (`ApiException: 10` for missing SHA-1, `code 12500` for unconfigured providers), and Dio timeout faults.

---

### 37.3 Error Classification & Recovery Taxonomy

| Category | Typical Error Codes | User-Facing Action | Recovery Strategy |
|---|---|---|---|
| **Authentication** | `wrong-password`, `user-not-found`, `user-disabled` | Floating red snackbar with clear instructions | Keeps input focus on password field; prompts password reset |
| **Database** | `permission-denied`, `transaction-failed` | Modal warning / dialog | Aborts checkout gracefully; preserves cart state |
| **Network & Offline** | `network-error`, `SocketException`, `timeout` | Sticky top offline banner via `connectivity_plus` | Disables mutating buttons; displays cached catalog data |
| **Payment Gateway** | `payment-declined`, `insufficient-funds`, `cancelled` | Actionable warning snackbar | Retains cart items and applied coupon; user can select another card/UPI |
| **General UI Faults** | Rendering errors, unhandled widget exceptions | Full-screen `AppErrorWidget` | Provides "Retry" button that re-invokes Riverpod provider invalidation |

---

### 37.4 Crash Reporting & Telemetry
Every unhandled failure in release mode is silently forwarded to **Firebase Crashlytics** (`FirebaseCrashlytics.instance.recordError`), logging the complete stack trace, device metadata, current active user ID, and app version (`1.0.1+2005`) for immediate developer resolution.

---

## 38. Data Validation & Sanitization

All input fields are protected by centralized validators in `lib/core/utils/validators.dart`:
- **Email Validation:** RFC 5322 regex match.
- **Password Complexity:** Minimum 8 characters, at least 1 uppercase letter, 1 number, and 1 special character.
- **Phone Number Validation:** 10-digit format check with optional country code.
- **Postal Pincode Validation:** 6-digit numeric match.
- **Price & Stock Validation:** Strict positive number assertions preventing negative inventory or zero-value pricing.

---

## 39. Security Implementation

```
[ Multi-Tier Security Perimeter ]
  │
  ├── 1. Client Security:
  │     ├── Sensitive tokens stored using AES-256 via FlutterSecureStorage
  │     ├── Code obfuscation enabled for release builds (`--obfuscate`)
  │     └── Secrets isolated in `.env` (gitignored, omitted from source control)
  │
  ├── 2. Network & API Security:
  │     ├── Strict HTTPS / TLS 1.3 encryption across all Firebase endpoints
  │     └── Razorpay server-side signature verification
  │
  └── 3. Database Security (Cloud Firestore & Storage Rules):
        ├── Client write authorization locked down to authenticated users
        ├── User documents restricted to owners (`request.auth.uid == userId`)
        ├── Product creation, coupon creation, and order status updates restricted to `role == 'admin'`
        └── Storage uploads limited to image MIME types under 5MB
```

---

## 40. Testing Strategy

The ShopNexa quality assurance harness is structured around an automated, multi-tiered testing strategy:

### 40.1 Testing Strategy & Automation Pyramid Diagram

![Figure 13: Testing Strategy & Test Automation Pyramid Diagram](assets/images/testing_strategy_diagram.jpg)
*Figure 13: ShopNexa Testing Strategy & Automation Pyramid (Base Tier: 50% Unit Tests, Middle Tier: 35% Widget & Component Tests, Top Tier: 15% Integration & E2E Tests, with Automated CI/CD Pipeline & 85%+ Code Coverage Target)*

---

### 40.2 Testing Pyramid Tier Breakdown

1. **Base Tier: Unit Testing (50% of Suite — `test/`):**
   - **Target:** Isolated functions, data models, state reducers, and algorithmic calculations.
   - **Covered Logic:**
     - Pure Dart serialization (`fromMap` / `toMap` in `UserModel`, `ProductModel`, `OrderModel`).
     - Dynamic Cart & Invoice calculations (`Subtotal`, `18% GST Tax`, `Shipping fee thresholds`, `Coupon discount deductions` in `cart_test.dart`).
     - Exception factory mapping logic (`AppException.fromFirebaseAuth`, `fromFirestore`).
   - **Execution Speed:** Sub-second execution using `flutter test`.

2. **Middle Tier: Widget & Component Testing (35% of Suite — `test/widget_test.dart`):**
   - **Target:** Discrete UI widgets, state changes, and localized user interactions without hitting live cloud servers.
   - **Covered Logic:**
     - Visual rendering of `ProductCard`, `StatusBadge`, and `SectionHeader`.
     - `CartScreen` quantity increment/decrement button responsiveness and stock limit disables.
     - Form input validators (Email format regex, password complexity, phone length).
     - Skeleton shimmer animations and error state widgets (`AppErrorWidget`).

3. **Top Tier: Integration & End-to-End Testing (15% of Suite):**
   - **Target:** Complete user journeys running against Firebase Local Emulator Suite.
   - **Covered Logic:**
     - User onboarding → Login with mock credentials → Catalog navigation.
     - Product detail selection (Color + Size) → Add to Cart → 4-step checkout flow.
     - Simulated payment confirmation → Order persistence → Live tracking timeline validation.

---

### 40.3 Automated CI/CD Testing Pipeline

Every pull request and commit undergoes automated validation via GitHub Actions:
- **Linting & Code Analysis:** `flutter analyze --fatal-infos` ensures zero static warnings.
- **Automated Test Harness:** `flutter test --coverage` validates all test suites.
- **Coverage Requirement:** Strict enforcement of **85%+ clean test coverage** before release binary compilation.

---

### 40.4 Testing Pyramid Metrics

```mermaid
pyramid
    title Test Pyramid Distribution
    "Integration Tests (Full App Flows)" : 15
    "Widget Tests (UI Components & Screens)" : 35
    "Unit Tests (Models, Services, Calculations)" : 50
```

---

## 41. Comprehensive Test Cases

| Test ID | Test Module | Test Scenario Description | Input Data | Expected Result | Status |
|---|---|---|---|---|---|
| **TC-AUTH-01** | Authentication | Sign in with valid user credentials | `user@shopnexa.com`, `ValidPass123!` | Successfully authenticates, redirects to `/home` | **Pass** |
| **TC-AUTH-02** | Authentication | Sign in with wrong password | `user@shopnexa.com`, `WrongPass!` | Displays "Invalid credentials" error toast | **Pass** |
| **TC-AUTH-03** | Authentication | Role-based redirection verification | Admin credentials | Directly routes to `/admin/dashboard` | **Pass** |
| **TC-PROD-01** | Catalog | Search debouncing verification | User types "Sneakers" rapidly | Only 1 query dispatched 350ms after typing stops | **Pass** |
| **TC-CART-01** | Shopping Cart | Add item to cart | Product ID: `P-101`, Qty: 1 | Item added to `/users/uid/cart`, badge updates to 1 | **Pass** |
| **TC-CART-02** | Shopping Cart | Cart summary calculation | Subtotal: ₹1000, Tax: 18%, Shipping: ₹50 | Final Total = (1000 + 180 + 50) = ₹1,230 | **Pass** |
| **TC-COUP-01** | Checkout | Apply valid 20% discount coupon | Code: `SAVE20`, Subtotal: ₹2000 | Discount = ₹400; Total recalculates correctly | **Pass** |
| **TC-COUP-02** | Checkout | Apply coupon below minimum amount | Code: `BIG500` (Min: ₹5000), Subtotal: ₹1200| Displays "Minimum order of ₹5,000 required" | **Pass** |
| **TC-ORD-01** | Orders | Prevent purchase when stock is 0 | Out-of-stock item checkout | Transaction aborts, displays "Item unavailable" | **Pass** |
| **TC-ADM-01** | Admin Module | Low stock alert display | Product stock updated to 3 (Threshold: 5) | Product flagged with low stock badge on dashboard | **Pass** |

---

## 42. Performance Optimization Techniques

- **`ListView.builder` & `SliverGrid`:** Ensures views recycle off-screen widgets, keeping memory low even with thousands of products.
- **`const` Constructors:** Maximizes compile-time widget canonicalization, skipping redundant re-renders.
- **Image Optimization:** Uses `CachedNetworkImage` with disk caching and resized thumbnail resolutions.
- **Riverpod AutoDispose:** Automatically releases memory for providers tied to closed screens.
- **RepaintBoundaries:** Isolates animated components (e.g. banners, shimmer) so full-screen repaints are avoided.

---

## 43. Responsive Design & Adaptive Layouts

ShopNexa adapts dynamically across varying screen dimensions:

```
[ Display Form Factors ]
  ├── Mobile Devices (< 600dp width):
  │     ├── Single column vertical product feed
  │     ├── 2-column ProductGrid
  │     └── Persistent bottom navigation bar
  │
  ├── Tablet Devices (600dp - 1024dp width):
  │     ├── 3-to-4 column ProductGrid
  │     ├── Two-pane checkout view (Items on Left, Pricing Summary on Right)
  │     └── Persistent navigation rail
  │
  └── Desktop / Web (> 1024dp width):
        ├── Max-width content container (1280px centered)
        └── 4-to-5 column responsive product grid
```

---

## 44. Admin Management Suite

The Admin Management Suite (`/admin/*`) is embedded directly into the ShopNexa codebase, sharing the same Flutter architecture and Cloud Firestore real-time backend while protected by role-based routing guards:

### 44.1 Admin Suite Operational & Architecture Diagram

![Figure 14: Admin Management Suite Architecture & Operational Dashboard Diagram](assets/images/admin_management_suite.jpg)
*Figure 14: ShopNexa Admin Management Suite Architecture & Operational Dashboard (Executive KPI Cards, Real-time Sales Analytics via fl_chart, Order Pipeline Stepper Desk, Product Inventory CRUD, Customer Oversight & Marketing Hub)*

---

### 44.2 Executive Dashboard Modules & Operational Capabilities

1. **Executive KPI & Financial Intelligence Cards:**
   - **Total Sales Revenue:** Computes lifetime and current month gross merchandise value (GMV) with percentage growth metrics.
   - **Active Orders Queue:** Real-time counter of orders currently awaiting processing, packing, or dispatch.
   - **Low-Stock Inventory Warnings:** Automatically flags items when available quantity falls below `LOW_STOCK_THRESHOLD` (`minStock <= 10`).
   - **Total Active Customers:** Tracks registered retail accounts and today's new sign-ups.

2. **Sales Analytics Visualization (`fl_chart`):**
   - High-performance vector charts displaying daily, weekly, and monthly revenue curves.
   - Powered by real-time aggregated streams that update instantaneously as new orders are placed.

3. **Product Inventory CRUD (`/admin/products`, `/admin/add-product`):**
   - Multi-image selection and upload to Firebase Storage with compression.
   - Comprehensive variant matrix supporting independent pricing and stock by Color and Size combinations.
   - Category and subcategory classification assignment.
   - Quick toggles for `isActive` (catalog visibility), `isFeatured`, `isBestSeller`, and `isFlashSale`.

4. **Order Pipeline & Logistics Desk (`/admin/orders`, `/admin/order-detail`):**
   - Tab-filtered views by order fulfillment state (`pending`, `confirmed`, `packed`, `shipped`, `delivered`, `cancelled`).
   - 1-click status advances (`Confirm Order` → `Mark Packed` → `Dispatch Parcel`).
   - Courier partner consignment input (`courierName` and `trackingNumber`) which immediately triggers customer push notifications via FCM.

5. **Customer Management & Account Moderation (`/admin/customers`):**
   - Searchable directory of registered users with lifetime order history audits.
   - Single-tap account freeze/ban toggle (`isActive = false` / `isBlocked = true`) to lock fraudulent accounts.

6. **Marketing Engine (`/admin/coupons`, `/admin/banners`):**
   - **Coupon Engine:** Create promo codes with percentage or flat discounts, minimum order value constraints, and global usage limits.
   - **Banner Carousel Manager:** Drag-and-drop ordering for dynamic homepage hero sliders.

---

### 44.3 Admin Component Topology

```mermaid
graph LR
    subgraph AdminDashboard ["Admin Management Suite"]
        Metrics["Executive KPIs\n(Revenue, Orders, Stock Alerts)"]
        ProductsCRUD["Product Management\n(Add, Edit, Stock, Pricing)"]
        OrdersPipeline["Order Processing\n(Status updates, Tracking ID)"]
        CustomerControls["Customer Oversight\n(User Search, Block/Unblock)"]
        MarketingHub["Marketing Engine\n(Banners & Coupons)"]
    end

    Metrics --> ProductsCRUD
    Metrics --> OrdersPipeline
    Metrics --> CustomerControls
    Metrics --> MarketingHub
```

---

## 45. Build, Packaging & Deployment Guide

### 45.1 Android Release Build
```bash
# 1. Clean workspace and fetch latest dependencies
flutter clean
flutter pub get

# 2. Run automated verification test suite
flutter test

# 3. Compile release APK
flutter build apk --release --split-per-abi

# 4. Compile Google Play App Bundle (AAB) with code obfuscation
flutter build appbundle --release --obfuscate --split-debug-info=./build/app/outputs/symbols
```

### 45.2 Android Signing Config (`android/app/build.gradle`)
Ensure `key.properties` is configured:
```properties
storePassword=YourKeystorePassword
keyPassword=YourKeyPassword
keyAlias=shopnexa_release_key
storeFile=/path/to/upload-keystore.jks
```

---

## 46. Version Control & Git Strategy

ShopNexa follows an enterprise-grade **Gitflow** branching model with trunk-based integration, automated GitHub Actions CI/CD pipelines, and conventional commits:

### 46.1 Gitflow Branching Strategy & CI/CD Pipeline Diagram

![Figure 15: Version Control & Gitflow Branching Strategy Diagram](assets/images/git_branching_strategy.jpg)
*Figure 15: ShopNexa Version Control & Gitflow Branching Strategy (Production main trunk, Staging release branches, Integration development line, Feature sprint branches, Hotfix emergency bypass, Conventional Commits standard, and 4-Stage GitHub Actions CI/CD Quality Pipeline)*

---

### 46.2 Branching Topology & Lifecycle Policies

| Branch Type | Naming Convention | Source Branch | Target Merge Branch | Purpose & Quality Gate |
|---|---|---|---|---|
| **Production** | `main` | `release/*`, `hotfix/*` | N/A | Production-ready deployed code. Direct commits blocked. Tagged with SemVer (`v1.0.0`, `v1.0.1`). |
| **Development** | `development` | `main` | `release/*` | Primary integration trunk for continuous development. All feature PRs merge here after passing CI suite. |
| **Feature Sprints** | `feat/<module-name>` | `development` | `development` | Isolated feature work (e.g. `feat/cart`, `feat/admin`, `feat/payment`). Merged via Squashed Pull Request. |
| **Release Staging** | `release/vX.Y.Z` | `development` | `main` & `development` | Freeze window for end-to-end regression testing, QA sign-off, and build number increments. |
| **Emergency Hotfixes**| `hotfix/<issue>` | `main` | `main` & `development` | Critical production bug resolution bypassing standard sprint cadence. Auto-syncs back to `development`. |

---

### 46.3 Conventional Commits Standard

All team members enforce Angular / Conventional Commit specifications:
- `feat(cart): implement dynamic coupon calculation engine`
- `fix(auth): resolve google sign-in cancel state crash`
- `refactor(admin): decouple order status state machine into independent notifier`
- `test(orders): add unit test matrix for stock decrement race conditions`
- `docs(readme): update environment setup instructions and Firebase CLI config`

---

### 46.4 Automated GitHub Actions CI/CD Pipeline

Every pull request and merge triggers an automated 4-stage pipeline:
1. **Linter & Code Style Enforcement:** `flutter analyze` ensuring 0 warnings and strict typing.
2. **Automated Unit & Widget Testing:** `flutter test --coverage` enforcing minimum 85% branch coverage.
3. **Optimized Release Compilation:** `flutter build apk --release --split-per-abi` and `flutter build appbundle` with code obfuscation.
4. **Automated Artifact Distribution:** Push builds directly to Firebase App Distribution for internal QA testing and Google Play Console Internal Track.

---

## 47. Screen Visual Layout Specifications

### 47.1 Home Screen (`/home`)
- **Top Bar:** App logo, greeting, and notification bell icon with unread badge.
- **Search Header:** Search bar with voice search and filter action buttons.
- **Banner Carousel:** Auto-advancing promotional banners with dot indicator.
- **Categories Grid:** Circular category icons with title labels.
- **Flash Sale Section:** Horizontal list of discounted products with countdown timer.
- **Featured Products:** 2-column grid with product cards showing image, discount badge, name, price, and wishlist toggle.

### 47.2 Product Detail Screen (`/product-detail`)
- **App Bar:** Back button, share action, and wishlist heart icon.
- **Image Gallery:** Page-view slider with indicator dots.
- **Price Block:** Discounted price, original MRP with strikethrough, and discount percentage chip.
- **Variant Selectors:** Color swatches and size selection chips (`S`, `M`, `L`, `XL`).
- **Stock Indicator:** In-stock chip (green) or low-stock warning (amber).
- **Description:** Expandable product details and specifications.
- **Reviews Section:** Average rating bar, review count, and preview of verified customer reviews.
- **Bottom Bar:** Fixed action bar with "Add to Cart" and "Buy Now" buttons.

### 47.3 Cart & Checkout Screens (`/cart`, `/checkout`)
- **Cart Screen:** List of cart items with quantity counters (`+` / `-`), swipe-to-delete, coupon entry field, subtotal breakdown, and "Proceed to Checkout" button.
- **Checkout Screen:** Step-by-step accordion with Address Card, Delivery Options, Payment Options (COD, UPI, Card), Order Summary, and "Place Order" button.

### 47.4 Admin Dashboard (`/admin/dashboard`)
- **Header:** Store overview and date filter.
- **KPI Cards:** Total Revenue (₹), Pending Orders, Total Products, and Total Customers.
- **Sales Chart:** Weekly/Monthly revenue bar chart via `fl_chart`.
- **Alerts Section:** Horizontal list of products with stock below threshold.
- **Recent Orders:** Data table of latest orders with quick status-change actions.

---

## 48. Engineering Challenges & Solutions

| Technical Challenge | Root Cause | Implemented Solution |
|---|---|---|
| **Inventory Overselling** | Concurrent purchases of the last available unit | Enforced Cloud Firestore `runTransaction` blocks with atomic read-verify-decrement sequences |
| **High Network Egress** | Full-resolution product images re-downloading on scroll | Implemented `cached_network_image` with local disk caching and thumbnail optimization |
| **Search Query Overhead** | Query fired on every character typed | Added a 350ms debounce layer via `debounce_throttle` to batch keystrokes |
| **State Desynchronization** | Cart updates made in one screen not updating elsewhere | Refactored state layer to Riverpod `StreamProvider` linked directly to Firestore document snapshots |
| **Admin Route Security** | Deep-link bypass of the admin dashboard | Integrated route-level redirect guards in `GoRouter` checking user role before rendering |

---

## 49. Future Scope & Roadmap

```
[ Future Development Horizons ]
  ├── Phase 1: Intelligent Shopping
  │     ├── On-device AI product recommendation engine based on browsing history
  │     └── Voice-activated multi-lingual search assistant
  │
  ├── Phase 2: Enhanced Product Preview
  │     ├── Augmented Reality (AR) preview for furniture and fashion apparel
  │     └── 360-degree interactive 3D product view
  │
  ├── Phase 3: Regional & Global Expansion
  │     ├── Multi-language support (English, Hindi, Gujarati, Spanish)
  │     ├── Multi-currency auto-conversion
  │     └── Automated logistics integration with Shiprocket / Delhivery APIs
  │
  └── Phase 4: Social & Loyalty
        ├── Tiered customer loyalty rewards program
        └── In-app live customer support chat via WebSockets
```

---

## 50. Conclusion

The **ShopNexa** e-commerce project demonstrates a production-grade, enterprise-scale mobile application engineered with modern best practices. By combining **Flutter**'s fast UI rendering engine with **Google Firebase**'s scalable real-time cloud backend, ShopNexa delivers:
- Sub-second data synchronization across customers and administrators.
- Atomic consistency during checkout, preventing inventory discrepancies.
- A unified codebase containing both the customer shopping app and the administrative control suite.
- Clean, maintainable architecture following Feature-First Clean Design and Riverpod state management.

The system meets all functional and non-functional requirements and provides a solid foundation for commercial deployment and future feature expansions.

---

## 51. References & Bibliographical Notes

1. **Flutter Documentation:** Official developer guides, widget catalogs, and performance best practices. [https://flutter.dev/docs](https://flutter.dev/docs)
2. **Dart Language Specification:** Language tours, concurrency with Isolates, and null safety. [https://dart.dev/guides](https://dart.dev/guides)
3. **Google Firebase Documentation:** Cloud Firestore, Firebase Auth, Firebase Storage, and FCM guides. [https://firebase.google.com/docs](https://firebase.google.com/docs)
4. **Riverpod State Management:** Architecture documentation by Remi Rousselet. [https://riverpod.dev](https://riverpod.dev)
5. **GoRouter Declarative Routing:** Deep-linking and shell route documentation. [https://pub.dev/packages/go_router](https://pub.dev/packages/go_router)
6. **Material Design 3 (M3):** Design tokens, typography scales, and accessibility standards. [https://m3.material.io](https://m3.material.io)
7. **Razorpay Developer Documentation:** Mobile checkout integrations and webhook verification. [https://razorpay.com/docs](https://razorpay.com/docs)

====================================================================================================
                                      END OF DOCUMENTATION
====================================================================================================
