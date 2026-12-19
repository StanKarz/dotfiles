# PROJECT NAME

{{ONE_LINE_DESCRIPTION — e.g. "Fraud detection pipeline for transaction data"}}

## Commands

{{Only the ones that can't be guessed from pyproject.toml, e.g. `uv run uvicorn src.api:app --reload`}}

Proof it works: `{{ONE_COMMAND — e.g. uv run pytest, or the eval that prints the headline number}}`

## Data

* **Source** : {{DATA_SOURCE — e.g. PostgreSQL prod replica, S3 parquet files, local CSVs}}
* **Database** : {{DB_ENGINE — e.g. DuckDB for local analysis, PostgreSQL in prod}}
* **Key tables/files** : {{LIST — e.g. transactions, customers, features_v2.parquet}}
* **Sensitive columns** : {{LIST — e.g. email, phone, account_id — never log or print these}}

## Domain context

{{DOMAIN_NOTES — what does this project do? What does the business care about?
e.g. "We predict fraudulent transactions within 50ms. Precision matters more than
recall — false positives block legitimate customers. The model runs behind a
FastAPI endpoint called by the payments service."}}

Flag any column that could leak the target before modelling with it.

## Project-specific conventions

{{CONVENTIONS — anything that differs from your global defaults, e.g.

* This project uses Polars instead of Pandas for performance
* Feature names follow the pattern `f_{source}_{name}_{version}`
* All configs are in TOML, not YAML
  }}

## Watch out for

{{GOTCHAS — e.g.

* The `transactions` table has a timezone-naive `created_at` — always convert to UTC
* Test fixtures use a separate DuckDB in-memory database, not the real one
* The feature pipeline must run before the training script — see configs/pipeline.toml
  }}

## Environment

{{ENV_NOTES — e.g.

* Needs MLFLOW_TRACKING_URI set in .env
* GPU training requires CUDA 12.x — CPU fallback works but is 10x slower
* CI runs on GitHub Actions — see .github/workflows/
  }}
