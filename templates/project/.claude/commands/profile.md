---
description: Profile a dataset — shape, types, nulls, distributions, and red flags
argument-hint: [path/to/data.csv]
---

Profile the dataset at: `$ARGUMENTS`

1. Load the file (infer format from extension — csv, parquet, json, xlsx)
2. Report:
   - **Shape**: rows × columns
   - **Types**: dtype of each column, with a note on any that look miscast (e.g. dates stored as strings, IDs as floats)
   - **Nulls**: count and percentage per column, sorted worst-first
   - **Cardinality**: unique values per column — flag columns that are all-unique (possible IDs) or nearly constant
   - **Numerics**: min, max, mean, median, std for each numeric column. Flag any with suspicious ranges (e.g. negative ages, future dates)
   - **Duplicates**: exact duplicate row count
   - **Target leakage risk**: if any column name suggests it could be a label or outcome, flag it

3. End with a **Data quality summary**: a short paragraph on what's clean, what needs attention, and recommended next steps before modelling.

Keep output concise — tables over prose where possible.
