#!/usr/bin/env zsh

# =============================================================================
# ZSH Dev Navigator - Comprehensive Test Suite
# =============================================================================
# Isolated, self-cleaning test suite (never mutates repo files or launches
# real editors).
#
# Usage: ./quick_test.sh
# =============================================================================

set -u

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Test counters
TESTS_PASSED=0
TESTS_FAILED=0
TOTAL_TESTS=0

SCRIPT_DIR="${0:A:h}"
PLUGIN_FILE="$SCRIPT_DIR/zsh-dev-navigator.plugin.zsh"

# Create isolated temporary workspace
TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/dev-nav-test.XXXXXX")"
TEST_DIR="$TEST_ROOT/dev"
TEST_WORK_DIR="$TEST_ROOT/work"
TEST_TEMPLATES_DIR="$TEST_ROOT/templates"
TEST_CONFIG="$TEST_ROOT/config"
TEST_MOCK_BIN="$TEST_ROOT/mock-bin"
EDITOR_LOG="$TEST_ROOT/editor.log"
ORIG_PATH="$PATH"

cleanup() {
    if [[ -n "${TEST_ROOT:-}" && -d "$TEST_ROOT" ]]; then
        rm -rf -- "$TEST_ROOT"
    fi
}
trap cleanup EXIT INT TERM

# =============================================================================
# Helper Functions
# =============================================================================

print_header() {
    print -P "\n${BLUE}=== $1 ===${NC}"
}

print_test() {
    print -P "${YELLOW}Testing: $1${NC}"
    ((TOTAL_TESTS++))
}

print_success() {
    print -P "${GREEN}✓ PASS: $1${NC}"
    ((TESTS_PASSED++))
}

print_failure() {
    print -P "${RED}✗ FAIL: $1${NC}"
    ((TESTS_FAILED++))
}

print_info() {
    print -P "${BLUE}ℹ INFO: $1${NC}"
}

reset_editor_log() {
    : > "$EDITOR_LOG"
}

write_default_config() {
    cat > "$TEST_CONFIG" << EOF
dev_directory = $TEST_DIR
editor = $TEST_MOCK_BIN/mock-editor
auto_git_init = false
templates_dir = $TEST_TEMPLATES_DIR
alias.nest = nested-project/subdir
alias.abs = $TEST_WORK_DIR/work-app
EOF
}

# =============================================================================
# Environment Setup
# =============================================================================

if [[ ! -f "$PLUGIN_FILE" ]]; then
    print -P "${RED}Error: Plugin file not found at $PLUGIN_FILE${NC}"
    exit 1
fi

mkdir -p "$TEST_DIR/existing-project" \
         "$TEST_DIR/nested-project/subdir" \
         "$TEST_DIR/space project" \
         "$TEST_WORK_DIR/work-app" \
         "$TEST_TEMPLATES_DIR/node" \
         "$TEST_MOCK_BIN"

# Template files (including a dotfile)
cat > "$TEST_TEMPLATES_DIR/node/package.json" << 'EOF'
{"name": "template-app", "version": "0.1.0"}
EOF
cat > "$TEST_TEMPLATES_DIR/node/.gitignore" << 'EOF'
node_modules/
EOF

# Mock editor that logs invocations instead of opening a GUI window
cat > "$TEST_MOCK_BIN/mock-editor" << EOF
#!/bin/sh
printf '%s\n' "\$*" >> "$EDITOR_LOG"
EOF
chmod +x "$TEST_MOCK_BIN/mock-editor"

# Executable test scripts
cat > "$TEST_DIR/test-script.sh" << 'EOF'
#!/bin/sh
echo "Test script executed successfully!"
echo "Current directory: $(pwd)"
EOF
chmod +x "$TEST_DIR/test-script.sh"

cat > "$TEST_DIR/test-args.sh" << 'EOF'
#!/bin/sh
echo "Script executed with arguments"
echo "Total arguments: $#"
for arg in "$@"; do
    echo "Arg: $arg"
done
EOF
chmod +x "$TEST_DIR/test-args.sh"

# Non-executable script
cat > "$TEST_DIR/non-exec.sh" << 'EOF'
#!/bin/sh
echo "Non-exec script ran!"
EOF
chmod -x "$TEST_DIR/non-exec.sh"

# Regular files
cat > "$TEST_DIR/config.json" << 'EOF'
{"name": "test-config", "version": "1.0.0"}
EOF

cat > "$TEST_DIR/README.md" << 'EOF'
# Test Project
EOF

write_default_config
export ZSH_DEV_NAV_CONFIG="$TEST_CONFIG"

# =============================================================================
# Test Suites
# =============================================================================

test_syntax_and_loading() {
    print_header "Syntax, Loading & Namespace Hygiene"

    print_test "Zsh syntax check (zsh -n)"
    if zsh -n "$PLUGIN_FILE"; then
        print_success "Plugin passes zsh -n syntax check"
    else
        print_failure "Plugin has syntax errors"
    fi

    print_test "Plugin loads cleanly without compdef defined"
    if zsh -fc "source '$PLUGIN_FILE' && typeset -f dev >/dev/null"; then
        print_success "Plugin loads cleanly when compdef is unavailable"
    else
        print_failure "Plugin failed to load without compdef"
    fi

    # Load into current test shell
    source "$PLUGIN_FILE"

    print_test "Global namespace cleanliness (no generic vars leaked)"
    if [[ -z "${PLUGIN_DIR:-}" && -z "${DEV_BASE_DIR:-}" && -z "${EDITOR_CMD:-}" && -z "${AUTO_GIT_INIT:-}" ]]; then
        print_success "No generic global variables leaked"
    else
        print_failure "Leaked generic global variables into shell environment"
    fi
}

test_basic_navigation() {
    print_header "Basic Navigation & Aliases"

    print_test "Navigate to existing directory"
    cd /tmp
    if dev existing-project 2>/dev/null && [[ "$(pwd -P)" == "$(cd "$TEST_DIR/existing-project" && pwd -P)" ]]; then
        print_success "Directory navigation works"
    else
        print_failure "Directory navigation failed (pwd=$(pwd))"
    fi

    print_test "Navigate to nested directory"
    cd /tmp
    if dev nested-project/subdir 2>/dev/null && [[ "$(pwd -P)" == "$(cd "$TEST_DIR/nested-project/subdir" && pwd -P)" ]]; then
        print_success "Nested directory navigation works"
    else
        print_failure "Nested directory navigation failed"
    fi

    print_test "Navigate to directory with spaces in name"
    cd /tmp
    if dev "space project" 2>/dev/null && [[ "$(pwd -P)" == "$(cd "$TEST_DIR/space project" && pwd -P)" ]]; then
        print_success "Directory with spaces works"
    else
        print_failure "Directory with spaces failed"
    fi

    print_test "Navigate via relative alias"
    cd /tmp
    if dev nest 2>/dev/null && [[ "$(pwd -P)" == "$(cd "$TEST_DIR/nested-project/subdir" && pwd -P)" ]]; then
        print_success "Relative alias navigation works"
    else
        print_failure "Relative alias navigation failed"
    fi

    print_test "Navigate via absolute alias"
    cd /tmp
    if dev abs 2>/dev/null && [[ "$(pwd -P)" == "$(cd "$TEST_WORK_DIR/work-app" && pwd -P)" ]]; then
        print_success "Absolute alias navigation works"
    else
        print_failure "Absolute alias navigation failed"
    fi

    print_test "Navigate across multiple colon-separated base directories"
    cd /tmp
    if ZSH_DEV_NAV_DIR="$TEST_DIR:$TEST_WORK_DIR" dev work-app 2>/dev/null && \
       [[ "$(pwd -P)" == "$(cd "$TEST_WORK_DIR/work-app" && pwd -P)" ]]; then
        print_success "Multiple base directories lookup works"
    else
        print_failure "Multiple base directories lookup failed"
    fi
}

test_interactive_and_fzf() {
    print_header "Interactive Selection (Fallback & Mock fzf)"

    # Ensure fzf is not in PATH for fallback test
    local no_fzf_path="/usr/bin:/bin"

    print_test "Fallback mode navigates to root directory on empty input"
    cd /tmp
    if PATH="$no_fzf_path" dev <<< "" >/dev/null 2>&1 && \
       [[ "$(pwd -P)" == "$(cd "$TEST_DIR" && pwd -P)" ]]; then
        print_success "Fallback root directory navigation works"
    else
        print_failure "Fallback root directory navigation failed"
    fi

    print_test "Mock fzf: Enter selects item"
    cat > "$TEST_MOCK_BIN/fzf" << 'EOF'
#!/bin/sh
printf '\nexisting-project\n'
exit 0
EOF
    chmod +x "$TEST_MOCK_BIN/fzf"
    cd /tmp
    if PATH="$TEST_MOCK_BIN:$ORIG_PATH" dev >/dev/null 2>&1 && \
       [[ "$(pwd -P)" == "$(cd "$TEST_DIR/existing-project" && pwd -P)" ]]; then
        print_success "fzf selection navigates to selected project"
    else
        print_failure "fzf selection failed (pwd=$(pwd))"
    fi

    print_test "Mock fzf: ESC navigates to root dev directory"
    cat > "$TEST_MOCK_BIN/fzf" << 'EOF'
#!/bin/sh
printf 'esc\n'
exit 0
EOF
    chmod +x "$TEST_MOCK_BIN/fzf"
    cd /tmp
    if PATH="$TEST_MOCK_BIN:$ORIG_PATH" dev >/dev/null 2>&1 && \
       [[ "$(pwd -P)" == "$(cd "$TEST_DIR" && pwd -P)" ]]; then
        print_success "fzf ESC navigates to root dev directory"
    else
        print_failure "fzf ESC failed (pwd=$(pwd))"
    fi

    print_test "Mock fzf: Ctrl-C cancels without changing directory"
    cat > "$TEST_MOCK_BIN/fzf" << 'EOF'
#!/bin/sh
exit 130
EOF
    chmod +x "$TEST_MOCK_BIN/fzf"
    cd /tmp
    local before_pwd="$(pwd -P)"
    if PATH="$TEST_MOCK_BIN:$ORIG_PATH" dev >/dev/null 2>&1 && [[ "$(pwd -P)" == "$before_pwd" ]]; then
        print_success "fzf Ctrl-C cancels without cd"
    else
        print_failure "fzf Ctrl-C unexpectedly changed directory"
    fi

    rm -f "$TEST_MOCK_BIN/fzf"
}

test_file_handling() {
    print_header "File Handling & Security Tests"

    cd "$TEST_DIR"

    print_test "File execution with confirmation (yes)"
    if printf "y\n\n" | dev test-script.sh 2>/dev/null | grep -q "Test script executed successfully"; then
        print_success "File execution with confirmation works"
    else
        print_failure "File execution with confirmation failed"
    fi

    print_test "File execution cancellation (no)"
    if printf "n\n" | dev test-script.sh 2>/dev/null | grep -q "File execution cancelled"; then
        print_success "File execution cancellation works"
    else
        print_failure "File execution cancellation failed"
    fi

    print_test "File execution passes -c and -o flags after filename to script"
    local output
    output="$(printf "y\n" | dev test-args.sh -c prod -o out.txt --verbose 2>/dev/null)"
    if echo "$output" | grep -q "Total arguments: 5" && \
       echo "$output" | grep -q "Arg: -c" && \
       echo "$output" | grep -q "Arg: -o" && \
       echo "$output" | grep -q "Arg: --verbose"; then
        print_success "Flags after filename are forwarded to target script"
    else
        print_failure "Flags after filename were not forwarded properly: $output"
    fi

    print_test "Interactive argument input handles quoted spaces safely"
    output="$(printf 'y\n-x "hello world" --flag\n' | dev test-args.sh 2>/dev/null)"
    if echo "$output" | grep -q "Total arguments: 3" && \
       echo "$output" | grep -q "Arg: -x" && \
       echo "$output" | grep -q "Arg: hello world" && \
       echo "$output" | grep -q "Arg: --flag"; then
        print_success "Interactive arguments with quotes parsed safely"
    else
        print_failure "Interactive quoted argument parsing failed: $output"
    fi

    print_test "Interactive argument input prevents command injection (no eval)"
    local pwn_marker="$TEST_ROOT/pwned"
    output="$(printf 'y\n$(touch %s)\n' "$pwn_marker" | dev test-args.sh 2>/dev/null)"
    if [[ ! -e "$pwn_marker" ]] && echo "$output" | grep -q 'Arg: \$(touch'; then
        print_success "Command injection blocked (literal argument passed)"
    else
        print_failure "Command injection occurred or argument handling failed!"
    fi

    print_test "Non-executable file warns and cancels when declined"
    output="$(printf "y\nn\n" | dev non-exec.sh 2>&1)"
    if echo "$output" | grep -q "File is not executable" && [[ ! -x "$TEST_DIR/non-exec.sh" ]]; then
        print_success "Non-executable file check works on decline"
    else
        print_failure "Non-executable file check failed: $output"
    fi

    print_test "Non-executable file can be chmod +x and run when approved"
    output="$(printf "y\ny\n\n" | dev non-exec.sh 2>&1)"
    if echo "$output" | grep -q "Non-exec script ran!" && [[ -x "$TEST_DIR/non-exec.sh" ]]; then
        print_success "Non-executable file chmod +x and execution works"
    else
        print_failure "Non-executable file chmod +x failed: $output"
    fi

    print_test "File opening in mock editor with -o flag"
    reset_editor_log
    if dev -o config.json 2>/dev/null | grep -q "Opened file in" && \
       grep -Fq "$TEST_DIR/config.json" "$EDITOR_LOG"; then
        print_success "File opening with -o flag works"
    else
        print_failure "File opening with -o flag failed"
    fi

    print_test "Create new file in nested dir with -o flag"
    reset_editor_log
    if printf "y\n" | dev -o sub/new-file.txt 2>/dev/null | grep -q "Created and opened file" && \
       [[ -f "$TEST_DIR/sub/new-file.txt" ]] && \
       grep -Fq "$TEST_DIR/sub/new-file.txt" "$EDITOR_LOG"; then
        print_success "New nested file creation with -o flag works"
    else
        print_failure "New nested file creation with -o flag failed"
    fi

    print_test "Create new file without -o offers opening in editor"
    reset_editor_log
    if printf "y\ny\n" | dev notes.md 2>/dev/null | grep -q "File created:" && \
       [[ -f "$TEST_DIR/notes.md" ]] && \
       grep -Fq "$TEST_DIR/notes.md" "$EDITOR_LOG"; then
        print_success "New file creation without -o opens in editor when confirmed"
    else
        print_failure "New file creation without -o failed"
    fi
}

test_directory_creation_and_templates() {
    print_header "Directory Creation, Git Init & Templates"

    cd "$TEST_DIR"

    print_test "Create new directory with -c flag"
    if dev -c new-test-project >/dev/null 2>&1 && [[ -d "$TEST_DIR/new-test-project" ]]; then
        print_success "Directory creation with -c flag works"
    else
        print_failure "Directory creation with -c flag failed"
    fi

    print_test "Create directory with git init using -cg flag"
    if dev -cg git-test-project >/dev/null 2>&1 && [[ -d "$TEST_DIR/git-test-project/.git" ]]; then
        print_success "Directory creation with -cg flag works"
    else
        print_failure "Directory creation with -cg flag failed"
    fi

    print_test "Combined short flags -co create and open directory"
    reset_editor_log
    if dev -co combined-proj >/dev/null 2>&1 && \
       [[ -d "$TEST_DIR/combined-proj" ]] && \
       grep -Fq "$TEST_DIR/combined-proj" "$EDITOR_LOG"; then
        print_success "Combined -co flags work"
    else
        print_failure "Combined -co flags failed"
    fi

    print_test "auto_git_init=true initializes git with -c flag"
    if ZSH_DEV_NAV_AUTO_GIT_INIT=true dev -c auto-git-proj >/dev/null 2>&1 && \
       [[ -d "$TEST_DIR/auto-git-proj/.git" ]]; then
        print_success "auto_git_init=true works"
    else
        print_failure "auto_git_init=true failed"
    fi

    print_test "Template creation (-t node) copies files including dotfiles"
    if dev -t node templated-app >/dev/null 2>&1 && \
       [[ -f "$TEST_DIR/templated-app/package.json" && -f "$TEST_DIR/templated-app/.gitignore" ]]; then
        print_success "Template creation works (including dotfiles)"
    else
        print_failure "Template creation failed"
    fi

    print_test "Missing template fails without creating empty directory"
    if ! dev -t nonexistent-tpl bad-tpl-app 2>/dev/null && [[ ! -e "$TEST_DIR/bad-tpl-app" ]]; then
        print_success "Missing template handled cleanly"
    else
        print_failure "Missing template was not rejected cleanly"
    fi

    print_test "Prevent -c flag usage with files"
    if dev -c test-script.sh 2>&1 | grep -q "Cannot use -c or -cg flags with files"; then
        print_success "Prevention of -c flag with files works"
    else
        print_failure "Prevention of -c flag with files failed"
    fi

    print_test "Prevent -cg flag usage with files"
    if dev -cg config.json 2>&1 | grep -q "Cannot use -c or -cg flags with files"; then
        print_success "Prevention of -cg flag with files works"
    else
        print_failure "Prevention of -cg flag with files failed"
    fi
}

test_cli_options_and_editor() {
    print_header "CLI Flags, Detection & Editor Options"

    cd "$TEST_DIR"

    print_test "Help flag (-h / --help)"
    if dev --help | grep -q "Usage: dev"; then
        print_success "--help prints usage"
    else
        print_failure "--help failed"
    fi

    print_test "List flag (-l / --list) prints projects and aliases"
    local list_out
    list_out="$(dev -l)"
    if echo "$list_out" | grep -q "existing-project" && echo "$list_out" | grep -q "nest -> nested-project/subdir"; then
        print_success "-l prints projects and aliases"
    else
        print_failure "-l output unexpected: $list_out"
    fi

    print_test "Unknown flag returns error"
    if ! dev --not-a-real-flag 2>/dev/null; then
        print_success "Unknown flag rejected cleanly"
    else
        print_failure "Unknown flag should have failed"
    fi

    print_test "Editor command with arguments works"
    reset_editor_log
    if ZSH_DEV_NAV_EDITOR="$TEST_MOCK_BIN/mock-editor --new-window" dev -o existing-project >/dev/null 2>&1 && \
       grep -Fq -- "--new-window $TEST_DIR/existing-project" "$EDITOR_LOG"; then
        print_success "Editor with flags works"
    else
        print_failure "Editor with flags failed (log: $(cat "$EDITOR_LOG"))"
    fi

    print_test "File detection by extension"
    if printf "n\n" | dev new-script.sh 2>/dev/null | grep -q "File does not exist"; then
        print_success "File detection by extension works"
    else
        print_failure "File detection by extension failed"
    fi

    print_test "Directory suggestion for names without extension"
    if dev non-existent-project 2>&1 | grep -q "Use -c flag to create"; then
        print_success "Directory suggestion works"
    else
        print_failure "Directory suggestion failed"
    fi
}

# =============================================================================
# Run All Tests
# =============================================================================

print_header "ZSH Dev Navigator - Comprehensive Test Suite"

test_syntax_and_loading
test_basic_navigation
test_interactive_and_fzf
test_file_handling
test_directory_creation_and_templates
test_cli_options_and_editor

# =============================================================================
# Results Summary
# =============================================================================

print_header "Test Results Summary"

print -P "${BLUE}Total Tests: $TOTAL_TESTS${NC}"
print -P "${GREEN}Passed: $TESTS_PASSED${NC}"
print -P "${RED}Failed: $TESTS_FAILED${NC}"

if (( TESTS_FAILED == 0 )); then
    print -P "\n${GREEN}🎉 All tests passed! The plugin is working correctly.${NC}"
    exit 0
else
    print -P "\n${RED}❌ Some tests failed. Please review the output above.${NC}"
    exit 1
fi
