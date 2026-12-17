# dump_expressionfield_samples

Small read-only Go script that scans question content in the DB and extracts
expressions used by answer fields rendered as a **math expression input**
(`ExpressionFieldW` in the student app), instantiates their parameters, and
prints the resulting sampled expressions.

## What is extracted

Only blocks that use `ExpressionFieldW` in `eleve/lib`:

- `ExpressionFieldBlock` -> `Expression`
- `VariationTableFieldBlock` -> `Answer.Xs[i]`, `Answer.Fxs[i]`
- `SignTableFieldBlock` -> `Answer.Xs[i]` (X row only)
- `TreeFieldBlock` -> `Answer.AnswerRoot...Probabilities[i]` (recursive)

Not extracted: number/coord/probability-as-number/table-number/set/radio fields,
because they do not render as an expression input in the student app.

## Output

Plain text to stdout: **one sampled expression per line**, duplicates removed.

Parse/instantiation errors are reported to stderr and the script continues.

## Usage

Run from `server/src`:

```bash
go run ./cmd/dump_expressionfield_samples -dev -n 5 > /tmp/expression_samples.txt
```

Flags:

- `-dev` use local dev DB (`host=localhost user=benoit password=dummy dbname=isyro_prod sslmode=disable`)
- `-dsn` postgres DSN (overrides `-dev`)
- `-n` number of random instantiations per expression (default: 3)

## Notes

- Read-only: it only selects questions/exercices from the DB.
- Not run by tests; run manually when you need to refresh samples.
- For exercice questions, shared exercice parameters are merged before question
  parameters (matching validation/instantiation).
- Random instantiation depends on the expression package RNG; reruns may produce
  different sample values.
