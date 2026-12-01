---
name: m3-review
description: Review an m3.material.io page or screenshot against the numbered M3 catalog (docs/m3-catalog.md) and update the design kit in lib/core/design accordingly.
---

---
name: m3-review
description: Review an m3.material.io page or screenshot against the numbered M3 catalog (docs/m3-catalog.md) and update the design kit in lib/core/design accordingly.
---

# m3-review

Review an m3.material.io page or screenshot against the project's numbered
M3 catalog (`docs/m3-catalog.md`), then update matching components in place,
add new ones, and report a result table. The full steps are in the
catalog's "How to review an M3 page" section:

1. Read the whole page, every tab, in a real browser (the site is JS-rendered).
2. List every component, measurement, behaviour, do and don't.
3. Match each to a catalog ID (F foundations, C components, P own composites).
4. matches: update the Reviewed date only. differs: update in place, same ID.
   missing: new row with the next ID. does not apply: note why.
   Official Flutter/Google widgets first; hand-built only when none exists.
5. Tests, analyze, format, playground at the smallest width in light and dark.
6. Update the rules doc, the catalog row and the playground section.
7. Rebuild the playground, commit with the issue reference, push.
8. Report a table: ID, item, result, one line why. Mark assumptions.
