# Blueprint UI review branch — Mazraa Agent

## Scope

This branch contains a **design-only Flutter workspace**, separate from the existing app entrypoint.
It is intentionally not a production replacement. The existing main.dart, API repository,
business logic, tests and deployment workflow are not modified.

Open the visual workspace:
```sh
flutter pub get
flutter run -t lib/main_blueprint.dart
```

For a local Android design-review APK (only when the review begins):
```sh
flutter build apk --debug -t lib/main_blueprint.dart
```

The first launch shows three onboarding pages. The sign-in fields and actual authentication
are disabled in the design preview to avoid collecting real credentials. Use the clearly
labeled **Preview interfaces** button to open the eligibility screen and workspace.
No live data or mutations, no fabricated balances or transactions, no automatic permission grants.

## Implemented structure

- `lib/blueprint/catalog.dart`: 91 screen/route specifications; IDs align with the agreed blueprint.
- `lib/blueprint/overlays.dart`: 74 bottom-sheet specifications and 36 confirmation labels.
- `lib/blueprint/inputs.dart`: reusable local text, numeric, date, time and password controls.
- `lib/main_blueprint.dart`: onboarding, sign-in preview, eligibility, five independent tab stacks,
  theme/locale preferences, workspace, section dashboards, list/detail/form/report/chat/calendar
  layouts, dedicated point of sale and checkout, inventory, auction and clinical layouts,
  multi-step auction/prescription/examination editors, and modal presentation.

## Static checks

Catalog checked for 91 unique route IDs; all navigation links reference existing IDs; all
74 sheet IDs are associated with screens. D01 is used for leaving locally edited forms.
These checks do not prove compilation, visual fidelity, widget behavior or API coverage.

## Outstanding before declaring design complete

- Per-screen bespoke UI review against the Master Blueprint, especially specialized forms,
  read-only/required fields, actual item grids and populated states, action conditions, and
  business-specific sheets/confirmation summaries. Most less common screens currently use
  shared templates rather than individually reviewed final layouts.
- Full English translation of field labels and modal content, accessibility and small-device
  layout verification; RTL/LTR and theme settings exist but were not device-tested.
- Camera/media selection, actual barcode decoding, charts with real datasets and secure
  attachments are intentionally not activated during design-only preview.
- Unsaved system-back behavior, nested context and deep links need visual/runtime verification.
- No Flutter compilation, emulator launch, widget test or live API test has been performed here.
- Keep financial and clinical mutations disabled until contract binding, permissions and
  the agreed end-to-end test stage; preserve the existing application on main.

Do not merge as a production release or treat all routes as feature-complete. This branch is
the first concrete implementation toward the new architecture and visual review.


## Second design pass — 2026-12-10

The new files `lib/blueprint/route_layouts.dart`, `route_workspace.dart` and
`sheet_fields.dart` specialize the original preview without altering the production
entrypoint or repository.

- 68 distinct route layout specifications are integrated in the preview entrypoint.
  The remaining 23 routes use their existing startup, onboarding, login, recovery,
  dashboard, settings, media/scanner, POS, checkout, inventory, auction, wizard,
  conversation and calendar implementations. This is structural coverage, not 91
  individually approved visual designs.
- Task-specific groups distinguish read-only facts, local editable fields, selection
  sheets, tables, status tabs, process timelines, monetary totals and linked records.
  Transfer, procurement, stock count, return, invoice, cash shift, pickup, proposal,
  clinical record, prescription, field visit and campaign routes now have specific
  layouts rather than presenting a single undifferentiated form.
- Dashboards are grouped by work responsibilities, including a financial workspace;
  their tiles are widgets, not screenshots.
- Bottom sheets distinguish record searches, read-only facts, locally editable fields,
  radio/choice inputs and media-source choices. Searches cannot invent an actual record
  or selection while no data is loaded. Password-change preview does not collect
  passwords. Media-source preview does not request device permissions.
- System back requests confirmation when leaving preview forms/wizards; confirmation
  summaries omit password and selected code fields. Wizard confirmation is only offered
  at the review stage.
- Data tables, indicators and timelines intentionally show unloaded states rather than
  fabricated invoices, animals, balances, bids, prescriptions or activities. Stage
  timelines list possible stages, not claimed current statuses.

Static inspection: 91 unique catalog IDs; 68 unique specialized layout IDs; every
action/route/sheet identifier referenced by the 68 layout specs exists in the catalog
or overlays. This does not demonstrate compilability, device behavior, or completeness
of each process. No Flutter build, emulator, widget tests or API requests were run.

Remaining work: polish each screen with populated authorized data states and dedicated
components where appropriate; complete field and modal translation; design review of
charts, imagery/brand assets, long labels, keyboard and accessibility; verify navigation
and UI in the agreed joint test phase. Production integration and mutations remain
disabled. Do not merge or call this a production release.


## Third pass — identity, artwork and localization

- The preview now uses the official `Brand.theme` tokens (forest #155A37, orange
  #C76532, ivory #FCFAF2, mint #83C99E and the existing dark theme), Cairo, and
  the existing Mazraa logo. Backgrounds and layout are actual Flutter widgets.
- `lib/blueprint/brand_art.dart` adds direction-aware botanical canvas and artwork
  widgets for onboarding, sign-in, the home/branch/auction/clinic dashboards and
  the auction detail. Existing branded assets are reused where suitable.
- `assets/images/agent_auction.webp` is a newly generated transparent artwork,
  not a screenshot or a hand-coded illustration. The committed 256-pixel-wide
  optimized preview is 6,430 bytes; its Git blob SHA was checked against the local
  image before committing. The larger source artwork was not transferred to GitHub;
  a higher-resolution optimized version still needs to replace this preview before
  final high-DPI visual acceptance.
- `lib/blueprint/insight_carousel.dart` defines eight insight panels with period
  selection and routes to details. Chart scaffolds are real widgets and do not
  display invented values. Actual populated charts need authorized data binding.
- `lib/blueprint/locale_labels.dart` contains 942 Arabic/English caption entries.
  The shared semantic layout, sheets, fields, confirmation labels and record
  facts use the dictionary. This is not proof of complete runtime localization:
  hardcoded text, long captions, RTL/LTR layout and accessibility need device review.
- Static delimiter inspection of the seven modified/new Dart implementation files
  found no unbalanced brackets. This is not Dart analysis, compilation or testing.
  No APK was built and no API calls or production transactions were executed.

The production entrypoint, server, existing assets and default branch remain
unchanged. The visual preview is still an implementation in progress, not a
claim that every screen or every populated state is final.
