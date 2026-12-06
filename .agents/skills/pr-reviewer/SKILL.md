---
name: pr-reviewer
description: Audits Pull Requests against SPEC.md, AGENTS.md, branch ownership rules, and CI verification checks before merging to main.
---

# Pull Request Reviewer Checklist

1. **Branch Ownership Check:** Confirm the PR branch does NOT directly modify `SPEC.md` or `docs/LESSONS_LEARNED.md`. If the Builder logged findings in `docs/lessons/issue-<number>.md`, summarize and merge those lessons into `docs/LESSONS_LEARNED.md` on `main` upon approval.
2. **Spec Compliance:** Verify every requirement, data model field, widget key, and edge case for the target Gate in `SPEC.md` is implemented completely without scope creep.
3. **Architecture Boundaries:** Verify `lib/domain/` has zero Flutter imports and `lib/ui/` contains no tolerance calculation logic.
4. **Automated Verification:** Confirm `flutter analyze --fatal-infos` and `flutter test` pass cleanly with all golden vectors intact.
5. **Review Verdict:** Output a clear **APPROVED** or **CHANGES REQUESTED** verdict with exact file paths and line numbers for any required fixes.
