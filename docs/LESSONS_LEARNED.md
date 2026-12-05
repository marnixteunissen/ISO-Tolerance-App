# LESSONS_LEARNED.md — Engineering Notes & Guardrails

*Verified technical findings, ISO standard edge cases, and Flutter/CI solutions. Read before starting work to avoid dead ends.*

## ISO 286 & Engineering Math
- **Exact Table Values vs. Raw Formulas:** While ISO 286-1 defines $i = 0.45\sqrt[3]{D} + 0.001D$, official ISO 286-2 tolerance values use specific standard rounding rules per IT grade and nominal step. Always validate all nominal steps (`0–500 mm`) against official ISO 286-2 reference values in unit tests rather than relying solely on unrounded floating-point formulas.
- **JS / js Odd IT Grades:** For symmetrical deviations (`JS`, `js`), when the IT tolerance width in $\mu\text{m}$ is an odd integer (e.g., `IT7` = `21 µm` for `18–30 mm`), ISO 286-2 splits it symmetrically as $\pm 10.5\ \mu\text{m}$ (or rounds per specific grade rules where noted in ISO 286-2). Document exact behavior in unit tests.

## Flutter & CI/CD
- **Pure Dart Domain:** Keeping `lib/domain/` free of `package:flutter` imports allows fast headless unit testing and direct reuse if a CLI or desktop wrapper is added later.