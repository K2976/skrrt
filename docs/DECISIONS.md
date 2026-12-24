# Decisions

## Bundle ID is io.github.k2976.Skrrt
- **What:** the app's ID starts with `io.github`. The extension and probes will add to it.
- **Why:** it is the usual form for a project hosted on GitHub, and it is hard to change after release.
- **Other option:** a domain name of our own.

## Minimum macOS is set once, for the whole project
- **What:** `MACOSX_DEPLOYMENT_TARGET` is 13.0 at project level, not per target.
- **Why:** every new target gets it by itself, so no target can be forgotten.
- **Other option:** set it in each target.
