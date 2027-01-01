# Review: gRPC page (V11), its engine after the review (B20), terminal (X8)

Review at the head of `main`. Codex wrote the page and the terminal, and changed the engine that a Claude model wrote. Write tests, change nothing in the product code, commit nothing. In this order:

1. **Terminal** `git show 99fd96b a7fe16e8` (`apps/desktop/terminal/`, `apps/desktop/shell/terminal.blood`, the wiring in `main.blood`).
   - Never ends a process that it did not start: process groups, sessions, ids that are used again, `proc_listpids` between the look and the signal, `setsid` children, a shell that is already gone.
   - Which variables of the environment a shell gets; whether anything of the app's secrets, file handles or sockets reaches it (look at the descriptors that a child has open).
   - Output that attacks: title, links, clipboard, reports that come back as input, very long lines, half UTF-8, a flood while hidden, a flood while quitting.
   - Paste of several lines, control characters, an application that asks for bracketed paste and one that ends it early.
   - Hide, show, quit, cancel, two quits, a collection that changes while it is open, eight sessions, a shell that does not start. No frame and no CPU when idle.
   - Memory: 8 sessions with full histories.
2. **gRPC page** `git show d7ad8f0` for `apps/desktop/` : text and messages are never lost (tabs, undo, saving, file changed outside, rename), secrets hidden in all that is shown and copied, stop and close at any moment (`main.blood` starts the threads with the first call and ends them with the last tab: look for a call, an answer or a tab that is lost in between, and for a second start), a schema that changes under a chosen method, 10,000 methods, idle frames.
3. **Engine** `git show d7ad8f0` for `pkg/net/grpc/`, `pkg/request/grpc/`: is each change right and complete, does it break what `pkg/request/grpc/API.md` promises. Two `grpc-status` lines, `-bin` padding, `buffered` in `follow` (can it spin or wait for ever), limits that now count JSON.

Processes: only those that you start yourself, end each by its id, HOME in a temporary folder, never the real files, history or configuration of the person, no network outside this computer. No hostile input of large size: watch how time grows with small ones.
For every finding: a failing test, the input, the wrong result, the right one, how bad it is for a person. Say plainly for each of the three: MERGE or FIX FIRST.
