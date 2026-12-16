---
paths:
  - "**/*.py"
---

# Python Code Style

## Core philosophy

Beautiful is better than ugly. Simple is better than complex. Readability counts.

## Structure

- One logical concern per module. If a module does two unrelated things, split it.
- Imports at top: stdlib → third-party → local, separated by blank lines. Ruff enforces this.
- No circular imports. If two modules need each other, extract the shared bit.

## Functions

- Max ~30 lines. If longer, decompose.
- Pure functions where possible — same input, same output, no side effects.
- Use early returns to flatten nesting. Avoid deep if/else trees.
- Default to keyword arguments for functions with >2 parameters.

## Type hints

- All public function signatures must be fully typed.
- Use `collections.abc` types (`Sequence`, `Mapping`) over concrete types where the function doesn't depend on the concrete type.
- Use `X | None` over `Optional[X]`.

## Testing

- Every public function gets at least one test.
- Use `pytest` with fixtures. Parametrise where inputs vary but logic is the same.
- Test behaviour, not implementation. Don't mock what you own unless it's slow.
- Name tests `test_<function>_<scenario>_<expected>`.
