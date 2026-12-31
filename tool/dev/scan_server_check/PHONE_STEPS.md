# Phone check, step by step (TAG-273, 307, 308, 315)

Project `tashil-gift-dev` only, made-up data. App `com.tashil.gift.dev` only: never open or clear `com.tashil.gift`,
never uninstall or `pm clear`. Skip a step that a permission check refuses, and report it.

## Before the phone

1. New worktree of this commit, `(cd functions && npm ci)`. Expected results are in `README.md`.
2. `S=tool/dev/scan_server_check/setup.js ; node $S --seed` (1 to 2 minutes).
3. `W="node functions/scripts/scan_server_switch.js --project tashil-gift-dev"`. `$W` alone: all must be off. Then
   `$W --switch compare --on` and `$W --switch serverScan --on --campaign dev-scan-small,dev-scan-big`.
4. `gcloud firestore fields ttls update expiresAt --collection-group=receipt_scans --enable-ttl --project tashil-gift-dev`
   (stays on; skip it if gcloud is not signed in).
5. Push the five pictures in `receipts/` to the phone gallery.

## On the phone

Note the signed-in branch first; it must be the same at the end. Open the company by its code (dev-only entry), a made-up
customer name and number. Note the seconds from the check button to the result, and take a screenshot of each result.

- A. scansmall, 601: accepted, 1 chance. Play the wheel: one gift.
- B. 602: accepted, 1 chance.
- C. 603: refused, below the minimum. Screenshots in Arabic, English and Hindi: is any text cut?
- D. 604: refused. Then `node $S --spelling`,
  `node functions/scripts/company_spellings.js --project tashil-gift-dev --campaign dev-scan-small --on`, wait 40 s,
  604 again: accepted, 1 chance. Play it.
- E. scan8000, 605: refused. Then `$W --switch wideSetLookup --on`, wait 40 s, 605 again: accepted.
- F. `$W --switch packedCatalog --on`, `node $S --reread`, wait 40 s, 605 again (already uploaded is fine, only the
  server's read time matters). Then `/c/scan8000` on the dev site in the phone's browser, 605 once.

Short of time: A, C, D, E, then B, F.

## Report

The table A to F, `node $S --show`, the function logs with `fn` = `loadCatalog`, `scanReceipt`, `scanCompare`, and any
error of `scanReceipt`, `resolveReceiptCatalog`, `decrementCampaignPrize`, `onReceiptCreatedScanCompare`.

## Put back, whatever happened

`$W --switch <name> --off` for serverScan, wideSetLookup, packedCatalog, compare, and `$W` to confirm.
`node $S --remove`. Delete the five pictures. App on the same branch as before, in Arabic.
