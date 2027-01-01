# GitHub Copilot provider (`ai.copilot`)

`ai.copilot` implements GitHub Copilot sign-in, Keychain token storage with single-flight short-token renewal, account model catalog discovery, and calls through `ai.provider.Assistant`.

Nothing is contacted automatically. The window opens the browser for device flow; this package never opens a browser and never invokes `gh` unless the person explicitly chooses `from_github_cli`.

## Wiring

Create one `Session` per app and share it by view (alongside `ai.provider.Desk`):

```blood
let copilot = ai.copilot.Session.new() // defaults to Endpoints.production()
defer copilot.release()
```

Run `begin`, `poll`, `from_github_cli`, `sign_out`, `is_signed_in`, `account`, `models`, `provider`, and `ask` on a worker thread (never on the UI thread, because they touch the Keychain or network). `status()`, `known_models()`, and `known_account()` are non-blocking and safe on the UI thread.

## Coordinator API (for the settings page and AI panel)

```blood
// Constants
pub const PROVIDER_ID: str = "github-copilot"
pub const PROVIDER_NAME: str = "GitHub Copilot"
pub const OAUTH_CLIENT_ID: str = ""          // empty until bruno-blood registers its own GitHub OAuth app
pub const EDITOR_VERSION: str = "bruno-blood/0.1.0"

// Session lifecycle and UI snapshots (non-blocking)
pub fn Session.new(endpoints: Endpoints = Endpoints.production()) -> Session
pub fn Session.release(move s: Session)
pub fn Session.status(s: Session) -> Status                    // SignedOut | SigningIn { user_code, verification_uri } | SignedIn { source, account }
pub fn Session.known_models(s: Session) -> Option<Vec<CatalogModel>>
pub fn Session.known_account(s: Session) -> Option<Account>

// Sign-in (device flow), cancel, GitHub CLI import, sign-out
pub fn begin(s: Session, route: model.contract.WireOptions = .{}) -> DevicePrompt fails { Error }
pub fn poll(s: Session, prompt: DevicePrompt, route: model.contract.WireOptions = .{}) fails { Error }
pub fn cancel(s: Session)
pub fn from_github_cli(s: Session, program: CliProgram = CliProgram.system()) fails { Error }
pub fn sign_out(s: Session) fails { Error }
pub fn is_signed_in(s: Session) -> bool fails { Error }

// Account, catalog, and asking through ai.provider.Assistant
pub fn account(s: Session, route: model.contract.WireOptions = .{}) -> Account fails { Error }
pub fn models(s: Session, anew: bool, route: model.contract.WireOptions = .{}) -> Vec<CatalogModel> fails { Error }
pub fn provider(s: Session, model: CatalogModel, route: model.contract.WireOptions = .{}) -> ai.provider.Provider fails { Error }
pub fn question(s: Session, model: CatalogModel, system: ai.redact.Cleared, turns: Vec<ai.provider.Turn>, tools: Vec<ai.provider.Tool> = [], max_output: u64 = 0, route: model.contract.WireOptions = .{}) -> ai.provider.Question fails { Error }
pub fn ask(s: Session, model: CatalogModel, system: ai.redact.Cleared, turns: Vec<ai.provider.Turn>, tools: Vec<ai.provider.Tool> = [], max_output: u64 = 0, route: model.contract.WireOptions = .{}) -> ai.provider.AskId fails { Error }

// Errors and Thai explanations
pub fn classify_provider_failure(f: ai.provider.Failure) -> Error
pub fn Error.explain_thai(e: Error) -> str
```

On the main thread, capture `PATH` once with `CliProgram.from_env()` before passing it to a worker running `from_github_cli` (or use `CliProgram.system()` directly on a worker).

## Example flow

See [example_tests.blood](example_tests.blood) for an executable test of this sequence:

```blood
// 1. Device flow: show user_code and let the window open verification_uri in the browser.
let prompt = ai.copilot.begin(copilot)?
// Window displays prompt.user_code and opens prompt.verification_uri.
// On a worker:
ai.copilot.poll(copilot, prompt)?
// Or user clicks "Cancel" on the UI thread (calls cancel on a worker/transport):
// ai.copilot.cancel(copilot)

// Alternative: user explicitly clicks "Sign in with GitHub CLI":
// let cli = ai.copilot.CliProgram.from_env()  // on main thread
// ai.copilot.from_github_cli(copilot, cli)?   // on worker thread

// 2. Load account and Copilot model catalog (renews the short Copilot token if needed):
let acc = ai.copilot.account(copilot)?
let catalog = ai.copilot.models(copilot, true)?
let chosen = catalog[0]

// 3. Ask through ai.provider.Assistant (sends honest bruno-blood headers and X-Initiator):
let id = ai.copilot.ask(copilot, chosen, system, [.Person(cleared_prompt)])?
while ai.provider.Assistant.next(id) is .Some(event) {
    match move event {
        .Text(piece) => show(piece)
        .Failed(f) => show_error(ai.copilot.classify_provider_failure(f).explain_thai())
        .Finished { reply, .. } => keep_reply(reply)
        _ => {}
    }
}

// 4. Sign out: removes both the GitHub token and the short Copilot token from the Keychain.
ai.copilot.sign_out(copilot)?
```

## Security & hosts

- **Keychain only**: both the GitHub token (`ai copilot github`) and the short-lived Copilot session token (`ai copilot session`) live exclusively in `model.contract.Secrets` (`mac.keychain.Login` on macOS, `Secrets.Fake` in tests). `sign_out` deletes both.
- **Single-flight renewal**: concurrent requests renew the short-lived Copilot token before expiry (`refresh_in` or 60 s before `expires_at`) with at most one `/copilot_internal/v2/token` request in flight at a time.
- **Strict host separation**:
  - Device flow (`client_id`, `device_code`, no bearer token): `https://github.com` only; `verification_uri` must be `https://github.com/...` with no credentials, query, or fragment.
  - GitHub token: `https://api.github.com` only (`/user`, `/graphql`, `/copilot_internal/v2/token`).
  - Short Copilot token: `https://api.githubcopilot.com` or `https://<subdomain>.githubcopilot.com` over HTTPS port 443 only (no Punycode IDN, no redirects, certificates always verified).
- **Redaction**: neither token is allowed inside outgoing prompts/URLs, and both are masked as `<hidden>` in streamed chunks, replies, model catalogs, account profiles, and errors.
- **Honest headers**: sends `User-Agent: bruno-blood/0.1.0`, `Editor-Version: bruno-blood/0.1.0`, `X-GitHub-Api-Version: 2025-10-01`, `OpenAI-Intent: conversation-panel`, `X-Interaction-Type: conversation-panel`, and `X-Initiator: user|agent`. Never imitates another editor or product.

## Errors

`ErrorKind` distinguishes `NotConfigured`, `NotSignedIn`, `SignedOut` (401 / revoked elsewhere), `NoSubscription` (403 no seat), `OrgForbids` (403 organisation/enterprise policy), `Quota` (402 or quota 403/429), `RateLimited { wait_ms }`, `ModelUnavailable` (400 `model_not_supported` / `model_not_available_for_integrator`), `Expired`, `Denied`, `Cancelled`, `CliMissing`, `CliSignedOut`, `CliFailed`, `Keychain`, `UntrustedHost`, `Network`, `Server`, `Broken`, and `Rejected`.

## Not yet verified against live GitHub

`OAUTH_CLIENT_ID` is empty until `bruno-blood` registers its own GitHub OAuth app, and no test touches a real host or account. Live behavior of `Editor-Version: bruno-blood/0.1.0` (without VS Code / Copilot plugin headers) and `/copilot_internal/v2/token` vs direct GitHub App tokens remains to be verified once an OAuth app is registered.
