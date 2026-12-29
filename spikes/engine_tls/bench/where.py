"""Splits the samples of Apple's connection thread by what it was doing: where.py <sample file>"""
import re
import sys

PARTS = [
    ("idle", r"__workq_kernreturn"),
    ("system call {}", r"(?:__recvmsg|__sendmsg|write|read|kevent|kevent_id|getsockopt)\b"),
    ("cryptography", r".*libcorecrypto"),
    ("heap", r".*(libsystem_malloc|_free|malloc)"),
    ("reference counts", r".*(libobjc|objc_|swift|OS_object|_os_object)"),
    ("copying and clearing", r".*(memset|memmove|bzero|memcpy)"),
    ("BoringSSL", r".*libboringssl"),
    ("Network.framework", r".*(\(in Network\)|libnetwork)"),
    ("ours", r".*\(in tls\)"),
    ("dispatch", r".*libdispatch"),
]


def leaves(path):
    """Every frame's own samples, with the names on the way to it."""
    lines = open(path).read().split("\n")
    start = next(i for i, line in enumerate(lines) if line.startswith("Call graph"))
    rows = []
    for line in lines[start + 1:]:
        if line.startswith("Total number"):
            break
        found = re.match(r"^(\s*[+!:| ]*)(\d+) (.*)$", line)
        if found:
            rows.append((len(found.group(1)), int(found.group(2)), found.group(3)))
    stack = []
    for i, (depth, count, name) in enumerate(rows):
        while stack and stack[-1][0] >= depth:
            stack.pop()
        stack.append((depth, name))
        below, level = 0, None
        for next_depth, next_count, _ in rows[i + 1:]:
            if next_depth <= depth:
                break
            level = level or next_depth
            if next_depth == level:
                below += next_count
        if count > below:
            yield count - below, [name for _, name in stack]


groups = {}
question = 0
for count, names in leaves(sys.argv[1]):
    if not any("com.apple.network.connections" in name for name in names):
        continue
    leaf = names[-1]
    part = next((label for label, pattern in PARTS if re.match(pattern, leaf)), "other").format(leaf.split()[0])
    groups[part] = groups.get(part, 0) + count
    if any("nw_socket_get_input_frames" in name for name in names):
        question += count
busy = sum(groups.values()) - groups.pop("idle", 0)
print(f"{busy} busy samples; reading the framework's own socket {100 * question / busy:.1f}% of them in all")
for part, count in sorted(groups.items(), key=lambda pair: -pair[1]):
    print(f"{100 * count / busy:5.1f}%  {part}")
