# V8 and V9 on this Mac

Run from the workspace root with ports 18080 and 18443 free. Each invocation manages a local server and takes the queue separately for each five-round batch. Leave the outer loop outside the queue. Each batch takes about 95 seconds for a single client and 33 seconds for pairs.

```sh
set -e
bench/server/check-https.sh
for endpoint in http tls1.2 tls1.3; do
    bench/oha/run.sh "$endpoint" full
    bench/oha/run.sh "$endpoint" full repeat
    bench/oha/run.sh "$endpoint" full pairs
    jq -s -f bench/oha/compare.jq "bench/results/$endpoint-full.json" "bench/results/$endpoint-full-repeat.json"
done
```

- Full mode requires access to sysctl and macOS /usr/bin/time -l. It records the CPU model, memory, core count, OS, date, oha version and command next to the samples. The time command wraps only the client. CPU microseconds per response equal (user + sys) × 1,000,000 / HTTP 200 count. Peak bytes come from the client's peak memory footprint.
- For one client, full mode also samples ps cumulative CPU time before and after each run. Server cores equal the server CPU delta divided by oha's interval. The Apache measurement includes children. Changed process membership gives null. Client cores use the same denominator with user + sys from time. These figures include process overhead and do not resolve saturation of a single server worker.
- Capacity mode runs the same load without resource accounting. CPU and peak memory are null. The JSONL files keep individual samples. The JSON files give min, median and max of each per-run metric. p50 and p99 are latency percentiles from oha in milliseconds. The comparison command gives signed changes in medians as percentages.
- Each batch uses a one-second 500-connection warm-up process. Each measured process starts new connections and uses HTTP/1.1 keep-alive for three seconds, with compression disabled, then waits for outstanding responses. TLS uses the generated CA and verifies the server. The client uses 10 (the default on this machine), 1 or 2 Tokio workers. The order reverses on even runs. Compare the engine with identical headers, connection counts, warm-up and verification.
- A sample requires all responses to be 200, no client errors and exactly 11 bytes per response in aggregate. Rejected samples are recorded separately. A client connection error triggers a new trial after one second. A fourth rejection in a batch or any other validation error stops the sweep. Inspect the rejection file alongside the medians. The pair test runs two one-worker clients concurrently against the same server with half the connections each. Aggregate rate is the sum of successful responses divided by the longer oha interval. Launches are adjacent, without a synchronization barrier.
- On HTTP, the Blood server uses four poll workers. On HTTPS, Apache uses event MPM and serves the same file contents. If two clients cannot push the aggregate rate above a single client's, check independent CPU evidence before using the result as a client throughput gate.
