# AquaPure n8n Instagram AI Automation (Free Gemini Tier)

This folder contains the n8n workflow (`instagram_ai_workflow.json`) that automates Instagram DM replies using **Google Gemini (`gemini-2.5-flash`)** and the live AquaPure product catalog stored in Cloud Firestore.

## n8n Cloud Endpoints
- **Workspace**: `https://bavan2002.app.n8n.cloud/`
- **Meta Callback / Production Webhook URL**: `https://bavan2002.app.n8n.cloud/webhook/instagram-webhook`

## How It Works
1. **Instagram Webhook Verify (GET)**: Handles Meta's `hub.challenge` verification using `META_VERIFY_TOKEN`.
2. **Instagram Webhook Trigger (POST)**: Immediately acknowledges Meta webhook events (`onReceived`).
3. **Normalize Instagram Payload**: Parses Meta's nested `entry[0].messaging[0]` payload (ignoring echo messages) and also supports direct test JSON (`{ senderId, username, message }`).
4. **Fetch Active Products**: Calls the Firebase Cloud Function `n8nInstagramWebhook` (`GET`) to retrieve up-to-date RO/UV purifier models, prices, and stock.
5. **Generate AI Reply (Gemini)**: Calls the Gemini REST API (`gemini-2.5-flash`) using the `x-goog-api-key` header to classify intent (`product_inquiry`, `dealer_inquiry`, `service_booking`, `general`) and return structured JSON.
6. **Parse AI Response**: Safely parses Gemini's response (stripping code fences if present) and normalizes `matchedProductId` to real JSON `null` when empty.
7. **Send Instagram DM Reply**: Replies directly to the user via Instagram Graph API using properly JSON-escaped text.
8. **Log Automation to Firestore**: Posts the interaction summary to `n8nInstagramWebhook` (`POST`), writing to the `automation_logs` collection in Firestore.

## Required n8n Variables / Environment Variables
- `GEMINI_API_KEY`: Your free Google AI Studio Gemini API key (paste directly into the **Generate AI Reply (Gemini)** node's `x-goog-api-key` header if `$env` is disabled on your n8n Cloud plan)
- `FIREBASE_N8N_WEBHOOK_URL`: Deployed URL of `n8nInstagramWebhook` Cloud Function
- `N8N_WEBHOOK_SECRET`: Shared secret header (`x-webhook-secret`)
- `IG_BUSINESS_ACCOUNT_ID`: Instagram Business Account ID
- `META_VERIFY_TOKEN`: Verify token configured in Meta App Webhooks
- **Facebook Graph API** credentials configured in n8n Credentials
