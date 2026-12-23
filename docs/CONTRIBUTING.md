# Contributing to NovaPad Ultimate

1. Fork `lutakrsh-a11y/NovaPad` and create a feature branch.
2. Keep **zero unnecessary third-party runtime dependencies**.
3. Never introduce GPL-licensed code into this MIT-licensed repository.
4. Keep unavailable platform features honestly reported (`[UNAVAILABLE]`).
5. Run tests before opening a pull request:
   - `cargo test --workspace`
   - `swift test` (macOS with Xcode)
   - `./scripts/build.sh` (macOS)
