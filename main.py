"""FastAPI service for deterministic, synthetic retail transaction batches."""

from __future__ import annotations

import asyncio
import random
from datetime import UTC, date, datetime, time, timedelta
from decimal import Decimal, ROUND_HALF_UP
from typing import Any

import httpx
from fastapi import FastAPI, HTTPException, Query
from pydantic import BaseModel, Field

DUMMYJSON_USERS_URL = "https://dummyjson.com/users?limit=0"
DUMMYJSON_PRODUCTS_URL = "https://dummyjson.com/products?limit=0"
MONEY_QUANTUM = Decimal("0.01")
ORDER_SEQUENCE_FACTOR = 10_000_000
MAX_ITEMS_PER_ORDER = 5


class Order(BaseModel):
    order_id: int
    user_id: int
    order_date: datetime
    order_status: str
    total_amount: Decimal


class OrderItem(BaseModel):
    order_item_id: int
    order_id: int
    product_id: int
    quantity: int
    unit_price: Decimal
    line_total: Decimal


class Payment(BaseModel):
    payment_id: int
    order_id: int
    payment_date: datetime
    payment_method: str
    payment_status: str
    amount: Decimal


class RecordCounts(BaseModel):
    orders: int
    order_items: int
    payments: int


class TransactionBatch(BaseModel):
    batch_id: str
    batch_date: date
    record_counts: RecordCounts
    orders: list[Order]
    order_items: list[OrderItem]
    payments: list[Payment]


app = FastAPI(
    title="Retail Transaction Generator",
    version="1.0.0",
    description="Generates deterministic retail orders from DummyJSON reference data.",
)


def money(value: Decimal | float | int | str) -> Decimal:
    """Convert a value to a two-decimal monetary amount without float drift."""
    return Decimal(str(value)).quantize(MONEY_QUANTUM, rounding=ROUND_HALF_UP)


async def fetch_reference_data() -> tuple[list[dict[str, Any]], list[dict[str, Any]]]:
    """Fetch validated user and product lists concurrently from DummyJSON."""
    async with httpx.AsyncClient(timeout=30.0) as client:
        users_response, products_response = await asyncio.gather(
            client.get(DUMMYJSON_USERS_URL),
            client.get(DUMMYJSON_PRODUCTS_URL),
        )

    users_response.raise_for_status()
    products_response.raise_for_status()
    users = users_response.json().get("users")
    products = products_response.json().get("products")

    if not isinstance(users, list) or not users:
        raise ValueError("DummyJSON returned no users.")
    if not isinstance(products, list) or not products:
        raise ValueError("DummyJSON returned no products.")
    return users, products


def generate_batch(
    *,
    users: list[dict[str, Any]],
    products: list[dict[str, Any]],
    count: int,
    batch_date: date,
    batch_id: str,
) -> TransactionBatch:
    """Create a deterministic and internally consistent transaction batch."""
    if batch_id != batch_date.strftime("%Y%m%d"):
        raise ValueError("batch_id must match batch_date in YYYYMMDD format.")
    if count < 1:
        raise ValueError("count must be at least 1.")
    if not users or not products:
        raise ValueError("At least one user and one product are required.")

    # A fixed seed makes a retry of the same batch produce the same records.
    rng = random.Random(f"{batch_id}:{batch_date.isoformat()}:{count}")
    order_id_base = int(batch_id) * ORDER_SEQUENCE_FACTOR
    orders: list[Order] = []
    order_items: list[OrderItem] = []
    payments: list[Payment] = []

    for order_sequence in range(1, count + 1):
        order_id = order_id_base + order_sequence
        user = rng.choice(users)
        item_count = rng.randint(1, min(MAX_ITEMS_PER_ORDER, len(products)))
        selected_products = rng.sample(products, item_count)
        order_time = datetime.combine(batch_date, time.min, tzinfo=UTC) + timedelta(
            seconds=rng.randrange(86_400)
        )

        total_amount = Decimal("0.00")
        for line_number, product in enumerate(selected_products, start=1):
            quantity = rng.randint(1, 4)
            unit_price = money(product["price"])
            line_total = money(unit_price * quantity)
            total_amount += line_total
            order_items.append(
                OrderItem(
                    order_item_id=order_id * 100 + line_number,
                    order_id=order_id,
                    product_id=int(product["id"]),
                    quantity=quantity,
                    unit_price=unit_price,
                    line_total=line_total,
                )
            )

        total_amount = money(total_amount)
        orders.append(
            Order(
                order_id=order_id,
                user_id=int(user["id"]),
                order_date=order_time,
                order_status="completed",
                total_amount=total_amount,
            )
        )
        payments.append(
            Payment(
                payment_id=order_id * 10 + 1,
                order_id=order_id,
                payment_date=order_time + timedelta(minutes=1),
                payment_method=rng.choice(["card", "wallet", "cash"]),
                payment_status="successful",
                amount=total_amount,
            )
        )

    return TransactionBatch(
        batch_id=batch_id,
        batch_date=batch_date,
        record_counts=RecordCounts(
            orders=len(orders),
            order_items=len(order_items),
            payments=len(payments),
        ),
        orders=orders,
        order_items=order_items,
        payments=payments,
    )


@app.get("/health")
async def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/generate/orders", response_model=TransactionBatch)
async def generate_orders(
    count: int = Query(default=100, ge=1, le=1_000),
    batch_date: date = Query(...),
    batch_id: str = Query(..., pattern=r"^\d{8}$"),
) -> TransactionBatch:
    """Return a replay-safe batch of orders, order items, and payments."""
    try:
        users, products = await fetch_reference_data()
        return generate_batch(
            users=users,
            products=products,
            count=count,
            batch_date=batch_date,
            batch_id=batch_id,
        )
    except httpx.HTTPError as error:
        raise HTTPException(
            status_code=502,
            detail="Unable to retrieve DummyJSON reference data.",
        ) from error
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error)) from error
