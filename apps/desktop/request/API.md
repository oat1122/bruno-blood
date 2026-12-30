# Request frame integration

The names below live in `desktop.request.http`. Keep one `State` per open document. The authoritative, edited `model.Request` is `state.document`. The frame supplies `state.known: Vec<str>` with the names visible in the active environment. Never pass secret values or log UI messages.

```blood
initial(move document: model.Request, move ids: model.Ids) -> State
State.is_behind(s: State) -> bool
State.unapplied(s: State) -> bool
address<M: std.Storable>(s: State, mut v: ui.View<M>, layout: Bar, wrap: |move Msg| -> M)
draw(s: State, mut v: ui.View<Msg>, layout: Layout)
popup(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme)
on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>) -> Action
settle<M>(mut s: State, mut sh: ui.Window, mut scene: ui.Scene<M>, scope: ui.Id) -> Turn
    needs { ui.WindowHost, widget.editor.core.rows.Shape }
```

Call `settle` after dispatch. Hold Send, Close and document switches while `is_behind()` is true. Each valid bulk revision sets `Turn.changed`. Cancel restores the original records and reports the reversal. An invalid line keeps the last good records and sets `unapplied()` even in another section. Include that signal when asking whether to discard an open request.

## Which record a row is

A row is worked out from what is on the screen and from the records at the moment editing began, never from the steps between. The same text always gives the same records, so undo, redo and Cancel need no memory of their own.

- **Bulk text** exists only for Headers and Query (`widget.table.Edits.Text`). Each line is `Name: value`, and `~ ` in front disables it. A line takes the nearest unused opening record of its name, else the unused opening record at its own place, else a new one. A masked value shows as empty, and empty keeps it as long as the name is the same. An unreadable line keeps the last good rows and sets `unapplied()`.
- **A cell** that shows what its opening record showed is that record, untouched: a stored secret, no files, or a path that contains the separator. To remove a stored secret, delete its row.
- **A path value** belongs to a name and its count in the address, as in the second `:id`. It comes back with its slot while the document is open. Only values are typed there (`Edits.Values`).

Paths of a multipart Files value are separated with ` ␞ ` (space, U+241E, space). A comma is part of a path.

In the text, Tab moves to Apply and Shift-Tab to Cancel. Both return the focus to Bulk edit. `settle` scrolls the auth and settings forms to the focused control, because Tab skips what is out of sight.

```blood
desktop.variables.store(mut vars: Vec<model.Variable>, mut grid: widget.table.State, first: Vec<model.Variable>,
    mut ids: model.Ids, edited: Option<u64>)
```

The split is in `desktop.request`. The left and right callbacks receive their own dimensions in points.

```blood
panes<M: std.Storable>(s: State, mut v: ui.View<M>, layout: Layout, send: |move Msg| -> M,
    left: |mut ui.View<M>, move ui.Size| -> (), right: |mut ui.View<M>, move ui.Size| -> ())
```

## Reusable controls

In `widget.input`, pass the same position to each Field in one window. Call `follow` after each turn. The HTTP editor does this in `settle`.

```blood
Position.new() -> Position
follow<M>(mut p: Position, mut scene: ui.Scene<M>)
ink(t: widget.theme.Theme, text: str, names: [str]) -> ui.Color
field<M>(mut v: ui.View<M>, t: widget.theme.Theme, spec: Field, f: ui.TextField,
    names: [str], send: |move ui.FieldChange| -> M)
colors(t: widget.theme.Theme) -> widget.editor.core.pane.Colors
```

In `widget.table`, assign a stable id to each new row whose id is zero. The host maps committed rows to the model when `on` returns true or `changed()` is true immediately after `settle`. The return value of `settle` still requests another turn. Call it for the ordinary grid too, so keyboard focus can return to the correct row. Use `kind_id(id)` as the origin for `Msg.Kind(id)` menus.

`refresh` synchronizes the rows after an external edit such as typing in the URL. It leaves an invalid draft in place. Drop the field history with `end_edit` when changing masking mode.

```blood
enum Edits { Values, Rows, Text }
State.new() -> State
State.is_behind(s: State) -> bool
State.unapplied(s: State) -> bool
State.changed(s: State) -> bool
State.refresh(mut s: State, move rows: Vec<Row>)
State.end_edit(mut s: State)
State.kind_id(s: State, id: u64) -> ui.Id
visible(s: State, height: f32) -> ui.ListAt
draw(s: State, mut v: ui.View<Msg>, layout: Layout)
on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>) -> bool
settle<M>(mut s: State, mut sh: ui.Window, mut scene: ui.Scene<M>, scope: ui.Id) -> bool
    needs { ui.WindowHost, widget.editor.core.rows.Shape }
```

`widget.overlay.Msg.Scroll { parent: Option<u64>, offset: f32 }` carries a menu wheel offset. The `widget.theme.Theme` colour fields `hover`, `selection`, and `chosen` are each `ui.Color`. They style the hovered primary button, selected editor text, and selected rows respectively. `variable` supplies the resolved variable colour.

In `widget.highlight`, each of `xml()`, `html()`, `graphql()` and `lua()` returns `widget.editor.core.tint.Grammar`.

In `desktop.request.auth`, use `MODES` for the picker and `hide` when leaving a form.

```blood
State.new() -> State
label(mode: model.AuthMode) -> str
draw(s: State, a: model.Auth, mut v: ui.View<Msg>, layout: Layout)
on(mut s: State, mut a: model.Auth, move msg: Msg) -> bool
hide(mut s: State)
```

## Shell changes

Add these fields to `desktop.shell.State` and `desktop.shell.Msg` respectively.

```blood
priv editors: Vec<desktop.request.http.State> = []
Http { id: model.Id, msg: desktop.request.http.Msg }
```

Set `s.editors = []` before `restore_tabs` when replacing the collection. In the confirmed `.Close(id)` arm of `execute`, remove its editor after `stop`.

```blood
if s.editors.find_index({ e => e.document.id == id }) is .Some(index) {
    let _ = s.editors.try_remove(index)
}
```

In `open_tab`, after resolving the document and before opening the tab, initialize only once.

```blood
if s.editors.find_index({ e => e.document.id == id }).is_none() {
    let .Some(i) = s.documents.find_index({ d => d.id == id }) else { return }
    s.editors.push(desktop.request.http.initial(s.documents[i].clone(), s.ids.split(10000000)))
}
```

In `workbench`, replace the address and frame calls inside `content`. Retain the existing pulse sibling. The second callback is the response agent's slot. Remove the old private `address` and the duplicate `v.key(.Enter, cmd, .Send(s.tabs.active))` in `shortcuts`.

```blood
let id = tab.id
let .Some(e) = s.editors.find_index({ x => x.document.id == id }) else { return }
let editor = s.editors[e]
desktop.request.http.address(editor, mut v, desktop.request.http.Bar {
    theme: t.clone(), width: total.w, running: tab.job.is_some()
    shortcuts: s.notices.dialogs.is_empty() && s.menu.anchor.is_none()
}) { move msg => .Http { id, msg } }
v.col("frame", ui.Box.fill()) { mut v =>
    desktop.request.panes(s.frame, mut v, desktop.request.Layout {
        size: panes, theme: t.clone(), stamp: tab.stamp.clone()
    }, frame_msg, |mut v, move size| {
        v.scope("http", |move msg: desktop.request.http.Msg| -> Msg { .Http { id, msg } }) { mut child =>
            desktop.request.http.draw(editor, mut child, desktop.request.http.Layout { theme: t.clone(), size })
        }
    }, |mut v, move _size| { desktop.response.draw(mut v, t, tab.stamp) })
}
```

In the root stack after `body` and before shell popups and dialogs, add the request menu.

```blood
let id = s.tabs.active
if s.editors.find_index({ x => x.document.id == id }) is .Some(e) {
    v.scope("picker", |move msg: desktop.request.http.Msg| -> Msg { .Http { id, msg } }) { mut child =>
        desktop.request.http.popup(s.editors[e], mut child, t)
    }
}
```

Add the following arm to `shell.on`. Both Send and Cancel use the frame's existing toggle. Keep its job guard for delayed messages.

```blood
.Http { id, msg } => {
    let .Some(e) = s.editors.find_index({ x => x.document.id == id }) else { return }
    let action = scoped(mut c, |move m: desktop.request.http.Msg| -> Msg { .Http { id, msg: m } }) {
        mut child => desktop.request.http.on(mut s.editors[e], move msg, mut child)
    }
    let .Some(i) = s.tabs.find(id) else { return }
    match action {
        .Changed => edited(mut s, e)
        .Send if s.tabs.opened[i].job.is_none() => c.send(.Send(id))
        .Cancel if s.tabs.opened[i].job.is_some() => c.send(.Send(id))
        _ => {}
    }
}
```

Keep `s.documents` as the last saved version so closing with Discard works. Only update the tab summary on an edit.

```blood
priv fn edited(mut s: State, e: u64) {
    let doc = s.editors[e].document
    let id = doc.id
    let .Some(i) = s.tabs.find(id) else { return }
    s.tabs.opened[i].method = doc.method.clone()
    s.tabs.opened[i].url = doc.url.clone()
    s.tabs.opened[i].dirty = true
    s.revision += 1
}
```

In `jobs`, replace the lookup and send lines inside the existing `s.tabs.find(s.send)` branch.

```blood
if s.editors.find_index({ e => e.document.id == id }) is .Some(index) {
    let exchange = Sender.send(s.editors[index].document)
```

In `save`, before queuing `.Save`, overlay the draft for each open document. If a save shortcut and typing arrive together, queue the save after the turn below.

```blood
for request in mut data.requests {
    if s.editors.find_index({ e => e.document.id == request.id }) is .Some(index) {
        request = s.editors[index].document.clone()
    }
}
```

In `shell.turn`, after `sample_scene` and before restoring the slot, settle exactly once. Handle dirty state before draining jobs. The editor only needs another turn when it reports one or invalidates the scene.

```blood
let id = s.tabs.active
if s.editors.find_index({ x => x.document.id == id }) is .Some(e) {
    let root = ui.key("root").child("body").child("main").child("panels").child("right")
    let scope = root.child("work").child("content").child("frame").child("split").child("left").child("http")
    provide { widget.editor.core.rows.Shape.Host } {
        let turn = desktop.request.http.settle(mut s.editors[e], mut slot.sh, mut slot.session.scene, scope)
        if turn.changed { edited(mut s, e) }
        if turn.again { r.wake_now() }
    }
}
```

For the file worker, the adapter calling `collection.edit.save` needs `Dep { name: "collection" }` and the Files provider. Wrap the same request in `collection.format.Document.Request` and call `collection.edit.save(path, mut document)?`. The current `.Saved` result only carries collection metadata. Return the settled requests as well. Update the catalog and the matching editor when the revision still matches. Preserve newer edits if the save completes late. A newly typed secret stays `Sensitive.Unsaved` until the secret layer stores it.

API READY

## Docs page

The Docs section shows the text, the page made of it, or both. `editor_scope(state, scope)` is the scope of the editor on
screen; use it instead of a path of ids. `on` answers `Action.Visit(address)` for a link, which the frame opens. Only http,
https and mailto become links.

`widget.prose` draws a page of Markdown anywhere. The parent keeps the text.

```blood
widget.prose.State.new() -> State
widget.prose.settle<M>(mut s: State, text: str, mut sh: ui.Window, mut scene: ui.Scene<M>, scope: ui.Id) -> bool
widget.prose.draw(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme)
widget.prose.on(mut s: State, msg: Msg) -> Option<str>
widget.prose.cursor(s: State) -> Option<ui.PointerCursor>
```

A changed text has only its changed blocks laid out again. A long page gets its lines over several turns, the screen first.

## Examples

The Examples section edits the saved answers of an HTTP or GraphQL request (`model.Request.examples`), one at a time.

- `keep(mut s, answer, scope, mut c)` adds an answer together with the request as it is now, shows it and selects its name.
- The request of an example is edited by the same page as any other: `State.inner` holds a second `State` for it, and its messages come wrapped in `.Sample(.Asked(...))`. After each of them its fields go back into the example. It has no auth, scripts, checks or settings.
- `State.tried()` is the request that a try sends: the one of the tab with method, address, parameters, headers and body of the example, without the scripts and checks of the request. Those of the collection and its folders run as usual. `State.trying` says that the keyboard is in that part, so Send means the example.
- A status is written as `201 Created`. A line that is not a number from 100 to 999 and a reason stays on screen marked, and the example keeps the last good one.

## The messages of a WebSocket

- The message on screen is the one that is sent. `Message.selected` marks it when there are several. To look at another one is no edit, so the mark reaches the file with the next change that is saved.
- Every message has its own editor and its own undo, for as long as the request is open. One that was changed from elsewhere starts a new one.

## GraphQL

`desktop.request.graphql` draws the panel with the schema. It owns neither the query nor the schema: it gets both with each message and answers with a wish.

```blood
initial() -> State
on(mut s: State, known: Option<view Known>, paper: Paper, move msg: Msg) -> Wish
settle<M>(mut s: State, mut scene: ui.Scene<M>, scope: ui.Id)
draw(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme, size: ui.Size, known: Option<view Known>, paper: Paper)
told(f: request.graphql.Fault) -> str                    // a fault in the words of the page
unread(p: model.Problem) -> str                          // why a schema could not be read
```

- `Wish.Change` has the new query and variables. `Wish.Refused` has the reason why a tick was declined; nothing changes then.
- When the schema changes, the panel searches again and leaves the types that are gone.
- On the page (`desktop.request.http`), `rewrite` puts a change in as one step of undo. When the variables changed with the query, Cmd+Z and Cmd+Shift+Z take both along, on whichever side the person is. A text that was changed by hand since stays.
- `judge` compares the query with a schema. `unjudge` forgets that, for a server without a schema, and says whether something was shown.
- The shell asks for a schema per tab. A stop, a closed tab or another folder drops the question at any step. What a server says in an error passes the veil of that send and `desktop.response.pane.safe_text`.
