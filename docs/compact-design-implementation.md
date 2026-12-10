# Compact connected redesign — phase 1
Target: redesign/blueprint-ui-v1. Based on the 110-image plan, not a claim of pixel-perfect matching.
Implemented: shared green/honey/clinical palette, white 16dp cards, compact image-free operational headings, connected login and language/appearance sheet, five connected navigation roots, permission-filtered grouped workspaces, branch live insight carousel, POS grid/list toggle with lazy server pagination, notification unread filter.
The existing Cairo font is retained because IBM Plex Sans Arabic and Inter are not bundled. Real grant, price, currency and permission data remain authoritative; no sample records or credentials added.
Remaining: independent design verification for 01–27, password-recovery server support (existing administrator recovery retained), matching individual operation sheets/steppers, real source batch dispatch and review flows where missing, all later image groups. Existing server workflows have not been rewritten. No backend or main branch changes.
CI builds lib/main_connected.dart and runs connected_blueprint_test.dart; local Flutter/device verification not performed by this edit.

Follow-up: inventory workspace groups balances, item-level batches and movements; the grant picker displays actual granted capabilities read-only and commits the selection only after confirmation. Added a connected navigation test for grouped invoice/quotation tabs. These tests are pending CI execution.
