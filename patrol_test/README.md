# Patrol web tests (gate tool 6, TAG-82)

End-to-end tests of the Flutter web app in headless Chrome, driven by
[Patrol](https://patrol.leancode.co) 4.12 (patrol_cli 4.10.0) on the local
Firebase emulators.

| Test | What it checks |
| --- | --- |
| `admin_login_test.dart` | The fixture super admin signs in and reaches the dashboard. |
| `campaign_lifecycle_test.dart` | TAG-24. The admin creates a campaign through the steps (200 EGP minimum) and saves it as a draft (nothing in `events` yet), tries it on a receipt (100 EGP refused, 250 EGP accepted, no receipt saved), reviews and activates it, sees the rep link open, then turns off the switch on the campaign card and sees the suspended page on the rep link. Server checks in `support/campaign_lifecycle.dart`. |
| `consuming_upload_test.dart` | A customer opens `/event/<id>`, uploads the synthetic receipt (1402 EGP), scans it, and picks a gift in each of the 3 chances of a consuming 500/350/200 ladder. The server ledger must record 3 gifts, and the receipt image must be in the Storage emulator. |
| `agency_portal_test.dart` | The advertising agency opens `/ops/<slug>`: brand credentials and a wrong password are refused, the right account sees the seeded receipt, changes one branch balance and saves it through `updateBranchAllocations` (the server copy must hold the new number), opens the vouchers, sales and gift stock tabs, and signs out (TAG-91). |
| `company_portal_test.dart` | TAG-89. The brand manager opens `/company/<slug>`: a wrong password and the agency (ops) user are refused, the brand user gets in, every brand tab (analytics, comparison, invoices with the 2 seeded receipts, sales, read-only balances, vouchers, gift stock; promoter is left out until TAG-92) opens without an error, and sign out returns to the login screen with no partner user and no saved portal session. Seed: `support/company_portal_seed.dart`. |
| `delegate_journey_test.dart` | TAG-90. The delegate opens `/promoter/<slug>`: campaign brief (3 tiers), gift stock 5 of 5, customer name and phone, uploads the synthetic receipt through the file chooser, picks 3 gifts, then: the server receipt is accepted with 3 gifts and the customer name, stock went down by 3 (also in the gift stock dialog), the invoices log lists the receipt, and the same receipt again is refused. A second test opens a campaign closed to delegates (`isPromoterActive=false`) and gets the suspended screen. Seeds in `support/delegate.dart`. |

## Run

```bash
dart pub global activate patrol_cli 4.10.0     # once
bash tool/ci/patrol_web.sh                     # every test here
bash tool/ci/patrol_web.sh patrol_test/admin_login_test.dart
HEADED=1 bash tool/ci/patrol_web.sh ...        # watch the browser
bash tool/ci/run_gate.sh --only patrol         # through the gate, with a summary
```

Needs Java 21 (Firestore emulator), Node 22 and the Flutter version in
`.fvmrc`. In CI the `patrol` job of `.github/workflows/gate.yml` runs this only
when the change touches the UI, the rules or these tests.

## Safety

- The app is built with `FIREBASE_EMULATOR=true` (project
  `demo-tashil-branch`, 127.0.0.1 only) and `SYNTHETIC_RECEIPT_FIXTURE=true`.
  Every test calls `assertEmulatorBuild()` first and stops on any other build.
- The receipt is the synthetic fixture, so Gemini is never called. The app
  reaches Gemini and WhatsApp only through Cloud Functions, so the lock is on
  the server side:
  - `functions/.env.demo-tashil-branch` points `WAHA_BACKEND_URL` at
    `127.0.0.1:9`.
  - `patrol_web.sh` refuses to run while `functions/.secret.local` or
    `functions/.env.local` exists (the functions emulator would load real
    keys or a real `WAHA_BACKEND_URL` from them; `tool/ci/e2e_safety.sh`).
  - After the run, `tool/ci/emulator_log_check.py` fails the job if the
    emulator log shows `geminiGenerate`, `analyzeReceipt`,
    `sendWinnerWhatsApp`, `wahaProxy` (or the other WAHA functions) running,
    or a Gemini or WAHA host.
- The emulators run with no Google credentials, so nothing reaches
  `tashil-gift-dev` or `tashil-gift`.
- The emulators use `firebase.patrol.json` (Auth, Firestore, Functions and
  Storage), because `firebase.json` targets the prod Storage bucket. Storage
  runs `storage.rules` on the app's demo bucket.
- The fixture accounts in `support/emulator.dart` and the portal accounts in
  the tests (`support/portal.dart` seeds them) exist only inside the
  emulator. They are not secrets.
- Portal routes run on the named `partner-portal` Firebase app; an emulator
  build points that app at the emulators too and skips App Check (TAG-91).

## Writing a test

- Select by the Arabic UI text. The app opens in Arabic whatever the browser
  locale is.
- Start a customer link with `startAppAt($, '/event/<id>')`, not by pushing
  a route, because the app picks the anonymous session from the address bar
  at start.
- A file picker opens only on a real click: `uploadReceipt` clicks through
  the semantics tree with Playwright and answers the chooser.
- `waitOrDump` fails with the texts on screen, which is what you need when a
  step lands on an unexpected screen.
