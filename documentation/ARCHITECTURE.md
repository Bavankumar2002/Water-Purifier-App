# Architecture & Deployment Guide

## 1. Shared Firestore Collections
Both `mobile_app` (Flutter) and `admin_panel` (Next.js) connect to the same Firebase project and use the following collections:
- `users`: Customer, dealer, and admin profiles (`role`, `fcmToken`, `status`)
- `dealers`: Dealer business & GST verification (`status`: `pending` | `approved` | `rejected` | `suspended`)
- `products`: Water purifier catalog with `customerPrice`, `dealerPrice`, `minBulkQty`, `stock`, and Cloudinary `images`
- `categories`: Product categories
- `carts`: Active shopping carts per user
- `orders` & `order_items`: Synchronized orders with shared `orderRef` (e.g., `WP-20261218-XXXX`)
- `addresses`: Saved customer/dealer addresses
- `service_bookings`: Installation, repair, and maintenance bookings
- `notifications`: Real-time in-app & FCM push notifications
- `inventory`: Stock tracking synced with `products`
- `automation_logs`: Logs from n8n Instagram AI automation

## 2. Real-Time Sync Flow
1. Customer/Dealer places an order in Flutter (`mobile_app`) -> writes to `orders` and `order_items`.
2. Next.js Admin (`admin_panel`) receives the order instantly via Firestore `onSnapshot` listener.
3. Cloud Function `onOrderCreated` decrements `products.stock` & `inventory` and creates a confirmation notification.
4. Admin updates order status in Next.js -> Cloud Function `onOrderUpdated` creates a notification and sends an FCM push to the Flutter user's `fcmToken`.
5. Flutter `myOrdersProvider` streams the updated status in real time with the exact same `orderRef`.

## 3. Vercel Deployment (`admin_panel/`)
1. Import the repository into Vercel and set Root Directory to `admin_panel`.
2. Add all environment variables from `admin_panel/.env.example` in Vercel Project Settings.
3. Deploy — `npm run build` produces the production bundle.
