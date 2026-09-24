# Jaba Waba Customer APK — Implementation Plan

## Current State Summary

### Existing Flutter App (jaba-waba-app)
- **Stack**: Flutter + Provider + http + Firebase Messaging
- **API Base**: `https://jaba-waba-delivery.vercel.app` (separate delivery backend)
- **Screens**: HomeScreen, ProductDetail, CartScreen, TrackingScreen
- **Services**: Api (products, delivery fee, orders), Cart (ChangeNotifier), Notifications (FCM)
- **Theme**: Premium palette (forest green, orange, gold, cream, dark)
- **Missing**: Auth, loyalty, mini-games, rider map, feedback, ratings, wellness tips, subscriptions, referrals, analytics, onboarding, profile, addresses, discounts, payments integration

### Existing Website Backend (jaba-waba)
- **Stack**: Next.js 16 + Prisma + PostgreSQL on Vercel
- **API Routes**: `/api/products`, `/api/orders`, `/api/admin/*`
- **DB Models**: Product, Customer, Order, OrderItem, Stock, Notification, ProductionBatch
- **CORS**: Only allows admin app origin currently
- **Missing from DB**: Rider, RiderLocation, DeliveryZone, Discount, Loyalty, Feedback, Rating, WellnessTip, Subscription, SavedAddress, MiniGameSession, Referral, Payment

### Key Observations
1. The APK points to a **different backend** (`jaba-waba-delivery.vercel.app`) than the website (`jaba-waba.vercel.app`). Need to clarify which is the canonical API.
2. No authentication exists anywhere — neither backend nor app.
3. Firebase Messaging is set up in the app but not initialized in `main.dart` (no `Firebase.initializeApp()`).
4. The tracking screen polls every 5s but has no map — just status display.
5. No M-Pesa integration exists yet.
6. Product data is duplicated: static in `products.ts` (with rich details) and in DB (basic fields).

---

## Implementation Phases

### PHASE 1: Foundation & Backend APIs (Backend-first)
*Estimated: 3-4 sessions*

#### 1.1 Database Schema Extension
Add missing Prisma models:
- `Rider` (id, name, phone, photo, rating, active)
- `RiderLocation` (riderId, lat, lng, heading, updatedAt)
- `DeliveryZone` (id, name, polygon/coords, baseFee, active)
- `Discount` (id, code, type, value, minOrder, maxUses, usedCount, validFrom, validTo, active)
- `LoyaltyAccount` (customerId, points, tier, referralCode)
- `LoyaltyTransaction` (id, customerId, points, type, description, createdAt)
- `Referral` (id, referrerId, referredId, status, rewardIssued)
- `Feedback` (id, customerId, orderId?, category, message, image?, rating?, status, createdAt)
- `Rating` (id, customerId, orderId, riderId?, riderRating?, productRating?, comment, createdAt)
- `WellnessTip` (id, title, body, productId?, image?, active, createdAt)
- `SavedAddress` (id, customerId, label, address, lat, lng, isDefault)
- `Subscription` (id, customerId, planName, items, frequency, nextDelivery, status)
- `Payment` (id, orderId, method, amount, mpesaRef?, status, createdAt)

#### 1.2 Customer Auth API
- `POST /api/auth/send-otp` — send OTP to phone (Africa's Talking / Twilio)
- `POST /api/auth/verify-otp` — verify & return JWT
- `POST /api/auth/google` — Google sign-in token exchange
- `GET /api/auth/me` — get current customer profile
- `PATCH /api/auth/profile` — update profile

#### 1.3 Customer-Facing API Endpoints
- `GET /api/products` — already exists, enrich with ingredients/benefits/goals
- `GET /api/products/[slug]` — product detail
- `GET /api/products/recommendations?mood=focus` — mood-based recommendations
- `POST /api/orders` — already exists, add auth + payment
- `GET /api/orders/mine` — customer's order history (auth required)
- `GET /api/orders/[id]` — order detail + tracking
- `GET /api/orders/[id]/tracking` — rider location + ETA
- `POST /api/payments/mpesa/stk` — initiate M-Pesa STK push
- `POST /api/payments/mpesa/callback` — M-Pesa callback
- `GET /api/delivery/zones` — available delivery zones
- `POST /api/delivery/fee` — calculate delivery fee
- `GET /api/discounts/validate?code=X` — validate discount code
- `GET /api/loyalty/balance` — loyalty points & tier
- `POST /api/loyalty/redeem` — redeem points
- `GET /api/wellness-tips` — list tips
- `POST /api/feedback` — submit feedback
- `POST /api/ratings` — submit rider/product rating
- `GET /api/notifications` — customer notifications
- `POST /api/notifications/register` — register FCM token
- `GET /api/referral/code` — get referral code
- `POST /api/referral/apply` — apply referral code
- `GET /api/subscriptions/mine` — customer subscriptions
- `POST /api/subscriptions` — create subscription
- `PATCH /api/subscriptions/[id]` — pause/resume/cancel

#### 1.4 CORS & Security
- Add customer app origin to CORS middleware
- Implement JWT auth middleware for customer routes
- Rate limiting on OTP, feedback, game rewards

#### 1.5 Real-time Infrastructure
- Firebase Realtime Database or Firestore for:
  - Order status changes (admin → customer)
  - Rider location updates (rider → customer)
- Alternative: WebSocket endpoint if preferred

---

### PHASE 2: App Architecture & Core Screens
*Estimated: 4-5 sessions*

#### 2.1 App Architecture Refactor
- Add `flutter_secure_storage` for JWT tokens
- Add `go_router` for navigation + deep links
- Add `firebase_core` initialization in main.dart
- Create folder structure:
  ```
  lib/
  ├── main.dart
  ├── app.dart
  ├── theme.dart
  ├── config/
  │   └── env.dart
  ├── models/
  │   ├── product.dart
  │   ├── order.dart
  │   ├── customer.dart
  │   ├── cart_item.dart
  │   └── ...
  ├── services/
  │   ├── api.dart (refactored with auth headers)
  │   ├── auth_service.dart
  │   ├── cart_service.dart
  │   ├── notification_service.dart
  │   ├── location_service.dart
  │   └── analytics_service.dart
  ├── providers/
  │   ├── auth_provider.dart
  │   ├── cart_provider.dart
  │   ├── order_provider.dart
  │   └── product_provider.dart
  ├── screens/
  │   ├── splash/
  │   ├── onboarding/
  │   ├── auth/
  │   ├── home/
  │   ├── shop/
  │   ├── product/
  │   ├── mood/
  │   ├── cart/
  │   ├── checkout/
  │   ├── tracking/
  │   ├── orders/
  │   ├── profile/
  │   ├── loyalty/
  │   ├── wellness/
  │   ├── games/
  │   ├── feedback/
  │   ├── notifications/
  │   └── settings/
  ├── widgets/
  │   ├── product_card.dart
  │   ├── bottom_nav.dart
  │   ├── premium_button.dart
  │   └── ...
  └── utils/
      ├── constants.dart
      └── formatters.dart
  ```

#### 2.2 Splash & Onboarding
- Animated splash with Jaba Waba logo
- 3-screen onboarding: "Choose Your Energy" / "Track Live" / "Earn Rewards"
- Skip/Get Started buttons
- Store `onboarding_complete` in SharedPreferences

#### 2.3 Authentication Screens
- Phone number input with KE country code
- OTP verification (6-digit)
- Optional Google sign-in button
- Guest browsing mode (limited features)
- Login gate before checkout

#### 2.4 Bottom Navigation Shell
- Home / Shop / Cart / Orders / Profile
- Badge on cart icon (item count)
- Smooth transitions

---

### PHASE 3: Product Experience
*Estimated: 2-3 sessions*

#### 3.1 Home Screen (Redesign)
- Hero banner (animated, matching website)
- "Choose Your Energy" mood selector
- Featured/Best Sellers horizontal scroll
- Quick Reorder section (if returning customer)
- Delivery ETA estimate
- Wellness tip of the day card
- Live offers banner

#### 3.2 Product Catalogue
- Grid/list toggle
- Filter chips: All / Cold Pressed / Fizzy / Bundles
- Sort: Best Sellers / Price / New
- Search
- Animated product cards with image, name, price, add-to-cart

#### 3.3 Product Detail
- Full-bleed product image with parallax
- Flavour description, ingredients, benefits
- Size selector (500ml / 1L or 500ml / 1L)
- Cold Pressed / Fizzy toggle where applicable
- Quantity selector
- Related products
- Reviews section (future)
- Add to Cart / Buy Now buttons

#### 3.4 Choose Your Energy (Mood Selector)
- Beautiful category cards: Focus, Recovery, Social Energy, Gym Fuel, Hangover Recovery, Creative Flow
- Tap → recommended products appear
- "Add to Cart" from recommendation
- Optional: quiz flow

---

### PHASE 4: Cart, Checkout & Payments
*Estimated: 2-3 sessions*

#### 4.1 Cart Screen
- Item list with quantity controls
- Size display
- Discount code input
- Loyalty points toggle
- Subtotal / Delivery Fee / Discount / Total
- "Proceed to Checkout" button

#### 4.2 Checkout Flow
- Address selection (saved addresses or new)
- Map pin drop for new address
- Delivery instructions
- Payment method selection
- Order summary
- Confirm button

#### 4.3 Payment Integration
- M-Pesa STK Push flow:
  1. Customer enters phone number
  2. App calls `/api/payments/mpesa/stk`
  3. STK push sent to customer's phone
  4. App polls payment status
  5. On success → order confirmed
- Cash on Delivery option (if admin enables)
- Payment status UI (pending → success/failed)

#### 4.4 Order Confirmation
- Success animation
- Order number display
- ETA estimate
- "Track Order" button
- "Continue Shopping" button

---

### PHASE 5: Order Tracking & Rider Integration
*Estimated: 2-3 sessions*

#### 5.1 Order History
- List of past orders with status badges
- Tap to view detail
- Reorder button

#### 5.2 Live Order Tracking
- Status timeline: Received → Confirmed → Preparing → Dispatched → Delivered
- Real-time status updates via Firebase listener
- Push notifications on status change

#### 5.3 Live Map (when dispatched)
- Google Maps / Mapbox integration
- Rider marker with smooth animation
- Route polyline
- ETA countdown
- Rider info card (name, photo, phone)
- Call/WhatsApp rider buttons
- Delivery destination marker

#### 5.4 Rider Rating (post-delivery)
- Star rating (1-5)
- Quick tags: "Fast", "Polite", "Careful"
- Optional comment
- Submit → sent to admin

---

### PHASE 6: Loyalty, Discounts & Referrals
*Estimated: 2 sessions*

#### 6.1 Loyalty Wallet Screen
- Points balance
- Current tier + progress bar
- Transaction history
- Available rewards
- Redeem button

#### 6.2 Discounts Engine
- Auto-apply eligible discounts at checkout
- Manual code entry
- "You saved KES X" display
- "Add X more for free delivery" nudge

#### 6.3 Referral System
- Unique referral code/link
- Share via WhatsApp/SMS
- Track referred friends
- Reward display

---

### PHASE 7: Engagement Features
*Estimated: 2-3 sessions*

#### 7.1 Wellness Tips
- Card-based feed
- Each tip links to a product
- Daily tip notification

#### 7.2 Mini-Games
- **Daily Spin Wheel**: Spin for points/discounts
- **Sudoku**: Simple 4x4 or 6x6 grid
- Reward on completion (configurable from admin)
- Rate limiting (1 spin/day, 3 games/day)

#### 7.3 Notifications Centre
- In-app notification list
- Read/unread state
- Deep link on tap (order, product, discount, etc.)
- Badge on bell icon

---

### PHASE 8: Profile & Settings
*Estimated: 1-2 sessions*

#### 8.1 Customer Profile
- Name, phone, email
- Saved addresses (add/edit/delete/set default)
- Favourite flavours
- Wellness preferences
- Order history link
- Loyalty info

#### 8.2 Settings
- Notification preferences
- Theme (light/dark — future)
- Language (English/Swahili — future)
- Help & Support (WhatsApp, FAQ)
- About / Terms / Privacy
- Logout

#### 8.3 Feedback Screen
- Category selector
- Message input
- Optional image upload
- Optional order reference
- Submit → admin receives

---

### PHASE 9: Subscriptions
*Estimated: 1-2 sessions*

#### 9.1 Subscription Plans
- Pre-built plans: Weekly Focus, Gym Recovery, Office Wellness
- Custom plan builder
- Frequency selector (weekly/bi-weekly/monthly)
- Delivery day picker

#### 9.2 Subscription Management
- View active subscriptions
- Pause / Resume / Cancel
- Change flavours
- Change delivery day

---

### PHASE 10: Polish, Testing & Build
*Estimated: 2-3 sessions*

#### 10.1 Animations & Micro-interactions
- Page transitions (slide, fade)
- Product card hover/tap effects
- Cart add animation
- Loading skeletons
- Pull-to-refresh
- Haptic feedback on key actions

#### 10.2 Offline & Error Handling
- Cached products for offline browsing
- Retry logic on network failures
- Graceful error states
- No-internet screen

#### 10.3 Analytics Integration
- Firebase Analytics events
- Key events: app_open, product_viewed, add_to_cart, checkout, payment, order_delivered

#### 10.4 Testing
- Unit tests for services
- Widget tests for key screens
- Integration test for order flow
- Manual testing checklist

#### 10.5 APK Build
- Configure signing
- Build release APK
- Build instructions documentation
- Environment variable template

---

## Dependencies to Add (pubspec.yaml)

```yaml
dependencies:
  # Existing
  flutter: { sdk: flutter }
  http: ^1.2.0
  provider: ^6.1.0
  intl: ^0.19.0
  shared_preferences: ^2.2.0
  cached_network_image: ^3.3.0

  # New - Core
  go_router: ^14.0.0
  flutter_secure_storage: ^9.0.0
  firebase_core: ^3.0.0
  firebase_messaging: ^15.0.0
  firebase_analytics: ^11.0.0
  cloud_firestore: ^5.0.0  # for real-time order/rider updates

  # New - UI
  shimmer: ^3.0.0
  flutter_animate: ^4.5.0
  lottie: ^3.0.0
  google_maps_flutter: ^2.6.0
  pin_code_fields: ^8.0.0

  # New - Auth
  google_sign_in: ^6.2.0

  # New - Utilities
  url_launcher: ^6.2.0
  image_picker: ^1.0.0
  geolocator: ^12.0.0
  permission_handler: ^11.0.0
```

---

## Questions for You Before Starting

1. **Which backend is canonical?** The app currently points to `https://jaba-waba-delivery.vercel.app` but the website is at `https://jaba-waba.vercel.app`. Are these the same? Should the customer app use the website backend?

2. **M-Pesa integration**: Do you have a Daraja API (Safaricom) account set up? I'll need:
   - Consumer Key & Secret
   - Shortcode / Till Number (I see 9209769 on the website)
   - Passkey
   - Callback URL

3. **OTP Provider**: Which SMS provider for OTP? Options:
   - Africa's Talking (popular in Kenya)
   - Twilio
   - Firebase Phone Auth (simplest, free tier available)

4. **Maps**: Google Maps API key available? Or prefer Mapbox?

5. **Rider app**: How does the rider app share location? Firebase Realtime DB? Firestore? Custom API?

6. **Firebase project**: Is there an existing Firebase project? I'll need `google-services.json` for Android.

7. **Do you want me to start with Phase 1 (backend APIs) or Phase 2 (app screens)?** I can work on both in parallel if you prefer visible progress on the app while backend is being built.

---

## Execution Order (Recommended)

For fastest visible progress:
1. **Phase 2.1-2.4** — App architecture + splash + auth screens + nav (visible immediately)
2. **Phase 1.1-1.2** — Backend schema + auth API (enables login to work)
3. **Phase 3** — Product experience (core value)
4. **Phase 4** — Cart + checkout + payments (revenue-critical)
5. **Phase 5** — Tracking + rider map (differentiator)
6. **Phase 6** — Loyalty + discounts (retention)
7. **Phase 7** — Engagement features (stickiness)
8. **Phase 8-9** — Profile + subscriptions (completeness)
9. **Phase 10** — Polish + build (ship)

Total estimated: ~20-25 focused sessions to complete all phases.
