from datetime import datetime, timedelta, timezone
import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base
from app import models
from app.matching import find_matching_transaction, process_payment, is_stale


@pytest.fixture
def db():
    # In-memory database with StaticPool for thread-safe test isolation
    engine = create_engine(
        "sqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(bind=engine)
    TestingSession = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    session = TestingSession()
    try:
        yield session
    finally:
        session.close()


def test_successful_match_within_window(db):
    now = datetime.now(timezone.utc)
    txn = models.Transaction(
        merchant_id="merchant_1",
        item="Chai",
        amount=20.0,
        status="PENDING",
        created_at=now,
    )
    db.add(txn)
    db.commit()

    payment = models.Payment(
        merchant_id="merchant_1",
        type="CREDIT",
        amount=20.0,
        timestamp=now + timedelta(seconds=15),
    )
    db.add(payment)
    db.commit()

    matched = process_payment(db, payment)
    assert matched is not None
    assert matched.transaction_id == txn.transaction_id
    assert matched.status == "PAID"
    assert payment.matched is True
    assert payment.processed is True


def test_closest_time_candidate_wins(db):
    base_time = datetime.now(timezone.utc)
    t1 = models.Transaction(
        merchant_id="merchant_1",
        item="Samosa 1",
        amount=50.0,
        status="PENDING",
        created_at=base_time - timedelta(seconds=60),
    )
    t2 = models.Transaction(
        merchant_id="merchant_1",
        item="Samosa 2",
        amount=50.0,
        status="PENDING",
        created_at=base_time - timedelta(seconds=10),
    )
    db.add_all([t1, t2])
    db.commit()

    payment = models.Payment(
        merchant_id="merchant_1",
        type="CREDIT",
        amount=50.0,
        timestamp=base_time,
    )
    db.add(payment)
    db.commit()

    matched = process_payment(db, payment)
    assert matched is not None
    assert matched.transaction_id == t2.transaction_id


def test_debit_never_matches(db):
    now = datetime.now(timezone.utc)
    txn = models.Transaction(
        merchant_id="merchant_1",
        item="Chai",
        amount=20.0,
        status="PENDING",
        created_at=now,
    )
    db.add(txn)
    db.commit()

    payment = models.Payment(
        merchant_id="merchant_1",
        type="DEBIT",
        amount=20.0,
        timestamp=now,
    )
    db.add(payment)
    db.commit()

    matched = process_payment(db, payment)
    assert matched is None
    assert payment.matched is False
    assert payment.processed is True


def test_outside_window_does_not_match(db):
    now = datetime.now(timezone.utc)
    txn = models.Transaction(
        merchant_id="merchant_1",
        item="Coffee",
        amount=100.0,
        status="PENDING",
        created_at=now - timedelta(seconds=600),  # 10 minutes ago
    )
    db.add(txn)
    db.commit()

    payment = models.Payment(
        merchant_id="merchant_1",
        type="CREDIT",
        amount=100.0,
        timestamp=now,
    )
    db.add(payment)
    db.commit()

    matched = process_payment(db, payment)
    assert matched is None


def test_is_stale(db):
    now = datetime.now(timezone.utc)
    fresh_txn = models.Transaction(
        merchant_id="merchant_1",
        item="Fresh",
        amount=10.0,
        status="PENDING",
        created_at=now - timedelta(minutes=2),
    )
    stale_txn = models.Transaction(
        merchant_id="merchant_1",
        item="Stale",
        amount=10.0,
        status="PENDING",
        created_at=now - timedelta(minutes=10),
    )
    db.add_all([fresh_txn, stale_txn])
    db.commit()

    assert is_stale(fresh_txn, after_minutes=7) is False
    assert is_stale(stale_txn, after_minutes=7) is True
