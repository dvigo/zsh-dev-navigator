# zsh-dev-navigator

[![Tests](https://github.com/dvigo/zsh-dev-navigator/actions/workflows/test.yml/badge.svg)](https://github.com/dvigo/zsh-dev-navigator/actions/workflows/test.yml)
[![Release](https://img.shields.io/github/v/release/dvigo/zsh-dev-navigator?sort=semver)](https://github.com/dvigo/zsh-dev-navigator/releases)
[![License: GPL v3](https://img.shields.io/github/license/dvigo/zsh-dev-navigator)](LICENSE)
[![Zsh](https://img.shields.io/badge/shell-zsh-89e051)](https://www.zsh.org/)
[![GitHub stars](https://img.shields.io/github/stars/dvigo/zsh-dev-navigator?style=social)](https://github.com/dvigo/zsh-dev-navigator/stargazers)

A minimal, zero-overhead **Zsh plugin** to jump into your development directories, open projects in your editor, scaffold new projects with Git or templates, and safely run scripts — all with **recursive autocompletion** and **fzf live previews**.

[Why `dev`?](#-why-zsh-dev-navigator) · [Quick Start](#-quick-start) · [Use Cases & Examples](#-real-world-use-cases--examples) · [Installation](#-installation) · [Configuration](#%EF%B8%8F-configuration) · [Usage](#%EF%B8%8F-usage) · [Testing](#-testing)

<p align="center">
  <img src="assets/demo.gif" alt="zsh-dev-navigator demo" width="820" />
</p>

---

## 💡 Why zsh-dev-navigator?

Instead of chaining `cd ~/dev/...`, `mkdir -p`, `git init`, and `code .` dozens of times a day, `dev` turns your entire workspace into one fast, autocompleted command:

| Workflow | Without `zsh-dev-navigator` | With `zsh-dev-navigator` |
| --- | --- | --- |
| Jump to a project | `cd ~/dev/backend/api-server` | `dev api` (or `dev backend/api<TAB>`) |
| Open project in editor & cd | `code ~/dev/app && cd ~/dev/app` | `dev -o app` |
| Scaffold + Git + editor | `mkdir -p ~/dev/app && cd ... && git init && code .` | `dev -cgo app` |
| Scaffold from a template | `cp -R ~/templates/node ~/dev/app && cd ...` | `dev -t node app` |
| Browse projects with preview | `ls ~/dev` + `cd ...` | `dev` (fuzzy search + Git/file preview) |

---

## ⚡ Quick Start

```bash
dev api-server
# → cd ~/dev/api-server
```

Open a project or file in your configured editor:

```bash
dev -o api-server
# → Opens ~/dev/api-server in your configured editor (default: $EDITOR or code)
```

Create a new project directory (with optional Git init, editor launch, or template):

```bash
dev -c new-project          # Create ~/dev/new-project and cd into it
dev -cg new-project         # Create, initialize git, and cd into it
dev -co new-project         # Combined flags: create and open in editor
dev -t node new-project     # Create from ~/.config/zsh-dev-navigator/templates/node
```

Execute a file (with confirmation and safe argument forwarding):

```bash
dev deploy.sh -c prod --verbose
# → Flags after the filename are passed directly to deploy.sh

dev test.sh
# → Prompts for confirmation, then optionally asks for arguments interactively
```

List projects and aliases, open configuration, or view help:

```bash
dev -l          # List projects/files and configured aliases
dev --config    # Open ~/.config/zsh-dev-navigator/config in your editor
dev --help      # Show full usage information
```

---

## 🚀 Real-World Use Cases & Examples

### 1. Managing Multiple Workspaces (Personal + Work + Dotfiles)

Keep personal repos in `~/dev`, company repos in `~/work`, and dotfiles in `~/.dotfiles` — all reachable from one command:

```ini
# ~/.config/zsh-dev-navigator/config
dev_directory = ~/dev:~/work
editor = cursor
alias.api = backend/payments-api
alias.web = frontend/dashboard
alias.dots = ~/.dotfiles
```

```bash
# Jump across workspaces without remembering which root folder a repo lives in
dev company-billing          # → cd ~/work/company-billing
dev side-project             # → cd ~/dev/side-project

# Jump directly to deep folders or dotfiles using aliases
dev api                      # → cd ~/dev/backend/payments-api
dev api/src/routes           # → cd ~/dev/backend/payments-api/src/routes
dev -o dots                  # → Opens ~/.dotfiles in Cursor & cd ~/.dotfiles

# See everything available at a glance
dev -l
# company-billing
# side-project
# ...
# Aliases:
#   api -> backend/payments-api
#   dots -> ~/.dotfiles
#   web -> frontend/dashboard
```

---

### 2. Spinning Up a New Project in 1 Second (Templates + Git + Editor)

Save starter boilerplate once in `~/.config/zsh-dev-navigator/templates/`:

```text
~/.config/zsh-dev-navigator/templates/
├── node/
│   ├── .gitignore
│   ├── package.json
│   └── src/index.ts
└── python/
    ├── .gitignore
    └── pyproject.toml
```

Then scaffold, initialize Git, open in your editor, and `cd` into the new repo in one command:

```bash
dev -t node -go billing-worker
# Creating new project directory: ~/dev/billing-worker
# Applied template 'node' to ~/dev/billing-worker
# Initializing git repository...
# Initialized empty Git repository in ~/dev/billing-worker/.git/
# Opened in cursor: ~/dev/billing-worker
# → pwd is now ~/dev/billing-worker
```

---

### 3. Visual Project Exploration with `fzf` Live Preview

Run `dev` with no arguments to browse your workspace interactively with live Git branch info, folder contents, or file previews (`bat` / `head`):

```text
╭──────────────────────────────────────────┬──────────────────────────────────────────╮
│ Select project: api                      │ git: feat/oauth-refresh                  │
│ Enter: select | ESC: root | Ctrl-C: quit │ ---                                      │
│ > api-server                             │ drwxr-xr-x  src/                         │
│   api-gateway                            │ drwxr-xr-x  tests/                       │
│   api-docs                               │ -rw-r--r--  package.json                 │
│                                          │ -rw-r--r--  README.md                    │
╰──────────────────────────────────────────┴──────────────────────────────────────────╯
```

- Press **Enter** to jump into `api-server` (or pair with `dev -o` to pick a project with `fzf` and open it directly in your editor!).
- Press **ESC** to jump straight to your root `~/dev` folder.
- Press **Ctrl-C** to abort and stay in your current directory.

---

### 4. Running Automation & Deployment Scripts Safely from Anywhere

Keep frequently used helper scripts in `~/dev` (or `~/dev/scripts/`) and execute them from anywhere with confirmation and safe argument forwarding:

```bash
# Pass flags directly to your script (even -c or -o after the filename)
dev scripts/deploy.sh -c staging --dry-run
# Target is a file: ~/dev/scripts/deploy.sh
# With arguments: -c staging --dry-run
# Do you want to execute this file? [y/N]: y
# → Runs ~/dev/scripts/deploy.sh -c staging --dry-run

# Or enter quoted arguments interactively (safely tokenized without eval)
dev scripts/release.sh
# Target is a file: ~/dev/scripts/release.sh
# Do you want to execute this file? [y/N]: y
# Enter arguments (or press Enter for none): --tag v2.1.0 -m "Fix login bug"
# Executing with arguments: --tag v2.1.0 -m Fix login bug

# Forgot chmod +x on a new script? dev detects it and offers to fix it:
dev scripts/migrate.sh
# Target is a file: ~/dev/scripts/migrate.sh
# Do you want to execute this file? [y/N]: y
# Error: File is not executable: ~/dev/scripts/migrate.sh
# Do you want to make it executable (chmod +x) and run it? [y/N]: y
```

---

### 5. Instant File & Note Creation Without Manual `mkdir`

Need to jot down a scratch config, script, or note inside a nested path that doesn't exist yet?

```bash
dev -o scratch/docker/compose.yaml
# File does not exist: ~/dev/scratch/docker/compose.yaml
# Do you want to create this file? [y/N]: y
# Created and opened file in cursor: ~/dev/scratch/docker/compose.yaml
# → Automatically created ~/dev/scratch/docker/, touched compose.yaml, opened it, and cd'd there
```

---

### 6. One-Off Editor or Workspace Overrides

Temporarily switch editors or browse another folder without touching your config file:

```bash
# Open a quick config in Neovim instead of your default GUI editor
ZSH_DEV_NAV_EDITOR="nvim" dev -o api-server/config.yaml

# Open VS Code in a brand new window for a specific session
ZSH_DEV_NAV_EDITOR="code --new-window" dev -o frontend-app

# Browse open-source checkouts in ~/oss using the fzf picker
ZSH_DEV_NAV_DIR=~/oss dev
```

---

## ✨ Features

- ⚡ **Fast pure-Zsh startup** — zero subprocesses during plugin initialization and clean private variable namespacing.
- 📁 **True recursive autocompletion** for subfolders, aliases, and templates via Zsh `_files`.
- 🔍 **Enhanced `fzf` integration** with live directory/file previews (including Git branch) and distinct `ESC` (root folder) vs `Ctrl-C` (cancel) handling, plus a fallback mode without `fzf`.
- 🧭 **Multiple base directories** — search across colon-separated folders (e.g., `~/dev:~/work`).
- 🔖 **Project aliases** — define shortcuts like `alias.api = backend/api-server` or `alias.dots = ~/.dotfiles`.
- 🧩 **Project templates** — scaffold new directories from reusable templates with `-t <name>`.
- 🆕 **Directory & Git creation** — create folders with `-c`, initialize Git with `-g`/`-cg` (or `auto_git_init = true`), and combine short flags (`-co`, `-cgo`).
- 📄 **Safe file handling** — confirmation prompts, executable (`+x`) check, safe argument parsing without `eval`, and automatic parent directory creation.
- ⚙️ **XDG configuration & env overrides** — keeps user settings in `~/.config/zsh-dev-navigator/config` so plugin updates never cause Git conflicts.

---

## 📦 Installation

### Oh My Zsh

1. Clone into your Oh My Zsh custom plugins folder:

   ```bash
   git clone https://github.com/dvigo/zsh-dev-navigator.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-dev-navigator
   ```

2. Add `zsh-dev-navigator` to `plugins` in `~/.zshrc`:

   ```zsh
   plugins=(... zsh-dev-navigator)
   ```

3. Reload Zsh:

   ```zsh
   source ~/.zshrc
   ```

### Antidote

Add to your `~/.zsh_plugins.txt`:

```text
dvigo/zsh-dev-navigator
```

### Zinit

Add to your `~/.zshrc`:

```zsh
zinit light dvigo/zsh-dev-navigator
```

### Zplug

Add to your `~/.zshrc`:

```zsh
zplug "dvigo/zsh-dev-navigator"
```

### Sheldon

Add to your `~/.config/sheldon/plugins.toml`:

```toml
[plugins.zsh-dev-navigator]
github = "dvigo/zsh-dev-navigator"
```

### Zap

Add to your `~/.zshrc`:

```zsh
plug "dvigo/zsh-dev-navigator"
```

### Manual

Clone anywhere and source the plugin in `~/.zshrc`:

```zsh
git clone https://github.com/dvigo/zsh-dev-navigator.git ~/.zsh/zsh-dev-navigator
source ~/.zsh/zsh-dev-navigator/zsh-dev-navigator.plugin.zsh
```

---

## ⚙️ Configuration

Run `dev --config` to automatically create and open `~/.config/zsh-dev-navigator/config` from [config.example](config.example), or copy it manually:

```bash
mkdir -p ~/.config/zsh-dev-navigator
cp /path/to/zsh-dev-navigator/config.example ~/.config/zsh-dev-navigator/config
```

Changes to the config file take effect immediately on the next `dev` invocation — no shell reload needed.

### Configuration Resolution Order

1. `ZSH_DEV_NAV_CONFIG` environment variable (if set)
2. `${XDG_CONFIG_HOME:-$HOME/.config}/zsh-dev-navigator/config`
3. Legacy `$PLUGIN_DIR/config` (kept for backward compatibility)
4. Built-in defaults (`~/dev`, `${EDITOR:-code}`, `auto_git_init = false`)

### Example Configuration

```ini
# Single directory or colon-separated list of directories
# First directory is the primary folder used for creation and root navigation
dev_directory = ~/dev:~/work

# Default editor (supports arguments and full paths)
editor = code --new-window

# Automatically run `git init` when creating directories with -c
auto_git_init = false

# Directory containing reusable templates for -t / --template
templates_dir = ~/.config/zsh-dev-navigator/templates

# Project aliases (relative to dev_directory, or absolute / ~ paths)
alias.api = backend/api-server
alias.dots = ~/.dotfiles
```

### Environment Variable Overrides

You can override any setting per command or in `~/.zshrc`:

| Variable | Description |
| --- | --- |
| `ZSH_DEV_NAV_CONFIG` | Path to a custom config file |
| `ZSH_DEV_NAV_DIR` | Override `dev_directory` (colon-separated) |
| `ZSH_DEV_NAV_EDITOR` | Override `editor` |
| `ZSH_DEV_NAV_AUTO_GIT_INIT` | Override `auto_git_init` (`true` / `false`) |
| `ZSH_DEV_NAV_TEMPLATES_DIR` | Override `templates_dir` |

---

## 🖊️ Usage

```text
Usage: dev [options] [project|file|alias] [file-args...]

Options:
  -o, --open               Open project or file in the configured editor
  -c, --create             Create directory if it does not exist
  -g, --git, -cg,          Create directory and initialize a git repository
      --create-git
  -t, --template <name>    Copy template from templates_dir into new directory
  -l, --list               List available projects, files, and aliases
      --config             Open user configuration file in the configured editor
  -h, --help               Show this help message
  --                       End of options (pass remaining args as target/args)
```

### Navigation & Aliases

```bash
dev dashboard-ui          # cd ~/dev/dashboard-ui
dev api-server/routes     # cd ~/dev/api-server/routes
dev api                   # Jump to configured alias (e.g. backend/api-server)
dev api/src               # Jump to a subfolder inside an alias
dev                       # Interactive selector (fzf or fallback)
```

### Creating Projects & Templates

```bash
dev -c new-project                # Create directory and cd into it
dev -cg new-git-project           # Create directory, run git init, and cd
dev -co new-app                   # Create directory and open in editor
dev -cgo new-git-app              # Create, git init, and open in editor
dev -t node my-service            # Copy templates_dir/node into ~/dev/my-service
dev -t node -go my-service        # Template + git init + open in editor
```

To create a template, place any starter files (including dotfiles like `.gitignore`) inside a subfolder of `~/.config/zsh-dev-navigator/templates/`, e.g.:

```text
~/.config/zsh-dev-navigator/templates/
├── node/
│   ├── .gitignore
│   └── package.json
└── python/
    └── pyproject.toml
```

---

## 📄 File Handling

### Executing Files

When targeting an existing file without `-o`, `dev` asks for confirmation before running it:

```bash
dev deploy.sh --env production -c fast
# → Target is a file: ~/dev/deploy.sh
# → With arguments: --env production -c fast
# → Do you want to execute this file? [y/N]: y
```

- All flags appearing **after** the filename are forwarded directly to the script (even `-c` or `-o`).
- If no arguments are given on the command line, `dev` prompts for them interactively and tokenizes quoted arguments safely using Zsh native splitting (no `eval`).
- If the file lacks execute permissions (`+x`), `dev` warns you and offers to run `chmod +x` before executing.

### Opening & Creating Files

```bash
dev -o config.json                  # Open existing file in editor and cd to its folder
dev -o src/components/Header.jsx    # Offer to create missing parent dirs + file and open
dev new-script.sh                   # Detected as file by extension; offers to create and open
```

### Restrictions

- Creation flags (`-c`, `-g`, `-cg`, `-t`) cannot be used on existing files.
- `fzf` and autocompletion automatically show only directories when creation flags are active.

---

## 📌 Autocompletion

Press `<TAB>` after `dev` to recursively complete subdirectories, files, aliases, and templates:

```bash
dev fr<TAB>          # Projects and aliases
dev api/<TAB>        # Recursive subfolders inside ~/dev/api/
dev -c <TAB>         # Directories only
dev -t <TAB>         # Available templates
dev script.sh <TAB>  # Standard argument/file completion
```

---

## 🔍 Fuzzy Finder Integration (`fzf`)

When running `dev` with no arguments:

- **With `fzf`**: Opens an interactive fuzzy picker with a live preview pane (shows Git branch + `ls -la` for folders, or `bat`/`head` for files).
  - **Enter**: Navigate to the selected item.
  - **ESC**: Navigate to your primary dev root directory.
  - **Ctrl-C**: Cancel without changing directory.
- **Without `fzf`**: Lists available items and prompts for a name (or Enter for the root dev directory).

---

## 🧪 Testing

Run the isolated test suite (does not modify repo files or launch real editors):

```bash
./quick_test.sh
```

See [TESTING.md](TESTING.md) for details.

---

## 🔧 Roadmap

- [x] Add flag to create new project directories.
- [x] Add flag to open projects directly in editors.
- [x] Add support for multiple editors (including custom commands with flags).
- [x] Add fuzzy search with `fzf` integration and live previews.
- [x] Add XDG configuration file system and environment variable overrides.
- [x] Add aliases / shortcuts per project.
- [x] Add project templates for new directory creation.
- [x] Add support for multiple base directories.
- [x] Add CI workflow with GitHub Actions.

---

## 🤝 Contributing & Changelog

- See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on submitting issues and pull requests.
- See [CHANGELOG.md](CHANGELOG.md) for release history.

---

## 📜 License

GNU General Public License v3.0 — See [LICENSE](LICENSE) for details.
