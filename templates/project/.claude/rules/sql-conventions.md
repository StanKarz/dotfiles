---
paths:
  - "**/*.sql"
  - "src/data/**/*.py"
---
# SQL Conventions

- Keywords in UPPERCASE (`SELECT`, `FROM`, `WHERE`).
- Table/column names in snake_case.
- One clause per line for readability.
- Use CTEs (`WITH`) over nested subqueries — they're easier to debug and test.
- Always alias tables in joins.
- Prefer explicit `JOIN ... ON` over implicit joins in `WHERE`.
- Add a brief comment at the top of each query file explaining what it returns and why.
