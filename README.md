# Jaba Waba — Customer App

The customer-facing Flutter mobile app for ordering Jaba Waba juices, tracking deliveries, and engaging with loyalty/wellness features.

## Features
- Browse & order cold-pressed and fizzy juices (mood-based discovery, promo banners)
- Cart & checkout with delivery address (map/Places), M-Pesa payment
- **Live delivery tracking** — watch the rider on a map in real time
- Loyalty points, referrals, games/spin rewards
- Wellness: hydration tracking, mood check-in
- Order history, ratings & feedback, subscriptions
- Dark/light theme

## Login
Phone-based customer accounts.

## Build
```bash
flutter pub get
flutter build apk --release
```

## Backend
Reads/writes via `jaba-waba-delivery` (api.jabawaba.co.ke).

## Related
Website equivalent: `jaba-waba` · Rider app lives in `jaba-waba-delivery/apps/rider`
