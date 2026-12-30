# zsh-dev-navigator - Smart navigation for development directories and scripts

_DEV_NAV_PLUGIN_DIR="${0:A:h}"
typeset -ga _DEV_NAV_BASE_DIRS=()
typeset -g  _DEV_NAV_CONFIG_FILE=""
typeset -g  _DEV_NAV_EDITOR_CMD=""
typeset -g  _DEV_NAV_AUTO_GIT_INIT="false"
typeset -g  _DEV_NAV_TEMPLATES_DIR=""
typeset -gA _DEV_NAV_ALIASES=()

_dev_nav_load_config() {
    local xdg_config="${XDG_CONFIG_HOME:-$HOME/.config}/zsh-dev-navigator/config"
    local raw_dirs="~/dev"
    local raw_templates_dir="${XDG_CONFIG_HOME:-$HOME/.config}/zsh-dev-navigator/templates"

    _DEV_NAV_EDITOR_CMD="${EDITOR:-code}"
    _DEV_NAV_AUTO_GIT_INIT="false"
    _DEV_NAV_ALIASES=()

    # Config file resolution order:
    # 1. Explicit env override (ZSH_DEV_NAV_CONFIG)
    # 2. XDG user config (~/.config/zsh-dev-navigator/config)
    # 3. Legacy plugin-local config ($PLUGIN_DIR/config)
    if [[ -n "${ZSH_DEV_NAV_CONFIG:-}" ]]; then
        _DEV_NAV_CONFIG_FILE="$ZSH_DEV_NAV_CONFIG"
    elif [[ -f "$xdg_config" ]]; then
        _DEV_NAV_CONFIG_FILE="$xdg_config"
    elif [[ -f "$_DEV_NAV_PLUGIN_DIR/config" ]]; then
        _DEV_NAV_CONFIG_FILE="$_DEV_NAV_PLUGIN_DIR/config"
    else
        _DEV_NAV_CONFIG_FILE=""
    fi

    if [[ -n "$_DEV_NAV_CONFIG_FILE" && -r "$_DEV_NAV_CONFIG_FILE" ]]; then
        local line key val alias_name
        while IFS= read -r line || [[ -n "$line" ]]; do
            # Trim leading and trailing whitespace
            line="${line#"${line%%[![:space:]]*}"}"
            line="${line%"${line##*[![:space:]]}"}"

            # Skip empty lines, comments, and lines without '='
            [[ -z "$line" || "$line" == \#* || "$line" != *=* ]] && continue

            key="${line%%=*}"
            val="${line#*=}"

            key="${key%"${key##*[![:space:]]}"}"
            val="${val#"${val%%[![:space:]]*}"}"
            val="${val%"${val##*[![:space:]]}"}"

            # Strip matching surrounding quotes
            if [[ ( "$val" == \"*\" && "$val" == *\" ) || ( "$val" == \'*\' && "$val" == *\' ) ]]; then
                val="${val:1:-1}"
            fi

            case "$key" in
                dev_directory)
                    [[ -n "$val" ]] && raw_dirs="$val"
                    ;;
                editor)
                    [[ -n "$val" ]] && _DEV_NAV_EDITOR_CMD="$val"
                    ;;
                auto_git_init)
                    [[ -n "$val" ]] && _DEV_NAV_AUTO_GIT_INIT="$val"
                    ;;
                templates_dir)
                    [[ -n "$val" ]] && raw_templates_dir="$val"
                    ;;
                alias.*)
                    alias_name="${key#alias.}"
                    [[ -n "$alias_name" && -n "$val" ]] && _DEV_NAV_ALIASES[$alias_name]="$val"
                    ;;
            esac
        done < "$_DEV_NAV_CONFIG_FILE"
    fi

    # Environment variable overrides
    [[ -n "${ZSH_DEV_NAV_DIR:-}" ]] && raw_dirs="$ZSH_DEV_NAV_DIR"
    [[ -n "${ZSH_DEV_NAV_EDITOR:-}" ]] && _DEV_NAV_EDITOR_CMD="$ZSH_DEV_NAV_EDITOR"
    [[ -n "${ZSH_DEV_NAV_AUTO_GIT_INIT:-}" ]] && _DEV_NAV_AUTO_GIT_INIT="$ZSH_DEV_NAV_AUTO_GIT_INIT"
    [[ -n "${ZSH_DEV_NAV_TEMPLATES_DIR:-}" ]] && raw_templates_dir="$ZSH_DEV_NAV_TEMPLATES_DIR"

    # Parse colon-separated base directories and expand leading '~'
    _DEV_NAV_BASE_DIRS=()
    local d
    for d in ${(s.:.)raw_dirs}; do
        d="${d#"${d%%[![:space:]]*}"}"
        d="${d%"${d##*[![:space:]]}"}"
        [[ -z "$d" ]] && continue
        _DEV_NAV_BASE_DIRS+=("${d/#\~/$HOME}")
    done
    (( ${#_DEV_NAV_BASE_DIRS[@]} == 0 )) && _DEV_NAV_BASE_DIRS=("$HOME/dev")

    _DEV_NAV_TEMPLATES_DIR="${raw_templates_dir/#\~/$HOME}"
}

_dev_nav_usage() {
    cat << 'EOF'
Usage: dev [options] [project|file|alias] [file-args...]

Navigate quickly to development directories, open them in your editor,
create projects with git/templates, or execute scripts.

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

Short flags can be combined (e.g., -co, -oc, -cgo).
Arguments after the target filename are passed directly to the executed file.

Configuration:
  ~/.config/zsh-dev-navigator/config (or $XDG_CONFIG_HOME/zsh-dev-navigator/config)
  Env overrides: ZSH_DEV_NAV_CONFIG, ZSH_DEV_NAV_DIR, ZSH_DEV_NAV_EDITOR,
                 ZSH_DEV_NAV_AUTO_GIT_INIT, ZSH_DEV_NAV_TEMPLATES_DIR
EOF
}

_dev_nav_open_in_editor() {
    local target="$1"
    local -a editor_parts=("${(Q@)${(z)_DEV_NAV_EDITOR_CMD}}")

    if (( ${#editor_parts[@]} == 0 )); then
        echo "Error: No editor configured." >&2
        return 1
    fi

    if ! command -v "${editor_parts[1]}" >/dev/null 2>&1; then
        echo "Error: Editor command not found: ${editor_parts[1]}" >&2
        return 1
    fi

    "${editor_parts[@]}" "$target"
}

_dev_nav_open_config() {
    local config_path="${ZSH_DEV_NAV_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/zsh-dev-navigator/config}"
    local config_dir="${config_path:h}"

    if [[ ! -f "$config_path" ]]; then
        mkdir -p -- "$config_dir" || {
            echo "Error: Failed to create config directory: $config_dir" >&2
            return 1
        }
        if [[ -f "$_DEV_NAV_PLUGIN_DIR/config.example" ]]; then
            cp -- "$_DEV_NAV_PLUGIN_DIR/config.example" "$config_path" || return 1
        else
            cat > "$config_path" << 'EOF'
# ZSH Dev Navigator Configuration
dev_directory = ~/dev
editor = code
auto_git_init = false
EOF
        fi
        echo "Created configuration file: $config_path"
    fi

    _dev_nav_open_in_editor "$config_path"
}

_dev_nav_resolve_target() {
    local name="$1"
    local primary_dir="${_DEV_NAV_BASE_DIRS[1]}"

    if [[ -z "$name" ]]; then
        print -r -- "$primary_dir"
        return 0
    fi

    # Check exact alias or alias/subpath
    local first_seg="${name%%/*}"
    local rest=""
    [[ "$name" == */* ]] && rest="/${name#*/}"

    if (( ${+_DEV_NAV_ALIASES[$first_seg]} )); then
        local mapped="${_DEV_NAV_ALIASES[$first_seg]}"
        mapped="${mapped/#\~/$HOME}"
        if [[ "$mapped" == /* ]]; then
            print -r -- "${mapped}${rest}"
            return 0
        fi
        name="${mapped}${rest}"
    fi

    # Search across all configured base directories for an existing target
    local base_dir
    for base_dir in "${_DEV_NAV_BASE_DIRS[@]}"; do
        if [[ -e "$base_dir/$name" ]]; then
            print -r -- "$base_dir/$name"
            return 0
        fi
    done

    # Default to primary base directory if not found
    print -r -- "$primary_dir/$name"
}

_dev_nav_list_items() {
    local dirs_only="$1"
    local -a items=()
    local -a entries=()
    local base_dir

    for base_dir in "${_DEV_NAV_BASE_DIRS[@]}"; do
        [[ -d "$base_dir" ]] || continue
        if [[ "$dirs_only" == true ]]; then
            entries=("$base_dir"/*(N/:t))
        else
            entries=("$base_dir"/*(N:t))
        fi
        items+=("${entries[@]}")
    done

    # Unique, sorted list
    if (( ${#items[@]} > 0 )); then
        print -rl -- ${(ou)items}
    fi
}

_dev_nav_select_interactive() {
    local dirs_only="$1"
    local primary_dir="${_DEV_NAV_BASE_DIRS[1]}"
    local -a items=()
    items=("${(@f)$(_dev_nav_list_items "$dirs_only")}")
    # Remove empty entry if list was empty
    (( ${#items[@]} == 1 && ${#items[1]} == 0 )) && items=()

    if command -v fzf >/dev/null 2>&1; then
        local prompt="Select project: "
        [[ "$dirs_only" == true ]] && prompt="Select directory: "

        local preview_cmd='
            target=""
            IFS=:
            for d in $_DEV_NAV_PREVIEW_DIRS; do
                if [ -e "$d/{}" ]; then
                    target="$d/{}"
                    break
                fi
            done
            if [ -d "$target" ]; then
                if [ -d "$target/.git" ]; then
                    branch=$(git -C "$target" rev-parse --abbrev-ref HEAD 2>/dev/null)
                    [ -n "$branch" ] && printf "git: %s\n---\n" "$branch"
                fi
                ls -la "$target"
            elif [ -f "$target" ]; then
                if command -v bat >/dev/null 2>&1; then
                    bat --color=always --style=numbers --line-range=:40 "$target"
                else
                    head -n 40 "$target"
                fi
            fi
        '

        local fzf_output fzf_status
        fzf_output=$(
            if (( ${#items[@]} > 0 )); then
                printf '%s\n' "${items[@]}"
            fi | _DEV_NAV_PREVIEW_DIRS="${(j.:.)_DEV_NAV_BASE_DIRS}" fzf \
                --height 40% \
                --border \
                --prompt="$prompt" \
                --expect=esc \
                --bind "ctrl-c:abort" \
                --header="Enter: select | ESC: root dev folder | Ctrl-C: cancel" \
                --preview="$preview_cmd" \
                --preview-window="right:50%:wrap"
        )
        fzf_status=$?

        if (( fzf_status == 130 )); then
            # User explicitly cancelled with Ctrl-C
            return 130
        elif (( fzf_status != 0 )); then
            return "$fzf_status"
        fi

        local -a fzf_lines=("${(@f)fzf_output}")
        local pressed_key="${fzf_lines[1]:-}"
        local selected="${fzf_lines[2]:-}"

        if [[ "$pressed_key" == "esc" ]]; then
            REPLY=""
            return 0
        fi

        REPLY="$selected"
        return 0
    else
        echo "Available projects in $primary_dir:"
        if (( ${#items[@]} > 0 )); then
            print -rl -- "${items[@]}"
        fi
        echo -n "Enter project/file name (or press Enter for root directory): "
        read -r REPLY
        return 0
    fi
}

_dev_nav_create_file() {
    local target_file="$1"
    local open_after="$2"
    local parent_dir="${target_file:h}"

    if [[ ! -d "$parent_dir" ]]; then
        mkdir -p -- "$parent_dir" || {
            echo "Failed to create parent directory: $parent_dir" >&2
            return 1
        }
    fi

    touch -- "$target_file" || {
        echo "Failed to create file: $target_file" >&2
        return 1
    }

    if [[ "$open_after" == true ]]; then
        _dev_nav_open_in_editor "$target_file" || return 1
        echo "Created and opened file in $_DEV_NAV_EDITOR_CMD: $target_file"
        cd -- "$parent_dir" || return 1
        return 0
    fi

    echo "File created: $target_file"
    echo -n "Do you want to open this file in $_DEV_NAV_EDITOR_CMD? [y/N]: "
    local open_response=""
    read -r open_response
    if [[ "$open_response" =~ ^[Yy]$ ]]; then
        _dev_nav_open_in_editor "$target_file" || return 1
        echo "Opened file in $_DEV_NAV_EDITOR_CMD: $target_file"
    fi
    cd -- "$parent_dir" || return 1
    return 0
}

_dev_nav_execute_file() {
    local target_file="$1"
    shift
    local -a exec_args=("$@")

    echo "Target is a file: $target_file"
    if (( ${#exec_args[@]} > 0 )); then
        echo "With arguments: ${exec_args[*]}"
    fi

    echo -n "Do you want to execute this file? [y/N]: "
    local response=""
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        echo "File execution cancelled."
        return 0
    fi

    if [[ ! -x "$target_file" ]]; then
        echo "Error: File is not executable: $target_file" >&2
        echo -n "Do you want to make it executable (chmod +x) and run it? [y/N]: "
        local chmod_response=""
        read -r chmod_response
        if [[ "$chmod_response" =~ ^[Yy]$ ]]; then
            chmod +x "$target_file" || {
                echo "Failed to set execute permission on: $target_file" >&2
                return 1
            }
        else
            echo "Execution cancelled. Use 'dev -o' to edit or 'chmod +x' to make it executable." >&2
            return 1
        fi
    fi

    if (( ${#exec_args[@]} == 0 )); then
        echo -n "Enter arguments (or press Enter for none): "
        local user_args=""
        read -r user_args
        if [[ -n "$user_args" ]]; then
            # Safe shell-like tokenization without eval
            exec_args=("${(Q@)${(z)user_args}}")
            echo "Executing with arguments: ${exec_args[*]}"
        fi
    fi

    cd -- "${target_file:h}" || return 1
    "$target_file" "${exec_args[@]}"
    return $?
}

_dev_nav_apply_template() {
    local template_name="$1"
    local target_dir="$2"
    local template_path="$_DEV_NAV_TEMPLATES_DIR/$template_name"

    if [[ ! -d "$template_path" ]]; then
        echo "Error: Template not found: $template_name (looked in $_DEV_NAV_TEMPLATES_DIR)" >&2
        if [[ -d "$_DEV_NAV_TEMPLATES_DIR" ]]; then
            local -a available=("$_DEV_NAV_TEMPLATES_DIR"/*(N/:t))
            if (( ${#available[@]} > 0 )); then
                echo "Available templates: ${available[*]}" >&2
            fi
        fi
        return 1
    fi

    local -a template_files=("$template_path"/*(ND))
    if (( ${#template_files[@]} > 0 )); then
        cp -R -- "${template_files[@]}" "$target_dir/" || {
            echo "Error: Failed to copy template '$template_name' into $target_dir" >&2
            return 1
        }
    fi
    echo "Applied template '$template_name' to $target_dir"
    return 0
}

dev() {
    _dev_nav_load_config

    local open_in_editor=false
    local create_directory=false
    local git_init=false
    local list_only=false
    local template_name=""
    local project_name=""
    local -a extra_args=()

    while (( $# > 0 )); do
        if [[ -n "$project_name" ]]; then
            extra_args+=("$1")
            shift
            continue
        fi

        case "$1" in
            -h|--help)
                _dev_nav_usage
                return 0
                ;;
            -l|--list)
                list_only=true
                shift
                ;;
            --config)
                _dev_nav_open_config
                return $?
                ;;
            -o|--open)
                open_in_editor=true
                shift
                ;;
            -c|--create)
                create_directory=true
                shift
                ;;
            -g|--git|-cg|--create-git)
                create_directory=true
                git_init=true
                shift
                ;;
            -t|--template)
                if (( $# < 2 )) || [[ -z "$2" || "$2" == -* ]]; then
                    echo "Error: $1 requires a template name." >&2
                    return 1
                fi
                template_name="$2"
                create_directory=true
                shift 2
                ;;
            --template=*)
                template_name="${1#*=}"
                if [[ -z "$template_name" ]]; then
                    echo "Error: --template requires a template name." >&2
                    return 1
                fi
                create_directory=true
                shift
                ;;
            --)
                shift
                if (( $# > 0 )); then
                    project_name="$1"
                    shift
                    extra_args+=("$@")
                fi
                break
                ;;
            -[ocgl]*)
                local flags="${1#-}"
                local i ch valid=true
                for (( i = 1; i <= ${#flags}; i++ )); do
                    ch="${flags[i]}"
                    case "$ch" in
                        o) open_in_editor=true ;;
                        c) create_directory=true ;;
                        g) create_directory=true; git_init=true ;;
                        l) list_only=true ;;
                        *) valid=false; break ;;
                    esac
                done
                if [[ "$valid" == false ]]; then
                    echo "Error: Unknown option '$1'. Run 'dev --help' for usage." >&2
                    return 1
                fi
                shift
                ;;
            -*)
                echo "Error: Unknown option '$1'. Run 'dev --help' for usage." >&2
                return 1
                ;;
            *)
                project_name="$1"
                shift
                ;;
        esac
    done

    local primary_dir="${_DEV_NAV_BASE_DIRS[1]}"

    # Handle --list flag
    if [[ "$list_only" == true ]]; then
        if [[ ! -d "$primary_dir" ]]; then
            echo "DEV base directory not found: $primary_dir" >&2
            return 1
        fi
        _dev_nav_list_items "$create_directory"
        if (( ${#_DEV_NAV_ALIASES[@]} > 0 )); then
            echo ""
            echo "Aliases:"
            local k
            for k in "${(@ok)_DEV_NAV_ALIASES}"; do
                echo "  $k -> ${_DEV_NAV_ALIASES[$k]}"
            done
        fi
        return 0
    fi

    # Interactive selection when no target name was supplied
    if [[ -z "$project_name" ]]; then
        local has_any_dir=false
        local d
        for d in "${_DEV_NAV_BASE_DIRS[@]}"; do
            [[ -d "$d" ]] && has_any_dir=true && break
        done

        if [[ "$has_any_dir" == false ]]; then
            echo "DEV base directory not found: $primary_dir" >&2
            return 1
        fi

        local REPLY=""
        _dev_nav_select_interactive "$create_directory"
        local select_status=$?
        if (( select_status == 130 )); then
            return 0
        elif (( select_status != 0 )); then
            return "$select_status"
        fi
        project_name="$REPLY"
    fi

    local target_dir
    target_dir="$(_dev_nav_resolve_target "$project_name")"

    # Existing file handling
    if [[ -f "$target_dir" ]]; then
        if [[ "$create_directory" == true ]]; then
            echo "Error: Cannot use -c or -cg flags with files. Target is a file: $target_dir" >&2
            return 1
        fi

        if [[ "$open_in_editor" == true ]]; then
            _dev_nav_open_in_editor "$target_dir" || return 1
            echo "Opened file in $_DEV_NAV_EDITOR_CMD: $target_dir"
            cd -- "${target_dir:h}" || return 1
            return 0
        else
            _dev_nav_execute_file "$target_dir" "${extra_args[@]}"
            return $?
        fi
    fi

    # Non-existent target handling
    if [[ ! -e "$target_dir" ]]; then
        if [[ "$create_directory" == true ]]; then
            # Validate template before creating directory
            if [[ -n "$template_name" && ! -d "$_DEV_NAV_TEMPLATES_DIR/$template_name" ]]; then
                _dev_nav_apply_template "$template_name" "$target_dir"
                return 1
            fi

            echo "Creating new project directory: $target_dir"
            mkdir -p -- "$target_dir" || {
                echo "Failed to create directory: $target_dir" >&2
                return 1
            }

            if [[ -n "$template_name" ]]; then
                _dev_nav_apply_template "$template_name" "$target_dir" || return 1
            fi

            if [[ "$git_init" == true || "$_DEV_NAV_AUTO_GIT_INIT" == "true" ]]; then
                echo "Initializing git repository..."
                (cd -- "$target_dir" && git init) || {
                    echo "Warning: Failed to initialize git repository" >&2
                }
            fi
        elif [[ "$open_in_editor" == true ]]; then
            echo "File does not exist: $target_dir"
            echo -n "Do you want to create this file? [y/N]: "
            local response=""
            read -r response
            if [[ "$response" =~ ^[Yy]$ ]]; then
                _dev_nav_create_file "$target_dir" true
                return $?
            else
                echo "File creation cancelled."
                return 0
            fi
        elif [[ "${project_name:t}" == *.* ]]; then
            echo "File does not exist: $target_dir"
            echo -n "Do you want to create this file? [y/N]: "
            local response=""
            read -r response
            if [[ "$response" =~ ^[Yy]$ ]]; then
                _dev_nav_create_file "$target_dir" false
                return $?
            else
                echo "File creation cancelled."
                return 0
            fi
        else
            echo "Project/directory not found: $target_dir" >&2
            echo "Use -c flag to create a new directory: dev -c $project_name"
            return 1
        fi
    elif [[ -n "$template_name" ]]; then
        echo "Error: Target already exists; cannot apply template '$template_name': $target_dir" >&2
        return 1
    fi

    # Directory navigation
    if [[ "$open_in_editor" == true ]]; then
        _dev_nav_open_in_editor "$target_dir" || return 1
        echo "Opened in $_DEV_NAV_EDITOR_CMD: $target_dir"
        cd -- "$target_dir" || return 1
    else
        cd -- "$target_dir" || return 1
    fi
}

_dev_completions() {
    local context state line
    typeset -A opt_args

    _dev_nav_load_config

    _arguments -s -C \
        '(-h --help)'{-h,--help}'[Show help message]' \
        '(-l --list)'{-l,--list}'[List available projects and aliases]' \
        '--config[Open configuration file in default editor]' \
        '(-o --open)'{-o,--open}'[Open project or file in default editor]' \
        '(-c --create)'{-c,--create}'[Create directory if it does not exist]' \
        '(-g --git -cg --create-git)'{-g,--git,-cg,--create-git}'[Create directory and initialize git repository]' \
        '(-t --template)'{-t,--template}'[Use project template when creating directory]:template:->templates' \
        '1:project:->projects' \
        '*:argument:_default' && return 0

    case "$state" in
        templates)
            if [[ -d "$_DEV_NAV_TEMPLATES_DIR" ]]; then
                local -a template_dirs=("$_DEV_NAV_TEMPLATES_DIR"/*(N/))
                local -a template_names=("${(@)template_dirs:t}")
                _describe -t templates 'templates' template_names
            fi
            ;;
        projects)
            local dirs_only=false
            if [[ ${words[(I)(-c|--create|-g|--git|-cg|--create-git|-*[cg]*)]} -gt 0 ]]; then
                dirs_only=true
            fi

            local -a alias_entries=()
            local alias_key
            for alias_key in "${(@ok)_DEV_NAV_ALIASES}"; do
                alias_entries+=("${alias_key}:${_DEV_NAV_ALIASES[$alias_key]}")
            done
            if (( ${#alias_entries[@]} > 0 )); then
                _describe -t aliases 'aliases' alias_entries
            fi

            local base_dir
            for base_dir in "${_DEV_NAV_BASE_DIRS[@]}"; do
                [[ -d "$base_dir" ]] || continue
                if [[ "$dirs_only" == true ]]; then
                    _files -W "$base_dir" -/
                else
                    _files -W "$base_dir"
                fi
            done
            ;;
    esac
}

# Load configuration on plugin init and register completion if compdef is available
_dev_nav_load_config
if (( $+functions[compdef] )); then
    compdef _dev_completions dev
fi
