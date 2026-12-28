---
name: cockpit-review
description: Read and address review comments on Cockpit diffs in the current workspace.
---

Run `cockpit review list --json` inside a Cockpit terminal. Filter with
`--file PATH`, paginate with `--offset N` and include resolved notes with
`--all`. Use `cockpit review wait --timeout 60s` when asked to monitor.
Inspect each note with `cockpit review show ID`. Verify the root, revision,
side and snippet against current code before editing. Ask for clarification
if the target is ambiguous. Apply requested edits, run relevant tests, then
use `cockpit review resolve ID --reason "summary and checks"`.
Use `cockpit review reopen ID` to reopen a note.
