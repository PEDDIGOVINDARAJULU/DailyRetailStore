# Retail transaction generator

This service creates deterministic synthetic transaction batches using valid
DummyJSON users and products. It does not persist data. Airflow will later send
the returned batch to Azure SQL Database in a single transaction.

## Run locally

```powershell
docker build -t retail-transaction-generator:latest .\transaction_generator
docker run --rm -p 8000:8000 retail-transaction-generator:latest
```

Generate a batch:

```powershell
Invoke-RestMethod `
  'http://localhost:8000/generate/orders?count=100&batch_date=2026-11-30&batch_id=20261130'
```

Interactive API documentation is available at `http://localhost:8000/docs`.

`batch_id` must be the `YYYYMMDD` form of `batch_date`. Repeating the same
request returns the same IDs and transaction values, making Airflow retries
safe. Use a new batch date for a new batch.
