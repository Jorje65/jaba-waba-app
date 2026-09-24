# Jaba Waba Customer APK - Setup Instructions

## Prerequisites
- Flutter SDK 3.5+
- Android Studio / VS Code
- Firebase project: `jaba-waba-46243`

## Firebase Setup (Required before first build)

1. Go to https://console.firebase.google.com/project/jaba-waba-46243
2. Add an Android app with package name: `com.example.jaba_waba`
3. Download `google-services.json`
4. Place it at: `android/app/google-services.json`

## Build APK

```bash
flutter pub get
flutter build apk --release
```

The APK will be at: `build/app/outputs/flutter-apk/app-release.apk`

## Environment

- Customer API: https://jaba-waba.vercel.app
- Rider API: https://jaba-waba-delivery.vercel.app
- Maps API Key: configured in AndroidManifest.xml
- Firebase Project: jaba-waba-46243

## App Structure

```
lib/
├── main.dart              # Entry point, Firebase init, providers
├── theme.dart             # Premium color palette & theme
├── config/
│   ├── env.dart           # API URLs, keys
│   └── router.dart        # go_router navigation
├── models/                # Data models
├── services/              # API, auth, cart, notifications
├── screens/               # All app screens (25 screens)
└── widgets/               # Reusable components
```

## Screens Implemented
1. Splash (animated logo)
2. Onboarding (3 pages)
3. Login (phone + country code)
4. OTP verification
5. Home (hero, mood row, products, wellness tip)
6. Shop (grid with filters)
7. Product Detail (size, qty, add to cart)
8. Mood/Energy Selector (6 moods + recommendations)
9. Cart (qty controls, discount, summary)
10. Checkout (delivery details, order placement)
11. Order Tracking (status timeline, map placeholder)
12. Orders History
13. Profile
14. Loyalty & Rewards (points, tiers)
15. Wellness Tips
16. Mini Games (daily spin wheel)
17. Notifications

## Backend Endpoints Added
- GET /api/orders/[id] - Order detail
- POST /api/delivery - Delivery fee calculation
- POST /api/feedback - Submit feedback
- POST /api/ratings - Submit rating
- GET /api/wellness-tips - Wellness content
- POST /api/notifications - FCM token registration
