# Design verification status — plan v1
Scope: 110 design references, not 110 separate routes. Status is implementation coverage only; all visual acceptance is pending comparison with original mockups. The generated image files are not stored in this branch as pixel-diff baselines.

| Plan IDs | Implementation / verification status |
|---|---|
| 01–02, 05–07, 09–10 | Rebuilt auth, workspace, notification and scope UI; existing authentication/navigation test; fixture captures for home and notifications. |
| 03–04, 08 | Administrator-assisted recovery only; eligibility page rebuilt. Self-service recovery/verification still depends on supported API. |
| 11–20 | New branch/inventory/request/transfer lists and details; hold, count, dispatch and receipt editors retain shared controls; need full transaction tests. |
| 21–30 | Rebuilt cashier/cart/checkout, document lists and receipt, procurement details; repeated-tap test; batch-selection and returns/refund interactions require separate verification. |
| 31–40 | New cash/shift/settlement/pickup/proposal details and lists. Specialized pickup point management, financial statements and attachments remain incomplete or existing. |
| 41–50 | Existing authorized review and policy controls; new insights-based reports hub. Detailed report interactions and approvals need separate verification. |
| 51–60 | New auction list, review/publish and winner detail; existing wizard, bid/QR and media controls still retained. |
| 61–70 | New consultation, animal record, shared AI history; chat/attachments/notes remain existing specialized controls. |
| 71–80 | New prescription/task detail and lists; prescription editor, dispensing, calendar and visit start still existing. |
| 81–90 | New visits selection, campaign report and reconciliation UI; vaccination and temperature forms use shared controls; maps/calendar need visual checks. |
| 91–100 | New account root and professional profile; settings, sessions and support still partially existing. |
| 101–110 | Theme/RTL/LTR, validation, pagination and retry mechanisms exist; every individual error state needs a fixture and visual acceptance. |

## Verification gates
1. Build and existing functional widget tests (no production transactions).
2. Capture actual Flutter fixture screens at 1440×3088 in Arabic/light and English/dark; see CI artifact.
3. Compare each capture to the corresponding original reference, including sheets, errors and scrolling. Do not declare visual parity until performed.
4. Run authorized end-to-end staging workflows and permissions tests before release. Do not use live financial or clinical writes as test data.

## First reference-driven revision
Original home, cashier, cart and synchronization image files were recovered from the prior design session. This revision uses their visible shared header hierarchy, compact three-column cashier grid at wider phone widths, selected quantity badges, summary of real cart quantities and estimated total, and confirmation before clearing the cart. The original mockup sample counts, prices, product images, names and unsupported favorite/category controls are not hardcoded. The synchronization screen remains pending detailed visual revision. This is source-level alignment only, not a rendered pixel comparison or acceptance result.

## Second reference-driven revision
The previous CI run passed (49398251670), with 52 synthetic images. Inspection found the Flutter test engine rendered text/icons as glyph boxes. This revision explicitly loads the shipped fonts in the capture harness, adds non-production notification and catalog fixtures and cart/sync captures, and aligns the insight tabs and sync summary without inventing server metrics. Screenshot fidelity and new layout are pending CI verification. The live account capture was skipped because secrets were incomplete.

## Third reference-driven revision
Run 49400432811 passed all five functional tests and two visual modes. The downloaded archive contains 58 PNGs, all 1440×3088. Visual inspection confirms actual text and icon glyphs are rendered. The next source revision compacts the home/scope/follow-up cards, prioritizes authorized branch-scoped insight categories before actions, and tightens notification rows. No server contract changes. Visual acceptance remains pending a new capture and direct comparison; actual account capture remains unconfigured.
