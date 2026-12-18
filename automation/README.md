# AquaPure n8n Instagram AI Automation

This folder contains the n8n workflow (`instagram_ai_workflow.json`) that automates Instagram DM/comment replies using the live AquaPure product catalog stored in Cloud Firestore.

## How It Works
1. **Instagram Webhook Trigger**: Receives incoming DMs or comment events from Meta/Instagram Graph API.
2. **Fetch Active Products**: Calls the Firebase Cloud Function `n8nInstagramWebhook` (`GET`) to retrieve up-to-date RO/UV purifier models, prices, and stock.
3. **Generate AI Reply**: Uses an LLM to classify intent (`product_inquiry`, `dealer_inquiry`, `service_booking`) and generate a tailored response.
4. **Send Instagram DM Reply**: Replies directly to the user via Instagram Graph API.
5. **Log Automation to Firestore**: Posts the interaction summary to `n8nInstagramWebhook` (`POST`), which writes to the `automation_logs` collection in Firestore.

## Required n8n Environment Variables
- `FIREBASE_N8N_WEBHOOK_URL`: Deployed URL of `n8nInstagramWebhook` Cloud Function
- `N8N_WEBHOOK_SECRET`: Shared secret header (`x-webhook-secret`)
- `IG_BUSINESS_ACCOUNT_ID`: Instagram Business Account ID
- OpenAI / Gemini API credentials configured in n8n Credentials
- Facebook Graph API credentials configured in n8n Credentials
