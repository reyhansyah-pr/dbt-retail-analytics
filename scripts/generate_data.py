"""Generate a synthetic FMCG distributor dataset for the dbt demo.

Everything here is fake and deterministic (fixed random seed). The raw files
are deliberately a little messy so the staging layer has real work to do:

- inconsistent casing and stray whitespace in text columns
- order rows re-sent with a newer `updated_at` (duplicates to deduplicate)
- missing discounts stored as empty strings
- timestamps stored as text

Usage:  python scripts/generate_data.py
Output: data/raw/*.csv
"""

from __future__ import annotations

import csv
import random
from datetime import date, datetime, timedelta
from pathlib import Path

SEED = 42
START = date(2024, 1, 1)
END = date(2025, 12, 31)
N_CUSTOMERS = 400
OUT_DIR = Path(__file__).resolve().parent.parent / "data" / "raw"

REGIONS = {
    "Jakarta": ["Jakarta Selatan", "Jakarta Barat", "Jakarta Timur", "Jakarta Utara"],
    "West Java": ["Bandung", "Bekasi", "Bogor", "Depok"],
    "East Java": ["Surabaya", "Malang", "Sidoarjo"],
    "Central Java": ["Semarang", "Solo", "Yogyakarta"],
    "Sumatra": ["Medan", "Palembang", "Pekanbaru"],
}
CHANNELS = [("Modern Trade", 0.35), ("General Trade", 0.50), ("E-commerce", 0.15)]

# brand, category, base products (name, pack, unit_cost, list_price)
CATALOG = {
    ("Aqua Pure", "Water"): [
        ("Mineral Water", "600ml x24", 38_000, 52_000),
        ("Mineral Water", "1500ml x12", 41_000, 56_000),
        ("Sparkling Water", "330ml x24", 72_000, 99_000),
    ],
    ("Dairy Fresh", "Dairy"): [
        ("UHT Milk Full Cream", "1L x12", 165_000, 215_000),
        ("UHT Milk Low Fat", "1L x12", 170_000, 222_000),
        ("Yogurt Drink Strawberry", "200ml x24", 118_000, 158_000),
        ("Yogurt Drink Original", "200ml x24", 112_000, 150_000),
    ],
    ("Little Steps", "Baby Nutrition"): [
        ("Growing Up Milk Stage 3", "800g x6", 690_000, 870_000),
        ("Growing Up Milk Stage 4", "800g x6", 650_000, 820_000),
        ("Baby Cereal Rice", "120g x12", 210_000, 276_000),
        ("Baby Cereal Banana", "120g x12", 214_000, 282_000),
    ],
    ("Nutri Plus", "Medical Nutrition"): [
        ("Adult Nutrition Vanilla", "400g x6", 540_000, 702_000),
        ("Adult Nutrition Chocolate", "400g x6", 548_000, 712_000),
        ("Diabetic Formula", "370g x6", 612_000, 798_000),
    ],
    ("Crunchy", "Snacks"): [
        ("Biscuit Chocolate", "100g x48", 182_000, 242_000),
        ("Biscuit Cheese", "100g x48", 176_000, 236_000),
        ("Wafer Vanilla", "60g x60", 142_000, 190_000),
    ],
}

def messy(text: str, rng: random.Random) -> str:
    """Randomly upper/lower-case a string and pad it with whitespace."""
    roll = rng.random()
    if roll < 0.08:
        text = text.upper()
    elif roll < 0.14:
        text = text.lower()
    if rng.random() < 0.07:
        text = f"  {text} "
    return text


def write_csv(name: str, header: list[str], rows: list[list]) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    with open(OUT_DIR / f"{name}.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.writer(f)
        writer.writerow(header)
        writer.writerows(rows)
    print(f"  {name}.csv: {len(rows):,} rows")


def seasonality(d: date) -> float:
    """Demand multiplier: growth trend, Ramadan/Lebaran peak, weekend dip."""
    months_elapsed = (d.year - START.year) * 12 + d.month - 1
    trend = 1 + 0.012 * months_elapsed  # ~1.2% month-on-month growth
    # Ramadan/Lebaran stock-up (approximate: Mar 2024, Mar 2025)
    peak = 1.35 if d.month == 3 else (1.15 if d.month in (2, 4) else 1.0)
    year_end = 1.10 if d.month == 12 else 1.0
    weekday = 0.45 if d.weekday() == 6 else (0.8 if d.weekday() == 5 else 1.0)
    return trend * peak * year_end * weekday


def main() -> None:
    rng = random.Random(SEED)

    # ---- products ---------------------------------------------------------
    products = []
    sku_n = 1
    for (brand, category), items in CATALOG.items():
        for name, pack, cost, price in items:
            launched = START - timedelta(days=rng.randint(60, 900))
            products.append(
                {
                    "sku_id": f"SKU-{sku_n:04d}",
                    "product_name": name,
                    "brand": brand,
                    "category": category,
                    "pack_size": pack,
                    "unit_cost": cost,
                    "list_price": price,
                    "launched_at": launched.isoformat(),
                }
            )
            sku_n += 1
    # a mid-period launch, so "new product" analysis has something to show
    products.append(
        {
            "sku_id": f"SKU-{sku_n:04d}",
            "product_name": "Plant-Based Milk Oat",
            "brand": "Dairy Fresh",
            "category": "Dairy",
            "pack_size": "1L x12",
            "unit_cost": 205_000,
            "list_price": 279_000,
            "launched_at": date(2025, 4, 1).isoformat(),
        }
    )
    write_csv(
        "raw_products",
        list(products[0].keys()),
        [
            [p["sku_id"], p["product_name"], p["brand"], messy(p["category"], rng),
             p["pack_size"], p["unit_cost"], p["list_price"], p["launched_at"]]
            for p in products
        ],
    )

    # ---- customers (retail outlets) --------------------------------------
    customers = []
    region_names = list(REGIONS)
    region_weights = [0.32, 0.25, 0.18, 0.13, 0.12]
    for i in range(1, N_CUSTOMERS + 1):
        region = rng.choices(region_names, region_weights)[0]
        city = rng.choice(REGIONS[region])
        channel = rng.choices([c for c, _ in CHANNELS], [w for _, w in CHANNELS])[0]
        prefix = {"Modern Trade": "Mart", "General Trade": "Toko", "E-commerce": "Shop"}[channel]
        joined = START + timedelta(days=int(rng.triangular(-400, (END - START).days, -400)))
        customers.append(
            {
                "customer_id": f"C{i:05d}",
                "outlet_name": f"{prefix} {rng.choice(['Sumber', 'Jaya', 'Makmur', 'Sentosa', 'Abadi', 'Berkah', 'Mitra', 'Sejahtera'])} {rng.randint(1, 99)}",
                "channel": channel,
                "region": region,
                "city": city,
                "created_at": datetime.combine(joined, datetime.min.time()) + timedelta(hours=rng.randint(8, 17)),
                # hidden "size" drives order frequency/basket size
                "_size": rng.lognormvariate(0, 0.7) * (1.8 if channel == "Modern Trade" else 1.0),
                "_churn_on": (START + timedelta(days=rng.randint(120, 700))) if rng.random() < 0.18 else None,
            }
        )
    write_csv(
        "raw_customers",
        ["customer_id", "outlet_name", "channel", "region", "city", "created_at"],
        [
            [c["customer_id"], messy(c["outlet_name"], rng), messy(c["channel"], rng),
             messy(c["region"], rng), c["city"], c["created_at"].strftime("%Y-%m-%d %H:%M:%S")]
            for c in customers
        ],
    )

    # ---- orders + order lines --------------------------------------------
    orders, lines = [], []
    actuals: dict[tuple[str, str], float] = {}  # (month, region) -> completed net revenue
    order_n, line_n = 1, 1
    day = START
    while day <= END:
        mult = seasonality(day)
        for c in customers:
            if c["created_at"].date() > day:
                continue
            if c["_churn_on"] and day >= c["_churn_on"]:
                continue
            if rng.random() > 0.055 * c["_size"] * mult:
                continue
            order_id = f"SO-{order_n:07d}"
            order_n += 1
            status = rng.choices(["completed", "cancelled", "returned"], [0.93, 0.05, 0.02])[0]
            placed = datetime.combine(day, datetime.min.time()) + timedelta(minutes=rng.randint(7 * 60, 20 * 60))
            updated = placed + timedelta(hours=rng.randint(1, 72))
            orders.append([order_id, c["customer_id"], placed.strftime("%Y-%m-%d %H:%M:%S"),
                           messy(status, rng), f"SP{rng.randint(1, 25):03d}",
                           updated.strftime("%Y-%m-%d %H:%M:%S")])
            # ~3% of orders are re-sent by the source system with a newer timestamp
            if rng.random() < 0.03:
                resent = updated + timedelta(hours=rng.randint(1, 48))
                orders.append([order_id, c["customer_id"], placed.strftime("%Y-%m-%d %H:%M:%S"),
                               status, orders[-1][4], resent.strftime("%Y-%m-%d %H:%M:%S")])

            available = [p for p in products if p["launched_at"] <= day.isoformat()]
            for p in rng.sample(available, k=min(len(available), rng.randint(1, 6))):
                qty = max(1, int(rng.expovariate(1 / (3 * c["_size"]))))
                discount = rng.choice(["", "", "", "0", "0.02", "0.05", "0.1"])
                # list price rises ~5% on 1 Jan 2025
                price = p["list_price"] * (1.05 if day.year == 2025 else 1.0)
                lines.append([f"OL-{line_n:08d}", order_id, p["sku_id"], qty, round(price), discount])
                line_n += 1
                if status == "completed":
                    key = (day.strftime("%Y-%m"), c["region"])
                    actuals[key] = actuals.get(key, 0) + qty * round(price) * (1 - float(discount or 0))
        day += timedelta(days=1)

    write_csv("raw_orders", ["order_id", "customer_id", "order_placed_at", "status", "salesperson_id", "updated_at"], orders)
    write_csv("raw_order_lines", ["order_line_id", "order_id", "sku_id", "quantity", "unit_price", "discount_pct"], lines)

    # ---- monthly sales targets -------------------------------------------
    # Planners set targets close to what actually happened (+/- ~10%), rounded
    # to the nearest IDR 10 million, so attainment looks like a real business.
    targets = []
    for (month, region), revenue in sorted(actuals.items()):
        target = revenue * rng.uniform(0.90, 1.12)
        targets.append([month, region, int(round(target, -7))])
    write_csv("raw_sales_targets", ["target_month", "region", "target_revenue_idr"], targets)


if __name__ == "__main__":
    print(f"Writing synthetic data to {OUT_DIR}")
    main()
