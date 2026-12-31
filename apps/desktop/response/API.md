# `desktop.response`

One answer per open tab. The frame keeps a `State`, feeds it the events of a send, draws it, passes its messages on and calls `settle` once every turn. The file worker runs `perform`, `inspect` and `temporary`.

## Signatures

```blood
pub fn initial() -> State
pub fn begin(mut s: State, tab: model.Id, method: model.Method, url: str, now: u64)       // masks the secrets of url itself
pub fn feed(mut s: State, tab: model.Id, move event: model.contract.SendEvent, now: u64)
pub fn record(mut s: State, tab: model.Id, move timeline: model.contract.Timeline)
pub fn begin_token(mut s: State, tab: model.Id, aim: request.send.Aim, url: str, now: u64) // a job that only asks for a token or clears it
pub fn awaits(s: State, address: str) -> bool                                             // a send still waits for the browser there
pub fn lost_token(timeline: model.contract.Timeline) -> bool                              // the Keychain did not take a new token
pub fn expect_checks(mut s: State, tab: model.Id)                                         // scripts will look at the answer
pub fn checks(mut s: State, tab: model.Id, move found: desktop.response.pane.Findings)     // of the last send: tests, assertions, what was printed, problems
pub fn hold(mut s: State, tab: model.Id, move why: Held)                                  // the request did not go out: Stopped, Skipped, Broken(why), Question(name)
pub fn replace_body(mut s: State, tab: model.Id, move bytes: Vec<u8>)                     // what a script put in the place of the body
pub fn forget(mut s: State, tab: model.Id)                                                // tab closed

pub fn show(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme, tab: model.Id, size: ui.Size)
pub fn on(mut s: State, tab: model.Id, move msg: Msg, mut c: ui.Cmds<Msg>) -> Action      // None | Cancel | Visit(address) | Bring(address) | Trust
pub fn settle<M>(mut s: State, tab: model.Id, mut sh: ui.Window, mut scene: ui.Scene<M>, t: widget.theme.Theme, scope: ui.Id) -> bool
    needs { ui.WindowHost, widget.editor.core.rows.Shape }                                // true: r.wake_now()
pub fn wakeup(s: State, tab: model.Id) -> Option<u64>                                     // for sh.at while waiting
pub fn cursor<M>(s: State, tab: model.Id, scene: ui.Scene<M>, scope: ui.Id) -> Option<ui.PointerCursor>

pub fn jobs(mut s: State) -> Vec<Job> needs { SavePanel }
pub fn interrupt(mut s: State) -> bool
pub fn inspect(move input: Inspection, stop: std.sync.Atomic<bool>) -> Done needs { desktop.response.body.Pictures }
pub fn temporary(dir: str, p: Preview, mut files: Vec<str>) -> str needs { std.sys.Fs }
pub fn remove_previews(files: Vec<str>) needs { std.sys.Fs }
pub fn perform(move job: Job) -> Done needs { model.contract.Files, desktop.response.body.Pictures }   // on a worker
pub fn finish(mut s: State, move done: Done) -> Option<widget.control.Notice>

pub fn State.reply(s: State, tab: model.Id) -> Option<view Reply>
pub fn Reply.is_busy(r: Reply) -> bool
pub fn draw<M>(mut v: ui.View<M>, t: widget.theme.Theme, stamp: str)                      // the old empty slot
```

`now` is always `scene.now_ns`. `size` is the room of the pane in points. `scope` is the full id of the scope `show` is drawn in.

## In the frame

```blood
// state
replies: desktop.response.State = desktop.response.initial()

// draw, in the `right` closure of desktop.request.panes
v.scope("response", |move msg: desktop.response.Msg| -> Msg { .Reply { id, msg: move msg } }) { mut child =>
    desktop.response.show(s.replies, mut child, t, id, size)
}

// declare
if desktop.response.wakeup(s.replies, s.tabs.active) is .Some(due) { sh.at("response", due, .Tick) }

// turn, after sample_scene
if desktop.response.settle(mut s.replies, s.tabs.active, mut slot.sh, mut slot.session.scene, theme, response_scope()) { r.wake_now() }

// the send: `begin` on the press, `feed` for each event, `record` just before the last one
// jobs: send work to the files queue and hand each Done back to finish
```

- `settle` must run every turn, also for a tab without an answer: it moves the clock and frees pictures.
- While the tab shows an earlier answer from the timeline, `checks` and `replace_body` change nothing, because what they bring belongs to the last send.
- `Cancel` also comes while scripts still look at an answer that is here. `Trust`: the person lets the scripts of this collection read secrets.
- The results of the scripts are drawn by `pane.Results`, which cuts them into lines and draws only those in sight. The runner page uses it too: `pane.results(found)`, then `settle` once a turn and `draw`.
- `Visit`: open the address in the browser, but look at `awaits` just before, because the tab may be closed by then. `Bring`: pass the address to `Sends.answer`. An empty one asks for the address to open while the port of the callback is taken.
- A closed tab: `forget`. A stopped send: `feed(.Cancelled)`. A new `begin` drops the old answer; late results of its jobs are dropped by themselves.
- Copy hands over what was on screen when it was pressed, at the next `settle`, even if the values were revealed, the mode changed, a new send began or the tab was closed in between.
- `feed(.Finished)` lays out JSON at once only while the body and its layout stay under `body.SMALL`; else the reply is `.Preparing` until its job is done.
- Events may come in any number per turn. Take all that wait before drawing: one event per turn makes a 50 MB body slow.

## Reading an answer

`Job.Inspect` owns the original bytes until `Done.Read`. Forward `interrupt` to the worker atomic and reset it when submitting the next inspection. Pass `Job.External` to `temporary` after confirmation and return `Done.Written(path)`. Remove the registered files when closing the worker. `SavePanel.open_file(path: str)` runs on the window thread.

`Action.Script { phase, line }` selects a reported line, or the phase declaration for line zero. `Action.Locate(item)` takes a name and field group from `model.contract.Timeline.unresolved`.

```blood
desktop.response.jsonpath.filter(src: str, path: str, stop: std.sync.Atomic<bool>) -> Matches from {}
desktop.response.jsonpath.node(text: str, caret: u64, path: bool) -> str from {} fails { std.json.Bad }
desktop.response.body.element(text: str, at: u64, path: bool) -> Option<str> from {}
desktop.response.body.image_type(bytes: [u8]) -> Option<str>
desktop.response.body.read_as(move bytes: Vec<u8>, content_type: str, reading: Reading) -> Ready
desktop.response.body.lay_out_until(src: [u8], limit: u64, stop: std.sync.Atomic<bool>) -> Layout
desktop.request.http.jump(mut s: State, phase: model.ScriptPhase, line: u32) -> bool
desktop.request.http.locate(mut s: State, item: model.contract.Unresolved)
```

## Keeping an answer

`Action.Keep(entry)`: the person wants the answer on screen as an example. The shell reads it again from the history on a worker, because the history has it without its secrets and cookies. The button is there for a finished answer of HTTP or GraphQL, also for an earlier one of the timeline. `Action.Tell(text)` says why an answer cannot be kept, as when the history does not have it.

## Connections that stay open

A tab shows its answer or its connection, whichever was asked for last. `live.blood` holds the connections, `stream/` one of them.

```blood
begin_stream(mut s, tab, url, now)              // on the press of "ต่อ"
hear_line(mut s, tab, move event, when, now)    // every event of `request.websocket.Sockets.next`
refused(mut s, tab, why, now)                   // `enqueue` did not take a message
hang_up(mut s, tab) -> bool                     // true: open, now closing, the end arrives as an event
cut(mut s, tab, now)                            // the person does not wait for that end
```

- `when` is taken by the thread that listens, at the event: the time on the wall, and how far it is ahead of the clock of the engine.
- A new connection of the same tab goes on below the old one. The list keeps the newest `MOST` rows and `ROOM` bytes and says how many are gone.
- The list draws the rows in sight and nothing while the connection is idle.

## Answers that come as events

A large message is laid out by a worker. Until then the pane says so, the message before it is gone, and Copy and Save take the bytes as they came. Everything that is saved is what was on screen at the press. What a server says in a failure, a close reason or a subprotocol goes through `pane.safe_text`; a new connection hides the values of its headers again. `.Aimed` puts the address in place that the connection is really made to.

A 2xx answer whose `Content-Type` is `text/event-stream` is listed event by event while the server still sends, with the list of `stream/`; `flow.blood` holds it. The bytes stay beside it and can be shown instead ("ดูแบบดิบ") once it is over.

- `State.wall` is the time on the wall, in nanoseconds. Set it before `feed`: it is the time in front of each row.
- `State.flows(tab)` is true from the head to the last event. The person ends such an answer: `Cancelled` then leaves it `Done`, with what came, and `Failed` does the same with the reason in the last row.
- The last event counts without its empty line when the server ends the answer, not when it was cut off. An answer from the history shows its events without their times.
- `replace_body` puts the body in the place of the list.

## Secrets

`desktop.response.pane.safe_url(url)` masks `user:password@` and the values of parameters with a secret name in the query, the path and the fragment. `safe_text` does it for the addresses in any text, `value_of` for a header. `is_secret(name)` is the one list of names, for headers and parameters.

- A header or text that is not known to hold an address is read for more: the members of JSON, the token behind `Bearer` or `Basic`, `user:password@host/`, and `name=value` at the start of any word. `Basic authentication` and `Bearer realm="a"` hold no secret.
- A text is also read with `%..` undone, JSON escapes undone and line folds joined, in any order. In an address, and in a header that holds one, a single blank counts as a fold, too. In every other text it stands between two words. Where the place of the secret is plain in the text as it is, only that is masked. A secret that only shows up in a decoded form masks the whole address, header value or text, and so does a text with more layers than five.
- A secret in the path of an address, and a token without a name or a scheme, cannot be told from any other word and are shown.
- Addresses, header values, log lines, the reason phrase and the detail of a failure go through these before they are shown, spoken or copied. Reveal opens addresses, headers and log lines; the reason phrase and the detail of a failure stay masked.
- The body and the results of tests are shown as they are.

## Charset

`body/charset.blood` decides it once, for the kind and for the text: a BOM, then the Content-Type, then for a page alone its own `<meta>`, else UTF-8. `net.decode` always gets the decision as a Content-Type. A text type with a charset is text; for every other type the first bytes win.

## Room

The pane works from a width of 160 points on. Where the tabs do not fit they get shorter labels (Body, Head, Time, Tests) and keep their full names for a screen reader; the controls move to a second line. The Headers and Timeline sections draw 500 headers of one message at most; Copy takes all.

## Layers for `main`

`desktop.response.Panel`, `desktop.response.SavePanel.Mac`, `desktop.response.body.Quartz`, `desktop.response.body.Pictures.Mac`, `model.contract.Files`. Tests: `SavePanel.Fake(path)`, `desktop.response.body.Pictures.Fake`, `model.contract.Files.Fake`.

`apps/desktop/package.blood` needs the frameworks `CoreFoundation`, `CoreGraphics`, `ImageIO` and the symbols of `panel.blood` and `body/picture.blood`.

API READY
