# Testing Guide for zsh-dev-navigator

## 🧪 Automated Test Suite

The [quick_test.sh](quick_test.sh) script runs an isolated, self-cleaning test suite covering all plugin features. It:

- Uses a temporary workspace (`mktemp -d`) cleaned up automatically via `trap ... EXIT INT TERM`.
- Points `ZSH_DEV_NAV_CONFIG` to a temporary config file so repository and user config files are never touched.
- Mocks the configured editor (`mock-editor`) and `fzf` so tests never launch real GUI editors and work identically in CI (macOS and Linux).

## 🚀 Quick Start

```bash
# Syntax check
zsh -n zsh-dev-navigator.plugin.zsh

# Run full test suite
./quick_test.sh
```

## 📋 Test Categories

### 1. Syntax, Loading & Namespace Hygiene
- `zsh -n` syntax validation
- Clean loading when `compdef` is not defined
- No generic global variables (`PLUGIN_DIR`, `DEV_BASE_DIR`, `EDITOR_CMD`, `AUTO_GIT_INIT`) leaked into the shell

### 2. Basic Navigation & Aliases
- Navigate to existing directories and nested subdirectories
- Navigate to directories with spaces in their names
- Navigate via relative and absolute project aliases (`alias.<name>`)
- Lookup across multiple colon-separated base directories (`ZSH_DEV_NAV_DIR`)

### 3. Interactive Selection (Fallback & Mock `fzf`)
- Fallback mode without `fzf` navigates to root directory on empty input
- `fzf` Enter selects and navigates to the chosen project
- `fzf` `ESC` navigates to the primary root dev directory
- `fzf` `Ctrl-C` cancels cleanly without changing directory

### 4. File Handling & Security
- File execution with confirmation (`y`) and cancellation (`n`)
- Flags (`-c`, `-o`, `--verbose`) after the filename are passed to the script, not consumed by `dev`
- Interactive argument input with quoted spaces
- Command injection prevention (verifies `$(...)` is passed literally, never `eval`'d)
- Non-executable file detection (`chmod +x` decline and approve flows)
- Opening existing files in editor (`-o`)
- Creating new files (including missing parent directories) with and without `-o`

### 5. Directory Creation, Git Init & Templates
- Directory creation with `-c`, Git init with `-cg`, and combined flags (`-co`)
- Automatic Git init via `ZSH_DEV_NAV_AUTO_GIT_INIT=true`
- Project template copying (`-t node`), including dotfiles (`.gitignore`)
- Missing template rejected without creating an empty directory
- Preventing `-c` and `-cg` from operating on existing files

### 6. CLI Flags, Detection & Editor Options
- `-h` / `--help` usage output
- `-l` / `--list` listing projects and aliases
- Unknown flags rejected with non-zero exit code
- Editor commands with flags (e.g., `mock-editor --new-window`)
- Smart file vs. directory detection by extension

## 🤖 Continuous Integration

GitHub Actions runs syntax validation and `./quick_test.sh` automatically on both `ubuntu-latest` and `macos-latest` for every push and pull request via [.github/workflows/test.yml](.github/workflows/test.yml).

## 📝 Adding New Tests

1. Add a test case inside the relevant `test_*` function in [quick_test.sh](quick_test.sh) (or create a new `test_*` function and invoke it at the bottom).
2. Use `print_test`, `print_success`, and `print_failure` for consistent reporting.
3. Keep all test fixtures inside `$TEST_ROOT` so cleanup remains automatic.
