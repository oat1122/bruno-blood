# `widget.editor.core`

One text editor or read-only viewer. The parent keeps a `State`, draws it, passes its messages on and calls `settle` once every turn.

## Use

- Place it: `v.scope("body", body_msg) { mut child => widget.editor.core.draw(s.body, mut child, colors) }`. It fills the room it gets.
- Messages: `.Body(m) => scoped(mut c, body_msg) { mut child => widget.editor.core.on(mut s.body, move m, mut child) }`. `scoped` is the helper of `apps/desktop/shell/update.blood`, because Blood 0.0.26 refuses `c.scope` when the parent's message owns text.
- Clicks and hovering on marks: look at `m` before it is passed on, `if m is .Clicked { id } { .. }`. Patterns such as `.Body(.Clicked { id })` beside `.Body(m)` do not compile.
- Read the text: `s.body.text()`. It copies the whole text, so call it when the request is sent or saved; `s.body.revision()` tells whether the text has changed since. Do it after `settle`: while `on` runs, the keys of this turn are not in the text yet.
- Set the text: `s.body.set_text(new)` keeps the caret and undo; `s.body = widget.editor.core.State.new(new)` starts over.
- Options: `s.body.options.read_only = true`, also `wrap`, `numbers`, `size`, `row_h`, `undo`. They may change at any time.
  - `read_only = true` drops a text that an input method has not confirmed yet. The document stays as it was, also when more keys follow in the same turn.
  - A lower `undo` forgets the oldest edits at once, then the ones that were undone longest ago. The latest edit can always be undone.
  - With `wrap = false`, Home, End, Cmd+Backspace and Cmd+Delete go by the real line, with wrapping by the row. A line longer than 32 KB is still drawn as several rows, and Up and Down go by those.
- Language: the `Grammar` given to `settle`, `widget.editor.core.tint.json()` (marks `{{name}}` too) or `widget.editor.core.tint.plain()`. It may differ from turn to turn. It is not kept in `State`, because `ui.app.Runner` refuses functions in the app's state. The text is coloured anew when the `id` of the grammar changes.
- Read-only over a borrowed text: keep a `State.new("")` and call `settle_over(mut s.answer, text, rev, ..)` in place of `settle`. The text is never copied. A new `rev` means other text: the caret, the selection, the scroll and the keys that still waited for the old text are gone, so call `select` after the `settle_over` that brought the new `rev`. With the same `rev` the text may only have grown, as while a response arrives. `selection()` counts in the borrowed text; `text()`, `len()` and `slice()` do not see it. `settle`, `set_text` and `replace` end the borrowing.
- While a long borrowed text is still being read (32 MB per turn, `settle_over` returns true): Cmd+A followed by Cmd+C copies the whole text as it is at that moment, in the same turn. `selection()` and the picture show the new selection only when the text is read that far. What comes behind a selection that waits:
  - A click, a drag, Cmd+A, Cmd+Up, Cmd+Down and `select` decide the selection by themselves. They take its place at once, together with the keys that wait behind it. A Cmd+C among those keys still copies its own selection: the text is read to its end for that, in the same turn.
  - The screen stays where it was when a click or Cmd+A takes the place of a jump that waits, because the person clicked on what they saw. In a text that is read to its end the same keys in one turn end at the jump.
  - A word, line or row that reaches the end of what is read so far is never cut there: the text is read to its end in the same turn, and it is taken whole.
  - Arrows, words, rows and pages go on from it, so they wait, and Cmd+C behind them does too.
  - Shift+click reads the text to its end in the same turn, because its place on the screen is only right now.
  - The wheel, the scrollbar and the focus act at once and leave it waiting.
- `select` in a borrowed text takes effect in the next `settle_over`, after the keys that came before it.
- Marks: `s.body.set_marks([widget.editor.core.pane.Mark { from, to, id, color, look: .Underline }])`. They count in the text as it is after every `replace` and `set_text` before the call. Later edits move them along until the next `set_marks`. A new `rev` does not remove them.
- Hovering ends when its mark goes away: with every `set_marks`, also one with the same marks, with an edit, `replace` or `set_text` that takes the text of the mark, and with a new `rev`. A hover that was not announced yet is not announced any more. After `Hovered`, `Unhovered` comes with the next move of the pointer, key or turn of the wheel over the editor, because only messages can tell the parent. So a parent that changes the marks closes its popup itself, and calls `set_marks` only when they changed.
- Popups: `place_of(offset)` and `caret()` give a place counted from the corner of the editor.

## What the host does

- Every turn, as the last thing before the next `Runner.next`: call `settle` or `settle_over` for each editor. Whatever else changes the app's state, such as an arriving response, goes before it. For an editor that is not on screen the call costs next to nothing.
- An editor that left the screen in this turn, because the person changed the tab, still needs its `settle` before its text is read. It does the keys, the clipboard and the composed text as usual, so `text()` is what the person made. Without a scene node these differ:
  - Up, Down, Home, End and the page keys fold rows for the size the editor had when it was last on screen. One that never was on screen has no width: there every character is a row.
  - Nothing is drawn. The colours, `caret()`, `place_of` and the scrolling to the caret follow in the first `settle` after it is back.
  - A composed text is confirmed as it was, like when the focus leaves.
- `scope` is the full id of the editor's scope: all container keys from the root, the same as `v.scope_id()` inside the scope.
- Wake: when any call returned true, `r.wake_now()`. Without it a new editor stays empty until the next event. Make all the calls first, because `settle(..) || settle(..)` skips the second one.
- Focus: a click does it. From code: `c.focus(widget.editor.core.focus_id(scope))` in the parent's own `on`.
- Clipboard: nothing. `settle` reads and writes it on Cmd+C, Cmd+X and Cmd+V. Cmd+X deletes only after the clipboard took the text; otherwise the text and the selection stay.
- Pointer: `slot.sh.set_cursor(widget.editor.core.cursor(..) ?? .Default)`, otherwise the text pointer stays when the pointer leaves.
- `main` provides `widget.editor.core.rows.Shape.Host` beside `ui.WindowHost`, and the app's `package.blood` has an `ffi` entry (`ffi: Ffi {}` is enough). The `widget` dep needs nothing extra. Tests without a window provide `widget.editor.core.rows.Shape.Grid(8.0)`.
- Keys the editor does not use go to the app: Cmd+Enter, Cmd+S, Cmd+F, Escape and so on.

```blood
fn body_id() -> ui.Id { ui.key("request").child("body") }

fn turn(mut r: ui.app.Runner<ui.app.Main, Msg>, mut s: State) -> bool needs { ui.WindowHost, widget.editor.core.rows.Shape } {
    if !r.next(mut s, shell, draw, on) { return false }
    // Anything else that changes `s` goes here.
    let .Some(slot) = r.take_slot(0) else { return true }
    let more = widget.editor.core.settle(mut s.body, widget.editor.core.tint.json(), mut slot.sh, mut slot.session.scene, body_id())
    let rest = widget.editor.core.settle_over(mut s.answer, s.text, s.rev, widget.editor.core.tint.json(), mut slot.sh, mut slot.session.scene, answer_id())
    let shape = widget.editor.core.cursor(s.body, slot.session.scene, body_id()) ?? widget.editor.core.cursor(s.answer, slot.session.scene, answer_id()) ?? .Default
    let _ = slot.sh.set_cursor(shape)
    r.restore_slot(0, move slot)
    if more || rest { r.wake_now() }
    true
}
```

`bench/editor/loop_tests.blood` is a complete small app with two editors.

## Signatures

```blood
namespace widget.editor.core

pub struct Options { read_only: bool = false, wrap: bool = true, numbers: bool = true, size: f32 = 13.0, row_h: f32 = 22.0, undo: u64 = 16777216 }
pub struct State { options: Options, .. }
pub enum Msg { Hovered { id: u64 }, Unhovered, Clicked { id: u64 }, .. }

pub fn draw(s: State, mut v: ui.View<Msg>, colors: widget.editor.core.pane.Colors)
pub fn on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>)
pub fn settle<M>(mut s: State, g: widget.editor.core.tint.Grammar, mut sh: ui.Window, mut scene: ui.Scene<M>, scope: ui.Id) -> bool needs { ui.WindowHost, widget.editor.core.rows.Shape }
pub fn settle_over<M>(mut s: State, text: str, rev: u64, g: widget.editor.core.tint.Grammar, mut sh: ui.Window, mut scene: ui.Scene<M>, scope: ui.Id) -> bool needs { ui.WindowHost, widget.editor.core.rows.Shape }
pub fn focus_id(scope: ui.Id) -> ui.Id
pub fn cursor<M>(s: State, scene: ui.Scene<M>, scope: ui.Id) -> Option<ui.PointerCursor>

pub fn State.new(text: str) -> State
pub fn State.text(s: State) -> str
pub fn State.slice(s: State, from: u64, to: u64) -> str
pub fn State.len(s: State) -> u64
pub fn State.revision(s: State) -> u64
pub fn State.set_text(mut s: State, text: str)
pub fn State.replace(mut s: State, from: u64, to: u64, with: str)
pub fn State.selection(s: State) -> widget.editor.core.edit.Pick
pub fn State.fit(s: State, from: u64, to: u64) -> widget.editor.core.edit.Pick
pub fn State.select(mut s: State, from: u64, to: u64)
pub fn State.reveal(mut s: State)
pub fn State.set_marks(mut s: State, move marks: Vec<widget.editor.core.pane.Mark>)
pub fn State.place_of(s: State, offset: u64) -> Option<ui.Rect>
pub fn State.caret(s: State) -> Option<ui.Rect>

namespace widget.editor.core.edit

pub struct Pick { anchor: u64, head: u64, hangs: bool = false }    // bytes; `head` is the caret
pub fn Pick.at(offset: u64) -> Pick
pub fn Pick.low(p: Pick) -> u64
pub fn Pick.high(p: Pick) -> u64
pub fn Pick.is_empty(p: Pick) -> bool

namespace widget.editor.core.pane

pub struct Colors { paper, margin, figures, selection, caret, thumb, plain, punctuation, key, text, number, constant, keyword, comment, name, kind, variable, wrong: ui.Color }
pub enum Look { Fill, Underline, Frame }
pub struct Mark { from: u64, to: u64, id: u64, color: ui.Color, look: Look = .Fill }

namespace widget.editor.core.tint

pub enum Tone { Plain, Punctuation, Key, Text, Number, Constant, Keyword, Comment, Name, Type, Variable, Wrong }
pub struct Span { start: u64, end: u64, tone: Tone }
pub struct Grammar { id: u64, paint: fn(view str, u64, u64, u64, mut Vec<Span>) -> u64, skim: fn(view str, u64, u64, u64) -> u64, decide: Option<fn(view str, u64, u64, u64) -> Verdict> = .None }
pub enum Verdict { Open, Yes, No }
pub const AHEAD: u64    // 512
pub const YES: u64      // the highest bit
pub fn json() -> Grammar
pub fn plain() -> Grammar
pub fn Grammar.painted(g: Grammar, text: view str, from: u64, to: u64, state: u64, mut out: Vec<Span>) -> u64
pub fn Grammar.skimmed(g: Grammar, text: view str, from: u64, to: u64, state: u64) -> u64
pub fn name_end(bytes: [u8], at: u64) -> Option<u64>
pub fn with_names(bytes: [u8], from: u64, to: u64, tone: Tone, mut out: Vec<Span>)

namespace widget.editor.core.rows

pub service Shape { .. }
pub layer Shape.Host: Shape needs { ui.WindowHost }
pub layer Shape.Grid(cell: f32): Shape
```

A new language is a `Grammar` with its own `id` (0 and 1 are taken): `paint` and `skim` read `text[from..to]` from a state and return the state after it, and a document starts in state 0.

The editor paints a long line in pieces of 32 to 64 KB, and the colours have to be the same as in one go:

- The state after a piece says what its last token was in the middle of.
- `paint` sees the piece and up to `AHEAD` bytes of the next one, so a token that ends there needs nothing more.
- When something farther behind a token decides its tone, as the colon does for a JSON key, give `decide`. It gets the next pieces one by one with their states until it says `.Yes` or `.No`. The answer is remembered, so a token of 5 MB is read once. `paint` then finds `YES` added to its state when the token that is open at the end of its text got `.Yes`; `skim` never sees that bit.

API READY
