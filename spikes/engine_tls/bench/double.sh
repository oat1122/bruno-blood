#!/bin/bash
# Builds a copy of the TLS 1.3 test server that seals every answer twice into one write, to see what
# the engine makes of an answer nobody asked for. The server itself stays as it is.
set -euo pipefail
root=$PWD
base=$root/bench/server
copy=$root/spikes/engine_tls/.blood/double
src=/Volumes/SSD1TB/caches/blood-src/v0.0.26
rm -rf "$copy"
mkdir -p "$copy/work/bench" "$copy/work/pkg" "$copy/bench/server/.blood"
cp "$base/https.sh" "$base/certificates.sh" "$copy/bench/server/"
cp -R "$src/pkg/tls" "$src/pkg/verify" "$copy/work/pkg/"
for file in connection frame reactor replies routes settings state; do cp "$base/$file.blood" "$copy/work/bench/"; done
for file in "$base"/tls13/{entry,records,slot}.blood.in; do cp "$file" "$copy/work/bench/$(basename "$file" .in)"; done
python3 -I - "$copy/work/bench/records.blood" <<'PATCH'
import sys
path = sys.argv[1]
text = open(path).read()
line = "    if s.sessions[0].seal(data[start..end], mut s.tx) is .Err { return .Close }\n"
assert text.count(line) == 1
text = text.replace(line, "    s.tx.reserve(2 * tls.sealed_len(end - start))\n" + line * 2)
open(path, "w").write(text)
PATCH
printf 'Workspace {\n    members: ["bench", "pkg/*"]\n    toolchain: "0.0.26"\n}\n' > "$copy/work/workspace.blood"
printf 'Package {\n    name: "bench"\n    ffi: Ffi {}\n    deps: [Dep { name: "tls", caps: [.Fs] }]\n}\n' > "$copy/work/bench/package.blood"
cd "$copy/work"
"$root/tools/blood.sh" build bench.server.main --opt 3 -o "$copy/bench/server/.blood/tls13"
rm -rf "$copy/work"
