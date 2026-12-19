# AquaPure Water Purifier Platform

Complete Water Purifier E-Commerce, Dealer Wholesale, Service Booking, Admin Dashboard, and AI Instagram Automation platform.

## Project Structure

```
Water-Purifier-App/
├── mobile_app/
│   ├── customer_app/ # Flutter Android Customer App (com.aquapure.aquapure_mobile)
│   └── dealer_app/   # Flutter Android Dealer App (com.aquapure.aquapure_dealer)
├── admin_panel/      # Next.js 15 App Router Admin Dashboard (TypeScript, Tailwind CSS, Recharts, Zod)
├── backend/          # Shared Firebase Firestore Rules, Indexes & Cloud Functions
├── automation/       # n8n AI Instagram DM/Comment Automation Workflow
└── documentation/    # Architecture, Firestore Schema & Deployment Guides
```

## Quick Start

### 1. Shared Firebase Backend (`backend/`)
1. Create a Firebase project and enable **Authentication** (Email/Password), **Cloud Firestore**, and **Cloud Messaging**.
2. Deploy rules, indexes, and functions:
   ```bash
   cd backend
   firebase deploy --only firestore:rules,firestore:indexes,functions
   ```

### 2. Next.js Admin Panel (`admin_panel/`)
1. Copy `.env.example` to `.env.local` and fill in your Firebase Client, Firebase Admin SDK, and Cloudinary credentials.
2. Run locally or deploy to Vercel:
   ```bash
   cd admin_panel
   npm install
   npm run build
   npm run start
   ```

### 3. Flutter Android Apps (`mobile_app/`)
The customer and dealer apps are separate Flutter projects:
```bash
# Customer App
cd mobile_app/customer_app
flutter pub get
flutter run

# Dealer App
cd mobile_app/dealer_app
flutter pub get
flutter run
```
For the dealer app (`com.aquapure.aquapure_dealer`), register that package name in the same Firebase project before enabling `google-services` / FCM, then update `mobile_app/dealer_app/android/app/google-services.json` and `mobile_app/dealer_app/lib/core/firebase_options.dart`.
