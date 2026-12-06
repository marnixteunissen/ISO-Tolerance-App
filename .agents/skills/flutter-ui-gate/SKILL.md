---
name: flutter-ui-gate
description: Enforces UI theme tokens, required widget Keys, shared_preferences persistence, and widget test coverage whenever building or modifying Flutter UI code in lib/ui/ or lib/state/.
---

# Flutter UI Gate Rules

1. **Approved Theme Only:** Apply the exact color, typography, and spacing tokens approved from Gate 2 inside `lib/ui/theme/`. Do not invent ad-hoc colors or fonts.
2. **Required Widget Keys:** Always preserve and attach these exact widget keys so automated tests and reviewers can verify interactions:
   - `Key('nominal_input')`
   - `Key('hole_selector')`
   - `Key('shaft_selector')`
   - `Key('visual_fit_diagram')`
   - `Key('copy_result_btn')`
3. **State Persistence:** Persist the last calculated nominal diameter, hole class, and shaft class locally via `shared_preferences`. On first-ever launch with no saved state, initialize to `Ø25 H7/g6`.
4. **Zero Domain Math in UI:** Never perform ISO 286 tolerance, deviation, or limit calculations inside `lib/ui/` or `lib/state/`. Always consume `FitResult` from `lib/domain/`.
5. **Verification:** Every UI change must include widget tests in `test/widgets/` and pass `flutter analyze --fatal-infos` and `flutter test` before opening a Pull Request.
