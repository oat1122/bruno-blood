---
name: review-task
description: Reviews a finished but unreviewed part of bruno-blood by trying to break it, with tests. Use when docs/tasks/README.md lists something as "not reviewed", after next-task, or when the user asks for a review, "ตรวจงาน", "ตรวจโค้ด".
---
# Review

You did not write this. Do not ask the writer why.

1. Older parts have a sheet with what to look at: `docs/tasks/review/<name>.md`. For a new part use its sheet `docs/tasks/<name>.md` and `git diff main...feat/<name>`.
2. Go through the sheet's list one by one: met or not, with the file and line.
3. Try at least three ways to break it that no test covers: late answers after a page was left, files that change or vanish, a second click, empty and huge input, names with spaces and Thai, a secret searched for in everything that comes out. Write each one as a test and run it with `tools/colab.sh test`.
4. Change test files only. Real defects only, no matters of taste.
5. Verdict: PASS or MUST FIX. For each defect: `file:line`, the input, the wrong result, the right one, the failing test, how bad it is for a person.

MUST FIX goes back to the branch, is repaired there, and only the failed points are reviewed again. Write the result into `docs/tasks/README.md`.
