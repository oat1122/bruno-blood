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

## Bulk editing

Each line uses `Name: value`. The prefix `~ ` disables a row. The edit decides which record a line belongs to, never its name (`widget.table.Owners`):

- Lines before and after the changed stretch keep their record. In the stretch, line k keeps the record of line k when it has as many lines as before. Otherwise a line that equals an old one takes its record, the first and the last line keep theirs when they still begin or end with the same letter, and the rest are new. When one line becomes several, its first part keeps the record.
- A record keeps all that the text does not show: type, description, operator, place, kind, secret and origin.
- Undo and redo bring back the records that belonged to that exact text, up to 16 MB of them. A line that is typed again by hand is a new line.
- A line that cannot be read keeps its record, and the request keeps the last good rows until it can. `unapplied()` is true meanwhile.
- Cancel puts back the records of the moment the editor was opened. It leaves external changes in place if the draft never applied a revision.

A row with a masked value shows its name and an empty value. What is typed there replaces the value and stays masked. Empty again means what was there before; clear such a value in its cell. A stored variable becomes `Unsaved`, never readable text.

Tab moves from the text to Apply and Shift-Tab moves to Cancel. Both buttons return focus to Bulk edit.

The path table has no bulk editor. It sets `widget.table.State.fixed: bool`: the address decides which rows there are, and only values are typed. The slots of the address keep value and description by the rules above. The file binds its rows to slots by name when it is opened. A row of the file without a slot does not show and stays in the document. One name is one value: an empty row does not show beside another slot of the same name.

`Layout.help: str` is the line that says how to write a row. For a multipart Files value it shows that paths are separated with ` ␞ ` (space, U+241E, space): `Report v1.2, final.pdf ␞ /tmp/b.png` denotes two paths. A comma is part of a path. The separator is reserved in the field and in bulk text. The file table has one path on each line.

The request and environment editors keep a separate map of removed variables per draft. Clear it when replacing the sheet.

```blood
desktop.variables.store(mut vars: Vec<model.Variable>, mut grid: widget.table.State, mut ids: model.Ids,
    mut by_id: Map<u64, model.Variable>, edited: Option<u64>)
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

`refresh` synchronizes the rows after an external edit such as typing in the URL. It leaves an invalid draft in place. `Row.source: MaskSource` tracks an opaque reference or the text that was visible before masking. Drop the field history with `end_edit` when changing masking mode. `restored()` distinguishes undo to a blank starting field from manually clearing it.

```blood
enum MaskSource { None, Reference(str), Text(str) }
State.new() -> State
State.is_behind(s: State) -> bool
State.unapplied(s: State) -> bool
State.changed(s: State) -> bool
State.refresh(mut s: State, move rows: Vec<Row>)
State.restored(s: State) -> bool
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
