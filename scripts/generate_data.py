"""
Generates synthetic fintech transaction data for the Fintech Risk Analytics Platform.

Output:
  - data/transactions_staging.csv   (wide table matching Snowflake source schema)
  - data/merchants.csv              (reference for merchant categories)

Usage:
  pip install faker pandas numpy
  python scripts/generate_data.py

To upload to S3 (optional):
  Set AWS_BUCKET, AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY as environment variables,
  then run with --upload flag:
  python scripts/generate_data.py --upload
"""

import argparse
import os
import random
import uuid
from datetime import datetime, timedelta

import numpy as np
import pandas as pd
from faker import Faker

fake = Faker()
random.seed(42)
np.random.seed(42)

# ── Config ────────────────────────────────────────────────────────────────────
NUM_TRANSACTIONS = 10_000   # default; override with --rows N
NUM_CUSTOMERS    = 1_000
NUM_MERCHANTS    = 100
DATE_START       = datetime(2023, 1, 1)
DATE_END         = datetime(2024, 12, 31)
# Default output: dbt/seeds/ so the CSV is committed and picked up by `dbt seed`
SEEDS_DIR        = os.path.join(os.path.dirname(__file__), "..", "dbt", "seeds")
DATA_DIR         = os.path.join(os.path.dirname(__file__), "..", "data")

MERCHANT_CATEGORIES = [
    "Retail", "Grocery", "Travel", "Entertainment", "Restaurant",
    "Healthcare", "Electronics", "Online Marketplace", "Fuel", "Gambling",
]

PAYMENT_METHODS = ["Credit Card", "Debit Card", "Bank Transfer", "Crypto", "Buy Now Pay Later"]
DEVICE_TYPES    = ["Mobile", "Desktop", "Tablet", "POS Terminal"]
CURRENCIES      = ["USD", "EUR", "GBP", "CAD", "AUD"]
TRANSACTION_TYPES = ["Purchase", "Refund", "Transfer", "Withdrawal", "Deposit"]
REVIEW_STATUSES   = ["Clear", "Disputed", "Under Review", "Confirmed Fraud"]
ACCOUNT_STATUSES  = ["Active", "Suspended", "Closed", "Inactive"]
GENDERS           = ["Male", "Female", "Non-binary", "Prefer not to say"]


def random_date(start: datetime, end: datetime) -> datetime:
    delta = end - start
    return start + timedelta(seconds=random.randint(0, int(delta.total_seconds())))


def generate_merchants(n: int) -> pd.DataFrame:
    records = []
    for i in range(n):
        records.append({
            "MerchantID": f"M{str(i + 1).zfill(5)}",
            "MerchantName": fake.company(),
            "MerchantCategory": random.choice(MERCHANT_CATEGORIES),
            "MerchantCountry": fake.country_code(),
        })
    return pd.DataFrame(records)


def generate_customers(n: int) -> list[dict]:
    customers = []
    for i in range(n):
        customers.append({
            "UserID": f"U{str(i + 1).zfill(6)}",
            "Age": random.randint(18, 80),
            "Gender": random.choice(GENDERS),
            "AccountCreationDate": random_date(datetime(2015, 1, 1), DATE_START),
            "Location": fake.city(),
            "AccountStatus": np.random.choice(
                ACCOUNT_STATUSES, p=[0.85, 0.07, 0.04, 0.04]
            ),
            "UserProfileCompleteness": round(random.uniform(0.2, 1.0), 2),
            "PreviousFraudAttempts": np.random.choice(
                [0, 1, 2, 3, 4, 5], p=[0.70, 0.15, 0.08, 0.04, 0.02, 0.01]
            ),
        })
    return customers


def assign_fraud(row: dict) -> dict:
    """
    Fraud assignment rules:
    - Base fraud probability: 3%
    - Higher for suspended accounts: +15%
    - Higher for previous fraud attempts: +5% per attempt (capped)
    - Higher anomaly score if flagged suspicious
    """
    base_prob = 0.03
    if row["AccountStatus"] == "Suspended":
        base_prob += 0.15
    base_prob += min(row["PreviousFraudAttempts"] * 0.05, 0.20)

    is_fraud = 1 if random.random() < base_prob else 0

    if is_fraud:
        anomaly_score = round(random.uniform(0.65, 1.0), 4)
        suspicious    = 1
    else:
        anomaly_score = round(random.uniform(0.0, 0.55), 4)
        suspicious    = 1 if anomaly_score > 0.45 else 0

    return {**row, "IsFraud": is_fraud, "SuspiciousFlag": suspicious, "AnomalyScore": anomaly_score}


def assign_review_status(row: dict) -> str:
    if row["IsFraud"] == 1:
        return np.random.choice(["Confirmed Fraud", "Under Review"], p=[0.70, 0.30])
    if row["SuspiciousFlag"] == 1:
        return np.random.choice(["Under Review", "Disputed", "Clear"], p=[0.50, 0.30, 0.20])
    return "Clear"


def assign_transaction_status(row: dict) -> str:
    if row["IsFraud"] == 1:
        return np.random.choice(["Blocked", "Declined", "Approved"], p=[0.55, 0.30, 0.15])
    if row["SuspiciousFlag"] == 1:
        return np.random.choice(["Approved", "Blocked", "Pending"], p=[0.55, 0.25, 0.20])
    return np.random.choice(["Approved", "Declined", "Pending"], p=[0.90, 0.07, 0.03])


def generate_transactions(customers: list[dict], merchants: pd.DataFrame) -> pd.DataFrame:
    merchant_ids = merchants["MerchantID"].tolist()
    records = []

    for _ in range(NUM_TRANSACTIONS):
        customer = random.choice(customers)
        txn_date = random_date(DATE_START, DATE_END)

        row = {
            "TransactionID":       str(uuid.uuid4()),
            "UserID":              customer["UserID"],
            "MerchantID":         random.choice(merchant_ids),
            "DeviceID":           f"D{random.randint(1, 50000):06d}",
            "TransactionDate":    txn_date.strftime("%Y-%m-%d %H:%M:%S"),
            "TransactionTime":    txn_date.strftime("%H:%M:%S"),
            "TransactionAmount":  round(np.random.lognormal(mean=4.5, sigma=1.5), 2),
            "TransactionType":    random.choice(TRANSACTION_TYPES),
            "Currency":           random.choice(CURRENCIES),
            "PaymentMethod":      random.choice(PAYMENT_METHODS),
            "DeviceType":         random.choice(DEVICE_TYPES),
            "IP_Address":         fake.ipv4(),
            "LocationCoordinates": f"{fake.latitude()},{fake.longitude()}",
            # denormalized customer attributes
            "Age":                       customer["Age"],
            "Gender":                    customer["Gender"],
            "AccountCreationDate":       customer["AccountCreationDate"].strftime("%Y-%m-%d"),
            "Location":                  customer["Location"],
            "AccountStatus":             customer["AccountStatus"],
            "UserProfileCompleteness":   customer["UserProfileCompleteness"],
            "PreviousFraudAttempts":     customer["PreviousFraudAttempts"],
        }

        row = assign_fraud(row)
        row["ReviewStatus"]        = assign_review_status(row)
        row["TransactionStatus"]   = assign_transaction_status(row)

        records.append(row)

    return pd.DataFrame(records)


def main(rows: int = NUM_TRANSACTIONS, upload: bool = False):
    global NUM_TRANSACTIONS, NUM_CUSTOMERS, NUM_MERCHANTS
    NUM_TRANSACTIONS = rows
    NUM_CUSTOMERS    = max(100, rows // 10)
    NUM_MERCHANTS    = max(20, rows // 100)

    os.makedirs(SEEDS_DIR, exist_ok=True)
    os.makedirs(DATA_DIR, exist_ok=True)

    print("Generating merchants...")
    merchants = generate_merchants(NUM_MERCHANTS)
    merchants.to_csv(os.path.join(DATA_DIR, "merchants.csv"), index=False)
    print(f"  {len(merchants)} merchants saved → data/merchants.csv")

    print("Generating customers...")
    customers = generate_customers(NUM_CUSTOMERS)

    print(f"Generating {NUM_TRANSACTIONS:,} transactions...")
    transactions = generate_transactions(customers, merchants)

    # Write to dbt/seeds/ so `dbt seed` picks it up automatically
    seed_path = os.path.join(SEEDS_DIR, "transactions_staging.csv")
    transactions.to_csv(seed_path, index=False)

    fraud_rate = transactions["IsFraud"].mean()
    print(f"  {len(transactions):,} rows  |  fraud rate: {fraud_rate:.2%}")
    print(f"  Saved → dbt/seeds/transactions_staging.csv")

    if upload:
        import boto3
        bucket = os.environ["AWS_BUCKET"]
        s3 = boto3.client("s3")
        for year, group in transactions.groupby(pd.to_datetime(transactions["TransactionDate"]).dt.year):
            key = f"transactions/year={year}/transactions.json"
            s3.put_object(
                Bucket=bucket, Key=key,
                Body=group.to_json(orient="records", lines=True),
            )
            print(f"  Uploaded {len(group):,} rows → s3://{bucket}/{key}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--rows", type=int, default=NUM_TRANSACTIONS,
                        help="Number of transactions to generate (default: 10000)")
    parser.add_argument("--upload", action="store_true", help="Upload to S3 after generating")
    args = parser.parse_args()
    main(rows=args.rows, upload=args.upload)
