from datetime import datetime, timezone
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.main import app


# Isolated test DB
test_engine = create_engine(
    "sqlite:///:memory:",
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)
TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=test_engine)


def override_get_db():
    try:
        db = TestingSessionLocal()
        yield db
    finally:
        db.close()


@pytest.fixture(autouse=True)
def setup_db():
    Base.metadata.create_all(bind=test_engine)
    app.dependency_overrides[get_db] = override_get_db
    yield
    Base.metadata.drop_all(bind=test_engine)
    app.dependency_overrides.clear()


@pytest.fixture
def client():
    return TestClient(app)


def test_health_check(client):
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json() == {"status": "ok"}


def test_create_and_get_transaction(client):
    payload = {
        "item": "Masala Dosa",
        "quantity": 2,
        "amount": 160.0,
        "customer_name": "Suresh",
    }
    res = client.post("/transactions", json=payload)
    assert res.status_code == 200
    data = res.json()
    assert data["item"] == "Masala Dosa"
    assert data["amount"] == 160.0
    assert data["status"] == "PENDING"
    assert data["customer_name"] == "Suresh"
    txn_id = data["transaction_id"]

    # Fetch single transaction
    res2 = client.get(f"/transactions/{txn_id}")
    assert res2.status_code == 200
    assert res2.json()["transaction_id"] == txn_id

    # List pending
    res3 = client.get("/transactions/pending")
    assert res3.status_code == 200
    assert len(res3.json()) == 1


def test_payment_raw_matching_flow(client):
    # 1. Voice agent creates transaction
    txn_res = client.post(
        "/transactions",
        json={"item": "Filter Coffee", "quantity": 1, "amount": 35.0},
    )
    assert txn_res.status_code == 200
    txn_id = txn_res.json()["transaction_id"]

    # 2. Android device forwards bank SMS
    today_str = datetime.now(timezone.utc).strftime("%d-%m-%y")
    sms_res = client.post(
        "/payments/raw",
        json={
            "message": f"Rs.35.00 credited to your A/c XX8901 on {today_str}. UPI Ref 890123456789",
            "sender": "HDFCBK",
        },
    )
    assert sms_res.status_code == 200
    data = sms_res.json()
    assert data["matched_transaction"] is not None
    assert data["matched_transaction"]["transaction_id"] == txn_id
    assert data["matched_transaction"]["status"] == "PAID"
    assert "Matched" in data["message"]

    # 3. Duplicate payment attempt
    dup_res = client.post(
        "/payments/raw",
        json={
            "message": f"Rs.35.00 credited to your A/c XX8901 on {today_str}. UPI Ref 890123456789",
            "sender": "HDFCBK",
        },
    )
    assert dup_res.status_code == 200
    assert "duplicate ignored" in dup_res.json()["message"]


def test_today_summary_and_insights(client):
    # Create and match 1 transaction
    client.post(
        "/transactions",
        json={"item": "Thali", "quantity": 1, "amount": 150.0},
    )
    client.post(
        "/payments/raw",
        json={
            "message": "Rs.150 credited to your A/c XX1234. UPI Ref THALI123456",
            "sender": "SBI",
        },
    )

    # Create 1 pending transaction
    client.post(
        "/transactions",
        json={"item": "Sweet Lassi", "quantity": 1, "amount": 50.0},
    )

    # Today summary
    res = client.get("/transactions/today")
    assert res.status_code == 200
    summary = res.json()
    assert summary["total_transactions"] == 2
    assert summary["paid_count"] == 1
    assert summary["pending_count"] == 1
    assert summary["total_paid_amount"] == 150.0
    assert summary["total_pending_amount"] == 50.0

    # Insights
    res_insights = client.get("/transactions/insights")
    assert res_insights.status_code == 200
    insights = res_insights.json()
    assert insights["total_revenue"] == 150.0
    assert insights["pending_amount"] == 50.0
    assert insights["top_product"] == "Thali"
    assert len(insights["daily_revenue"]) == 7


def test_manual_matching(client):
    from datetime import datetime, timezone, timedelta
    # Create transaction
    txn_res = client.post(
        "/transactions",
        json={"item": "Special Sweets", "quantity": 1, "amount": 500.0},
    )
    txn_id = txn_res.json()["transaction_id"]

    # Submit a payment timestamped 1 hour ago (outside auto-match window)
    old_time = (datetime.now(timezone.utc) - timedelta(hours=1)).isoformat()
    pay_res = client.post(
        "/payments",
        json={
            "type": "CREDIT",
            "amount": 500.0,
            "timestamp": old_time,
            "reference": "MANUAL_TEST_999",
        },
    )
    data = pay_res.json()
    assert data["matched_transaction"] is None  # Unmatched
    pay_id = data["payment"]["payment_id"]

    # Manually link via PATCH /payments/{id}/match
    patch_res = client.patch(
        f"/payments/{pay_id}/match",
        json={"transaction_id": txn_id},
    )
    assert patch_res.status_code == 200
    assert patch_res.json()["matched_transaction"]["status"] == "PAID"
