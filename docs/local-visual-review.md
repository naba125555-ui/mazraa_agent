# Local visual reference review

The design plan contains 110 states, not 110 verified images. Earlier sessions contain multiple visual versions; use the recovered candidate images only for the matching state and confirm the intended version before approval.

The initial manifest maps five unambiguous screen families (home, notifications, branch, POS, sync) to Arabic fixture capture names. These references are not stored in the public repository. The cart and checkout should be paired separately once their exact reference state is selected.

Usage:
```sh
python3 tool/review_visual_pairs.py --references /path/to/reference-images --captures /path/to/extracted/screens --output build/visual-review
```

The tool generates a self-contained local HTML comparison and JSON report with dimensions, image hashes and missing-file status. It intentionally does not declare pixel parity, because mockup text, actual data, OS chrome and alternate reference versions may differ. Never commit or publish live account images or reports containing them. No server operations are performed.

The previous successful fixture run produced 52 images; font loading and extra states are currently under verification in run 49400432811. This tool does not trigger that workflow or cancel its ongoing tests.
