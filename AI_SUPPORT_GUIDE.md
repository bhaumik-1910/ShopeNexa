# ShopNexa — AI Customer Support Assistant Guide
> **Powered by Groq LPU™ & Llama 3.3 70B Versatile**  
> **Status:** Fully Implemented & Production Ready  
> **Date:** October 2026

---

## 1. Overview (વિહંગાવલોકન)

ShopNexa માં ગ્રાહકો માટે **24×7 Live AI Customer Support Assistant ("Nexa")** ઉપલબ્ધ કરવામાં આવ્યો છે. આ આસિસ્ટન્ટ ગ્રાહકોના ઓર્ડર, ડિલિવરી, રિટર્ન અને પેમેન્ટના પ્રશ્નોના અતિ ઝડપી (~300ms) જવાબો આપે છે. જો કોઈ પ્રશ્ન AI થી સોલ્વ ન થાય, તો તે સીધો **Admin Support Inbox** માં હ્યુમન એજન્ટને હેન્ડઓવર (Escalate) કરે છે.

### મુખ્ય ખાસિયતો:
- ⚡ **Groq Ultra-Fast Speed:** Llama 3.3 70B મોડેલ દ્વારા ~300ms માં લાઈવ જવાબ.
- 📦 **Personalized Context:** ગ્રાહકના લાઈવ ઓર્ડર ડેટા (Order ID, સ્ટેટસ, અમાઉન્ટ, આઈટમ્સ) ને ઓળખીને જવાબ આપે છે.
- 🚨 **One-Tap Human Handoff:** ગ્રાહક સીધા "Talk to Agent" બટન દ્વારા અથવા ગુસ્સાવાળા મેસેજ પર ઓટો-એસકેલેશન.
- 🛡️ **Offline & Error Resilience:** ઇન્ટરનેટ ધીમું હોય કે API કી ન હોય તો પણ સ્માર્ટ ઓફલાઇન આસિસ્ટન્ટ કામ કરે છે.
- 💬 **Live Admin Inbox:** એડમિન પેનલમાંથી ગ્રાહક સાથે તે જ ચેટ થ્રેડમાં લાઈવ રીપ્લાય.

---

## 2. Setup & Configuration (સેટઅપ ગાઈડ)

### સ્ટેપ ૧: Groq API Key મેળવવી (Free)
1. [console.groq.com/keys](https://console.groq.com/keys) પર જાઓ.
2. ફ્રી એકાઉન્ટ બનાવી **"Create API Key"** પર ક્લિક કરો.
3. કી કોપી કરો (જે `gsk_...` થી શરૂ થશે).

### સ્ટેપ ૨: `.env` ફાઈલમાં કી ઉમેરો
તમારા પ્રોજેક્ટની [`.env`](file:///e:/ecommerce/.env) ફાઈલ ખોલો અને કી પેસ્ટ કરો:
```env
# ── AI Customer Support (Groq) ────────────────────────────────────
ENABLE_AI_SUPPORT=true
GROQ_API_KEY=gsk_your_actual_key_here
GROQ_MODEL=llama-3.3-70b-versatile
```

### સ્ટેપ ૩: એપ રન કરો
```bash
flutter run
```

---

## 3. Test Questions to Ask the AI (AI ને પૂછવા જેવા પ્રશ્નો)

તમે એપમાં ચેટ સ્ક્રીન ઓપન કરીને નીચે મુજબના તમામ પ્રશ્નો પૂછી શકો છો:

### 📦 A. ઓર્ડર સ્ટેટસ અને ટ્રેકિંગ (Order Tracking & Details)
*(જ્યારે તમે લોગિન હશો અને તમારો ઓર્ડર મૂકેલો હશે ત્યારે AI લાઈવ ઓર્ડરની વિગતો આપશે)*

| પ્રશ્ન (Prompt) | AI શું જવાબ આપશે (Expected Response) |
|---|---|
| `Where is my order?` | તમારા છેલ્લા ઓર્ડરનો ID, આઈટમ્સ, કુલ રકમ અને સ્ટેટસ (Pending/Shipped/Delivered) બતાવશે. |
| `What is the status of my latest order?` | ઓર્ડરનું વર્તમાન સ્ટેટસ અને ડિલિવરી પ્રોગ્રેસ જણાવશે. |
| `How much did I pay for my last order?` | છેલ્લે ચૂકવેલ કુલ રકમ (₹ INR) દર્શાવશે. |
| `Can I cancel my order?` | ઓર્ડર જો Pending/Confirmed હોય તો Orders પેજ પરથી કેન્સલ કરવાની રીત સમજાવશે. |
| `Show me my order summary` | છેલ્લા મૂકેલા ઓર્ડરનું લિસ્ટ આપશે. |

---

### 🚚 B. ડિલિવરી અને શિપિંગ (Delivery & Shipping Charges)

| પ્રશ્ન (Prompt) | AI શું જવાબ આપશે (Expected Response) |
|---|---|
| `What are your delivery charges?` | ₹499 થી વધુના ઓર્ડર પર **Free Delivery**, અને ₹499 થી નીચે ₹49 શિપિંગ ચાર્જ. |
| `How can I get free delivery?` | કાર્ટની કિંમત ₹499 થી ઉપર લઈ જવાની સલાહ આપશે. |
| `How many days will delivery take?` | સમગ્ર ભારતમાં સામાન્ય રીતે **3 થી 5 દિવસ** માં ડિલિવરી થાય છે. |
| `Do you deliver to my city?` | સમગ્ર ભારતમાં કુરિયર સર્વિસ ઉપલબ્ધ છે તેની પુષ્ટિ કરશે. |

---

### ↩️ C. રિટર્ન અને રિફંડ પોલિસી (Returns & Refunds)

| પ્રશ્ન (Prompt) | AI શું જવાબ આપશે (Expected Response) |
|---|---|
| `What is your return policy?` | ડિલિવરી તારીખથી **7-દિવસની રિટર્ન વિન્ડો** છે (ઓરિજિનલ ટેગ્સ સાથે). |
| `How do I return a product?` | Orders પેજમાંથી રિટર્ન રિક્વેસ્ટ કરવાની પદ્ધતિ સમજાવશે. |
| `When will I get my refund back?` | પ્રોડક્ટ પિક-અપ પછી **3 થી 5 બિઝનેસ દિવસ** માં ઓરિજિનલ પેમેન્ટ મોડમાં રિફંડ આવશે. |
| `Can I exchange size of my shirt?` | 7 દિવસમાં સાઈઝ એક્સચેન્જ પોલિસી સમજાવશે. |

---

### 💳 D. પેમેન્ટ પદ્ધતિઓ અને કૂપન (Payment & Discounts)

| પ્રશ્ન (Prompt) | AI શું જવાબ આપશે (Expected Response) |
|---|---|
| `Do you accept Cash on Delivery (COD)?` | હા, ShopNexa પર COD ઉપલબ્ધ છે. |
| `Which payment methods are supported?` | UPI (GPay, PhonePe, Paytm), ક્રેડિટ/ડેબિટ કાર્ડ્સ, નેટ બેન્કિંગ અને COD. |
| `How do I apply a discount coupon?` | ચેકઆઉટ સ્ક્રીન પર કૂપન કોડ નાખવાની રીત જણાવશે. |

---

### 🚨 E. હ્યુમન એજન્ટ એસ્કેલેશન ટેસ્ટ (Human Agent Handoff)
*(આ પ્રશ્નો પૂછતાં જ AI આપોઆપ ચેટને **Escalate** કરીને Admin Support Inbox માં મોકલી દેશે!)*

| પ્રશ્ન (Prompt) | શું થશે (Result) |
|---|---|
| `I want to talk to a human agent` | AI ચેટને એસ્કેલેટ કરશે અને સ્ક્રીન પર એજન્ટ બેનર આવી જશે. |
| `Connect me with customer care manager` | ચેટ સ્ટેટસ `escalated` થઈ જશે અને એડમિન પેનલમાં એલર્ટ જશે. |
| `My product arrived broken, this is very bad service!` | ગુસ્સાવાળા મેસેજ પર AI માફી માંગી તાત્કાલિક મેનેજર સાથે કનેક્ટ કરશે. |
| `I need a special refund immediately` | પોલિસી બહારની રિક્વેસ્ટ હોવાથી હ્યુમન એજન્ટને ટિકિટ અસાઈન કરશે. |

---

### 🤖 F. આસિસ્ટન્ટ અને સ્ટોર વિશે સામાન્ય પ્રશ્નો (General Bot Info)

| પ્રશ્ન (Prompt) | AI શું જવાબ આપશે (Expected Response) |
|---|---|
| `Who are you?` | "Hello! I am Nexa, your ShopNexa AI Customer Support Assistant." |
| `What is ShopNexa?` | પ્રીમિયમ ઇ-કોમર્સ એપ અને સ્ટોર વિશે માહિતી આપશે. |
| `What can you help me with?` | ઓર્ડર ટ્રેકિંગ, રિટર્ન, ડિલિવરી અને કસ્ટમર કેર કનેક્શનની યાદી આપશે. |

---

## 4. How the Flow Works (સિસ્ટમ કેવી રીતે કામ કરે છે)

```
[ ગ્રાહક (ShopNexa App) ]
        │
        ├── Home Screen ના App Bar માં ✨ આઈકન દબાવી ચેટ ઓપન કરે
        ├── અથવા Profile Screen માં "24×7 AI Support Assistant" પર ટેપ કરે
        │
        ▼
[ Support Chat Screen ]
        │
        ├── ૧. પ્રશ્ન પૂછે અથવા નીચે આપેલા Quick Chips પર ટેપ કરે
        ├── ૨. લાઈવ 3-Dot ટાઈપિંગ ઇન્ડિકેટર દેખાય
        ├── ૩. Groq Llama 3.3 તરત જ ~300ms માં પ્રોફેશનલ રીપ્લાય આપે
        │
        ▼ (જો હ્યુમન એજન્ટ જોઈએ)
[ Escalation Trigger ]
        │
        ├── ગ્રાહક "Talk to Agent" બટન દબાવે અથવા એજન્ટ માંગે
        ├── ચેટ સ્ટેટસ 'escalated' બની જાય
        │
        ▼
[ Admin Panel (Customer Support Inbox) ]
        │
        ├── Admin > More > Customer Support Inbox
        ├── 🚨 'Escalated' ટેબમાં લાલ બેજ સાથે નવો કેસ દેખાય
        ├── એડમિન ચેટ ઓપન કરી સીધો રીપ્લાય ટાઈપ કરે
        │
        ▼
[ ગ્રાહકની સ્ક્રીન પર એડમિનનો મેસેજ ગ્રીન બબલ સાથે લાઈવ દેખાય ]
```

---

## 5. Implementation File Architecture

```
lib/
├── core/
│   ├── config/app_env.dart                        # Groq API Key & Model getters
│   ├── routes/
│   │   ├── route_names.dart                       # /support-chat & /admin/support
│   │   └── app_router.dart                        # GoRouter definitions
│   └── constants/app_constants.dart               # support_chats collections
├── data/
│   ├── models/
│   │   ├── support_chat_model.dart                # Chat session model
│   │   └── support_message_model.dart             # Message model (User/AI/Agent)
│   └── services/
│       ├── support_chat_service.dart              # Firestore stream & CRUD
│       └── groq_ai_service.dart                   # Groq API + Llama 3.3 + Context
└── features/
    ├── support/presentation/
    │   ├── providers/support_chat_provider.dart   # Riverpod Chat StateNotifier
    │   ├── screens/support_chat_screen.dart       # Customer Live Chat UI
    │   └── widgets/
    │       ├── chat_bubble.dart                   # Beautiful message bubbles
    │       ├── typing_indicator.dart              # Live dot pulse animation
    │       └── escalation_banner.dart             # Live status & Human handoff
    └── admin/support/presentation/screens/
        ├── admin_support_inbox_screen.dart        # Escalated / AI Active / Closed Tabs
        └── admin_support_chat_screen.dart         # Live 2-way admin intervention
```

---

## 6. Testing Checklist (તમારી ચકાસણી માટે)

- [x] Home Screen ના App Bar માં ✨ Support Icon ક્લિક થાય છે.
- [x] Profile Screen માં "24×7 AI Support Assistant" રો ક્લિક થાય છે.
- [x] Quick Suggestion Chip દબાવવાથી આપોઆપ પ્રશ્ન મોકલાય છે.
- [x] AI Llama 3.3 તરફથી ઝડપી રીપ્લાય અને 👍 / 👎 ફીડબેક દેખાય છે.
- [x] "Talk to Agent" દબાવવાથી ચેટ એસ્કેલેટ થાય છે.
- [x] Admin Panel (`Admin > More > Customer Support Inbox`) માં એસ્કેલેટેડ ચેટ દેખાય છે.
- [x] એડમિન રીપ્લાય આપે ત્યારે કસ્ટમરને લાઈવ જવાબ મળે છે.
- [x] "End Chat" પર ક્લિક કરવાથી 1-5 Star CSAT Rating ડાયલોગ ખુલે છે.
