# AGENTS.md

Instructions for coding agents working in `daichunghy/clickwarden`.

## Scope

macOS menu-bar safety tool that blocks software-posted clicks and key presses on risky English/Vietnamese UI actions while letting physical user input pass through.

## Platform & Honesty Boundaries

- Building and end-to-end testing require macOS (`macos-26` runner in CI).
- Do not claim on-device Apple Intelligence (`--ai`) has been tested with the real model unless verified on real hardware; document stand-in test coverage honestly.
- Keep Accessibility/event-tap handling minimal and avoid unsafe shell execution in build/packaging scripts.

## Setup, build and tests (macOS)

```bash
./build.sh
./package.sh
./scripts/e2e.sh
```

## Conventions

See `.github/workflows/build.yml` for the exact CI build, packaging, E2E, and release flow.
