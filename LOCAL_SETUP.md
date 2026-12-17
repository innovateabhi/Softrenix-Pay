# Local Development & Sandbox Setup Guide — Softrenix Pay

> **Company:** Softrenix Technologies  
> **Administrator:** Abhinandan Roy  
> **Upstream Repository:** `https://github.com/mynkdev-21/UPI-Gateway-saas` (MIT License preserved; baseline commit `65a9c9b`, local branch `local-dev-softrenix`)

---

## 1. Software Requirements & Installed Versions

| Component | Version / Details | Path / Notes |
|---|---|---|
| OS | Windows 11 (64-bit) | Local loopback only (`127.0.0.1`) |
| Git | `2.54.0.windows.1` | In `PATH` |
| PHP | `8.2.12` (ZTS) | `C:\xampp\php\php.exe` (all required extensions enabled: `pdo_mysql`, `pdo_sqlite`, `openssl`, `mbstring`, `tokenizer`, `json`, `curl`, `fileinfo`, `xml`, `bcmath`, `session`, `zip`) |
| Composer | `2.11.2` | `C:\xampp\php\composer.bat` |
| Database | MariaDB `10.4.32` | `C:\xampp\mysql\bin\mysql.exe` on `127.0.0.1:3306` |
| Node.js | `v24.19.0` | In `PATH` |
| npm | `11.17.0` | In `PATH` |

---

## 2. Application Architecture

- **Framework:** Laravel `^12.0` (`routes/web.php`, `routes/api.php`, `routes/console.php`, `bootstrap/app.php`)
- **Frontend:** Blade templates, Tailwind CSS v4 (`@tailwindcss/vite`), Vite `^7.0.7`, Axios `^1.11.0` (compiled to `public/build/`)
- **Authentication & Roles:**
  - Web: Session-based (`web` guard) on `App\Models\User` (`role`: `admin` or `merchant`; `approval_status`: `pending` / `approved` / `rejected`). Admin routes enforce `EnsureAdmin` + `password.confirm:,900`.
  - API: `AuthenticateApiKey` (`X-Api-Key`, `X-Api-Secret` with `hash_equals()`). Keys prefixed with `test_key_` route to `Order::SANDBOX`; all others route to `Order::LIVE`.
- **Checkout & Verification:**
  - Live/Hosted: `/pay/{order}`, `/pay/{order}/qr.svg`, `/pay/{order}/status`, `/pay/{order}/utr`. Concurrency is guarded by cache locks + `VerificationLease` columns on `orders`.
  - Sandbox: `/sandbox/pay/{order}` and `/sandbox/pay/{order}/simulate` (`SandboxCheckoutController`) handle `Order::SANDBOX` orders without touching Live totals or subscriptions.
- **Webhooks:** Transactional outbox (`WebhookOutboxService` + `WebhookOutboxDispatcher` + `SendWebhook` job) with `X-Signature: t=<unix>,v1=<hmac-sha256>`, separate Live/Sandbox encrypted secrets, 6-try exponential backoff, and SSRF protection (`SafeUrl::validate()` + `CURLOPT_RESOLVE`).
- **SaaS Billing:** `Plan`, `PlanPrice` (paise), `PlanEntitlement`, `Subscription`, `UsageCounter`, `Invoice`, `BillingPayment` (`ManualBillingProvider` — no auto-charge provider enabled).

---

## 3. Database Configuration

- **Host:** `127.0.0.1`
- **Port:** `3306`
- **Database:** `upi_gateway_local` (`utf8mb4_unicode_ci`)
- **User:** `upi_gateway_dev` (granted privileges **only** on `upi_gateway_local.*`)
- **Password:** Stored in `.env` (`DB_PASSWORD`, never commit `.env` to Git)
- **Automated Tests:** Configured in `phpunit.xml` to use isolated SQLite `:memory:` (`DB_CONNECTION=sqlite`) so running tests never touches `upi_gateway_local` or any personal databases.

---

## 4. Installation Wizard & Lock

1. The installer runs at `http://127.0.0.1:8001/install`.
2. Generate the private setup token locally when installing:
   ```powershell
   C:\xampp\php\php.exe artisan installer:token
   ```
3. After completing the wizard, `storage/installed` and `storage/installer-setup-lock` lock `/install` (returns **HTTP 403**).

---

## 5. Starting & Stopping the Gateway

Port `8001` is configured by default so your existing CareFlow server on port `8000` remains undisturbed.

### Start All Services (Server + Queue Worker + Scheduler)
```powershell
.\START_GATEWAY.ps1
```
Optional flags: `-Port 8001 -NoBrowser`

What it starts:
- Laravel HTTP server: `php artisan serve --host=127.0.0.1 --port=8001`
- Queue worker: `php artisan queue:work --tries=3 --timeout=90`
- Scheduler: `php artisan schedule:work`

### Stop Only This Project's Processes
```powershell
.\STOP_GATEWAY.ps1
```
`STOP_GATEWAY.ps1` reads `storage/logs/gateway-pids.json` and terminates only the tracked `php.exe` processes belonging to `d:\UPI-gateway-SaaS`, preserving MariaDB and unrelated PHP apps.

### Inspect Scheduled Tasks
```powershell
C:\xampp\php\php.exe artisan schedule:list
```
Configured schedules (`routes/console.php`):
- `webhooks:dispatch` (every minute)
- `orders:check-pending` (every minute)
- `billing:mark-overdue` (hourly)
- `billing:send-renewal-reminders` (hourly)
- `webhooks:offload-payloads` (daily)
- `webhooks:prune-logs` (daily)

---

## 6. Login URLs & Local Test Accounts

- **Landing Page:** `http://127.0.0.1:8001/`
- **Login (Admin & Merchant):** `http://127.0.0.1:8001/login`
- **Admin Panel:** `http://127.0.0.1:8001/admin` (Account: **Abhinandan Roy**, created during `/install`)
- **Merchant Dashboard:** `http://127.0.0.1:8001/dashboard`
- **API Docs:** `http://127.0.0.1:8001/docs`

**Local Demo Merchants (Sandbox Only):**
- `merchant-a@softrenix.local` (**Test Merchant A**, trial active, Sandbox API keys generated)
- `merchant-b@softrenix.local` (**Test Merchant B**, trial active, Sandbox API keys generated)
- *(Use the local test password set during provisioning or reset via Admin → Merchants / Tinker; never reuse for production.)*

**Demo Subscription Plans:**
- **Starter (Demo):** INR 199/month (500 orders/mo, 2 accounts)
- **Professional (Demo):** INR 499/month (5,000 orders/mo, 10 accounts)
- **Business (Demo):** INR 999/month (Unlimited orders/accounts)

---

## 7. Sandbox API & Checkout Testing

Retrieve your Sandbox `X-Api-Key` (`test_key_...`) and `X-Api-Secret` from **Dashboard → Settings**.

### List Active Accounts
```powershell
curl.exe -s http://127.0.0.1:8001/api/v1/accounts `
  -H "X-Api-Key: test_key_..." `
  -H "X-Api-Secret: <sandbox_secret>"
```

### Create a Sandbox Order (e.g., INR 199)
```powershell
curl.exe -s -X POST http://127.0.0.1:8001/api/v1/orders `
  -H "Content-Type: application/json" `
  -H "Accept: application/json" `
  -H "X-Api-Key: test_key_..." `
  -H "X-Api-Secret: <sandbox_secret>" `
  -d '{"amount":199,"client_order_id":"DEMO-199-001","customer_name":"Sandbox Tester"}'
```

### Check Order Status
```powershell
curl.exe -s http://127.0.0.1:8001/api/v1/orders/<order_id> `
  -H "X-Api-Key: test_key_..." `
  -H "X-Api-Secret: <sandbox_secret>"
```

### Simulate Outcomes in Browser
Open the returned `payment_url` (`http://127.0.0.1:8001/sandbox/pay/<order_id>`) to simulate:
- `success` (`paid`)
- `pending` (`pending`)
- `failed` (`failed`)
- `expired` (`expired`)
- `timeout` (HTTP 504, stays `pending`)
- `invalid_reference` (validation failure, stays `pending`)

---

## 8. Payment Verification & Provider Onboarding

- **Unofficial Paytm Business (`paytm_business`):** Disabled (`GATEWAY_ENABLE_PAYTM_BUSINESS=false`). Do not use for Live verification.
- **Official Paytm Payment Gateway (`paytm_pg`):** Requires official Paytm Merchant ID (`MID`), Merchant Key, Website name, and Sandbox/Production onboarding (`PaytmChecksum` + `/v3/order/status`).
- **Official PhonePe Payment Gateway (`phonepe_pg`):** Requires official PhonePe Standard Checkout v2 `Client ID`, `Client Secret`, `Client Version`, and OAuth token onboarding (`/checkout/v2/pay`, `/checkout/v2/order/{order_no}/status`).
- **Generic Manual UPI (`manual`):** Customer submits a 12-digit UTR; order enters `review` (`Order::REVIEW`) and is never marked `paid` automatically without authorized merchant/admin verification.

All Live payment integrations remain disabled/unconfigured in this local Sandbox setup.

---

## 9. Security Configuration & Limitations

- **Private Files:** Verified `/.env`, `/storage/logs/laravel.log`, and `/storage/installed` all return **HTTP 404**; `/install` returns **HTTP 403**.
- **Secrets:** `.env` is gitignored; `MAIL_MAILER=log` prevents outbound emails.
- **Local Dev Flags:** `.env` uses `APP_ENV=local`, `SESSION_SECURE_COOKIE=false`, `GATEWAY_WEBHOOK_ALLOW_INSECURE=true`, and `GATEWAY_ALLOW_INSECURE_REDIRECTS=true` for loopback HTTP testing. Never deploy with these local flags.
- **Regulatory Notice:** This is a self-hosted payment integration/orchestration platform for local Sandbox testing. It is not an RBI-licensed Payment Aggregator or NPCI-certified switch.

---

## 10. Troubleshooting

- **Windows `Installation Lock Unavailable`:** Fixed in `app/Support/InstallationManager.php` (`privateFileIsValid()`) to handle Windows NTFS `0666` stat modes while keeping POSIX `0600` enforcement on Linux/macOS.
- **MariaDB 10.4 `usage_counters` migration error:** Fixed in `database/migrations/2026_11_22_000001_create_saas_subscription_tables.php` by using `dateTime` for `period_start` and `period_end`.
- **Port `8001` already in use:** Run `.\STOP_GATEWAY.ps1` or pass `-Port 8002` to `.\START_GATEWAY.ps1`.
