# AquaPure Water Purifier Platform

Complete Water Purifier E-Commerce, Dealer Wholesale, Service Booking, Admin Dashboard, and AI Instagram Automation platform.

## Project Structure

```
Water-Purifier-App/
├── mobile_app/       # Flutter Android App (Material 3, Riverpod, GoRouter, Firebase, Razorpay)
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

### 3. Flutter Android App (`mobile_app/`)
1. Run `flutterfire configure` inside `mobile_app/` to connect to the **same** Firebase project.
2. Run on Android:
   ```bash
   cd mobile_app
   flutter pub get
   flutter run
   ```
