# Maestro web flows (gate tool 5, TAG-82 PR 3, CI since TAG-90)

[Maestro web](https://docs.maestro.dev/get-started/supported-platform/web-browser)
is still Beta: Chromium only, locale fixed to `en-US`. It runs in the
`maestro` job of `.github/workflows/gate.yml` (Linux, headless Chrome, pinned
Maestro version) when a change needs it. `tool/ci/maestro_web.sh` never
installs Maestro: on a computer without it the gate reports tool 5 as
"not set up here", which is not a pass. Installing it on the Mac is Mohamed's
decision.

## Layout

One folder per user journey under `emulator/`, one seed script per journey
under `support/`:

| Path | What |
| --- | --- |
| `emulator/config.yaml` | Runs every `emulator/*/*.yaml` and skips flows tagged `subflow`. |
| `emulator/admin/` | The fixture admin signs in, sees the seeded campaign and opens its edit screen. |
| `emulator/delegate/` | The delegate (مندوب) journey from `/promoter/<slug>` (TAG-90): campaign brief, gift stock, customer details, receipt, 3 gifts, stock after, invoices log, duplicate refused; and a campaign closed to delegates, by the company link and by the `?event=<id>` link. |
| `emulator/agency/`, `emulator/company/` | The agency and brand portal journeys (their own tickets). |
| `emulator/<journey>/subflows/` | Reusable steps, tagged `subflow`, called with `runFlow`. |
| `support/seed_<journey>.mjs` | Seeds one journey. The runner runs every `seed_*.mjs` before the flows. Use your own slug and ids (`fixture-<journey>`, `maestro-<journey>-*`). |
| `support/emulator_rest.mjs` | Shared helpers for the seeds (emulator REST, 127.0.0.1 only). |
| `dev/` | `https://tashil-gift-dev.web.app`, read-only smoke: sign in and open a campaign. By hand only. |

Flow `name:` values become folder names in the CI report artifact, and GitHub refuses `:` `"` `<` `>` `|` `*` `?` there, so write `delegate - ...`, not `delegate: ...`.

The same journeys run in Patrol (`patrol_test/`, tool 6), which can also read
the widget tree and the server ledger directly.

## Run

```bash
bash tool/ci/maestro_web.sh emulator                              # every journey
bash tool/ci/maestro_web.sh emulator maestro/emulator/delegate    # one journey
HEADED=1 bash tool/ci/maestro_web.sh emulator ...                 # show the browser
bash tool/ci/run_gate.sh --only maestro                           # through the gate
bash tool/ci/maestro_web.sh dev                                   # by hand only, never in CI
```

`emulator` builds the app with `FIREBASE_EMULATOR=true`,
`SYNTHETIC_RECEIPT_FIXTURE=true` and `E2E_SEMANTICS=true`, serves it on
`127.0.0.1:7360` with `tool/ci/spa_server.py` (index.html for any path, so a
flow can open `/promoter/<slug>` directly), and runs the flows inside
`emulators:exec` with `firebase.patrol.json`. Needs Java 21, Node 22, Chrome
with a matching ChromeDriver on `PATH`, and the Flutter version in `.fvmrc`.

`dev` needs the account in the Mac's local environment, for example from a
file outside the repo that you `source` first:

```bash
export MAESTRO_DEV_ADMIN_EMAIL=...      # never in a flow, never committed
export MAESTRO_DEV_ADMIN_PASSWORD=...
```

## Safety

- `emulator` uses the same server-side lock as Patrol
  (`tool/ci/e2e_safety.sh`): `demo-*` only, no Google credentials, refuses to
  run while `functions/.secret.local` or `functions/.env.local` exists,
  `WAHA_BACKEND_URL` on `127.0.0.1`. After the run
  `tool/ci/emulator_log_check.py` fails it on any Gemini or WAHA call.
- Receipts are the synthetic fixture (1402 EGP), so Gemini is never called.
  Maestro web cannot answer the browser's file chooser, so the delegate flow
  presses "فاتورة تجريبية (emulator)", a button that exists only when
  `SyntheticReceiptFixture.enabled` (emulator build, fixture define, demo-*
  project, loopback host). Patrol covers the real file chooser.
- `dev` checks that every flow in `dev/` opens `tashil-gift-dev.web.app` and
  takes no screenshot or recording, and never runs in CI. Maestro reads the
  `MAESTRO_*` account itself, the output is redacted, and its screenshots and
  logs go to a temp folder that is deleted after the run.
- The static guards (tool 3) scan `maestro/**`: a flow that opens
  `tashil-gift.web.app` (prod) fails the gate.

## Selectors

- `id:` matches Flutter's `Semantics(identifier: ...)` (Maestro reads
  `flt-semantics-identifier`). The ids are in `E2eIds`
  (`lib/core/services/e2e_semantics.dart`). Use them for icon-only buttons.
- Otherwise select by the Arabic text (Maestro matches it as a regex, so
  escape `(` and `)`).
- The admin sign-in screen pre-fills the bootstrap email in normal builds. E2E builds leave it empty, because Maestro web types at the cursor and can't select all.
- `E2E_SEMANTICS=true` builds the accessibility tree from the start and pins
  `flt-semantics-host` to the left: in an RTL page Flutter puts it at the right
  edge, every node lands off screen and taps fail with "move target out of
  bounds" (`e2e_semantics_style_web.dart`). Prod and dev builds never set it.
- The footer and the emulator banner cover the bottom of the window. Before
  tapping a button low on the page, scroll with `centerElement: true`.
- Some lists (the delegate invoices log) do not expose their rows to the
  accessibility tree; check their content in Patrol instead.
