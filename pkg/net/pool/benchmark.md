# B5 against S7 on 2026-12-29

Release Blood 0.0.26, 50 connections, one client worker and four S7 server workers. Each pair used GET /fast on IPv4 loopback, three seconds plus drain and the same histogram. S7's harness warmed the fixture for one second and alternated AB and BA ten times. It rejected client/server count mismatches, errors, nonzero warm allocations, cancellations and additional dials.

The harness labels S7 as v1 and B5 as v2. B5 used the Direct layer over Tcp. The benchmark entry provides Libc. Tcp alone works with the current desktop grants. A separate test run exercised the Direct layer in an isolated workspace with the same tests.

## Output

```text
| Conns | Client | Workers | Runs | Req/s | CPU µs/req | Switches | Peak MB | p50 µs | p99 µs | Client cores | Server cores |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 50 | v1 | 1 | 10 | 392522 [386721–398328] | 2.534 [2.502–2.572] | 1311 [1194–2064] | 1.917 [1.917–1.917] | 111.9 [111.1–113.2] | 267.3 [240.6–286.7] | 0.99 [0.99–1] | 1.64 [1.55–1.66] |
| 50 | v2 | 1 | 10 | 383674 [377635–389348] | 2.591 [2.56–2.637] | 1497.5 [1208–2313] | 1.917 [1.917–1.917] | 67.6 [67.1–67.6] | 152.6 [140.3–179.2] | 0.99 [0.99–1] | 1.58 [1.49–1.66] |

| Conns | Ratio | Workers | Req/s | CPU/req | Peak | V8 |
|---:|---|---|---:|---:|---:|---|
| 50 | v2/v1 | 1/1 | 0.977 | 1.022 | 1 | – |

{"client":"v1","runs":10,"success":11767724,"server":11767724,"warm":11766715,"allocs":0,"errors":0,"timeouts":0,"cancelled":0}
{"client":"v2","runs":10,"success":11504607,"server":11504607,"warm":11503604,"allocs":0,"errors":0,"timeouts":0,"cancelled":0}
```

The median throughput difference was 2.25%. Latency starts at the actual send or dial. B5 holds a finished slot until a level-triggered poll has checked for excess bytes and FIN. The time parked between requests therefore affects throughput but falls outside the latency histogram.

A separate fixed-count profile used 10,000 requests per slot, 500,000 per process, with `tools/blood.sh profile --bin`, three measured runs and `--no-checksum` for varying timing fields. S7 is the baseline because the base net package had no sender. Both clients reported 130 whole-process allocations and zero buffer copies. The profile returned 2 for an instruction increase. The reuse checks and dispatch bookkeeping are additional work in B5. The profile does not isolate their individual costs.

```text
COMPARE (/Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-b5/pkg/net/pool/.blood/profiles/baseline.json): SLOWER — insns regressed
  pmu: insns +2.42%  cycles +5.51%  ipc -0.07  br-miss n/a
  run: wall +2.07% [1.00..1.03] mad=0.4% (+25.96ms)  size +16B  allocs +0  ck=skipped
```

## Reproduce the alternating run

Run in Bash from the worktree root with port 18080 free. The fixture, driver and accounting scripts come from S7 commit `4641a5681dfed965b5d7515deb2295720a94060b`. The scripts require the installed local oha for warm-up, curl, jq and permission to read the fixture's CPU time with ps. Generated files stay under the ignored pool build directory.

```bash
set -euo pipefail
export BLOOD_OFFLINE=1
root=$PWD
mkdir -p pkg/net/pool/.blood
d=$(mktemp -d "$root/pkg/net/pool/.blood/run.XXXXXX")
git archive 4641a5681dfed965b5d7515deb2295720a94060b bench/package.blood bench/stats bench/server spikes/engine | tar -xf - -C "$d"
cd "$d"
echo 'Workspace { members: ["bench","spikes/engine","client"], toolchain: "0.0.26" }' > workspace.blood
mkdir -p client/{h1,loop,pool} spikes/engine/.blood/variants
echo 'Package { name: "net", version: "0.1.0", ffi: Ffi {} }' > client/package.blood
for part in h1 loop pool; do
    cp "$root/pkg/net/$part/"*.blood "client/$part/"
done
sed 's/spike_engine/net/g;s/{ net.r#loop.Tcp }/{ net.r#loop.Tcp, net.r#loop.Direct }/' spikes/engine/main.blood > client/main.blood
bin=$d/spikes/engine/.blood
"$root/tools/blood.sh" build bench.server.main --opt 3 -o "$bin/server"
"$root/tools/blood.sh" build spike_engine.main --opt 3 -o "$bin/variants/v1"
"$root/tools/blood.sh" build net.main --opt 3 -o "$bin/variants/v2"
"$root/tools/queue.sh" alone bash spikes/engine/bench/server.sh bash spikes/engine/bench/pairs.sh 50 1 1 10 v1 v2 > results.jsonl
bash spikes/engine/bench/report.sh results.jsonl
jq -cs 'group_by(.name)[] | {client:.[0].name,runs:length,success:map(.success)|add,server:map(.server)|add,warm:map(.hot)|add,allocs:map(.allocs)|add,errors:map(.errors)|add,timeouts:map(.timeouts)|add,cancelled:map(.cancelled)|add}' results.jsonl
```
