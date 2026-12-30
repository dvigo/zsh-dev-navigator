# Contributing to zsh-dev-navigator

Thanks for considering contributing to **zsh-dev-navigator**! Contributions of all kinds — bug fixes, new features, documentation improvements, and test cases — are welcome.

## Development Setup

1. Fork and clone the repository:
   ```bash
   git clone https://github.com/<your-username>/zsh-dev-navigator.git
   cd zsh-dev-navigator
   ```
2. Source the plugin directly in a Zsh session to test interactively:
   ```zsh
   source ./zsh-dev-navigator.plugin.zsh
   ```

## Running Tests

Before opening a pull request, verify syntax and run the full test suite:

```bash
zsh -n zsh-dev-navigator.plugin.zsh
./quick_test.sh
```

The test suite runs in an isolated temporary directory, mocks the editor and `fzf`, and cleans up automatically — it will never touch your real projects or config files.

## Coding Guidelines

- Keep plugin initialization **pure Zsh** (avoid spawning external subprocesses at shell startup).
- Prefix internal functions with `_dev_nav_` and internal globals with `_DEV_NAV_` to avoid polluting the user's shell namespace.
- Never use `eval` on untrusted or user-provided input.
- Ensure compatibility with both **macOS (BSD utilities)** and **Linux (GNU utilities)** — CI tests both.
- Add or update test cases in [quick_test.sh](quick_test.sh) and documentation in [README.md](README.md) when changing behavior.

## Submitting a Pull Request

1. Create a focused branch (`feat/...`, `fix/...`, `docs/...`).
2. Keep commits clear and descriptive.
3. Open a pull request against `main` and fill in the PR template checklist.
