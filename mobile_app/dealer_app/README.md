# AquaPure Dealer App (`aquapure_dealer`)

Standalone Flutter Android application for **AquaPure** wholesale dealers.

## Features
- Dealer Sign In & Business/GST Registration (blocks customer accounts)
- Wholesale Dealer Pricing & Minimum Bulk Order quantities (when approved)
- Dealer Approval Status Banner (`pending` / `approved` / `rejected` / `suspended`)
- Bulk Cart, Checkout (Razorpay), Orders, Service Booking & Notifications
- Connected to the shared Firebase project (`water-purifier-app-6ffed`)

## Firebase Note
This project uses Android package name `com.aquapure.aquapure_dealer` so it can be installed side-by-side with the Customer app. Before enabling the `google-services` Gradle plugin or FCM for the dealer app, register `com.aquapure.aquapure_dealer` in the Firebase Console (`water-purifier-app-6ffed`), replace `android/app/google-services.json`, and update `lib/core/firebase_options.dart` with the dealer app's `appId`.

## Run
```bash
cd mobile_app/dealer_app
flutter pub get
flutter run
```
