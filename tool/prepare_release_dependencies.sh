#!/usr/bin/env bash
# Flutter can generate a Java registration for integration_test even when
# Gradle excludes this development-only plugin from the release variant.
# Run in the disposable CI checkout, before resolving release dependencies.
set -euo pipefail
python3 - <<'PY'
from pathlib import Path
p = Path("pubspec.yaml")
text = p.read_text()
entry = "  integration_test:\n    sdk: flutter\n"
if entry in text:
    p.write_text(text.replace(entry, "", 1))
PY
flutter pub get
