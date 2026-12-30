# Asking an AI provider

`ai.provider.Assistant` asks Anthropic, OpenAI or an OpenAI-compatible endpoint and gives the answer in pieces. The window starts and cancels on its own thread and reads the events on a worker, as with `request.send.Sends`. Nothing goes out before `set` was called with `on: true`, and after that only for `ask` and `models`.

## Service

```blood
pub shareable service Assistant {
    fn set(move setup: Setup)                    // turning it off cancels every question
    fn ask(move question: Question) -> AskId     // returns at once
    fn next(id: AskId) -> Option<Event>          // waits; one reader per question, to `None`, also after `cancel`
    fn cancel(id: AskId)
    fn models(provider: Provider, anew: bool) -> Vec<Model> fails { Failure }   // waits; kept until `anew`
    fn known(provider: Provider) -> Option<Vec<Model>>                          // what is kept, asks nobody
}
pub struct Setup { on: bool = false, route: model.contract.WireOptions, silence_ms: u64 = 180_000 }

pub fn anthropic() -> Provider
pub fn openai() -> Provider
pub fn compatible(e: Endpoint) -> Provider fails { Failure }     // Address, Insecure
pub struct Endpoint { id: str, name: str, base: str, format: Format = .ChatCompletions, keyed: bool = true }
Provider.name / .origin / .needs_key / .default_model

pub fn keep_key(p: Provider, move typed: str) needs { model.contract.Secrets } fails { Failure }
pub fn forget_key(p: Provider) needs { model.contract.Secrets } fails { Failure }
pub fn has_key(p: Provider) -> bool needs { model.contract.Secrets } fails { Failure }

pub struct Question { provider, model: str, system: Cleared, turns: Vec<Turn>, tools: Vec<Tool> = [], max_output: u64 = 0 }
pub enum Turn { Person(Cleared), Assistant(Reply), Results(Vec<ToolResult>) }
pub struct Tool { name: str, description: Cleared, schema: Cleared }
pub struct ToolCall { id: str, name: str, arguments: str, damaged: bool = false }
pub struct ToolResult { call: str, content: Cleared, failed: bool = false }
Reply.text / Reply.calls;  pub fn earlier(text: Cleared) -> Reply

pub enum Event { Thinking, Text(str), Call(ToolCall), Usage(Usage), Finished { why: EndReason, reply: Reply }, Failed(Failure) }
pub enum EndReason { Done, Tools, Length, Other }
pub struct Usage { input: u64, cached: u64, output: u64 }
pub struct Failure { kind: FailureKind, detail: str = "", status: u16 = 0, left: bool = false }
Failure.may_cost
pub struct Model { id: str, name: str, max_input: u64 = 0, max_output: u64 = 0 }
```

`Cleared` is `ai.redact.Cleared`. Tests of the window use `Assistant.Fake` with `AssistantControl.reply(pieces, calls)`, `refuse(pieces, failure)`, `list(models)` and `questions()`.

## Wiring

```blood
let desk = ai.provider.Desk.new()
defer desk.release()
// Under a layer of model.contract.Transport, e.g. request.send.Exchanges(hub), and the Keychain:
provide { ai.provider.Assistant.Live(desk) } { .. }
fork { ai.provider.watch(desk) }     // once; without it a silent provider is never given up
// At the end: desk.stop(), then hub.stop(), join, release.
```

`desk` and `hub` have to come from a parameter of the function that provides the layers. A question holds one worker of the hub until its answer is over. `next` and `models` also read the Keychain, so never call them on the thread that draws.

## Example

`converse` in [example_tests.blood](example_tests.blood) is a whole conversation with tools. The core of it:

```blood
let id = Assistant.ask(q.clone())
while Assistant.next(id) is .Some(event) {
    match event {
        .Text(piece) => show(piece)
        .Finished { why, reply } => {
            q.turns.push(.Assistant(reply.clone()))
            if why is .Tools { q.turns.push(.Results([run(c) for c in reply.calls()])) }   // and ask again
        }
        .Failed(failure) => explain(failure.kind)
        _ => {}
    }
}
```

- Keep `system`, `tools` and all earlier turns as they are and only add at the end. Anthropic refuses a conversation whose thinking no longer fits what came before it.
- `Call` comes only when the answer is complete and ended with `Tools`. The arguments are a JSON object, or `damaged` is set, also when there are none at all. Never run a damaged call. Nobody has compared the arguments with the schema. Answer every call. One without a result is told to the model as "Not run."
- After `Failed` leave the turn out, or write your own `earlier(..)` from cleared text. After `Declined` it helps to take out the question that was declined.
- `Reply` holds the thinking and its signatures unread. Another provider, format or address gets only its text and calls.
- `Usage` comes at most once, before the end. A cancelled question has none, but may cost.

## Failures

`Off` · `NoKey`, `Keychain`, `KeyRefused`, `NotAllowed` · `Quota` (money, no use waiting) · `RateLimited { wait_ms }`, `Overloaded`, `Server` · `UnknownModel`, `TooLong`, `Rejected` · `Address` (not usable, or no provider there), `Insecure` (http to another computer with a key), `Redirected` · `Network(kind)`, `Silent`, `Broken` · `Declined` · `Cancelled`. `detail` has the words of the provider. Show it for `Rejected` and `Declined`, where only they say what to do. `Rejected` with status 0 comes from here: nothing was sent.

`may_cost` is true when the connection broke after the question had begun to leave, and for `Silent` and `Broken`. The answer may have been paid for although it is lost, so only a person may ask again.

An event that cannot be read ends the answer with `Broken`: a piece of another type than documented, one for a block that never began, or an end of Responses without its `response`.

Anthropic says "prompt is too long" only in words that may change, with the code of any other mistake. That arrives as `Rejected` with those words, not as `TooLong`.

## The key

- Its name in the Keychain contains the provider and `scheme://host:port`. After an edit of the address nothing is found, and the question fails with `NoKey`. Call `forget_key` with the old provider before an edit or a removal, else the old key stays there unused.
- http is accepted with a key only for `localhost`, `127.x.x.x` and `::1`; those never go through a proxy. Certificates are always checked, also when the app is set not to. `ca_path` works.
- Redirects are not followed. Exchanges of `Transport` have no cookies and no timeline.
- In everything a server says the key becomes `<hidden>`, also when it is cut between pieces. `keep_key` takes none under 8 characters, because it could be an ordinary word. A server on this computer that wants no real key gets an endpoint with `keyed: false`.
- The key leaves only in its header. When it is anywhere else in what would go out, in whatever spelling, the question fails with `Rejected` and nothing is sent. A key that is an ordinary word of the question stops it, too.
- A list of models whose next page would have to be asked for with the key fails with `Broken`. To end there would show a part as the whole list.

## Retries, silence, limits

- At most two more tries, and only when nothing of the question can have been taken: when no connection was made, or for 429, 503 and 529, unless `x-should-retry` is `false`. After a break or any other status only a person asks again. The wait is what `retry-after-ms` or `retry-after` says, else 0.5 s and 1 s. A longer wait than 10 s is not waited for; it is in `RateLimited`. Never for `Quota`.
- `silence_ms` counts from the last bytes of the provider, so the pings of Anthropic count as life.
- An event over 16 MB, as it came over the network and however it was cut, an answer over 64 MB and a list over 8 MB are `Broken`.
- `max_output: 0`: Anthropic, which wants a number, is asked for 64,000 tokens, or fewer when the list of models was fetched and says so. The others get none.

## What was read

The documentation as of 2026-12-31. Read it again when a provider changes; model ids are in `Provider.default_model` only.

| What | Page |
|---|---|
| Messages, streaming, thinking, `anthropic-version: 2026-10-21`, default `claude-opus-5-6` | skill `claude-api` (cached 2026-12-10), platform.claude.com/docs/en/build-with-claude/streaming, `/handling-stop-reasons`, `/preserved-thinking/prefix-checks` |
| Errors and lists of Anthropic | platform.claude.com/docs/en/api/errors, `/api/models/list` |
| Responses, tools, `store: false` | developers.openai.com/api/docs/guides/streaming-responses, `/function-calling`, `/reasoning`, `/migrate-to-responses`, api/reference/resources/responses |
| Chat Completions | developers.openai.com/api/reference/resources/chat/subresources/completions/streaming-events |
| Errors, lists and default `gpt-6.3-astra` of OpenAI | developers.openai.com/api/docs/guides/error-codes, `/models`, api/reference/resources/models/methods/list |

`claude-opus-5-6` needs an account that keeps data for 30 days. Not used: the server-side fallback of Anthropic to another model after a refusal, prompt caching, effort settings, and `reasoning.context` of OpenAI. `[DONE]`, `max_tokens` and `usage` for compatible endpoints follow common practice, not a page of OpenAI.

Copilot (X17) needs a constructor beside `openai()` and its own way to a key in `key_for`; its formats are here already.
