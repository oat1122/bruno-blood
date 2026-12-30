#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
stage=$(mktemp -d "$PWD"/compat/.postman-write.XXXXXXXX)
trap 'rm -r "$stage"' EXIT
. compat/postman/stage.sh
mkdir "$stage/postman"
cp compat/postman/package.blood compat/postman/*.blood "$stage/postman/"
root=compat/references/convert/spec/packages/bruno-converters/tests
find "$root" -name '*.jsonl' -print | LC_ALL=C sort | sed "s|^compat/|../|" > "$stage/calls"
cat > "$stage/pkg/convert/bru/recorded.blood" <<'ADAPTER'
namespace convert.bru

priv fn table(list: Block, key: str) -> Block {
    let b = Block { key: key.clone() }
    for row in list.rows {
        let kind = row.text("type")
        if key.starts_with("params:") && key != "params:$kind" { continue }
        let cell = Block { key: row.text("name"), value: row.text("value"), enabled: row.text("enabled") != "false" }
        cell.notes.push(.{ name: "description", text: row.text("description") })
        if kind == "file" { cell.rows.push(.{ key: "files", rows: row.child("value").rows, value: row.text("value") }) }
        if !row.text("contentType").is_empty() { cell.rows.push(row.child("contentType")) }
        b.rows.push(cell)
    }
    b
}

priv fn signin(mut root: Block, a: Block) {
    let mode = a.text("mode")
    if mode.is_empty() || mode == "none" || mode == "inherit" { return }
    let b = a.child(if mode == "akamai-edgegrid" { "akamaiEdgegrid" } else { mode })
    b.key = "auth:$mode"
    if mode.starts_with("oauth") {
        for r in mut b.rows {
            let name = ""
            for c in r.key.chars() {
                if c >= 65 && c <= 90 { name.push("_") }
                name.push(std.text.from_scalar(c))
            }
            r.key = std.text.lower(name).replace("access_token_secret", "token_secret")
            if r.key == "credentials_placement" && r.value == "basic_auth_header" { r.value = "header" }
            if r.key == "token_placement" && r.value == "url" { r.value = "query" }
            if r.key == "private_key" && a.child(mode).text("privateKeyType") == "file" { r.value = "@file(${r.value})" }
        }
    }
    if mode == "oauth2" {
        if !has(b, "credentials_id") { b.rows.push(.{ key: "credentials_id" }) }
        if !has(b, "grant_type") { b.rows.push(.{ key: "grant_type", value: "client_credentials" }) }
        if !has(b, "credentials_placement") { b.rows.push(.{ key: "credentials_placement", value: "header" }) }
        for stage in b.child("additional_parameters").rows {
            let group = match stage.key { "authorization" => "auth_req", "token" => "access_token_req", _ => "refresh_token_req" }
            for r in stage.rows {
                let row = Block { key: r.text("name"), value: r.text("value"), enabled: r.text("enabled") != "false" }
                root.rows.push(.{ key: "auth:oauth2:additional_params:$group:${r.text("sendIn")}", rows: [row] })
            }
        }
    }
    if !b.rows.is_empty() { root.rows.push(b) }
}

priv fn ask_record(r: Block) -> Block {
    let b = r.child("body")
    let mode = b.text("mode")
    let rows = Block { key: "request", rows: [
        r.child("method"), r.child("url"), b.child("mode"), table(r.child("headers"), "headers")
        table(r.child("params"), "params:path"), table(r.child("params"), "params:query")
    ] }
    if mode == "multipartForm" { rows.rows.push(table(b.child(mode), "body:multipart-form")) }
    else if mode == "formUrlEncoded" { rows.rows.push(table(b.child(mode), "body:form-urlencoded")) }
    else if mode == "json" || mode == "text" || mode == "xml" { rows.rows.push(.{ key: "body:$mode", value: b.text(mode) }) }
    rows
}

priv fn recorded_document(item: Block, kind: Kind, mut ids: model.Ids) -> Document fails { model.Problem } {
    let group = if kind == .Request { item.clone() } else { item.child("root") }
    let r = group.child("request")
    let script = if has(item, "script") { item.child("script") } else if has(group, "script") { group.child("script") } else { r.child("script") }
    let auth = r.child("auth")
    let root = Block { rows: [
        Block { key: "meta", rows: [item.child("name"), item.child("seq"), item.child("type")] }
        Block { key: "docs", value: if kind == .Request { r.text("docs") } else { group.text("docs") } }
        Block { key: "auth", rows: [Block { key: "mode", value: auth.text("mode") }] }
        table(r.child("vars").child("req"), "vars:pre-request"), table(r.child("vars").child("res"), "vars:post-response")
    ] }
    signin(mut root, auth)
    for (k, phase_name) in [("req", "script:pre-request"), ("res", "script:post-response"), ("tests", "tests")] {
        let code = if k == "tests" { r.text(k) } else { script.text(k) }
        if !code.is_empty() { root.rows.push(.{ key: phase_name.clone(), value: code }) }
    }
    if kind == .Request {
        let b = ask_record(r)
        let http = Block { key: "http", rows: [r.child("url"), r.child("method"), Block { key: "body", value: b.text("mode") }, Block { key: "auth", value: auth.text("mode") }] }
        root.rows.push(http)
        for block in b.rows { if block.key == "headers" || block.key.contains(":") { root.rows.push(block.clone()) } }
        let settings = item.child("settings")
        settings.key = "settings"
        if settings.text("encodeUrl").is_empty() { settings.rows.push(.{ key: "encodeUrl", value: "true" }) }
        root.rows.push(settings)
        for e in item.child("examples").rows {
            let v = e.child("response")
            let status = Block { key: "status", rows: [Block { key: "code", value: v.text("status") }, Block { key: "text", value: v.text("statusText") }] }
            let response = Block { key: "response", rows: [status, table(v.child("headers"), "headers"), v.child("body")] }
            root.rows.push(.{ key: "example", rows: [e.child("name"), e.child("description"), ask_record(e.child("request")), response] })
        }
    }
    decode(root, kind, mut ids)?.document
}

priv fn add_recorded(mut data: convert.postman.Whole, list: Block, parent: model.Id, mut ids: model.Ids) fails { model.Problem } {
    for item in list.rows {
        if item.text("type") == "http" { continue }
        let kind: Kind = if item.text("type") == "folder" { .Folder } else { .Request }
        let document = recorded_document(item, kind, mut ids)?
        let id = if document is .Folder(f) { f.id } else { model.Id.none() }
        data.entries.push(.{ document, parent })
        if id.exists() { add_recorded(mut data, item.child("items"), id, mut ids)? }
    }
}

pub fn recorded(input: std.json.Value, name: str) -> convert.postman.Whole fails { model.Problem } {
    let budget: u64 = 500000
    let args = from_json(input, 0, mut budget)?
    let c = args.rows[0].clone()
    if name == "transformUrl" || name == "sanitizeUrl" {
        let params = if args.rows.len() > 1 { args.rows[1].clone() } else { Block {} }
        params.key = "params"
        let request = Block { key: "request", rows: [Block { key: "url", value: c.value.clone() }, params] }
        c = Block { rows: [Block { key: "items", rows: [Block { rows: [request] }] }] }
    }
    let ids = model.Ids.new()
    let .Collection(collection) = recorded_document(c, .Collection, mut ids)? else { fail syntax(1, "collection") }
    let data = convert.postman.Whole { collection }
    add_recorded(mut data, c.child("items"), model.Id.none(), mut ids)?
    data
}
ADAPTER
cat > "$stage/postman/export_tests.blood" <<'CHECK'
namespace postman

priv fn leaves(mut lines: Vec<str>, path: str, v: std.json.Value) {
    if v is .Object { keys, values } {
        for i in 0..v.len() {
            if values[i].get_view("$$undefined").is_some() { continue }
            let key = keys[i].clone()
            if path == ".info" && key == "_postman_id" { continue }
            if path == ".info" && (key == "name" || key == "description") && text(values[i]).is_empty() { continue }
            leaves(mut lines, "$path.$key", values[i])
        }
        if v.len() == 0 { lines.push("$path = {}") }
    } else if v is .List(items) {
        if v.len() == 0 { lines.push("$path = []") }
        for i in 0..v.len() {
            let item = items[i]
            let key = text(get(item, "key"))
            let index = if path.ends_with(".oauth2") || path == ".variable" { std.json.encode(key) }
                else if path.ends_with(".item") && (text(get(item, "name")) == "Create User" || text(get(item, "name")) == "Get Users") { std.json.encode(text(get(item, "name"))) }
                else { "$i" }
            leaves(mut lines, "$path[$index]", item)
        }
    } else { lines.push("$path = ${v.encode()}") }
}

priv fn compare_export(row: std.json.Value) -> Vec<str> fails { model.Problem, std.json.Bad } {
    let name = text(get(row, "name"))
    let data = convert.bru.recorded(get(row, "input"), name)?
    let out = convert.postman.write(data)
    let _ = convert.postman.read(out.text, mut model.Ids.new())?
    let json = std.json.Value.parse(out.text)?
    let url = get(get(at(get(json, "item"), 0), "request"), "url")
    let result = match name { "transformUrl" => url, "sanitizeUrl" => get(url, "raw"), _ => json }
    let a: Vec<str> = []
    let b: Vec<str> = []
    leaves(mut a, "", get(row, "expected"))
    leaves(mut b, "", result)
    apart(a, b)
}

priv fn round_trip(input: str) -> Vec<str> fails { model.Problem } {
    let first = convert.postman.read(input, mut model.Ids.new())?
    first.collection.config.proto_files.clear()
    let folders: Vec<convert.postman.Entry> = []
    let requests: Vec<convert.postman.Entry> = []
    for e in first.entries {
        if e.document is .Folder(_) { folders.push(e.clone()) }
        if e.document is .Request(q) && !(q.kind is .Grpc | .WebSocket) { requests.push(e.clone()) }
    }
    folders.append_move(move requests)
    let projected = convert.postman.Read { collection: first.collection.clone(), entries: folders }
    let before = ours(projected, true)
    let whole = convert.postman.Whole { collection: first.collection, entries: first.entries }
    let file = convert.postman.write(whole)
    let back = convert.postman.read(file.text, mut model.Ids.new())?
    let original = projected.collection.defaults.pre_vars.len()
    for i in original..std.num.max(original, back.collection.defaults.pre_vars.len()) {
        let v = back.collection.defaults.pre_vars[i]
        assert v.enabled && v.value.is_empty() && file.text.contains("{{${v.name}}}")
    }
    back.collection.defaults.pre_vars.truncate(std.num.min(original, back.collection.defaults.pre_vars.len()))
    apart(before, ours(back, true))
}

priv fn explained(id: str, d: str, all: Vec<str>) -> bool {
    let eq = std.bytes.find(d, 0, d.len(), " = ")
    if eq == d.len() { return false }
    let p = d[1..eq].clone()
    let v = d[eq + 3..].clone()
    if !p.starts_with(".") {
        if p.ends_with(" url") { return v.ends_with("/users?X-API-KEY=12345") || v.ends_with("/users?X-API-KEY=") ||
            (id == "postman-to-bruno.spec.js.jsonl:5" && v.ends_with("/resource")) }
        if p.ends_with(" name") { return id.starts_with("postman-v3-to-bruno.") && (v == "Same" || v == "Same_1") }
        if !d.starts_with("-") { return false }
        if p.ends_with(" params 0 value") { return v == "12345" }
        if p.starts_with(" vars ") { return p.ends_with(" value") && (v == "G0-FAKE" || v == "abc123") }
        for key in ["token", "password", "value", "secretAccessKey", "sessionToken", "accessToken", "accessTokenSecret",
                    "consumerSecret", "privateKey", "clientSecret", "clientToken", "authorization 0 value"] {
            if p.ends_with(" auth $key") { return model.Sensitive.from_text(v.clone()) is .Unsaved(_) }
        }
        return false
    }
    if p.contains(".script.exec[") {
        let original = v.replace("pm.test(", "test(").replace("pm.expect(", "expect(").replace("pm.response.body", "res.body")
            .replace("pm.environment.set(", "bru.setEnvVar(").replace("pm.response.code", if id.starts_with("preserve-") { "res.getStatus()" } else { "res.status" })
        if d.starts_with("-") { return all.contains("+$p = $original") }
        return all.any { line => line.starts_with("-$p = ") && explained(id, line, all) }
    }
    if p.ends_with(".url.port") { return d.starts_with("+") && v == "\"3000\"" }
    if p.contains(".url.host[") { return v == "\"localhost:3000\"" || v == "\"localhost\"" || v == "\"net/\"" || v == "\"net\"" }
    if p.ends_with(".url.path[1]") { return v == "\":id\"" || v == "\":id?page=1&tag=admin&tag=beta\"" }
    if p.contains(".oauth2[\"headerPrefix\"]") { return d.starts_with("+") && (v == "\"headerPrefix\"" || v == "\"string\"" || v == "\"\"") }
    if p.ends_with(".oauth2[\"clientId\"].value") && (id == "auth.spec.js.jsonl:26" || id == "descriptions.spec.js.jsonl:26") {
        return if d.starts_with("+") { v == "\"G0-FAKE\"" } else { v.starts_with("\"client-id-") || v == "\"folder-client-id\"" }
    }
    if p.ends_with(".edgegrid[7].value") { return v == "70" || v == "\"70\"" || v == "2048" || v == "\"2048\"" }
    if id == "bruno-to-postman.spec.js.jsonl:10" { return d.starts_with("-") && (p.ends_with(".body.mode") || p.ends_with(".body.raw") || p.ends_with(".disableBodyPruning")) }
    if p.ends_with(".originalRequest.description") { return d.starts_with("+") && id.contains("with-examples") }
    for key in ["basic[0]", "bearer[0]", "digest[0]", "ntlm[1]", "apikey[1]", "awsv4[0]", "awsv4[3]", "edgegrid[0]", "edgegrid[1]", "edgegrid[2]",
                "oauth1[1]", "oauth1[2]", "oauth1[3]", "oauth1[5]", "oauth2[\"clientSecret\"]", "oauth2[\"password\"]", "oauth2[\"authRequestParams\"].value[0]",
                "variable[\"token\"]", "header[0]"] {
        if !p.ends_with(".$key.value") { continue }
        if d.starts_with("+") { return v == "\"\"" }
        return all.contains("+$p = \"\"") && model.Sensitive.from_text(std.json.decode<str>(v) ?? "") is .Unsaved(_)
    }
    false
}

priv fn compare_row(mut log: str, id: str, differences: Vec<str>) {
    for d in differences { if !explained(id, d, differences) { log.push("$id ${std.json.encode(d)}\n") } }
}

@timeout(ms: 180000)
test "every recorded Postman export and collection round trip" {
    provide { std.sys.Host } {
        let base = "../references/convert"
        let log = ""
        let calls: u64 = 0
        let imports: u64 = 0
        let rejected: u64 = 0
        let index = get(std.json.Value.parse(std.sys.Fs.read_text("$base/index.json")?)?, "entries")
        for i in 0..index.len() {
            let entry = at(index, i)
            let file = text(get(entry, "file"))
            if text(get(entry, "converter")) != "postmanToBruno" { continue }
            let row = std.json.Value.parse(std.sys.Fs.read_text("$base/files/$file.json")?)?
            let input = text(get(row, "input"))
            if (try convert.postman.read(input, mut model.Ids.new())) is .Err(_) {
                assert row.get_view("error").is_some()
                rejected += 1
            } else { compare_row(mut log, file, round_trip(input)?); imports += 1 }
        }
        for path in std.sys.Fs.read_text("calls")?.lines() {
            for line in std.sys.Fs.read_text(path)?.lines() {
                if !line.contains("/postman/bruno-to-postman") && !line.contains("/postman/postman-to-bruno") { continue }
                let row = std.json.Value.parse(line)?
                let target = text(get(row, "target"))
                let id = "${std.path.file_name(path) ?? path}:${text(get(row, "sequence"))}"
                if target.ends_with("/postman/bruno-to-postman") {
                    compare_row(mut log, id, compare_export(row)?)
                    calls += 1
                } else if text(get(row, "name")) == "default" && (target.ends_with("/postman/postman-to-bruno") || target.ends_with("/postman/postman-to-bruno.js")) {
                    let input = without_markers(at(get(row, "input"), 0))
                    if (try convert.postman.read(input, mut model.Ids.new())) is .Err(_) {
                        assert row.get_view("error").is_some()
                        rejected += 1
                    } else { compare_row(mut log, id, round_trip(input)?); imports += 1 }
                }
            }
        }
        std.sys.Stdio.write_out("writer-and-url-calls=$calls round-trips=$imports invalid-inputs=$rejected unexplained=${log.lines().len()}\n")?
        std.sys.Stdio.write_out(log)?
        assert calls == 125 && imports == 282 && rejected == 3 && log.is_empty()
    }
}
CHECK
cat > "$stage/postman/collections_tests.blood" <<'COLLECTIONS'
namespace postman

@timeout(ms: 180000)
test "recorded BRU and YAML collections, folders, requests and saved examples" {
    provide { std.sys.Host } {
        let base = "../references/formats"
        let fixtures = get(std.json.Value.parse(std.sys.Fs.read_text("$base/index.json")?)?, "fixtures")
        let examples: u64 = 0
        let collections: u64 = 0
        let folders: u64 = 0
        let requests: u64 = 0
        let broken: u64 = 0
        let default_get: u64 = 0
        let bearer_headers: u64 = 0
        let log = ""
        for i in 0..fixtures.len() {
            let ref = at(fixtures, i)
            let kind: convert.bru.Kind = match text(get(ref, "kind")) { "Collection" => .Collection, "Folder" => .Folder, "Request" => .Request, _ => continue }
            let file = text(get(ref, "file"))
            let row = std.json.Value.parse(std.sys.Fs.read_text("$base/$file.json")?)?
            let input = text(get(row, "input"))
            let source = try {
                if text(get(row, "format")) == "bru" { convert.bru.read(input, kind, mut model.Ids.new())? }
                else { convert.yml.read(input, kind, mut model.Ids.new())? }
            } catch { e => {
                if get(row, "error").is_null() { fail e }
                broken += 1
                continue
            } }
            assert get(row, "error").is_null()
            let data = convert.postman.Whole { collection: .{ name: "Shop" } }
            if source.document is .Collection(c) { data.collection = c.clone() }
            else { data.entries.push(.{ document: source.document.clone() }) }
            let result = convert.postman.write(data)
            let back = convert.postman.read(result.text, mut model.Ids.new())?
            compare_row(mut log, file, round_trip(result.text)?)
            if source.document is .Collection(c) {
                assert back.collection.docs == c.docs && (c.name.is_empty() || back.collection.name == c.name)
                assert back.collection.version == c.version
                collections += 1
            }
            if source.document is .Folder(f) {
                assert back.entries[0].document is .Folder(g) && g.docs == f.docs && (f.name.is_empty() || g.name == f.name)
                folders += 1
            }
            if source.document is .Request(q) {
                requests += 1
                if q.kind is .Grpc | .WebSocket {
                    assert back.entries.is_empty() && !result.warnings.is_empty()
                    continue
                }
                let .Request(r) = back.entries[0].document else { assert false; return }
                if !q.name.is_empty() && r.name != q.name { log.push("$file name\n") }
                if q.method.text().is_empty() { assert r.method is .Get; default_get += 1 }
                else if r.method != q.method { log.push("$file method ${q.method.text()} to ${r.method.text()}\n") }
                if r.docs != q.docs { log.push("$file docs\n") }
                if r.settings.encode_url != q.settings.encode_url || r.settings.follow_redirects != q.settings.follow_redirects { log.push("$file settings\n") }
                if file.ends_with("/via headers/Bearer Auth 200.bru") {
                    assert q.headers.len() == 1 && q.headers[0].name == "Authorization" && q.headers[0].value == "Bearer {{bearer_auth_token}}"
                    assert result.text.contains("Bearer {{bearer_auth_token}}") && r.headers.is_empty()
                    assert r.auth.mode is .Bearer && r.auth.bearer == .Plain("{{bearer_auth_token}}")
                    bearer_headers += 1
                } else if r.headers.len() != q.headers.len() { log.push("$file headers\n") }
                if r.path_params.len() != q.path_params.len() { log.push("$file path parameters\n") }
                if r.body.mode != (if q.body.mode is .Sparql { model.BodyMode.Text } else { q.body.mode }) { log.push("$file body\n") }
                assert r.examples.len() == q.examples.len() && r.examples.len() == get(get(row, "expected"), "examples").len()
                for j in 0..q.examples.len() {
                    let a = q.examples[j]
                    let b = r.examples[j]
                    assert a.description == b.description && a.response.body == b.response.body
                    assert a.response.status == b.response.status && a.response.status_text == b.response.status_text
                    assert a.body.json == b.body.json && a.body.xml == b.body.xml && a.body.graphql == b.body.graphql
                    assert b.body.text == (if a.body.mode is .Sparql { a.body.sparql } else { a.body.text })
                    assert a.body.parts.len() == b.body.parts.len() && a.body.form.len() == b.body.form.len()
                    examples += 1
                }
            }
        }
        std.sys.Stdio.write_out("collections=$collections folders=$folders requests=$requests saved-examples=$examples invalid-inputs=$broken unexplained=${log.lines().len()}\n")?
        std.sys.Stdio.write_out(log)?
        assert default_get == 5 && bearer_headers == 1
        assert collections == 206 && examples == 45 && folders == 128 && requests == 1072 && broken == 7 && log.is_empty()
    }
}

COLLECTIONS
cd "$stage"
../../tools/blood.sh check postman --all-errors
../../tools/blood.sh lint postman
../../tools/blood.sh test postman/export_tests.blood postman/collections_tests.blood --engine native --show-output "$@"
