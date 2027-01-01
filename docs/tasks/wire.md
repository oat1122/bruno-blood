# Task B11: the bytes that go out, next to those of the original

Branch `feat/wire`, made from `main`. You are its only writer.
Write only in `compat/wire/` (new) and `compat/wire.sh`, one line in `compat/README.md`. Fix nothing in the product code: a difference that is a bug of ours goes into the report with its test.

Read first: `docs/survey/02-network-auth.md` (row E20 and the rules on what is sent), `docs/differences.md` (what differs on purpose), `compat/README.md`, `compat/formats.sh`, `compat/openapi.sh` (how the others are built), `pkg/request/send/fixture_tests.blood`, `pkg/collection/exchange/` (reading a Bruno folder).

## What it is
1. `compat/wire/cases/`: a Bruno collection (`.bru`, made up, no real host or value) with one request for each rule that decides bytes: method, path and query encoding (space, `%`, `+`, Thai, `{{var}}`, path parameters, `encodeUrl` on and off, double `?`), headers (order, case, twice, empty, disabled, own `Host`, `Content-Type`, `User-Agent`), every body (`json`, `text`, `xml`, `sparql`, form, multipart with a text, a file and a content type, file, GraphQL), auth that can be repeated (basic, bearer, API key in header and query), vars from collection, folder, request and environment, redirects 301/302/303/307/308 with a body, to another host.
2. `compat/wire/record/`: a script for Node that runs **on Colab only**: a raw TCP server on localhost that keeps the bytes of each request, the CLI of the original at commit 820a6da8d run over the collection, and one golden file for each case. You cannot run it. Write it, read it over twice, and give the coordinator the exact commands.
3. A test in Blood that reads the same collection through our importer, sends each case to a server of the test that keeps the bytes, and compares with the golden: exact where it matters, with a list `compat/wire/differences.md` of what is allowed to differ (boundary of a multipart, `User-Agent`, `Connection`, order of headers where the original's order comes from axios) with the reason for each. No golden yet: the test says which are missing and does not fail for that; a golden that differs fails.
4. `compat/wire.sh` prints: equal, differs on purpose, differs, no golden.

## Done when
check, lint of your files and your tests pass; with goldens that you wrote by hand from reading the original for three cases (marked as such) the comparison shows equal and, after changing one byte, differs. Report: the commands for Colab, how many cases, what you saw that is a bug of ours.
