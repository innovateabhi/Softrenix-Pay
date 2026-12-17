<div align="center">

<img src="assets/readme/softrenix-pay-icon.png" alt="Softrenix Pay gold geometric emblem" width="148" />

# Softrenix Pay

<img src="assets/readme/softrenix-pay-banner.gif" alt="Softrenix Pay — Self-hosted payment orchestration. Create orders, accept UPI payments, verify with trusted providers and deliver signed payment events." width="920" />

[![Laravel](https://img.shields.io/badge/Laravel-12-D4AF70?style=for-the-badge&logo=laravel&logoColor=white&labelColor=241610)](https://laravel.com/)
[![PHP](https://img.shields.io/badge/PHP-8.2%2B-D4AF70?style=for-the-badge&logo=php&logoColor=white&labelColor=241610)](https://www.php.net/)
[![MySQL](https://img.shields.io/badge/MySQL-8.x-D4AF70?style=for-the-badge&logo=mysql&logoColor=white&labelColor=241610)](https://www.mysql.com/)
[![License](https://img.shields.io/badge/Upstream%20License-MIT-D4AF70?style=for-the-badge&labelColor=241610)](LICENSE)

[![UPI](https://img.shields.io/badge/Payments-UPI-C49A50?style=flat-square&labelColor=120D0B)](#-payment-lifecycle)
[![Webhooks](https://img.shields.io/badge/Webhooks-HMAC--SHA256-C49A50?style=flat-square&labelColor=120D0B)](#-webhook-integration)
[![Environments](https://img.shields.io/badge/Environments-Live%20%7C%20Sandbox-C49A50?style=flat-square&labelColor=120D0B)](#-sandbox-testing)
[![Status](https://img.shields.io/badge/Status-Development%20%26%20Validation-C49A50?style=flat-square&labelColor=120D0B)](#-project-status)

**A UPI-first, self-hosted payment management platform for Softrenix Technologies.**

*Designed for controlled merchant deployments, personal applications and client projects.*

[Overview](#-overview) · [Features](#-capabilities) · [Architecture](#-system-architecture) · [Installation](#-local-development-on-windows-11) · [API](#-merchant-api) · [Security](#-security--production-readiness)

</div>

---

## 🏛️ Overview

**Softrenix Pay** is a branded adaptation of an open-source Laravel payment management project. It is intended to connect applications to merchant-owned payment accounts, coordinate checkout, track payment orders and notify the originating application when a trusted verification process establishes the result.

Instead of building a separate payment subsystem for every application, a developer can integrate one consistent order API and a verified event receiver.

| Layer | Responsibility |
| :--- | :--- |
| **Softrenix Pay** | Merchant dashboard, payment orders, checkout coordination, transaction visibility and event delivery |
| **Approved payment provider** | Actual payment processing, provider-backed status verification and settlement under the merchant's agreement |
| **Client application** | Business order, authenticated backend integration, webhook validation and fulfillment |
| **Merchant account** | Own approved receiving account and provider credentials |

> [!IMPORTANT]
> This project is payment orchestration software, not a bank, licensed payment aggregator or payment network. It is not intended to collect or pool unrelated merchants' funds. Actual live payment processing depends on provider approval, applicable terms and a validated integration.

### 🎯 Design principles

- **Merchant ownership:** Each client uses its own approved merchant payment account.
- **Verifiable outcomes:** A checkout redirect or customer-supplied screenshot never proves payment.
- **Developer-first integration:** Predictable endpoints, identifiable orders and event-driven updates.
- **Self-hosted control:** Application configuration and transaction records stay within the operator's chosen infrastructure.
- **Separation of environments:** Real financial activity must never be confused with simulated test activity.

## ✨ Capabilities

The following capability set is documented by the upstream project. Availability and correctness in the Softrenix Pay fork must be checked against the installed revision.

| Module | Capabilities |
| :--- | :--- |
| 🧾 **Orders** | Create orders with distinct references; inspect payment status and expiry |
| 📱 **Checkout** | Dynamic UPI QR codes, UPI intents and hosted payment pages |
| 🔎 **Verification** | Provider-specific status checks and controlled manual reference review |
| 🏢 **Merchant management** | Isolated merchant configuration, credentials and payment accounts |
| 💳 **Payment accounts** | Selection of eligible business accounts and configured operational limits |
| 🔔 **Event delivery** | Authenticated order notifications, retry handling and delivery history |
| 🧪 **Test environment** | Dedicated credentials and simulated payment outcomes |
| 🛠️ **Administration** | Merchant oversight, order inspection and administrative monitoring |
| 🔐 **Access control** | Backend API credentials, merchant scoping and allowed redirect hosts |
| 📦 **Deployment** | Laravel source deployment and upstream browser-based installation workflow |

### 🌐 Provider integrations

| Integration | Upstream support | Softrenix Pay deployment status |
| :--- | :--- | :--- |
| PhonePe Payment Gateway | Documented adapter | Requires approved account, credentials and testing |
| Paytm Payment Gateway | Documented adapter | Requires approved account and verification |
| Paytm for Business | Documented verification integration | Verify current provider access and permitted usage |
| Manual UTR review | Documented fallback | Human review; never an automatic proof of payment |
| Other providers | Extensible verifier architecture | Planned; not yet claimed as implemented |

Provider support is **not** equivalent to a universal merchant account, free processing or live certification. Use only official, authorized interfaces. Do not rely on reverse-engineered private endpoints, scraped dashboards or notification matching for live financial decisions.

<details>
<summary><b>🧭 Explore the capability map</b></summary>

```mermaid
mindmap
  root((Softrenix Pay))
    Checkout
      Hosted payment page
      Dynamic UPI QR
      UPI intent
    Orders
      Merchant reference
      Payment status
      Expiry and review
    Verification
      Provider status API
      Transaction matching
      Manual review
    Merchants
      Account configuration
      API credentials
      Redirect allowlist
    Operations
      Webhook delivery
      Queue workers
      Scheduler
      Reconciliation
    Security
      Tenant isolation
      Timestamped signatures
      Replay protection
      Secret management
    Environments
      Sandbox simulation
      Approved live account
```

</details>

---

## 🏗️ System Architecture

### High-level design

```mermaid
flowchart LR
    C["Customer"] --> W["Merchant website"]
    W --> B["Merchant backend"]
    B -->|"Create / fetch order"| API

    subgraph SP["SOFTRENIX PAY"]
      direction TB
      API["Merchant API"] --> O["Order service"]
      O --> CH["Hosted checkout"]
      O --> DB[("MySQL")]
      CH --> V["Verification services"]
      V --> O
      O --> OUT["Durable event outbox"]
      OUT --> Q["Queue worker"]
      A["Merchant and admin dashboard"] --> O
      S["Scheduler"] --> V
      S --> OUT
    end

    C -->|"Opens checkout"| CH
    CH -->|"UPI / provider checkout"| P["Approved payment provider"]
    V <-->|"Authoritative status"| P
    P -->|"Settlement according to agreement"| M["Merchant bank account"]
    Q -->|"HMAC-signed event"| B
    B -->|"Validate and fulfill"| W

    classDef gold fill:#302016,stroke:#cba15b,color:#f3ddb1,stroke-width:2px
    classDef neutral fill:#181515,stroke:#806547,color:#f5e8d1
    class API,O,CH,V,OUT,Q gold
    class DB,A,S neutral
```

The diagram describes roles and trust boundaries; actual adapter behavior varies by provider.

### Component responsibilities

| Component | Function |
| :--- | :--- |
| API and middleware | Authenticate requests and resolve the merchant context |
| Order service | Manage order creation, account selection, references and transitions |
| Checkout | Present the amount, order identity and supported payment method |
| Verifier | Obtain a provider-reported result and evaluate its association with the order |
| Database | Persist application records and payment state |
| Outbox and worker | Queue, sign and deliver payment events without relying on a single web request |
| Scheduler | Trigger periodic verification, expiration checks and outstanding delivery processing |
| Merchant backend | Independently validate events and update the customer's business order |

## 🔄 Payment Lifecycle

```mermaid
sequenceDiagram
    autonumber
    actor Customer
    participant Shop as Merchant backend
    participant Pay as Softrenix Pay
    participant PG as Payment provider
    participant DB as Database
    participant Worker as Webhook worker

    Customer->>Shop: Place an order
    Shop->>Pay: Create payment order with merchant credentials
    Pay->>DB: Persist pending order
    Pay-->>Shop: Payment URL and reference
    Shop-->>Customer: Open checkout
    Customer->>PG: Authorize payment
    Pay->>PG: Request trusted transaction status
    PG-->>Pay: Provider result and transaction reference

    alt Matching verified success
      Pay->>DB: Record paid state and event
      Pay-->>Worker: Dispatch event from outbox
      Worker->>Shop: Signed order.paid notification
      Shop->>Shop: Validate signature, order and amount; deduplicate event
      Shop-->>Worker: Acknowledge durable processing
      Shop-->>Customer: Confirm order or grant access
    else Pending, uncertain or failed
      Pay->>DB: Retain appropriate unresolved state
      Shop-->>Customer: Display pending, expiry or review message
    end
```

### How does Softrenix Pay know which order was paid?

For example, two customers may both owe ₹499. Amount alone cannot distinguish their payments.

A reliable integration must bind the application order to a unique provider-supported reference, confirm the result using an authorized source and validate:

1. The merchant/payment account is the expected recipient.
2. The order or provider reference corresponds to the original request.
3. The received amount and currency match the expected values.
4. The provider reports an authoritative successful result.
5. The provider transaction identifier has not already been credited to another order.

A properly validated payment proves that an order received an associated payment, **not necessarily the real-world identity of the person who paid**. Someone else may pay on the customer's behalf. Provider-specific fields and limitations must be assessed before enabling an adapter.

### Logical order states

```mermaid
stateDiagram-v2
    [*] --> Pending
    Pending --> Paid: Trusted matching success
    Pending --> UnderReview: Uncertain evidence
    Pending --> Expired: Payment window closes
    UnderReview --> Paid: Verified evidence
    UnderReview --> Expired: Approved resolution
    Expired --> Paid: Supported late recovery
    Paid --> [*]
    note right of Expired
      Only the configured provider recovery
      policy may justify a later paid state.
    end note
```

This is a conceptual state view, not an exhaustive enum or claim that every provider supports every transition. Sandbox-only failure and timeout scenarios are tested separately. Never downgrade a fulfilled paid order using an older event.

---

## 🗄️ Data Architecture

The following is a **logical ER model**, not a literal migration schema. Inspect the actual migrations before adding constraints or changing storage.

```mermaid
erDiagram
    MERCHANT ||--o{ PAYMENT_ACCOUNT : configures
    MERCHANT ||--o{ PAYMENT_ORDER : creates
    PAYMENT_ACCOUNT ||--o{ PAYMENT_ORDER : serves
    PAYMENT_ORDER ||--o{ WEBHOOK_EVENT : emits
    WEBHOOK_EVENT ||--o{ DELIVERY_ATTEMPT : records

    MERCHANT {
      bigint id PK
      string display_name
      string status
    }
    PAYMENT_ACCOUNT {
      bigint id PK
      bigint merchant_id FK
      string provider
      boolean enabled
    }
    PAYMENT_ORDER {
      bigint id PK
      bigint merchant_id FK
      string order_reference
      string client_order_id
      decimal amount
      string currency
      string status
      datetime expires_at
    }
    WEBHOOK_EVENT {
      string event_id PK
      bigint order_id FK
      bigint event_sequence
      string event_type
    }
    DELIVERY_ATTEMPT {
      bigint id PK
      string event_id FK
      int response_status
      datetime attempted_at
    }
```

**Data-handling goals:** preserve merchant boundaries, use exact monetary values (decimal or integer minor units), protect secrets, retain a defensible transaction audit trail and back up the database with a tested restoration procedure.

## ⚙️ Technology Stack

<div align="center">

| Application | Infrastructure | Integration |
| :---: | :---: | :---: |
| [![Laravel](https://img.shields.io/badge/Laravel-12-241610?style=flat-square&logo=laravel&logoColor=F2D18A)](https://laravel.com/) | [![MySQL](https://img.shields.io/badge/MySQL-8.x-241610?style=flat-square&logo=mysql&logoColor=F2D18A)](https://www.mysql.com/) | ![REST](https://img.shields.io/badge/REST-JSON-241610?style=flat-square&logoColor=F2D18A) |
| [![PHP](https://img.shields.io/badge/PHP-8.2%2B-241610?style=flat-square&logo=php&logoColor=F2D18A)](https://www.php.net/) | [![Nginx](https://img.shields.io/badge/Nginx%20%2F%20Apache-Web-241610?style=flat-square&logo=nginx&logoColor=F2D18A)](https://nginx.org/) | ![Security](https://img.shields.io/badge/HMAC-SHA256-241610?style=flat-square) |
| ![Blade](https://img.shields.io/badge/Blade-JavaScript-241610?style=flat-square&logo=javascript&logoColor=F2D18A) | ![Queue](https://img.shields.io/badge/Laravel-Queue-241610?style=flat-square) | ![UPI](https://img.shields.io/badge/UPI-Checkout-241610?style=flat-square) |
| [![Vite](https://img.shields.io/badge/Vite-Build-241610?style=flat-square&logo=vite&logoColor=F2D18A)](https://vite.dev/) | ![Scheduler](https://img.shields.io/badge/Cron-Scheduler-241610?style=flat-square) | ![Webhook](https://img.shields.io/badge/Webhook-Events-241610?style=flat-square) |

</div>

The source uses Composer for PHP dependencies and Node.js/npm for frontend assets. MySQL or a supported MariaDB version is required for installations; SQLite is an upstream test dependency, not a substitute for the production database.

## 📂 Project Structure

```text
softrenix-pay/
├── app/
│   ├── Http/              # Controllers and middleware
│   ├── Models/            # Eloquent domain models
│   ├── Services/          # Payment orchestration
│   │   └── Verifiers/     # Provider-specific verification
│   └── Jobs/              # Asynchronous processing
├── bootstrap/             # Application initialization
├── config/                # Laravel configuration
├── database/              # Migrations, factories and seeders
├── docs/                  # Technical and deployment documentation
├── public/                # Only this directory is publicly served
├── resources/
│   ├── views/             # Blade templates
│   ├── css/               # UI styles
│   └── js/                # Frontend behavior
├── routes/                # Application endpoints
├── storage/               # Runtime state and logs
├── tests/                 # Automated tests
├── assets/
│   └── readme/             # Softrenix Pay documentation graphics
├── .env.example
├── artisan
├── composer.json
├── package.json
├── LICENSE
└── README.md
```

Representative upstream layout plus the supplied documentation assets; the installed fork may differ.

---

## 🚀 Local Development on Windows 11

### Prerequisites

- Git
- PHP 8.2 or newer with Laravel's required extensions, including PDO MySQL
- Composer 2
- Compatible Node.js LTS and npm
- MySQL 8.x or a supported MariaDB release

Check availability from PowerShell:

```powershell
git --version
php --version
composer --version
node --version
npm --version
mysql --version
```

### 1. Obtain the source

If you already cloned your Softrenix Pay fork, open that directory instead. For a fresh upstream clone:

```powershell
git clone https://github.com/mynkdev-21/upi-gateway.git softrenix-pay
cd softrenix-pay
```

### 2. Install dependencies

```powershell
composer install
npm ci
npm run build
```

Review dependency versions and audit results before deploying. Use the committed lockfiles for repeatability.

### 3. Prepare a local database

Create a fresh MySQL database named `softrenix_pay` and a dedicated local database user. Do not reuse production credentials.

For an uninitialized environment:

```powershell
Copy-Item .env.example .env
php artisan key:generate
```

Skip these two commands for an existing configured installation; do not overwrite its environment or rotate its application key casually.

Set the appropriate local environment values:

```dotenv
APP_NAME="Softrenix Pay"
APP_ENV=local
APP_DEBUG=true
APP_URL=http://127.0.0.1:8000

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=softrenix_pay
DB_USERNAME=softrenix_local
DB_PASSWORD=CHANGE_TO_YOUR_LOCAL_PASSWORD

QUEUE_CONNECTION=database
SESSION_DRIVER=database
SESSION_ENCRYPT=true
ALLOW_REGISTRATION=false
```

This example is for local development, not a deployable production secret file.

### 4. Complete first-time setup

```powershell
php artisan serve --host=127.0.0.1 --port=8000
```

Open **http://127.0.0.1:8000/install** and follow the installer available in the installed revision. Use the wizard's dedicated requirements, database, migration and administrator steps. If the fork has changed the installation workflow, follow its actual installer documentation.

Do not disable the installer lock or manually flag an incomplete installation as successful.

### 5. Run background processing

After installation, open additional terminals from the same project directory:

```powershell
# Terminal 2 — queued jobs
php artisan queue:work
```

```powershell
# Terminal 3 — Laravel scheduler
php artisan schedule:work
```

For editing frontend assets, optionally start the Vite development server in another terminal:

```powershell
npm run dev
```

Stop local processes with **Ctrl+C** in their terminals. Use `php artisan schedule:list` to confirm scheduled commands and `php artisan queue:failed` to inspect failed jobs.

### 6. First login and setup

- Sign in with the administrator account created by your installer.
- Configure a test merchant and its Sandbox API credentials.
- Set an authorized test return domain if required.
- Configure the test webhook URL and signing secret.
- Create test orders and exercise different payment outcomes.
- Leave real merchant credentials disconnected until all live-readiness checks pass.

## 📡 Merchant API

### API surface

| Method | Endpoint | Purpose |
| :--- | :--- | :--- |
| POST | `/api/v1/orders` | Create a payment order |
| GET | `/api/v1/orders/{id}` | Retrieve its current status |
| GET | `/api/v1/accounts` | Fetch configured eligible payment accounts |

The upstream application exposes its API reference at `/docs`. Check that route in your fork before integrating.

### Authentication

Merchant requests include server-side credentials:

```http
X-Api-Key: YOUR_API_KEY
X-Api-Secret: YOUR_API_SECRET
Content-Type: application/json
```

Store these values on the merchant server. Never embed them in browser JavaScript, static HTML, mobile application bundles or public Git commits.

### Create a Sandbox order

Example for PowerShell on Windows. Substitute credentials from your **Sandbox** dashboard.

```powershell
$headers = @{
  "X-Api-Key" = $env:SOFTRENIX_TEST_API_KEY
  "X-Api-Secret" = $env:SOFTRENIX_TEST_API_SECRET
}

$payload = @{
  amount = 499
  client_order_id = "TEST-STORE-0001"
} | ConvertTo-Json

$order = Invoke-RestMethod `
  -Uri "http://127.0.0.1:8000/api/v1/orders" `
  -Method Post `
  -Headers $headers `
  -ContentType "application/json" `
  -Body $payload

$order.data
```

Illustrative response (not an actual issued order):

```json
{
  "success": true,
  "data": {
    "order_id": "ORDEXAMPLE20261217",
    "client_order_id": "TEST-STORE-0001",
    "amount": "499.00",
    "currency": "INR",
    "status": "pending",
    "environment": "sandbox",
    "test": true,
    "payment_url": "http://127.0.0.1:8000/pay/ORDEXAMPLE20261217"
  }
}
```

Use the returned `payment_url` rather than inventing the checkout route. The real response and reference will depend on the installed revision.

### Retrieve order state

```powershell
$id = $order.data.order_id
Invoke-RestMethod `
  -Uri "http://127.0.0.1:8000/api/v1/orders/$id" `
  -Method Get `
  -Headers $headers
```

A merchant may provide an HTTPS return URL during creation, if the hostname is on its configured allowlist. The return page should show or retrieve the current state from the merchant backend. Never fulfill an order solely because the browser redirected to a success page.

## 🔔 Webhook Integration

A webhook is an HTTP request from Softrenix Pay to a merchant-controlled backend when an order event occurs.

Example merchant receiver (replace the reserved example hostname):

```text
https://merchant.example.com/webhooks/softrenix-pay
```

Configure the endpoint and independent signing secret from the merchant's API/webhook settings for the correct environment.

### Event catalogue

| Event | Meaning |
| :--- | :--- |
| `order.paid` | Gateway reports a verified paid state |
| `order.expired` | The payment window closed |
| `order.under_review` | Further verification is needed |
| `order.failed` | Sandbox failure simulation |
| `order.pending` | Sandbox pending simulation |
| `order.timeout` | Sandbox timeout simulation |

Actual events depend on gateway revision and environment. A paid event may arrive after an expired event where late-payment recovery is supported.

### Authenticity check

```mermaid
flowchart TD
    A["Receive raw HTTP body"] --> B{"Expected environment and signature format?"}
    B -->|No| R["Reject"]
    B -->|Yes| C{"Timestamp within tolerance?"}
    C -->|No| R
    C -->|Yes| D["Recompute HMAC using matching secret"]
    D --> E{"Constant-time comparison valid?"}
    E -->|No| R
    E -->|Yes| F{"Valid stored order and expected amount?"}
    F -->|No| X["Quarantine or reject; investigate"]
    F -->|Yes| G{"Event ID previously processed?"}
    G -->|Yes| H["Acknowledge duplicate without side effects"]
    G -->|No| I["Check order state and event sequence"]
    I --> J["Commit acceptance and business update atomically"]
    J --> K["Return 2xx"]
```

The upstream signature format uses `X-Signature` with a timestamp and digest, e.g. `t=...,v1=...`. Its standard replay tolerance is 300 seconds. The digest is HMAC-SHA256 over the timestamp, a literal period and the original request body — not parsed and reserialized JSON.

```php
<?php
// Illustrative authentication helper; not a complete webhook endpoint.
function validSoftrenixSignature(
    string $rawBody,
    string $signature,
    string $secret,
    int $now
): bool {
    if ($secret === '' || !preg_match(
        '/^t=(\d+),v1=([a-f0-9]{64})$/D',
        $signature,
        $parts
    )) {
        return false;
    }

    $timestamp = (int) $parts[1];
    if (abs($now - $timestamp) > 300) {
        return false;
    }

    $expected = hash_hmac(
        'sha256',
        $parts[1] . '.' . $rawBody,
        $secret
    );

    return hash_equals($expected, $parts[2]);
}
```

A complete merchant receiver must also validate the event schema, merchant/environment association, expected currency and amount, and order reference. Deduplicate the **signed** event ID with a database uniqueness constraint, check state/sequence under a transaction, and acknowledge only after durable acceptance. Keep external fulfillment idempotent (e.g. use a transactional outbox). Monitor failed deliveries and reconcile unclear states via the authenticated order API.

> [!CAUTION]
> A valid webhook signature establishes who sent the message and whether it was modified. It does not independently establish that a bank transferred money. The gateway must already have trustworthy payment verification before emitting a paid result.

## 💳 PhonePe Payment Gateway Integration

PhonePe is listed among the upstream verifier integrations. The intended Softrenix Pay configuration is a supported merchant deployment using **official PhonePe PG credentials**, rather than unauthorized access to an ordinary QR account.

1. Onboard the business with the provider and complete its required checks.
2. Review current per-method pricing, settlement policies and permissible use.
3. Obtain the credentials that correspond to the authorized integration version.
4. Configure the supported provider adapter in Sandbox or its approved test environment.
5. Implement and test the provider's current status-verification and callback requirements.
6. Validate order-to-transaction binding, amount, currency, receiving account and duplicate handling.
7. Enable live mode only after approval, reconciliation tests and production security checks.

Do not confuse the provider-to-gateway callback with Softrenix Pay's gateway-to-merchant webhook. They are separate interfaces, with separate authentication and secret-management requirements.

Official resource: [PhonePe Payment Gateway pricing](https://business.phonepe.com/payment-gateway/pricing).

Provider pricing, onboarding eligibility and permitted API capabilities may change. Softrenix Pay does not promise permanently free transactions, zero MDR for every method, instant settlement or a guaranteed approval.

---

## 🧪 Sandbox Testing

Sandbox activity must never create a real payment credit or trigger a production fulfillment action.

| Test scenario | Expected outcome |
| :--- | :--- |
| Create test order | Order created in the isolated test environment |
| Successful provider simulation | One test-only paid transition |
| Pending provider result | No paid state or fulfillment |
| Declined or timed-out payment | Appropriate test outcome; no fulfillment |
| Stale or invalid signature | Webhook rejected |
| Duplicate event ID | No duplicate fulfillment |
| Older event arrives late | Current state is not regressed |
| Amount or account mismatch | Not automatically credited |
| Same transaction reused | Rejected or flagged for investigation |
| Wrong merchant credentials | Access denied |
| Return URL outside allowlist | Rejected |
| Sandbox event sent to live handler | Rejected |
| Provider or queue outage | Recoverable state; no unsupported success assertion |
| Expired order later reports success | Apply only validated provider recovery policy |
| Queue or scheduler restart | Verify pending work is recovered |
| Two simultaneous payments of ₹499 | Each credited only to its correctly associated order |

Run the upstream automated suite in a dedicated test environment:

```powershell
composer run test
```

Review `phpunit.xml` and test database settings before running any test suite. Automated and manual test results must be recorded for this fork; passing upstream tests alone does not prove that the branded deployment is financially safe.

## 🛡️ Security & Production Readiness

### Defense-in-depth checklist

- [ ] HTTPS with a valid certificate and secure session settings.
- [ ] `APP_ENV=production` and `APP_DEBUG=false` when deployed.
- [ ] Unique application key stored privately; controlled rotation procedure.
- [ ] Dedicated, least-privileged database and application accounts.
- [ ] Strong administrator authentication and restricted signups.
- [ ] Separate merchant, Sandbox and Live secrets.
- [ ] Secret rotation, encrypted sensitive storage and redacted logs.
- [ ] Verified tenant isolation and authorization on every protected resource.
- [ ] Verified callback destination restrictions and server-side request protections.
- [ ] Authenticated provider status and reliable order-to-transaction matching.
- [ ] Webhook timestamp validation, constant-time comparison and deduplication.
- [ ] No untrusted client data used to mark a payment paid.
- [ ] Public document root restricted to `public/`.
- [ ] No exposure of environment files, private storage, source code or backups.
- [ ] Restricted file permissions and installation lock preserved.
- [ ] Patched OS, PHP and frontend/backend dependencies.
- [ ] Queue, scheduler, delivery failures and unresolved orders monitored.
- [ ] Backup restoration tested; incident response and reconciliation procedure documented.
- [ ] Provider agreement and merchant-specific approval confirmed.
- [ ] Real-device live payment tests and security review completed.

### Responsible use

Use registered accounts for approved business activity. Any payment-account selection or rotation must obey provider and bank limits; it must never be used to circumvent transaction restrictions.

For client work, onboard each client under their own authorized merchant setup, keep their data and credentials separate and clarify who owns refund, reconciliation and customer-support responsibilities. Do not store UPI PINs, banking passwords or card security codes.

This is a development documentation draft, not an independent security audit, compliance certification or legal opinion. The operator must assess applicable rules with appropriate professionals and providers before accepting live payments.

## ☁️ Production Deployment

### Recommended topology

```mermaid
flowchart LR
    I["HTTPS traffic"] --> N["Nginx / Apache"]
    N --> L["Laravel / PHP-FPM"]
    L --> D[("Private MySQL")]
    W["Supervised queue worker"] --> D
    S["Scheduled Laravel task"] --> D
    L --> P["Approved payment provider"]
    W --> B["Merchant webhook receiver"]
    D --> BK["Encrypted backups"]
    L --> M["Monitoring"]
    W --> M

    classDef gold fill:#302016,stroke:#cba15b,color:#f3ddb1
    class L,D,W,S gold
```

- Use a supported VPS or compatible PHP hosting with HTTPS.
- Point the web server at the Laravel `public/` directory only.
- Configure MySQL privately and back up existing data before migrations.
- Deploy using the appropriate source or verified upstream production-package procedure.
- Complete the installation wizard or version-appropriate deployment process.
- Supervise queue workers and arrange the Laravel scheduler under the appropriate user.
- Configure production secrets out of band; never package a populated `.env`.
- Inspect application and worker logs, without exposing customer data.

On a Linux VPS, a typical scheduler entry follows this form (adapt the paths and user):

```cron
* * * * * cd /var/www/softrenix-pay && php artisan schedule:run
```

Use a process supervisor for the queue, and route scheduled-task output to controlled logs. Do not use `artisan serve` as the production web server.

Upstream deployment guides: [VPS](https://github.com/mynkdev-21/upi-gateway/blob/main/docs/VPS.md) · [Repository and installation documentation](https://github.com/mynkdev-21/upi-gateway).

## 🖼️ Product Experience

<div align="center">
<img src="assets/readme/softrenix-pay-icon.png" alt="Approved black, chocolate and gold Softrenix Pay emblem" width="120" />

**Obsidian · Espresso · Champagne Gold**

</div>

| Color | Hex | Intended use |
| :--- | :--- | :--- |
| ![Obsidian](https://img.shields.io/badge/-%230A0908-0A0908?style=flat-square) | `#0A0908` | App background |
| ![Espresso](https://img.shields.io/badge/-%233C2118-3C2118?style=flat-square) | `#3C2118` | Panels and brand surfaces |
| ![Gold](https://img.shields.io/badge/-%23D5AA57-D5AA57?style=flat-square) | `#D5AA57` | Primary accents |
| ![Champagne](https://img.shields.io/badge/-%23F1D18D-F1D18D?style=flat-square) | `#F1D18D` | Emphasis and typography accents |

Intended UI scope: merchant overview, orders, payment accounts, checkout, developer/API settings and operational event logs.

<details>
<summary><b>📸 Screenshot gallery — add real product captures after testing</b></summary>

After completing the branded frontend, capture the screens below using fictional/test data. Save them under `assets/readme/screenshots/` and add the corresponding Markdown image links.

| Screenshot | Suggested filename |
| :--- | :--- |
| Merchant dashboard | `dashboard.png` |
| Orders and transaction history | `orders.png` |
| Payment checkout | `checkout.png` |
| Payment verified result | `payment-result.png` |
| Developer API and webhooks | `developer.png` |
| Payment account settings | `payment-accounts.png` |

No fabricated dashboard screenshot or fake payment success proof is included.

</details>

## 🧭 Roadmap

| Phase | Scope | Status |
| :--- | :--- | :--- |
| 01 | Original Softrenix Pay brand identity | Logo designed |
| 02 | Local setup and feature verification | To validate |
| 03 | Payment-provider integration qualification | To validate |
| 04 | Merchant dashboard branding and UX refinements | Planned / verify fork |
| 05 | Reconciliation reports, alerting and stronger observability | Proposed |
| 06 | Isolated client deployments and deployment automation | Proposed |
| 07 | Additional provider adapters and permitted refund/invoice workflows | Proposed |

## 📍 Project Status

**Development and controlled validation.**

The baseline architecture, API and feature inventory reflect the publicly documented upstream repository. The private/local Softrenix Pay implementation, dependency state, provider agreement and successful end-to-end payment tests have not been independently verified for this README.

## ❓ FAQ

<details>
<summary><b>Will PhonePe, Google Pay and other UPI apps work?</b></summary>

Compatible UPI checkout flows depend on the configured provider, device, app and merchant account. Test the actual supported apps using the provider's authorized workflow.
</details>

<details>
<summary><b>Do I need a paid payment gateway account?</b></summary>

You need an authorized provider integration suited to the business. Fees depend on your provider, merchant agreement and payment method. Self-hosting the application does not eliminate provider fees or infrastructure costs.
</details>

<details>
<summary><b>Can the project work offline?</b></summary>

Local software development can operate with installed dependencies. Live payment verification, payment provider APIs and remote webhook delivery require network connectivity.
</details>

<details>
<summary><b>Can I integrate it into a client's website?</b></summary>

Yes as a technical integration, subject to the client's authorized merchant account, provider terms, secure configuration, applicable requirements and completed testing. Separate the client's funds and credentials from yours.
</details>

<details>
<summary><b>Does a UTR alone guarantee payment?</b></summary>

No. A reference supplied by a customer is not proof by itself. Match it to authoritative evidence, the correct account and order, the expected amount, and check that it has not already been used.
</details>

## 🤝 Contributing

1. Work on a branch and keep the upstream license notice.
2. Make a focused change and add tests for sensitive behavior.
3. Run relevant checks without real credentials or production databases.
4. Document API/database changes and migration risks.
5. Open a pull request describing the change and validation.

Report security defects privately using an appropriate maintainer channel rather than posting live credentials or exploitable deployment details in public issues.

## 📜 License & Acknowledgments

This project adapts [UPI Gateway by Mayank Singh / mynkdev-21](https://github.com/mynkdev-21/upi-gateway), distributed under the [MIT License](https://github.com/mynkdev-21/upi-gateway/blob/main/LICENSE).

Retain the upstream copyright attribution and full license text in the distributed fork. The Softrenix Pay branding, documentation and any additional modifications are distinct from the upstream work.

**Brand adaptation:** Abhinandan · Softrenix Technologies

**Upstream author:** Mayank Singh and contributors

Neither PhonePe, Paytm, NPCI nor any other payment provider is represented as the author, sponsor or endorser of this independent adaptation.

---

<div align="center">

<img src="assets/readme/softrenix-pay-icon.png" alt="Softrenix Pay" width="68" />

### Softrenix Pay
**Built for clarity. Designed for trust. Engineered for verifiable payment workflows.**

[![Developer](https://img.shields.io/badge/GitHub-innovateabhi-D4AF70?style=for-the-badge&logo=github&logoColor=white&labelColor=241610)](https://github.com/innovateabhi)
[![Upstream](https://img.shields.io/badge/Upstream-Open%20Source-D4AF70?style=for-the-badge&logo=github&logoColor=white&labelColor=241610)](https://github.com/mynkdev-21/upi-gateway)

[Back to top](#softrenix-pay)

</div>
