# PAYTRACK / SMART MERCHANT
## SOFTWARE REQUIREMENTS SPECIFICATION (SRS) & SYSTEM DESIGN SPECIFICATION
**Document Reference:** PT-SRS-2026-V1.0  
**Status:** Approved / Baseline  
**Project:** PayTrack (Smart Merchant Mobile POS & Auto-Reconciliation)  
**Target Audience:** Project Evaluators, Developers, UI/UX Designers, Business Stakeholders  

---

## TABLE OF CONTENTS
1. [Executive Summary & Product Vision](#1-executive-summary--product-vision)
2. [Software Requirements Specification (SRS - IEEE 830 Standard)](#2-software-requirements-specification-srs)
   - 2.1 [Introduction & Purpose](#21-introduction--purpose)
   - 2.2 [System Scope](#22-system-scope)
   - 2.3 [Glossary & Non-Technical Definitions](#23-glossary--non-technical-definitions)
   - 2.4 [Overall System Description](#24-overall-system-description)
   - 2.5 [User Personas & Target Demographics](#25-user-personas--target-demographics)
   - 2.6 [Operating Environment & Dependencies](#26-operating-environment--dependencies)
   - 2.7 [Detailed Functional Requirements (Modules 1 to 6)](#27-detailed-functional-requirements)
   - 2.8 [Non-Functional Requirements (NFRs)](#28-non-functional-requirements-nfrs)
3. [Requirement Analysis & Feasibility Study](#3-requirement-analysis--feasibility-study)
   - 3.1 [Stakeholder Needs Analysis](#31-stakeholder-needs-analysis)
   - 3.2 [Comprehensive Use Case Specifications](#32-comprehensive-use-case-specifications)
   - 3.3 [Feasibility Analysis (Technical, Operational, Economic, Legal)](#33-feasibility-analysis)
   - 3.4 [Requirements Traceability Matrix (RTM)](#34-requirements-traceability-matrix-rtm)
4. [Visual UML Diagrams & Architecture](#4-visual-uml-diagrams--architecture)
   - 4.1 [System Use Case Diagram](#41-system-use-case-diagram)
   - 4.2 [System Architecture & Component Diagram](#42-system-architecture--component-diagram)
   - 4.3 [Sequence Diagram: Normal Auto-Reconciliation Flow](#43-sequence-diagram-normal-auto-reconciliation-flow)
   - 4.4 [Sequence Diagram: Unmatched Payment & Manual Review](#44-sequence-diagram-unmatched-payment--manual-review)
   - 4.5 [State Machine Diagram: Transaction Lifecycle](#45-state-machine-diagram-transaction-lifecycle)
   - 4.6 [Entity-Relationship Diagram (ERD / Domain Model)](#46-entity-relationship-diagram-erd--domain-model)
   - 4.7 [Activity Diagram: Customer Checkout & Verification](#47-activity-diagram-customer-checkout--verification)
5. [Work Breakdown Structure (WBS)](#5-work-breakdown-structure-wbs)
   - 5.1 [Hierarchical WBS Tree](#51-hierarchical-wbs-tree)
   - 5.2 [Detailed Work Package Matrix & Timeline](#52-detailed-work-package-matrix--timeline)
6. [Risk Identification & Mitigation Matrix](#6-risk-identification--mitigation-matrix)
   - 6.1 [5x5 Probability vs. Impact Risk Grid](#61-5x5-probability-vs-impact-risk-grid)
   - 6.2 [Detailed Risk Register & Preventive Action Plan](#62-detailed-risk-register--preventive-action-plan)
7. [Appendix & Document Sign-Off](#7-appendix--document-sign-off)

---

# 1. Executive Summary & Product Vision

### 1.1 The Industry Problem
Small retail merchants (Kirana stores, food stalls, tea counters, local pharmacies) across emerging economies process between 100 to 500 digital transactions daily via QR codes (UPI, PhonePe, Paytm, Google Pay). 

During rush hours, this process presents critical operational bottlenecks:
1. **The "Flash & Dash" Risk**: Customers flash their personal phone screen showing a "Payment Successful" graphic (sometimes spoofed via fake apps) and walk away before the merchant's bank receives the money.
2. **Audio Soundbox Fatigue & Hardware Costs**: Dedicated soundboxes cost ₹125 to ₹200 every month in rental fees, suffer from speaker failures, experience cellular network blackouts, and are frequently inaudible in noisy market streets.
3. **Queue Slowdowns**: Shopkeepers are forced to pause packaging goods, unlock their personal phones, and scroll through text messages to confirm small payments (₹10–₹50).
4. **End-of-Day Accounting Pain**: Reconciling the paper ledger (Khata) against bank statements takes 30 to 60 minutes of stressful manual tallying every evening.

### 1.2 The PayTrack Solution
**PayTrack** is a lightweight, mobile-first store assistant and automatic payment reconciliation system. Designed to run on any entry-level Android smartphone, PayTrack eliminates manual payment checks by listening for genuine incoming bank/UPI notifications and automatically matching them to sales orders in real time.

```
+------------------------------------------------------------------------------------+
|                               THE PAYTRACK ENGINE                                  |
|                                                                                    |
| [1-Tap Quick Sale] ──► [Pending Bill Created] ──► [Customer Scans Shop QR]         |
|                                                              │                     |
|                                                    [Phone Receives Alert]          |
|                                                              │                     |
|                                                    [Auto-Match Engine]             |
|                                                              │                     |
| [Instant Green Confirmation!] ◄────────────────── [Status Marked PAID]             |
+------------------------------------------------------------------------------------+
```

---

# 2. Software Requirements Specification (SRS)

## 2.1 Introduction & Purpose
This document provides the formal software requirements specification for the **PayTrack** system, following the IEEE 830 guideline structure adapted for business clarity. It defines the product behavior, external interfaces, performance guarantees, and system constraints.

## 2.2 System Scope
The system consists of two primary operational components:
* **PayTrack Mobile App (Client)**: A high-performance Flutter mobile application deployed on the merchant's smartphone. Handles order entry, catalog management, local notification capture, customer credit records, and live status displays.
* **Smart Merchant Backend (Server Engine)**: A lightweight FastAPI service maintaining transactional records, regex-based payment parsing, deduplication hashing, time-window auto-reconciliation, and business analytics.

## 2.3 Glossary & Non-Technical Definitions

| Term | Simple Definition |
|---|---|
| **Pending Transaction** | An order entered at the cash counter that is waiting for payment confirmation. |
| **Paid Transaction** | An order successfully confirmed with a verified bank/UPI receipt. |
| **Auto-Reconciliation** | The software automatically comparing bank alert amounts and timestamps against open bills to mark them paid without human intervention. |
| **Deduplication Key** | A unique digital fingerprint (e.g., UPI Ref/UTR number) preventing the same transaction from being counted twice. |
| **Notification Listener** | A secure Android operating system service that allows authorized apps to read incoming push notifications from payment providers. |
| **Stale Transaction** | A pending bill that has remained unpaid past a threshold (7 minutes), alerting the shopkeeper to potential non-payment. |
| **Udhar / Khata** | Traditional informal customer credit; a ledger of money owed by regular customers. |

## 2.4 Overall System Description
PayTrack acts as an automated cashier assistant. When an order is rung up, it creates an active pending ticket. When a payment notification arrives on the phone from apps like PhonePe, GPay, Paytm, or SMS alerts from banks (HDFC, SBI, ICICI, etc.), the app extracts the credit amount and timestamp. If the amount matches an open ticket within a 5-minute window, the bill is marked **PAID** instantly. If no match is found, it is placed in an easy 1-tap review tray.

## 2.5 User Personas & Target Demographics

### Persona A: Ramesh (Kirana Store Proprietor)
* **Age**: 46 | **Location**: Suburban Market | **Education**: Secondary School
* **Tech Comfort**: Medium (Uses WhatsApp, YouTube, PhonePe daily)
* **Daily Transactions**: ~250 orders, average value ₹85
* **Primary Need**: Wants zero friction. Needs an app with large buttons, high contrast, and zero confusing financial terms.

### Persona B: Sunil (Fast Food & Chai Stall Operator)
* **Age**: 28 | **Location**: University Food Court | **Daily Transactions**: ~400 orders
* **Tech Comfort**: High (Comfortable with mobile apps)
* **Primary Need**: Speed. Needs to sell ₹20–₹40 items every 15 seconds without losing track of who paid and who walked away.

## 2.6 Operating Environment & Dependencies
* **Merchant Smartphone**: Android OS 8.0 (Oreo) or higher (API Level 26+).
* **RAM & CPU**: Minimum 2 GB RAM, Quad-core processor.
* **Connectivity**: 4G/5G mobile data or 2.4GHz Wi-Fi; offline queuing supported.
* **Server Environment**: Python 3.10+, FastAPI, SQLAlchemy, SQLite (local) or PostgreSQL (cloud).

---

## 2.7 Detailed Functional Requirements

### Module 1: Smart Sales Recording (Point of Sale)
* **FR-1.1 Catalog-Based Entry**: The user can tap visual item cards from a pre-configured catalog to increment quantities (e.g., `Atta 5kg x1`, `Mustard Oil x2`).
* **FR-1.2 Custom Item Entry**: Provides quick fields for entering unlisted items by name, quantity, and custom price.
* **FR-1.3 Real-Time Cart Calculation**: Subtotals, total quantities, and grand total calculate dynamically upon every tap.
* **FR-1.4 Customer Assignment (Optional)**: Allows assigning a customer name or mobile number for loyalty or credit ledgering.
* **FR-1.5 Sale Creation**: Tapping "Save Sale" creates an active transaction in `PENDING` status with an exact UTC timestamp.

### Module 2: Automated Payment Detection & Auto-Reconciliation
* **FR-2.1 Notification Capture**: Background listener captures incoming push notifications from whitelisted payment packages (`com.phonepe.app`, `com.google.android.apps.nbu.paisa.user`, `net.one97.paytm`, etc.).
* **FR-2.2 Information Extraction Engine**:
  * Identifies transaction nature (`CREDIT` vs `DEBIT`). Non-credit alerts are ignored.
  * Extracts exact monetary amount (handles formats: `Rs. 50`, `INR 50.00`, `credited by 50`).
  * Extracts transaction reference / UTR number where available.
  * Extracts timestamp from notification metadata.
* **FR-2.3 Deduplication Protection**: Builds a dedupe key (hash of sender + message text + timestamp, or UTR number). Identical alerts within 24 hours are safely rejected.
* **FR-2.4 5-Minute Auto-Match Window**:
  * Searches for `PENDING` transactions matching the exact amount.
  * Matches against transactions created within `±300 seconds` (5 minutes) of the payment time.
  * Resolves multi-candidate ties by matching the candidate closest in time.
* **FR-2.5 Instant Status Flip**: On successful match:
  * Transaction status transitions to `PAID`.
  * `paid_at` timestamp is committed.
  * Payment ID reference is permanently linked.

### Module 3: Digital Ledger & Payment Review
* **FR-3.1 Transaction Feed**: Displays chronological ledger entries with real-time status indicators (🟢 PAID, 🟡 PENDING).
* **FR-3.2 Multi-Criteria Filtering**: Filter by All, Paid, or Pending; instant text search by item or customer name.
* **FR-3.3 Unmatched Payment Alert**: An amber alert banner displays at the top of the ledger whenever an incoming payment cannot be auto-matched.
* **FR-3.4 Manual Match Linking**:
  * Displays the unmatched payment amount, sender, and received time.
  * Lists candidate pending transactions.
  * Enables 1-tap manual linking, immediately marking the selected transaction as `PAID`.
  * Provides a "None of These / Mark Reviewed" option for non-sale transfers.
* **FR-3.5 Stale Transaction Highlighting**: Transactions pending for longer than 7 minutes are visually flagged with warning indicators.

### Module 4: Customer Khata (Credit Ledger)
* **FR-4.1 Customer Directory**: Directory of regular customers with purchase history and visit counters.
* **FR-4.2 Balance Tracking**: Tracks unpaid balances per customer and computes total credit risk.
* **FR-4.3 Payment Settlement**: Allows recording partial or complete credit settlement payments.

### Module 5: Item Catalog Management
* **FR-5.1 Catalog Maintenance**: Add, edit, price, and delete products with custom categories.
* **FR-5.2 Stock Availability Toggle**: Quickly mark items out of stock to hide them from the active billing counter.
* **FR-5.3 Local Offline Cache**: Caches catalog entries on the device for instantaneous offline access.

### Module 6: Daily Business Intelligence & Insights
* **FR-6.1 Daily Sales Summary**: Displays total revenue earned today, total pending volume, and completed order count.
* **FR-6.2 Hourly Revenue Trend**: Interactive bar chart displaying sales performance hour-by-hour.
* **FR-6.3 Top Selling Items**: Tabulates top products by volume and total contribution to daily revenue.

---

## 2.8 Non-Functional Requirements (NFRs)

### 2.8.1 Usability & Accessibility
* **NFR-U1 Big Touch Targets**: All interactive buttons, stepper controls, and action elements have a minimum clickable area of 48x48 dp.
* **NFR-U2 High Sunlight Legibility**: The application uses high-contrast typography (Gold `#D4A373`, Dark Surface `#1E1E24`, Crisp White `#FFFFFF`) legible in outdoor street stalls.
* **NFR-U3 Low Cognitive Load**: No technical terminology (e.g., "JSON", "Webhook", "Exception") is exposed in user interfaces.

### 2.8.2 Performance & Speed
* **NFR-P1 Sub-Second Matching**: Processing incoming notification text to full database reconciliation completes in **under 450 milliseconds**.
* **NFR-P2 Smooth Scrolling**: Mobile list views maintain 60 frames per second (fps) performance with up to 1,000 daily transaction entries.

### 2.8.3 Security & Privacy
* **NFR-S1 Zero Personal Data Collection**: The app strictly filters for payment keywords (`credited`, `received`, `UPI`, `IMPS`, `A/c`). Personal text messages, chats, and OTPs are discarded immediately in volatile memory.
* **NFR-S2 Zero Banking Access**: The system operates purely as an alert observer. It never requests bank passwords, PINs, or account login credentials.
* **NFR-S3 Data Encryption**: All API communications between the mobile application and backend server utilize TLS 1.3 encryption.

### 2.8.4 Reliability & Offline Grace
* **NFR-R1 Network Resiliency**: If network connectivity drops, recorded sales are stored in the local SQLite engine and synchronized upon reconnection.
* **NFR-R2 Battery Efficiency**: Background listening operations consume less than 3% of the total device battery over a full 12-hour business day.

---

# 3. Requirement Analysis & Feasibility Study

## 3.1 Stakeholder Needs Analysis

```
+-------------------+-----------------------------+-----------------------------------+
| Stakeholder       | Core Responsibility         | System Value Delivered            |
+-------------------+-----------------------------+-----------------------------------+
| Store Owner       | Business revenue & security | Eliminates fraud & saves soundbox |
|                   |                             | hardware rental fees.             |
| Counter Assistant | Customer billing & packing  | Fast 2-tap billing; no need to    |
|                   |                             | touch the owner's personal phone. |
| Retail Customer   | Fast checkout               | Immediate checkout without delay. |
| Tax / Bookkeeper  | Accounting & reconciliation | Clean, exportable transaction     |
|                   |                             | history with payment timestamps.  |
+-------------------+-----------------------------+-----------------------------------+
```

---

## 3.2 Detailed Use Case Specifications

### Use Case UC-01: Auto-Reconciliation of Counter Sale
* **Primary Actor**: Shopkeeper & Customer
* **Trigger**: Customer wishes to pay for selected items via UPI.
* **Pre-conditions**: PayTrack mobile app is running; Android notification listener is active.
* **Normal Course of Events**:
  1. Shopkeeper taps items on screen (e.g., `Rice 5kg x1 = ₹250`).
  2. Shopkeeper taps **"Save Sale"**.
  3. System records bill #T101 with status `PENDING` at `11:00:00 AM`.
  4. Customer scans shop counter QR code and transfers ₹250.
  5. At `11:00:18 AM`, merchant phone receives notification from PhonePe: *"Received ₹250 from Priya Sharma (UPI Ref 412345)"*.
  6. PayTrack background service intercepts the notification and forwards payload to backend `/payments/raw`.
  7. Backend parser validates: Nature = `CREDIT`, Amount = `250.0`, Dedupe Key = `412345`.
  8. Match engine queries database: locates #T101 (same merchant, exact ₹250, created 18 seconds ago).
  9. Backend updates #T101: `status = PAID`, `paid_at = 11:00:18 AM`, `payment_id = P881`.
  10. Counter screen flashes emerald green: **"PAID ₹250"**.
* **Post-conditions**: Transaction is marked `PAID`. Today's revenue tally is incremented by ₹250.

---

### Use Case UC-02: Manual Resolution of Delayed Payment
* **Primary Actor**: Shopkeeper
* **Trigger**: Bank notification arrives 12 minutes after sale due to banking network latency.
* **Pre-conditions**: A sale for ₹180 was created at `10:00 AM`; auto-match window (5 mins) has lapsed.
* **Normal Course of Events**:
  1. Payment alert for ₹180 arrives at `10:12 AM`.
  2. Match engine verifies time difference (12 mins > 5 mins window). Flags payment as `UNMATCHED`.
  3. App displays an amber banner on Ledger screen: **"1 Payment Needs Review"**.
  4. Shopkeeper taps banner to open **Payment Review Screen**.
  5. Screen displays the ₹180 payment alongside pending bills.
  6. Shopkeeper confirms the customer and taps **"Confirm Match"**.
  7. Backend links the payment and updates the bill to `PAID`.
  8. Alert banner clears automatically.

---

## 3.3 Feasibility Analysis

### Technical Feasibility
The solution leverages proven, mature technologies:
* **Flutter Framework**: Powers 60fps responsive mobile interfaces with minimal memory consumption.
* **Android NotificationListenerService**: Standard Android OS capability available since Android 4.3; completely reliable on Android 8 through 15.
* **FastAPI & SQLite**: Sub-millisecond database lookups and regex pattern matching requiring under 30MB of RAM.

### Operational Feasibility
No special training is required. The UI mirrors familiar everyday calculator and WhatsApp layouts. Shopkeepers require less than 5 minutes of onboarding.

### Economic Feasibility
* **Zero Additional Hardware Cost**: Replaces dedicated hardware soundboxes costing ₹1,500–₹2,400/year in subscriptions.
* **Server Cost Efficiency**: A single cloud server instance (costing ~$5/month) can handle up to 5,000 active retail merchants simultaneously.

### Legal & Compliance Feasibility
* **No High-Risk SMS Permissions**: Uses the compliant Android Notification Access framework rather than restricted `READ_SMS` / `RECEIVE_SMS` runtime permissions.
* **Zero Storage of Non-Financial Content**: Complies with personal data protection regulations by filtering and discarding personal notifications on-device.

---

## 3.4 Requirements Traceability Matrix (RTM)

| Business Objective | User Need | Functional Requirement | Test Case Reference |
|---|---|---|---|
| Prevent fraud & fake payment scams | Verify genuine bank receipt | FR-2.1, FR-2.2, FR-2.5 | TC-PAY-01 (Auto-Match) |
| Speed up checkout queue | 2-tap sale entry | FR-1.1, FR-1.3, FR-1.5 | TC-POS-01 (Create Sale) |
| Handle network delays gracefully | Manual fallback review | FR-3.3, FR-3.4 | TC-REV-01 (Manual Link) |
| Prevent duplicate billing | Ignore duplicate notifications | FR-2.3 | TC-PAY-02 (Deduplication) |
| Track customer store credit | Record customer balance | FR-4.1, FR-4.2 | TC-KHT-01 (Udhar Ledger) |
| Provide daily business visibility | End-of-day summary | FR-6.1, FR-6.2 | TC-REP-01 (Insights) |

---

# 4. Visual UML Diagrams & Architecture

## 4.1 System Use Case Diagram

```mermaid
flowchart LR
    Merchant((Shopkeeper /<br/>Cashier))
    AndroidService((Android OS /<br/>Notification Listener))

    subgraph SystemBoundary["PayTrack System Boundary"]
        UC1["Record Sale / Bill"]
        UC2["Browse & Filter Ledger"]
        UC3["Review Unmatched Payments"]
        UC4["Manage Item Catalog"]
        UC5["View Daily Sales Insights"]
        UC6["Track Customer Udhar / Khata"]
        
        UC7["Capture Push Notification / SMS"]
        UC8["Extract Payment & UTR Fingerprint"]
        UC9["Auto-Reconcile Payment with Pending Bill"]
        UC10["Flag Stale Transactions (7 min alert)"]
    end

    Merchant --> UC1
    Merchant --> UC2
    Merchant --> UC3
    Merchant --> UC4
    Merchant --> UC5
    Merchant --> UC6

    AndroidService --> UC7
    UC7 --> UC8
    UC8 --> UC9
    UC9 -.->|Updates status to PAID| UC2
    UC10 -.->|Visual warning alert| UC2
```

---

## 4.2 System Architecture & Component Diagram

```mermaid
flowchart TD
    subgraph ClientDevice["Merchant Smartphone (Android)"]
        UI["Flutter Presentation Layer<br/>(Home, Ledger, Review, Insights)"]
        ClientState["Service Layer<br/>(ApiService, CatalogService)"]
        NativeListener["Android NotificationListenerService<br/>(Background Alert Detector)"]
    end

    subgraph BackendServer["PayTrack Backend Engine"]
        API["FastAPI REST Interface<br/>(/transactions, /payments)"]
        Parser["Payment Parser Engine<br/>(Regex Amount & UTR Extractor)"]
        Reconciler["Reconciliation Match Engine<br/>(5-Min Window & Deduplication)"]
        DB[(Database Engine<br/>SQLite / PostgreSQL)]
    end

    subgraph ExternalApps["External Financial Apps"]
        UPI1["Google Pay"]
        UPI2["PhonePe"]
        UPI3["Paytm / Bank SMS"]
    end

    ExternalApps -->|Post Push Notifications| NativeListener
    NativeListener -->|POST /payments/raw| API
    UI -->|POST /transactions| API
    UI <-->|Fetch Live Feed & Reports| API

    API --> Parser
    Parser --> Reconciler
    Reconciler <--> DB
    API <--> DB
```

---

## 4.3 Sequence Diagram: Normal Auto-Reconciliation Flow

```mermaid
sequenceDiagram
    autonumber
    actor Customer
    actor Merchant
    participant App as Flutter Mobile App
    participant OS as Android Notification Listener
    participant Backend as Reconciliation Backend
    participant DB as System Database

    Merchant->>App: Taps items (Samosa x2) and taps "Save Sale"
    App->>Backend: POST /transactions (amount: 50.0, item: "Samosa x2")
    Backend->>DB: Insert Transaction (status: PENDING)
    Backend-->>App: Return Transaction ID #T101 (PENDING)
    App-->>Merchant: Display Pending Bill Card (₹50)

    Customer->>Customer: Scans Counter QR & pays ₹50 via UPI
    Note over Customer, OS: Bank processes transaction within 5-15 seconds
    OS->>OS: Detects Notification: "Rs 50.00 credited via UPI Ref 987654"
    OS->>Backend: POST /payments/raw (message, sender)
    Backend->>Backend: Parse message -> Type: CREDIT, Amount: ₹50.0, UTR: 987654
    Backend->>DB: Check Deduplication Key (Unique?)
    Backend->>DB: Query PENDING transactions for ₹50 within 5 min window
    DB-->>Backend: Return candidate #T101 (created 22s ago)
    Backend->>DB: UPDATE #T101 SET status = "PAID", paid_at = NOW()
    Backend-->>OS: Response 200: "Matched #T101 and marked PAID"
    
    App->>Backend: Periodic Refresh / Status Poll
    Backend-->>App: Return #T101 (status: PAID)
    App-->>Merchant: Card glows EMERALD GREEN: "PAID ₹50.00"
```

---

## 4.4 Sequence Diagram: Unmatched Payment & Manual Review

```mermaid
sequenceDiagram
    autonumber
    actor Merchant
    participant App as Flutter Mobile App
    participant Backend as Reconciliation Backend
    participant DB as System Database

    Note over Backend: Payment of ₹200 received; NO matching bill within 5 mins
    Backend->>DB: Insert Payment #P505 (matched = FALSE, processed = FALSE)

    Merchant->>App: Navigates to "Ledger" Screen
    App->>Backend: GET /payments?needs_review=true
    Backend-->>App: Returns Unmatched Payment #P505 (₹200.00)
    App-->>Merchant: Highlights Amber Banner: "1 Payment Needs Review"

    Merchant->>App: Taps Banner -> Opens Review Screen
    App->>Backend: GET /transactions/pending
    Backend-->>App: Returns active pending bills
    App-->>Merchant: Shows incoming ₹200 alongside pending bills
    Merchant->>App: Selects Bill #T099 (₹200) & taps "Confirm Match"
    App->>Backend: PATCH /payments/P505/match (transaction_id: #T099)
    Backend->>DB: Link #P505 to #T099 and set status = "PAID"
    Backend-->>App: Response 200 OK
    App-->>Merchant: Shows "Transaction Marked as PAID!" & clears banner
```

---

## 4.5 State Machine Diagram: Transaction Lifecycle

```mermaid
stateDiagram-v2
    [*] --> PENDING: Counter Sale Created

    PENDING --> PAID: Automatic UPI Match<br/>(Exact Amount + Within 5 Mins)
    PENDING --> STALE: Unpaid After 7 Minutes<br/>(Warning Banner Displayed)
    PENDING --> PAID: Manual Merchant Link<br/>(From Payment Review Screen)
    PENDING --> CANCELLED: Customer Abandons Order

    STALE --> PAID: Delayed Payment Arrived & Linked
    STALE --> CANCELLED: Manually Cleared by Merchant

    PAID --> [*]: Completed & Archived in Ledger
    CANCELLED --> [*]: Voided & Logged
```

---

## 4.6 Entity-Relationship Diagram (ERD / Domain Model)

```mermaid
erDiagram
    MERCHANT ||--o{ TRANSACTION : creates
    MERCHANT ||--o{ PAYMENT : receives
    MERCHANT ||--o{ CATALOG_ITEM : manages
    CUSTOMER ||--o{ TRANSACTION : placed_by

    TRANSACTION {
        string transaction_id PK "Unique 12-char ID"
        string merchant_id FK "Store identifier"
        string customer_name "Customer name or phone"
        string item "Order summary e.g. Tea x2"
        int quantity "Total units count"
        float amount "Total payable amount ₹"
        datetime created_at "Sale creation timestamp"
        string status "PENDING | PAID | CANCELLED"
        datetime paid_at "Payment verification timestamp"
        string payment_id FK "Linked verified payment"
    }

    PAYMENT {
        string payment_id PK "Unique 12-char ID"
        string merchant_id FK "Store identifier"
        string type "CREDIT | DEBIT"
        float amount "Transaction amount ₹"
        datetime timestamp "Bank notification timestamp"
        string raw_message "Audit trail of raw text"
        string dedupe_key "Unique hash / UTR"
        boolean processed "Reviewed or resolved"
        boolean matched "Produced a PAID transaction"
    }

    CATALOG_ITEM {
        string id PK "Unique item ID"
        string name "Item title"
        float price "Unit price ₹"
        string category "Snacks, Staples, Drinks"
        boolean is_available "In stock status"
    }

    CUSTOMER {
        string customer_id PK "Unique customer ID"
        string name "Customer full name"
        string phone "Contact number"
        float outstanding_credit "Total unpaid balance ₹"
    }
```

---

## 4.7 Activity Diagram: Customer Checkout & Verification

```mermaid
flowchart TD
    Start([Customer Checkout Starts]) --> EnterItems[Shopkeeper Selects Items on Screen]
    EnterItems --> CheckTotal[System Calculates Total Amount]
    CheckTotal --> SaveBill[Shopkeeper Taps Save Sale]
    SaveBill --> PendingState[Bill Stored as PENDING with Timestamp]
    PendingState --> DisplayQR[Customer Scans Counter QR Code]
    DisplayQR --> WaitPayment{Does Payment Arrive within 5 Mins?}

    WaitPayment -- Yes --> CheckAmount{Does Amount Match Exactly?}
    WaitPayment -- No --> StaleCheck{Has 7 Minutes Passed?}

    CheckAmount -- Yes --> AutoPaid[System Automatically Flips Bill to PAID 🟢]
    CheckAmount -- No --> MoveReview[Payment Moved to Unmatched Review Queue 🟡]

    StaleCheck -- Yes --> FlagStale[Flag Bill as STALE - Alert Shopkeeper ⚠️]
    StaleCheck -- No --> WaitPayment

    MoveReview --> ManualLink[Shopkeeper Reviews and Links Manually]
    FlagStale --> MerchantAction{Did Customer Actually Pay?}
    
    MerchantAction -- Yes (Late) --> ManualLink
    MerchantAction -- No --> CancelOrder[Cancel Bill / Mark Udhar]

    AutoPaid --> EndProcess([Transaction Complete & Logged in Ledger])
    ManualLink --> EndProcess
    CancelOrder --> EndProcess
```

---

# 5. Work Breakdown Structure (WBS)

## 5.1 Hierarchical WBS Tree

```
PayTrack Product Development
│
├── 1.0 Planning, Discovery & Research
│   ├── 1.1 Field shadowing at 10 active retail counters
│   ├── 1.2 Cataloging 150+ real-world bank alert notification formats
│   └── 1.3 SRS & Technical Specifications sign-off
│
├── 2.0 Backend Architecture & Core Engine
│   ├── 2.1 Database schema definition & SQLAlchemy ORM modeling
│   ├── 2.2 Payment parsing engine (Regex extraction for Amount & UTR)
│   ├── 2.3 5-minute auto-reconciliation & tie-breaker algorithm
│   ├── 2.4 Duplicate prevention hashing engine
│   └── 2.5 RESTful endpoints for Transactions, Payments, and Review
│
├── 3.0 Mobile Client Development (Flutter)
│   ├── 3.1 Design tokens, typography & dark/gold store theme
│   ├── 3.2 2-tap Counter Sales entry interface
│   ├── 3.3 Live Ledger feed with instant status badges
│   ├── 3.4 Unmatched payment banner & 1-tap manual review screen
│   ├── 3.5 Catalog management & customer credit directory
│   └── 3.6 Daily business intelligence charts & analytics
│
├── 4.0 Android Native System Integration
│   ├── 4.1 Android NotificationListenerService implementation
│   ├── 4.2 Foreground service configuration & battery optimization whitelisting
│   └── 4.3 Fallback SMS BroadcastReceiver integration
│
├── 5.0 Testing, Quality Assurance & Security
│   ├── 5.1 Concurrency testing (Simultaneous identical payments)
│   ├── 5.2 Network drop and offline-recovery stress testing
│   └── 5.3 Privacy compliance & data minimization audit
│
└── 6.0 Deployment & Pilot Launch
    ├── 6.1 1-Page laminated counter guide & merchant onboarding
    ├── 6.2 5-Store commercial pilot testing (1,000 real transactions)
    └── 6.3 Final performance tuning & production handover
```

---

## 5.2 Detailed Work Package Matrix & Timeline

| WBS Code | Work Package Title | Key Deliverable | Est. Days | Prerequisites | Owner |
|---|---|---|---|---|---|
| **1.1** | Counter Shadowing | Documented rush-hour workflow analysis | 3 Days | None | Product Lead |
| **1.2** | Bank Alert Cataloging | Dataset of 150+ notification string formats | 2 Days | 1.1 | QA / BA |
| **2.1** | Database Modeling | SQLAlchemy models (`Transaction`, `Payment`) | 2 Days | 1.2 | Backend Dev |
| **2.2** | Regex Parser Engine | Unit-tested parsing logic for amount/UTR | 3 Days | 2.1 | Backend Dev |
| **2.3** | Matching Algorithm | 5-minute window matching & deduplication | 3 Days | 2.2 | Backend Dev |
| **2.4** | REST Endpoints | Fully documented FastAPI swagger interface | 2 Days | 2.3 | Backend Dev |
| **3.1** | UI Theme & Widgets | Reusable component library & color tokens | 2 Days | None | Flutter Dev |
| **3.2** | Sales Entry Screen | Interactive item picker with real-time total | 4 Days | 3.1 | Flutter Dev |
| **3.3** | Ledger Screen | Filterable feed with status chips & search | 3 Days | 3.2, 2.4 | Flutter Dev |
| **3.4** | Payment Review Screen | Interactive modal to link unmatched payments | 3 Days | 3.3, 2.4 | Flutter Dev |
| **3.5** | Insights Dashboard | Hourly revenue trend bar charts | 3 Days | 3.3, 2.4 | Flutter Dev |
| **4.1** | Notification Listener | Native Kotlin/Java background service | 4 Days | 1.2 | Android Lead |
| **4.2** | Battery Saver Settings | In-app battery optimization permission guide | 1 Day | 4.1 | Android Lead |
| **5.1** | Stress Testing | Race-condition automated test suite | 2 Days | 2.3, 4.1 | QA Lead |
| **5.2** | Offline Reconnect Test | Offline queue and batch sync verification | 2 Days | 3.3, 4.1 | QA Lead |
| **6.1** | Pilot Launch | 5 live store installations & feedback audit | 5 Days | 5.2 | Full Team |

---

# 6. Risk Identification & Mitigation Matrix

## 6.1 5x5 Probability vs. Impact Risk Grid

```
================================================================================
                    PROBABILITY VS. IMPACT RISK MATRIX
================================================================================
Impact  ▲
  5     │         [R-02]               [R-01]
  4     │  [R-06]        [R-03]
  3     │                [R-05]        [R-04]
  2     │  [R-07]
  1     │
        └────────────────────────────────────────► Probability
           1        2        3         4        5
```

---

## 6.2 Detailed Risk Register & Preventive Action Plan

### Risk R-01: Background Notification Listener Killed by Android OS
* **Category**: Technical / Operating System
* **Probability**: High (4/5) | **Impact**: Critical (5/5)
* **Risk Explanation**: Modern Android battery management systems (Xiaomi MIUI, Oppo ColorOS, Samsung OneUI) aggressively terminate background services when the screen turns off.
* **Mitigation Strategy**:
  * Implement an Android **Foreground Service** displaying a persistent, low-priority status bar icon (*"PayTrack payment detection is active"*).
  * Build an in-app setup checklist that guides the merchant to disable "Battery Optimization" and toggle on "Auto-Start" for the app.
  * Implement a 15-minute heartbeat check; if the listener is inactive, the app alerts the merchant to restart it with one tap.

---

### Risk R-02: Simultaneous Identical Payments (The "₹20 Chai Rush")
* **Category**: Financial / Reconciliation Logic
* **Probability**: Medium (3/5) | **Impact**: High (4/5)
* **Risk Explanation**: In high-velocity stalls, two customers may pay the exact same amount (e.g., ₹20) within 15 seconds of each other.
* **Mitigation Strategy**:
  * **First-In, First-Matched**: The engine matches the oldest pending transaction of that amount first.
  * The second payment will automatically match the second pending transaction upon arrival.
  * If only one payment ever arrives, the remaining transaction turns **STALE** after 7 minutes, immediately alerting the merchant to inspect the counter.

---

### Risk R-03: Non-Standard Bank Notification Formats
* **Category**: Algorithmic / Data Parsing
* **Probability**: Medium (3/5) | **Impact**: Medium (3/5)
* **Risk Explanation**: A regional cooperative bank or minor credit union sends an alert with unusual wording or regional language digits.
* **Mitigation Strategy**:
  * Multi-tiered regex parsing pipeline: Strict pattern matching first, followed by fuzzy currency keyword extraction.
  * Any incoming message where confidence is below 100% is safely routed to the **Payment Review Banner** for 1-tap manual confirmation by the shopkeeper.
  * Backend regex patterns can be updated over-the-air (OTA) without requiring a new client app release.

---

### Risk R-04: Fraudulent / Fake Payment Screenshot Scams
* **Category**: Fraud / Operational
* **Probability**: High (4/5) | **Impact**: High (4/5)
* **Risk Explanation**: Fraudulent customers flash a fake mobile screen mimicking a completed Google Pay / PhonePe receipt.
* **Mitigation Strategy**:
  * **Zero Trust on Customer Screen**: The merchant is instructed to look solely at their own PayTrack screen.
  * A bill only turns **PAID** when an authentic banking notification is decrypted and verified on the merchant's device.
  * If no alert arrives within 7 minutes, a warning alert flags the bill as unpaid.

---

### Risk R-05: Unstable Internet Connectivity at Counter
* **Category**: Infrastructure / Reliability
* **Probability**: High (4/5) | **Impact**: Medium (3/5)
* **Risk Explanation**: Market stall experiences temporary mobile data drops during peak rush hours.
* **Mitigation Strategy**:
  * Offline-first architecture: SQLite records all sales locally on the device even with zero internet.
  * Android notification listener buffers incoming payment receipts in a persistent local queue.
  * When internet connectivity is restored, the client performs an automatic batch synchronization.

---

### Risk R-06: Privacy Concerns Regarding Notification Reading
* **Category**: Compliance / User Adoption
* **Probability**: Low (2/5) | **Impact**: High (4/5)
* **Risk Explanation**: Shopkeepers may worry that the app will read personal WhatsApp messages, photos, or banking OTPs.
* **Mitigation Strategy**:
  * Hardcoded package whitelist: The listener instantly ignores and discards any notification whose sender package is not in the approved financial list (PhonePe, GPay, Paytm, BHIM, Bank SMS).
  * Explicit on-screen privacy declaration with visual guarantees that no personal chats or credentials can be accessed.

---

### Risk R-07: Cashier Forgets to Record Bill Before Customer Pays
* **Category**: Operational / User Habit
* **Probability**: High (4/5) | **Impact**: Low (2/5)
* **Risk Explanation**: A customer scans the QR code and pays before the cashier has punched the items into the app.
* **Mitigation Strategy**:
  * Unmatched payments are never discarded. They are preserved in the database as an **Unmatched Credit** and increment the day's total cash collection.
  * When the cashier later creates the bill, the pending item can be linked to the past payment in 1 tap from the review banner.

---

# 7. Appendix & Document Sign-Off

### 7.1 Traceability Verification
Every functional module outlined in Section 2 directly correlates to a component in the Architecture diagram (Section 4.2), a task in the WBS (Section 5.2), and a test scenario in the QA plan.

### 7.2 Sign-off & Approvals

| Stakeholder Role | Name / Title | Date | Status |
|---|---|---|---|
| **Lead Solution Architect** | Technical Review Committee | September 2026 | Approved |
| **Product Manager** | Retail Solutions Division | September 2026 | Approved |
| **Quality Assurance Lead** | Test Engineering Group | September 2026 | Approved |

---
*End of Specification Document — PayTrack / Smart Merchant*
