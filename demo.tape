# Charm VHS tape for recording the zsh-dev-navigator README demo GIF.
# Install VHS: https://github.com/charmbracelet/vhs (e.g. `brew install vhs`)
# Run from repo root: `vhs demo.tape`

Output assets/demo.gif

Require zsh
Require git

Set Shell "zsh"
Set FontSize 16
Set Width 1000
Set Height 580
Set Padding 24
Set WindowBar Colorful
Set Theme "TokyoNight"
Set TypingSpeed 45ms

# Set up an isolated demo workspace (hidden from recording)
Hide
Type "export DEMO_ROOT=$(mktemp -d /tmp/dev-nav-demo.XXXXXX)"
Enter
Type "mkdir -p $DEMO_ROOT/dev/backend/api-server $DEMO_ROOT/dev/frontend-app $DEMO_ROOT/templates/node $DEMO_ROOT/bin"
Enter
Type "printf '{\"name\": \"starter\", \"version\": \"1.0.0\"}\n' > $DEMO_ROOT/templates/node/package.json"
Enter
Type "printf 'node_modules/\n.env\n' > $DEMO_ROOT/templates/node/.gitignore"
Enter
Type "printf '#!/bin/sh\nexit 0\n' > $DEMO_ROOT/bin/code && chmod +x $DEMO_ROOT/bin/code"
Enter
Type "export PATH=$DEMO_ROOT/bin:$PATH"
Enter
Type "cat > $DEMO_ROOT/config << EOF"
Enter
Type "dev_directory = $DEMO_ROOT/dev"
Enter
Type "editor = code"
Enter
Type "templates_dir = $DEMO_ROOT/templates"
Enter
Type "alias.api = backend/api-server"
Enter
Type "EOF"
Enter
Type "export ZSH_DEV_NAV_CONFIG=$DEMO_ROOT/config"
Enter
Type "source ./zsh-dev-navigator.plugin.zsh"
Enter
Type "PROMPT='%F{green}❯%f %F{cyan}%1~%f '"
Enter
Type "cd $HOME && clear"
Enter
Sleep 500ms
Show

# 1. List projects and aliases
Type "dev -l"
Enter
Sleep 1.5s

# 2. Jump directly via alias
Type "dev api"
Enter
Sleep 1s

Type "pwd"
Enter
Sleep 1.2s

# 3. Scaffold a new project from template + git init + open in editor
Type "dev -t node -go billing-worker"
Enter
Sleep 2s

Type "ls -la"
Enter
Sleep 1.8s

# 4. Run interactive fzf picker (uncomment if fzf is installed)
# Type "dev"
# Enter
# Sleep 1s
# Type "front"
# Sleep 1s
# Enter
# Sleep 1.5s

# Clean up temporary workspace (hidden)
Hide
Type "rm -rf $DEMO_ROOT"
Enter
