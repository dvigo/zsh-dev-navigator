# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0] - 2026-12-30

### Added
- **XDG configuration support** (`~/.config/zsh-dev-navigator/config`) with automatic creation via `dev --config` and environment variable overrides (`ZSH_DEV_NAV_CONFIG`, `ZSH_DEV_NAV_DIR`, `ZSH_DEV_NAV_EDITOR`, `ZSH_DEV_NAV_AUTO_GIT_INIT`, `ZSH_DEV_NAV_TEMPLATES_DIR`).
- **Project aliases** (`alias.<name> = <path>`) with subfolder navigation (`dev api/src`).
- **Project templates** (`-t <name>` / `--template <name>`) with dotfile copying from `templates_dir`.
- **Multiple base directories** via colon-separated `dev_directory` (e.g. `~/dev:~/work`).
- **True recursive autocompletion** powered by Zsh `_files`, plus alias, template, and script argument completion.
- **Enhanced `fzf` picker** with live directory/file preview (Git branch, `ls -la`, `bat`/`head`) and distinct `ESC` (root folder) vs `Ctrl-C` (cancel) behavior.
- **New CLI options**: `-h`/`--help`, `-l`/`--list`, `--config`, `-g`/`--git`, `--` option terminator, and combined short flags (`-co`, `-cgo`).
- **GitHub Actions CI** running syntax checks and the test suite on Ubuntu and macOS.
- Community documentation: `CHANGELOG.md`, `CONTRIBUTING.md`, issue forms, and PR template.

### Changed
- Replaced `config` tracked file with `config.example` and `.gitignore` to avoid Git conflicts on plugin updates (legacy `$PLUGIN_DIR/config` remains supported as fallback).
- Rewrote config parsing in pure Zsh (zero subprocesses at shell startup) and prefixed all internal globals with `_DEV_NAV_`.
- Upgraded `quick_test.sh` to 37 isolated, self-cleaning tests with mocked editor and `fzf`.
- Improved new-file creation flow to offer opening in the editor instead of executing an empty file.

### Security & Fixes
- Removed `eval` when parsing interactive script arguments; replaced with safe Zsh native tokenization (`${(Q@)${(z)user_args}}`).
- Fixed flag parsing so flags after a filename (e.g. `dev script.sh -c -o`) are forwarded to the script instead of being consumed by `dev`.
- Added execute permission (`+x`) check before running files with an optional `chmod +x` prompt.
- Fixed editor invocation when the configured editor includes arguments (e.g. `code --new-window`).
- Guarded `compdef` registration so the plugin loads cleanly even before `compinit`.

## [1.0.0]

### Added
- Initial stable release with `dev` directory navigation, `-o` editor opening, `-c` / `-cg` directory creation with Git init, file execution with confirmation and arguments, `fzf` selection, and Oh My Zsh support.
