# PROJECT NAME

{{ONE_LINE_DESCRIPTION — e.g. "Fraud detection pipeline for transaction data"}}

## Commands

```
uv run python {{ENTRYPOINT — e.g. main.py, src/app.py}}   # Run entrypoint
uv run pytest                                              # Run tests
uv run ruff check .                                        # Lint
uv run ruff format .                                       # Format
uv run ty check                                            # Type check
uv run marimo edit {{NOTEBOOK — e.g. notebooks/eda.py}}    # Open notebook
{{EXTRA_COMMANDS — e.g. uv run uvicorn src.api:app --reload}}
```

## Architecture

* `src/` — {{DESCRIBE — e.g. core pipeline code}}
* `src/models/` — {{DESCRIBE — e.g. XGBoost training, evaluation, serialisation}}
* `src/features/` — {{DESCRIBE — e.g. feature engineering and transformations}}
* `src/data/` — {{DESCRIBE — e.g. data loading, validation, SQL queries}}
* `src/utils/` — shared helpers
* `notebooks/` — Marimo notebooks for exploration and reporting
* `tests/` — mirrors `src/` structure
* `configs/` — {{DESCRIBE — e.g. YAML experiment configs, model hyperparameters}}
  {{EXTRA_DIRS — e.g. - `src/api/` — FastAPI endpoints for serving predictions}}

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

## Key libraries

{{LIST — e.g.

* XGBoost via scikit-learn API for the main model
* MLflow for experiment tracking (server at http://mlflow.internal:5000)
* FastAPI for the prediction API
* Great Expectations for data validation
  }}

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
