from datetime import datetime, timezone
from app.payment_parser import parse_payment_message, make_dedupe_key


def test_hdfc_bank_credit_sms():
    msg = "Rs.50.00 credited to your A/c XX1234 on 28-08-26. UPI Ref 123456789012"
    parsed = parse_payment_message(msg)
    assert parsed.is_valid is True
    assert parsed.type == "CREDIT"
    assert parsed.amount == 50.0
    assert parsed.reference == "123456789012"


def test_phonepe_received_sms():
    msg = "You have received Rs 250 in your PhonePe account from Ramesh"
    parsed = parse_payment_message(msg)
    assert parsed.is_valid is True
    assert parsed.type == "CREDIT"
    assert parsed.amount == 250.0


def test_inr_format_with_utr():
    msg = "INR 1,200.50 credited to your account via UPI. UTR: 987654321012"
    parsed = parse_payment_message(msg)
    assert parsed.is_valid is True
    assert parsed.type == "CREDIT"
    assert parsed.amount == 1200.50
    assert parsed.reference == "987654321012"


def test_rupee_symbol_credit():
    msg = "₹75 received from Customer via GooglePay Ref No. GPAY123456"
    parsed = parse_payment_message(msg)
    assert parsed.is_valid is True
    assert parsed.type == "CREDIT"
    assert parsed.amount == 75.0
    assert parsed.reference == "GPAY123456"


def test_debit_message():
    msg = "Rs 500.00 debited from A/c ...4321 on 29-08-26"
    parsed = parse_payment_message(msg)
    assert parsed.is_valid is True
    assert parsed.type == "DEBIT"
    assert parsed.amount == 500.0


def test_invalid_promo_sms():
    msg = "Get up to 50% off on your next order at Domino's! Use code PIZZA50."
    parsed = parse_payment_message(msg)
    assert parsed.is_valid is False
    assert parsed.type is None


def test_otp_sms():
    msg = "Your OTP for login is 482910. Do not share this OTP with anyone."
    parsed = parse_payment_message(msg)
    assert parsed.is_valid is False
    assert parsed.type is None


def test_make_dedupe_key_with_reference():
    key1 = make_dedupe_key("any text", "HDFCBK", "UTR123456")
    key2 = make_dedupe_key("different text", "SBI", "utr123456")
    assert key1 == "ref:UTR123456"
    assert key1 == key2


def test_make_dedupe_key_without_reference():
    msg = "Rs 50 credited to account"
    sender = "VM-HDFC"
    key1 = make_dedupe_key(msg, sender, None)
    key2 = make_dedupe_key(msg, sender, None)
    assert key1.startswith("hash:")
    assert key1 == key2
