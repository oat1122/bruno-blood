# Review: the assistant's page (X12)

Review at the head of `main`. Codex wrote `apps/desktop/ai/`, `apps/desktop/shell/ai.blood`, a part of `apps/desktop/settings/` and hooks in `apps/desktop/shell/`, `main.blood`. Its task: `docs/tasks/done/aipage.md`, check each "Must". The engines are `pkg/ai/{provider,redact,tools}` with their README files. Write tests, change nothing in the product code, commit nothing.

1. Off means off: nothing goes out, no thread, no key is read until the person turned it on. Only `Cleared` text leaves, and the person can see what goes.
2. What the assistant proposes is only written after the person accepts it, exactly as shown. A tab that changed, closed or belongs to another collection in the meantime; accepting twice; undo.
3. Text that comes from an answer, a file or a server and tells the assistant to do something: it can never write, send, trust or reveal on its own.
4. Stop at any moment, close the page, change the collection, quit during an answer; two questions at once; an answer that comes late.
5. The key: only in the Keychain, never in the settings file, a snapshot, a notice, a log, a picture. Changing or deleting an endpoint forgets it.
6. 10,000 lines of answer while it streams: slowest frame, idle frames 0, memory.
7. Keyboard only, small window 900x600, Thai text typed with an input method (marked text), last keystroke before Return.

For every finding: a failing test, the input, the wrong result, the right one, how bad it is for a person. Say plainly: MERGE or FIX FIRST. The made-up provider only (`Assistant.Fake` or a server on this computer that you start and stop); no real key.
