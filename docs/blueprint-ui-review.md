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
