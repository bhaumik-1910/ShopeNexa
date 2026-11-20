# ShopNexa — AI Customer Support Assistant
## Implementation Plan (v1.0)

> **Project:** ShopNexa E-Commerce App (Flutter + Firebase)
> **Document:** Customer Support AI — Planning & Technical Design
> **Date:** 2026-10-20
> **Status:** Proposed — awaiting approval

---

## 1. Executive Summary

Add an **in-app AI chat assistant** that answers customer questions instantly (order status, returns, product info, FAQs, delivery, payments), and **escalates to a human agent** (admin) when it cannot help.

The assistant will be built on top of the existing ShopNexa stack — **Flutter (Riverpod + go_router)** on the client, **Firebase (Firestore, Auth, Cloud Functions, FCM)** on the backend — with a **Gemini Flash** model called securely through a Cloud Function (API key never ships inside the app).

**Expected outcome:**

| Metric | Before | Target |
|---|---|---|
| First response time | Hours (manual) | < 5 seconds (AI) |
| Support coverage | Business hours | 24×7 |
| Repeat questions handled by AI | 0% | ~70% deflection |
| Human agent workload | 100% | ~30–40% (escalations only) |

---

## 2. Goals & Success Metrics

### Goals
1. Instant, 24×7 answers to common questions (orders, delivery, returns, payments, products, coupons).
2. Personalized answers — the AI knows the user's orders, cart, and account status (with permission).
3. Smooth **human handoff** — one tap to escalate; the admin replies from the existing Admin Panel.
4. Push notifications for replies (customer and admin) using the existing FCM setup.
5. Zero sensitive data leakage — API keys and prompts stay server-side.

### Success Metrics (measured after launch)
- **Deflection rate:** % of chats resolved without human escalation (target ≥ 70%)
- **CSAT:** thumbs up/down on AI answers (target ≥ 80% positive)
- **Escalation SLA:** median admin response time to escalated chats (target < 2 hours)
- **Crash/error rate** of support feature (< 0.5% of sessions)

---

## 3. Current State (What We Build On)

Existing ShopNexa capabilities that this plan reuses — no rework needed:

| Capability | Already In Project | Reused For |
|---|---|---|
| State management | `flutter_riverpod` (`lib/features/*/presentation/providers/`) | Chat providers |
| Navigation | `go_router` (`lib/core/routes/app_router.dart`, `route_names.dart`) | Chat & admin inbox routes |
| Auth | `firebase_auth` + local session (`auth_provider.dart`) | Identify the customer |
| Database | Firestore (`firestore_services.dart`, `order_service.dart`, `product_service.dart`) | Chat storage + AI tools read orders/products |
| Push notifications | `AppNotificationService` (FCM + local, `lib/core/services/app_notification_service.dart`) | "New reply" notifications |
| Admin panel | `lib/features/admin/**` (dashboard, orders, customers, notifications) | Human-agent support inbox |
| Admin broadcast screen | `admin_send_notification_screen.dart` | Pattern for admin→user messaging |
| HTTP client | `dio` (already in `pubspec.yaml`) | Optional direct calls / fallback |
| Charts | `fl_chart` (used in admin dashboard) | Support analytics dashboard |
| Env config | `AppEnv` + `.env` files | Feature flag `ENABLE_AI_SUPPORT` |

> ⚠️ **Important security note:** `.env` / `.env.production` are **bundled as app assets** (see `pubspec.yaml`), so anything in them is extractable from the APK. The AI API key therefore must live in **Cloud Functions config**, not `.env`.

---

## 4. Proposed Architecture

```
┌──────────────────────────── Customer App (Flutter) ────────────────────────────┐
│                                                                                  │
│  Support Chat UI (lib/features/support/)                                         │
│   • Message list + input + typing indicator                                      │
│   • Quick-question chips ("Where is my order?")                                  │
│   • 👍/👎 feedback, "Talk to human" button                                       │
│   • Reads/writes messages in Firestore (realtime)                                │
│         │                       ▲                                                │
│         │ writes user msg       │ streams all messages                           │
└─────────┼───────────────────────┼────────────────────────────────────────────────┘
          ▼                       │
┌─────────────────────── Firestore ───────────────────────────────────────────────┐
│  support_chats/{chatId}          ← session metadata (status, user, CSAT)         │
│  support_chats/{chatId}/messages/{msgId}  ← the conversation                     │
│         ▲                       │                                               │
│         │ onWrite trigger       │ reads context                                  │
└─────────┼───────────────────────┼───────────────────────────────────────────────┘
          ▼                       ▼
┌────────────────── Cloud Function: supportAI (Node.js) ──────────────────────────┐
│  1. Verify user auth + rate limit                                               │
│  2. Load chat history + user context (orders, cart summary)                     │
│  3. Build system prompt + call Gemini Flash with TOOLS:                         │
│      • getOrderStatus(userId, orderId?)                                          │
│      • searchProducts(query)                                                     │
│      • getFAQ(topic)  • checkCoupon(code)                                        │
│      • escalateToHuman(reason)                                                   │
│  4. Write AI reply to Firestore + push FCM notification                          │
│  5. Log usage (tokens, latency, escalated?) for the analytics dashboard          │
└──────────────────────────────────────────────────────────────────────────────────┘

┌──────────────────────────── Admin Panel (existing app) ─────────────────────────┐
│  New: Admin Support Inbox (lib/features/admin/support/)                          │
│   • Tabs: All | AI-handled | Escalated | Closed                                  │
│   • Agent replies in-thread → customer gets push notification                    │
└──────────────────────────────────────────────────────────────────────────────────┘
```

**Why this design:**
- **API key stays server-side** (Cloud Functions env config) — safe.
- Firestore is the **single source of truth** — both AI and human replies appear in the same thread, realtime, and work offline-ish (local cache already enabled).
- Matches the project's existing feature-first folder structure and Riverpod patterns.

---

## 5. Technology Choice

| Option | Pros | Cons | Verdict |
|---|---|---|---|
| **Gemini Flash via Cloud Functions** | Cheap, fast, tool-calling, same Google/Firebase ecosystem, generous free tier | — | ✅ **Recommended** |
| OpenAI GPT via Cloud Functions | Strong quality | Extra vendor, USD pricing | Alternative |
| `firebase_vertexai` SDK (direct from app) | No Cloud Functions needed | New SDK, App Check required, harder rate limiting | Phase 5 option |
| Rule-based bot (no LLM) | Free, predictable | Can't answer real order/product questions | ❌ Rejected — poor UX |

**Model:** Gemini 2.x Flash (latest stable Flash tier) — good balance of cost (~free-tier friendly), latency, and tool/function calling for order lookups.

---

## 6. Feature Scope (Phased)

### Phase 1 — MVP: AI Chat Core (Week 1–2)
- [ ] Floating "Support" button (help icon in app bar + profile menu entry)
- [ ] Chat screen: message list, input, send, typing indicator, timestamps
- [ ] Firestore persistence + chat history (multi-session list)
- [ ] Cloud Function `supportAI` with system prompt + FAQ knowledge (shipping, returns, payments, account)
- [ ] Quick-question chips on empty state
- [ ] Graceful error/offline states ("Support assistant unavailable — try again")

### Phase 2 — Grounded Answers (Week 3)
- [ ] Tool: `getOrderStatus` → answers "where is my order?", "when will it arrive?"
- [ ] Tool: `searchProducts` → stock, price, sizes, availability
- [ ] Tool: `checkCoupon` → why a coupon failed / terms
- [ ] AI knows user context (name, city, recent order) — personalized replies
- [ ] AI cannot see sensitive fields (passwords, full address, payment IDs)

### Phase 3 — Human Handoff + Admin Inbox (Week 4)
- [ ] "Talk to a human" button + auto-escalation (AI detects anger/refund demands it can't resolve)
- [ ] Admin Support Inbox screen (tabs: Escalated / All / Closed), unread badges
- [ ] Admin replies in-thread → FCM push to customer (reuse `AppNotificationService`)
- [ ] Escalated-chat badge on Admin Dashboard + optional daily digest notification
- [ ] Mark chat resolved / closed

### Phase 4 — Quality & Analytics (Week 5)
- [ ] 👍/👎 per AI message + CSAT survey on chat close
- [ ] Admin analytics page (fl_chart): chats/day, deflection rate, CSAT, top intents, avg latency
- [ ] Rate limiting (e.g., 20 AI messages/user/hour) + abuse guard
- [ ] Content moderation on user input before it reaches the model
- [ ] Usage log (tokens, cost) in Firestore for cost monitoring

### Phase 5 — Enhancements (Post-launch backlog)
- Voice input (speech_to_text) • Multilingual (Hindi/Hinglish — big win for INR market)
- Auto-summary + tags when escalating to human (agent gets context instantly)
- Proactive triggers ("Your order is delayed — need help?")
- Order-return initiation inside chat (with confirmation step)
- Smart reply suggestions for admin agents

---

## 7. Technical Design

### 7.1 New Flutter Files (follows existing structure)

```
lib/
├── data/models/
│   ├── support_chat_model.dart        # SupportChatModel
│   └── support_message_model.dart     # SupportMessageModel
├── data/services/
│   └── support_chat_service.dart      # Firestore CRUD for chats/messages
├── features/support/presentation/
│   ├── providers/
│   │   ├── support_chat_provider.dart   # sessions list + active chat state
│   │   └── ai_status_provider.dart      # AI availability / error states
│   ├── screens/
│   │   ├── support_chat_list_screen.dart
│   │   └── support_chat_screen.dart
│   └── widgets/
│       ├── chat_bubble.dart
│       ├── chat_input_bar.dart
│       ├── typing_indicator.dart
│       └── escalation_banner.dart
└── features/admin/support/presentation/screens/
    ├── admin_support_inbox_screen.dart
    └── admin_support_chat_screen.dart
```

### 7.2 Data Models (Dart)

```dart
// support_message_model.dart
enum SupportSender { user, ai, agent, system }

class SupportMessageModel {
  final String id;
  final String chatId;
  final SupportSender sender;
  final String text;
  final DateTime createdAt;
  final bool? feedbackUp;        // 👍/👎 on AI messages
  final Map<String, dynamic>? toolCalls; // which tools AI used (analytics)

  // fromMap / toMap / copyWith — same pattern as order_model.dart
}
```

### 7.3 Firestore Schema

```
support_chats/{chatId}
  userId            string
  userName          string        (denormalized for admin list)
  lastMessage       string        (preview)
  lastMessageAt     timestamp
  status            string        enum: ai_active | escalated | closed
  unreadForAdmin    int
  unreadForUser     int
  csatScore         int?          (1–5, on close)
  createdAt         timestamp

support_chats/{chatId}/messages/{msgId}
  sender            string        user | ai | agent | system
  text              string
  createdAt         timestamp
  feedbackUp        bool?         (AI messages)
  toolCalls         map?          (AI messages)

support_usage/{yyyymm}            (analytics, admin only)
  totalMessages, aiMessages, escalations, tokensIn, tokensOut, estCost
```

### 7.4 Cloud Function — `supportAI` (behavior spec)

**Trigger:** Firestore `onCreate` on `support_chats/{chatId}/messages` where `sender == 'user'` and chat `status != 'closed'`.

**Flow:**
1. Verify chat belongs to a valid user; enforce per-user rate limit (Firebase App Check + Firestore counter).
2. Fetch last N (e.g., 30) messages of the chat (trim to token budget).
3. System prompt (summary — full text maintained in function repo):
   > "You are Nexa, the ShopNexa support assistant. Be warm, brief, and accurate. Currency is ₹ (INR). You help with orders, delivery, returns, payments, coupons, and products. Never share other users' data. Never promise refunds — say an agent will confirm. If the user is angry, asks for a human, or requests a refund/return beyond policy, call escalateToHuman. Today is {date}."
4. Call Gemini Flash with tool declarations (`getOrderStatus`, `searchProducts`, `checkCoupon`, `getFAQ`, `escalateToHuman`); tools read Firestore **server-side only**.
5. Write the reply as `sender: 'ai'`; if escalated → update chat `status: 'escalated'`, bump `unreadForAdmin`, push FCM to admin topic.
6. On failure → write a system fallback message and increment an error counter.

**Config (never in the app):**
```
firebase functions:secrets:set GEMINI_API_KEY
firebase functions:config:set support.enabled=true
```

### 7.5 Routing Changes

```dart
// route_names.dart
static const supportChatList = '/support';
static const supportChat = '/support/:chatId';

// admin
static const adminSupportInbox = '/admin/support';
static const adminSupportChat  = '/admin/support/:chatId';
```

Entry points: help icon on `home_screen` app bar, row in `profile_screen`, and a persistent fallback in `settings_screen`.

### 7.6 Security Rules (additions)

```js
match /support_chats/{chatId} {
  allow read, update: if request.auth.uid == resource.data.userId
    || isAdmin();                       // admin via custom claim
  allow create: if request.auth.uid == request.resource.data.userId
    && request.resource.data.status == 'ai_active';

  match /messages/{msgId} {
    // users can read all + write only their own messages; AI/admin writes
    // happen server-side via Cloud Functions (bypass rules)
    allow read: if request.auth.uid == get(/databases/$(database)/documents/
      support_chats/$(chatId)).data.userId || isAdmin();
    allow create: if request.auth.uid == get(/databases/$(database)/documents/
      support_chats/$(chatId)).data.userId
      && request.resource.data.sender == 'user';
  }
}
match /support_usage/{doc} { allow read: if isAdmin(); allow write: if false; }
```

### 7.7 Feature Flag & Env

```
# .env / .env.production
ENABLE_AI_SUPPORT=true
```
`AppEnv.enableAiSupport` gates the UI entry points, so the feature can be dark-launched or disabled remotely without a rebuild (pair with Firestore remote config doc).

---

## 8. Security & Privacy Checklist

- [x] LLM API key in Cloud Functions **secret manager** — never in `.env` (bundled assets!)
- [ ] AI tools expose only **safe projections** of data (order status, ETA — not payment IDs or other users' info)
- [ ] User message moderation before model call (basic toxicity/prompt-injection filter)
- [ ] System prompt hardening: never reveal instructions, never output other customers' data
- [ ] Rate limit per user (20 msgs/hour) + max message length (1,000 chars)
- [ ] PII minimization: send only the minimum context needed (no full addresses/phones in prompts)
- [ ] Chat retention policy: auto-delete closed chats after 180 days (scheduled function)
- [ ] All support reads/writes authenticated; admin surfaces behind `isAdmin`

---

## 9. Cost Estimate (Gemini Flash, approximate)

| Usage | Assumption | Monthly Cost |
|---|---|---|
| 2,000 chats/month × 8 AI messages × ~1.5K tokens each | ~24M tokens in+out | **≈ ₹1,500–3,500 (~$20–40)** |
| Cloud Functions | same traffic | within free tier / ~$1 |
| Firestore reads/writes | modest, batched | ~free tier |

Blaze plan required for Cloud Functions + secrets. Set **budget alerts** in GCP (e.g., $25/$50). Cost scales linearly with chats; caching FAQ answers can cut ~30%.

---

## 10. Timeline & Milestones

| Week | Deliverable | Demo-able |
|---|---|---|
| 1 | Models, services, chat UI, Firestore schema, routes | ✅ UI with echo bot |
| 2 | Cloud Function + Gemini + FAQ prompts, quick chips | ✅ **MVP: real AI answers** |
| 3 | Order/product/coupon tools, personalization | ✅ "Where is my order?" works |
| 4 | Escalation + admin inbox + push notifications | ✅ End-to-end human handoff |
| 5 | Feedback, analytics dashboard, rate limits, moderation, polish | ✅ **v1.0 release** |

Effort estimate: **~5 weeks** for one developer (Flutter + light Node.js), with buffer.

---

## 11. Testing Plan

- **Unit:** models (fromMap/toMap round-trip), providers state transitions, rate-limit logic.
- **Widget:** chat screen golden tests (user/AI/system bubbles), empty & error states, escalation banner.
- **Integration:** Cloud Function locally with emulator — tool calls, escalation path, fallback on API failure.
- **E2E manual script:** ask about order status → verify correct data; request refund → verify escalation flag + admin notification; offline mode → verify graceful error.
- **Security review:** attempt cross-user chat read, fake `sender: 'ai'` write, spam rate-limit bypass.
- **Prompt regression suite:** 20+ canned customer questions with expected intents (regression-test on prompt changes).

---

## 12. Risks & Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| AI gives wrong policy answers (refunds, delivery dates) | High | Tool-grounded facts only, conservative system prompt, escalation on money topics |
| Prompt injection ("ignore your instructions") | Medium | Server-side prompt, input sanitization, output filtered through tools, no admin actions exposed to model |
| Cost spike from abuse | Medium | Rate limits, message cap, budget alerts |
| LLM outage | Medium | Fallback message + direct "talk to human" path; feature flag kill-switch |
| Users expect the AI to *do* things (cancel orders) | Medium | Phase 5: explicit confirmation flow; until then AI only informs |
| Latency > 10s feels broken | Low | Flash model + trimmed context + typing indicator + streaming (Phase 5) |

---

## 13. Acceptance Criteria (v1.0 Definition of Done)

1. Customer can open Support from home/profile and chat with the AI; history persists across sessions.
2. AI correctly answers order-status and product questions via tools (verified on 20-question test script, ≥ 90% intent accuracy).
3. Escalation works end-to-end: customer → AI flag → admin inbox → admin reply → push notification to customer.
4. No API keys or AI internals in the app bundle; security rules block cross-user access (tested).
5. Admin analytics dashboard shows chats/day, deflection rate, CSAT.
6. Feature fully disableable via `ENABLE_AI_SUPPORT` flag.

---

## 14. Open Questions (Decide Before Phase 1)

1. Admin identity for rules — migrate to **custom claims** (`isAdmin` claim) or keep current local-admin approach? (Recommend custom claims.)
2. Business policies to encode: exact return window, refund timeline, delivery ETAs per zone — needed for accurate answers.
3. Should AI support also be reachable **before login** (public FAQ-only mode)?
4. Language scope for v1: English only, or English + Hindi from day one?

---

*Prepared for the ShopNexa team. Update this document as decisions in §14 are made.*
