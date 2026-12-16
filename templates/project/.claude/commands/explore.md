---
description: Scaffold a new Marimo exploration notebook with standard DS imports and a data loading cell
argument-hint: [topic-or-filename]
---

Create a new Marimo notebook for exploring: **$ARGUMENTS**

## Requirements

1. Create the file at `notebooks/explore_$ARGUMENTS.py` (slugify the name — lowercase, underscores, no spaces)
2. Use `marimo.App()` format — Marimo notebooks are valid Python files
3. Include these standard cells in order:

### Cell 1 — Imports
```python
import marimo as mo
import pandas as pd
import numpy as np
import plotly.express as px
from pathlib import Path
```

### Cell 2 — Configuration
A `mo.md()` cell with a heading describing the exploration topic and today's date.

### Cell 3 — Data loading
A cell that loads data relevant to the topic. If `$ARGUMENTS` looks like a filepath, load that file. Otherwise, create a placeholder `df = pd.read_csv("data/$ARGUMENTS.csv")` with a comment to update the path.

### Cell 4 — Quick look
```python
mo.vstack([
    mo.md("## Shape & Types"),
    mo.plain_text(f"{df.shape[0]:,} rows × {df.shape[1]} cols"),
    df.head(10),
    df.describe(),
])
```

### Cell 5 — Empty exploration cell
A blank cell with a comment `# Explore here` ready for ad-hoc work.

## After creating the file

- Make sure it's valid Python that Marimo can open
- Confirm the file exists: `ls -la notebooks/explore_*.py`
- Tell me how to open it: `uv run marimo edit notebooks/explore_<name>.py`
