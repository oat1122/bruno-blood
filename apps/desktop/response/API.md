# `desktop.response`

One answer per open tab. The frame keeps a `State`, feeds it the events of a send, draws it, passes its messages on and calls `settle` once every turn. Everything runs on the UI thread except `perform`.

## Signatures

```blood
pub fn initial() -> State
pub fn begin(mut s: State, tab: model.Id, method: model.Method, url: str, now: u64)       // url is shown: no secret in it
pub fn feed(mut s: State, tab: model.Id, move event: model.contract.SendEvent, now: u64)
pub fn record(mut s: State, tab: model.Id, move timeline: model.contract.Timeline)
pub fn checks(mut s: State, tab: model.Id, move tests: Vec<model.contract.TestResult>, move assertions: Vec<model.contract.AssertionResult>)
pub fn forget(mut s: State, tab: model.Id)                                                // tab closed

pub fn show(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme, tab: model.Id, size: ui.Size)
pub fn on(mut s: State, tab: model.Id, move msg: Msg, mut c: ui.Cmds<Msg>) -> Action      // None | Cancel
pub fn settle<M>(mut s: State, tab: model.Id, mut sh: ui.Window, mut scene: ui.Scene<M>, t: widget.theme.Theme, scope: ui.Id) -> bool
    needs { ui.WindowHost, widget.editor.core.rows.Shape }                                // true: r.wake_now()
pub fn wakeup(s: State, tab: model.Id) -> Option<u64>                                     // for sh.at while waiting
pub fn cursor<M>(s: State, tab: model.Id, scene: ui.Scene<M>, scope: ui.Id) -> Option<ui.PointerCursor>

pub fn jobs(mut s: State) -> Vec<Job> needs { SavePanel }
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
// jobs: push every Job of `jobs(mut s.replies)` to the `files` queue, `perform` it there, hand the Done to `finish`
```

- `settle` must run every turn, also for a tab without an answer: it moves the clock and frees pictures.
- A closed tab: `forget`. A stopped send: `feed(.Cancelled)`. A new `begin` drops the old answer; late results of its jobs are dropped by themselves.
- Events may come in any number per turn. Take all that wait before drawing: one event per turn makes a 50 MB body slow.

## Layers for `main`

`desktop.response.Panel`, `desktop.response.SavePanel.Mac`, `desktop.response.body.Quartz`, `desktop.response.body.Pictures.Mac`, `model.contract.Files`. Tests: `SavePanel.Fake(path)`, `desktop.response.body.Pictures.Fake`, `model.contract.Files.Fake`.

`apps/desktop/package.blood` needs the frameworks `CoreFoundation`, `CoreGraphics`, `ImageIO` and the symbols of `panel.blood` and `body/picture.blood`.

## With the final editor

Only `body/page.blood` and `body/state.blood` know the editor. In `settle_page` drop the `if s.colored` block and pass the grammar: `settle_over(mut s.page, words(s.mode, s.ready), s.rev, grammar(s.ready.kind), mut sh, mut scene, page_scope(scope))`; then drop the field `colored`.

API READY
