# Trying the server scan on dev (TAG-273, 307, 308, 315)

Made-up data, `tashil-gift-dev` only. Run from the repo root.

```bash
node tool/dev/scan_server_check/setup.js --seed      # /c/scansmall and /c/scan8000
node tool/dev/scan_server_check/setup.js --show
node tool/dev/scan_server_check/receipts.js          # receipts with today's date
node tool/dev/scan_server_check/setup.js --remove    # after the test, with every switch off
```

What each receipt must give (the shipped server scan, fed a perfect reading of it):

| Receipt | Company | Total | Result |
|---|---|---|---|
| 601 | scansmall | 320 (260 in the offer) | accepted, 1 chance |
| 602 | scansmall | 245 | accepted, 1 chance (names cut, no barcodes) |
| 603 | scansmall | 130 | refused, below the minimum |
| 604 | scansmall | 230 | refused; accepted when «دوريتوس فوط بالبندق 400جم» is in the company list and the campaign's `companySpellings` is on |
| 605 | scan8000 | 800 | refused with `wideSetLookup` off; accepted with it on (all 25 lines read since TAG-391, 24 or 25 of them found) |

`--remove` leaves the uploaded photos and the small `company_products_meta`
documents the trigger writes again.
