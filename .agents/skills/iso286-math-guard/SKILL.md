---
name: iso286-math-guard
description: Protects pure-Dart domain isolation, ISO 286/1938-1/2768 engineering precision, and golden test vectors whenever editing lib/domain/ or test/domain/.
---

# ISO Engineering Domain Guardrails

1. **Pure Dart Isolation:** Files under `lib/domain/` must never import `package:flutter` or any UI/storage library.
2. **Input Validation:** Nominal diameter $D$ must be validated for $0 < D \le 500\text{ mm}$, returning a typed domain validation error for out-of-range inputs.
3. **Immutable Golden Vectors:** Never modify or weaken the golden test vectors defined in `SPEC.md` Section 3.3 (`Ø25 H7/g6`, `Ø25 H7/p6`, `Ø40 H7/k6`).
4. **Boundary Coverage:** Any addition to `lib/domain/` (including ISO 1938-1 Go/No-Go gauges, Reverse Tolerance Lookup, or ISO 2768 general tolerances) must include unit tests covering step boundaries (`D = 3 mm`, `D = 500 mm`) and symmetrical `JS`/`js` rounding rules.
5. **Verification:** Run `flutter analyze --fatal-infos` and `flutter test` until 100% green before committing.
