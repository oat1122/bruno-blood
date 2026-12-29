# B5-fix against S7 on 2026-12-29

Release Blood 0.0.26, 50 connections, one client worker and four S7 server workers. Each pair used GET /fast on IPv4 loopback, three seconds plus drain and the same histogram. S7's harness warmed the fixture for one second and alternated AB and BA ten times. It rejected client/server count mismatches, errors, nonzero warm allocations, cancellations and additional dials.

The harness labels S7 as v1 and B5-fix as v2. B5 used the Direct layer over Tcp. The benchmark entry provides Libc. Tcp alone works with the current desktop grants.

## Output

```text
| Conns | Client | Workers | Runs | Req/s | CPU µs/req | Switches | Peak MB | p50 µs | p99 µs | Client cores | Server cores |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 50 | v1 | 1 | 10 | 397517 [392941–412814] | 2.506 [2.414–2.536] | 1358.5 [920–1677] | 1.917 [1.917–1.917] | 111.6 [107–112.6] | 264.2 [225.3–282.6] | 1 [0.99–1] | 1.59 [1.37–1.66] |
| 50 | v2 | 1 | 10 | 390629 [385313–403535] | 2.547 [2.47–2.587] | 1429 [1001–2486] | 1.917 [1.917–1.917] | 66.6 [66–67.1] | 146.4 [97.8–166.9] | 0.99 [0.99–1] | 1.53 [1.45–1.65] |

| Conns | Ratio | Workers | Req/s | CPU/req | Peak | V8 |
|---:|---|---|---:|---:|---:|---|
| 50 | v2/v1 | 1/1 | 0.983 | 1.017 | 1 | – |

{"client":"v1","runs":10,"success":11978730,"server":11978730,"warm":11977727,"allocs":0,"errors":0,"timeouts":0,"cancelled":0}
{"client":"v2","runs":10,"success":11757126,"server":11757126,"warm":11756124,"allocs":0,"errors":0,"timeouts":0,"cancelled":0}
```

The median throughput difference was 1.73%. Latency starts at the actual send or dial. B5 holds a finished slot until a level-triggered poll has checked for excess bytes and FIN. The time parked between requests therefore affects throughput but falls outside the latency histogram.

A separate fixed-count profile used 10,000 requests per slot, 500,000 per process, with `tools/blood.sh profile --bin`, three measured runs and `--no-checksum` for varying timing fields. S7 is the baseline because the base net package had no sender. Both clients reported 130 whole-process allocations and zero buffer copies. The profile returned 2 for an instruction increase. B5 performs extra checks for safe reuse and handles incoming responses during writes. The profile does not isolate their individual costs. The three fixed-count runs had a median wall time of 1,318.47 ms for B5 and 1,250.03 ms for S7, a 5.47% increase.

```text
http://127.0.0.1:18080 workers=4 delay_ns=20000000
profile /Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-b5/pkg/net/pool/.blood/fix.Uo04C8/fixed/client  cpu=apple-arm64  mode=bin  def=70739629  std=none (ok)
run (med of 3 +1w): wall 1250.03ms  rss 2.7MiB  text 378.4KiB  stripped 473.1KiB  load 3.69/10
pmu: insns 11.954B  cycles 5.123B  ipc 2.33  br-miss n/a  l1d n/a  dtlb n/a  llc n/a
stalls & mem: fe n/a  be n/a  stlf n/a  allocs 130  buf-copies 0  regime=COMPUTE_BOUND

FINDINGS: 0 (0 objects clean)
SAVED: /Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-b5/pkg/net/pool/.blood/fix.Uo04C8/fixed/baseline.json
profile /Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-b5/pkg/net/pool/.blood/fix.Uo04C8/fixed/client  cpu=apple-arm64  mode=bin  def=f28e7877  std=none (ok)
run (med of 3 +1w): wall 1318.47ms  rss 2.7MiB  text 384.2KiB  stripped 473.1KiB  load 3.71/10
pmu: insns 12.203B  cycles 4.922B  ipc 2.48  br-miss n/a  l1d n/a  dtlb n/a  llc n/a
stalls & mem: fe n/a  be n/a  stlf n/a  allocs 130  buf-copies 0  regime=COMPUTE_BOUND

FINDINGS: 0 (0 objects clean)
COMPARE (/Volumes/SSD1TB/program-files/ME/_worktrees/bruno-blood/bruno-blood-b5/pkg/net/pool/.blood/fix.Uo04C8/fixed/baseline.json): MIXED — insns regressed while cycles/wall improved (advisory)
  pmu: insns +2.08%  cycles -3.92%  ipc +0.15  br-miss n/a
  run: wall +5.47% [1.02..1.07] mad=1.4% (+68.44ms)  size +16B  allocs +0  ck=skipped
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
