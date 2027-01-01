# Task X12: the assistant in the window

Branch `feat/ai-page`, made from `main`. You are its only writer. 
Write in `apps/desktop/ai/` (new, `desktop.ai`), `apps/desktop/shell/ai.blood` (new), a section of `apps/desktop/settings/`, and small hooks in `apps/desktop/shell/{state,update,view,jobs,route,host,bar}.blood`, `apps/desktop/shortcut/command.blood`, `main.blood`. Rows at the end of `docs/differences.md` tagged X12.

Read first: `pkg/ai/provider/README.md`, `pkg/ai/redact/README.md`, `pkg/ai/tools/README.md` (all calls that you need are there: do not write a second way to hide secrets), `docs/survey/05-ui-request-response.md` 3.8 and row U21, `docs/survey/06-app-services.md` 3.7, `docs/design/README.md` (black and red, light motion, idle draws no frame), `apps/desktop/shell/README.md`, `apps/desktop/{git,mock}/` (pages with a worker of their own), `apps/desktop/settings/` (how a password reaches the Keychain), `apps/desktop/shell/held.blood`.
Reference, read only: `$BRUNO/packages/bruno-app/src/components/{AiChatSidebar,AIAssist,SettingsAiAssist,Preferences/AI,RequestPane/TabBarAiAssist}`, `utils/codemirror/aiGhostText.js`.

## Must
1. Settings: off until the person turns it on, which says in plain Thai what leaves the computer and to whom. Providers, keys (Keychain, shown masked, a button to forget), endpoints of one's own, model (list from the provider or typed), names to hide in addition, completion on or off.
2. A panel at the side of the request: conversation per request, kept while the window is open, never written to disk. Text comes in as it arrives and stays readable while it does (Markdown by `widget.prose`, code with a button to copy); stop at any moment; errors say what to do.
3. Before the first message of a conversation and at any time by a button, the person sees exactly what goes out and what was taken out.
4. A proposal of the assistant (script, tests, body, docs, app) is shown as a difference before and after, and written only when the person accepts it: as one edit in the tab, that ⌘Z takes back. If the text changed meanwhile, nothing is overwritten and it says so. The assistant cannot send, save, delete or trust anything.
5. Beside the tabs Script, Tests and Docs a small button that writes or improves that section by a sentence of the person, same rules.
6. Completion in the script editor: pale text after the caret, Tab takes it, any other key lets go of it; never in Thai input that is not finished, never when the list of names is open, never in a collection that is not trusted if it would show more than the panel shows.
7. Quiet: no frame while nothing comes; a stream of 100,000 pieces holds 60 frames a second and a bounded memory. Keyboard for everything, names for VoiceOver.

## Tests
Providers only as `Fake` of `ai.provider` or a server in the test on localhost. Never a real one, never a real key, Keychain only by `Secrets.Fake`. A secret in the request, its variables and its answer is looked for in everything that goes out and everything that is drawn in the panel.

## Done when
`check --all-errors`, lint of your files, your tests and those of the parts you touched pass, `tools/blood.sh build apps/desktop --release -o <scratch file>` works, pictures `docs/design/screens/ai-*.png` by tests, looked at by you. Restore pictures you did not mean to change. Files under ~200 lines. Never run the whole suite.
Report: what it does, hooks in shared files, numbers, pictures, last lines of every command, what is not done.
