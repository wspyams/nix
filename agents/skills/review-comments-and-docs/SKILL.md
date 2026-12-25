---
name: review-comments-and-docs
description: Review documentation, comments and API docs for accuracy, context, scope and duplication. Use when writing or editing them, or when asked to review, shorten or correct them.
---

# Review comments and docs

Adapted from [ryan4yin/nix-config](https://github.com/ryan4yin/nix-config) (MIT, see `LICENSE`).

The reader has the file, not your conversation. Decide what the text says before how it reads.

## 1. Should anything change?

- Edit only for a defect you can name with its evidence: a wrong fact, a missing contract, a reference the reader cannot open, a statement they cannot
  understand or act on.
- A nicer phrasing is not a defect. If the text is accurate and complete, leave it exactly as it is and say so. Zero findings is a valid result.
- If the task says review, report and change nothing.
- A comment is not redundant because the code is readable. Keep reasons, contracts, safety properties, workarounds and links.

## 2. Read it as its reader will

- Every paragraph must make sense from what stands before it.
- Keep the current state apart from history, and say which is which.
- Comments are for maintainers: a reason that is not obvious. API docs are for callers: contract, units, failures. Reference docs describe the present.

## 3. Check each fact

- For each value, know whether it is configured, applied, observed or tested, when, and with what result.
- A dated result is the date and the outcome. Do not drop one of them.
- Do not say more than the evidence does: a short test without errors does not prove stability, and missing logs do not prove that nothing happened.
- If the text and the code disagree, look for the authority in tests, specs or callers. If that does not settle it, report both.

## 4. Keep what matters

- Move out what belongs to another subject, and say where it should go.
- Before you shorten a procedure, list what must survive: prerequisites, trigger, order, how to know it is done, and the way back.
- Never drop safety notes, licenses, attribution, compatibility limits or the reason for a workaround.
- Verify an uncertain statement or mark it. Do not delete it for being uncertain.

## 5. Report

Findings first, the worst one first: what the text claimed, what the source shows, and why it matters. Then what you removed, what is still uncertain, and
what you did not check. Fix a corrected fact in every place that states it. Formatting that passes says nothing about the facts.
