# PayTrack — Smart Merchant Mobile POS & Auto-Reconciliation

**PayTrack** is a lightweight, mobile-first store assistant and automated payment reconciliation system designed for small and medium retail merchants (Kirana stores, food stalls, tea vendors, bakeries).

It solves the daily operational bottleneck of verifying digital UPI and QR-code payments during peak customer rush hours, stopping fake payment screenshot scams and eliminating the monthly rental costs of audio soundboxes.

---

## 🚀 Key Features

* **Instant Payment Auto-Reconciliation:** Listens for genuine incoming bank and UPI notifications (PhonePe, Google Pay, Paytm, BHIM, bank SMS) and automatically matches them to open sales orders within a 5-minute window.
* **Zero-Trust Fraud Protection:** Protects merchants against "Flash & Dash" scams where customers show fake payment confirmation screens. Bills only turn **PAID** when an authentic banking alert reaches the merchant's own device.
* **No Soundbox Required:** Replaces expensive, rented physical hardware soundboxes using the merchant's existing Android smartphone.
* **Regex-Powered Parsing:** Fast, rule-based extraction of transaction type (`CREDIT`/`DEBIT`), amount, timestamp, and UPI Reference / UTR numbers from messy SMS templates.
* **Deduplication Guard:** Unique UTR and cryptographic fingerprinting prevents duplicate payment processing.
* **Stale Order Alerts:** Flags orders that have remained unpaid past 7 minutes so merchants can follow up immediately.
* **Offline-Friendly & Private:** Android notification listener uses a package whitelist on-device; personal messages and OTPs are never stored or uploaded.

---

## 📁 Repository Structure

```
.
├── PayTrack_Complete_SRS_Document.md   # Comprehensive IEEE 830 SRS & Architecture specification
├── PayTrack_Documentation.html         # Interactive visual documentation & Mermaid UML diagrams
├── backend/                            # FastAPI backend engine
│   ├── app/
│   │   ├── config.py                   # Tunable knobs (window size, thresholds, DB URL)
│   │   ├── database.py                 # SQLAlchemy engine & session factory
│   │   ├── models.py                   # Transaction & Payment ORM models
│   │   ├── schemas.py                  # Pydantic request & response schemas
│   │   ├── payment_parser.py           # Bank/UPI SMS & notification regex parser
│   │   ├── matching.py                 # Reconciliation matching & deduplication engine
│   │   ├── crud.py                     # Database query helpers
│   │   ├── routers/
│   │   │   ├── transactions.py         # /transactions API endpoints
│   │   │   └── payments.py             # /payments API endpoints
│   │   └── main.py                     # FastAPI application setup & CORS middleware
│   ├── tests/                          # Pytest test suite (API, matching, parser)
│   ├── requirements.txt                # Python dependencies
│   ├── README.md                       # Backend-specific setup & integration details
│   └── .env.example                    # Environment variable configuration template
├── frontend/                           # Flutter mobile app (Android/Web)
│   ├── assets/images/                  # App logo and visual assets
│   ├── lib/                            # Screens, widgets, models, services, theme
│   ├── test/                           # Flutter widget & unit tests
│   ├── android/                        # Android Gradle project & SMS/notification listeners
│   ├── web/                            # Web target config
│   ├── pubspec.yaml                    # Flutter dependencies & assets
│   └── README.md                       # Frontend-specific setup details
└── .gitignore                          # Preconfigured ignore rules (database, cache, env)
```

---

## ⚡ Quick Start (Backend)

### Prerequisites
* Python 3.10+
* pip

### Installation

1. Navigate to the backend directory:
   ```bash
   cd backend
   ```

2. Create and activate a virtual environment:
   ```bash
   # Windows
   python -m venv venv
   venv\Scripts\activate

   # macOS / Linux
   python3 -m venv venv
   source venv/bin/activate
   ```

3. Install dependencies:
   ```bash
   pip install -r requirements.txt
   ```

4. Start the server:
   ```bash
   uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```

5. Open your browser:
   * **Interactive Swagger API Docs:** [http://localhost:8000/docs](http://localhost:8000/docs)
   * **Health Check:** [http://localhost:8000/health](http://localhost:8000/health)

---

## ⚡ Quick Start (Frontend — Flutter)

1. Navigate to the frontend directory:
   ```bash
   cd frontend
   ```
2. Install dependencies and run:
   ```bash
   flutter pub get
   flutter run
   ```

---

## 🧪 Running Tests

To run the backend test suite:
```bash
cd backend
pytest -v
```

To run the frontend analyzer and test suite:
```bash
cd frontend
flutter analyze
flutter test
```

---

## 📡 API Overview

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/transactions` | Creates a new `PENDING` transaction (from POS or voice agent) |
| `GET` | `/transactions` | Lists transactions (filterable by status: `PENDING` / `PAID`) |
| `GET` | `/transactions/pending` | Lists all currently pending bills |
| `GET` | `/transactions/pending/stale` | Lists pending bills older than 7 minutes (alert trigger) |
| `GET` | `/transactions/today` | Summary of today's sales and revenue totals |
| `POST` | `/payments/raw` | Main endpoint for Android service to post raw notification text for auto-matching |
| `POST` | `/payments` | Directly submits pre-parsed structured payments |
| `GET` | `/payments` | Audit log of processed payments |

---

## 📄 Documentation

* For the full system specification, engineering requirements, use cases, and risk matrix, read [PayTrack_Complete_SRS_Document.md](./PayTrack_Complete_SRS_Document.md).
* For the styled visual system design, open [PayTrack_Documentation.html](./PayTrack_Documentation.html) in any web browser.

---

## 🛡️ License

This project is licensed under the MIT License - see the LICENSE file for details.
