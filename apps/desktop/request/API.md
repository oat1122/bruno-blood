# Request frame integration

The names below live in `desktop.request.http`. Keep one `State` per open document. The authoritative, edited `model.Request` is `state.document`. The frame supplies `state.known: Vec<str>` with the names visible in the active environment. Never pass secret values or log UI messages.

```blood
initial(move document: model.Request, move ids: model.Ids) -> State
address<M: std.Storable>(s: State, mut v: ui.View<M>, layout: Bar, wrap: |move Msg| -> M)
draw(s: State, mut v: ui.View<Msg>, layout: Layout)
popup(s: State, mut v: ui.View<Msg>, t: widget.theme.Theme)
on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>) -> Action
settle<M>(mut s: State, mut sh: ui.Window, mut scene: ui.Scene<M>, scope: ui.Id) -> Turn
    needs { ui.WindowHost, widget.editor.core.rows.Shape }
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

In `widget.table`, assign a stable id to each new row whose id is zero. The host maps committed rows to the model when `on` returns true and handles `Msg.Kind(id)` for typed rows.

```blood
State.new() -> State
visible(s: State, height: f32) -> ui.ListAt
draw(s: State, mut v: ui.View<Msg>, layout: Layout)
on(mut s: State, move msg: Msg, mut c: ui.Cmds<Msg>) -> bool
settle<M>(mut s: State, mut sh: ui.Window, mut scene: ui.Scene<M>, scope: ui.Id) -> bool
    needs { ui.WindowHost, widget.editor.core.rows.Shape }
```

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
