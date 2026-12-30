#!/usr/bin/env bash
#
# Install zensh from a git clone or an unpacked archive.
#
#   .zshrc   is backed up and replaced
#   .zshenv  is merged, so the user's own lines are kept
#

# Stop at the first error instead of continuing with a partial installation
set -euo pipefail


# ---------------------------------------------------------------------------
# Command line
# ---------------------------------------------------------------------------

# Show how to call the script
usage()
{
    echo "Usage: bash install.sh [--user-host left|right]"
}

# Read the command line options
user_host=""
while (($#))
do
    case $1 in
        # Where to show user@hostname in the prompt
        --user-host)
            if [[ ${2-} != left && ${2-} != right ]]
            then
                usage >&2
                exit 2
            fi

            user_host=$2
            shift 2
            ;;

        -h | --help)
            usage
            exit 0
            ;;

        # Refuse unknown options instead of silently ignoring them
        *)
            usage >&2
            exit 2
            ;;
    esac
done


# ---------------------------------------------------------------------------
# Source and target folders
# ---------------------------------------------------------------------------

# Take the source files from the folder that holds this script, so it does not
# matter which directory it is started from
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

# Zsh reads its files from ZDOTDIR when that is set, otherwise from HOME
target=${ZDOTDIR:-$HOME}

# One timestamp for all backups made by this run
stamp=$(date +%Y%m%d-%H%M%S)

# Check for all source files before changing anything, so an incomplete
# download cannot leave a half finished installation
for file in .zshrc .zshenv
do
    if [[ ! -f $repo/$file ]]
    then
        echo "error: $repo/$file is missing, nothing was changed" >&2
        exit 1
    fi
done


# ---------------------------------------------------------------------------
# Installation steps
# ---------------------------------------------------------------------------

# Save a copy of an existing file next to it
#   $1  file to save
#   $2  -P to keep a symlink as a link, -L to save what it points to
backup()
{
    local copy="$1.bak-$stamp" n=1

    # Never overwrite an earlier backup, even one made in the same second
    while [[ -e $copy || -L $copy ]]
    do
        copy="$1.bak-$stamp.$((n++))"
    done

    cp -p "$2" "$1" "$copy"
    echo "backup:    $copy"
}

# Replace the user's .zshrc with the one from this folder
install_zshrc()
{
    local src="$repo/.zshrc" dst="$target/.zshrc"

    # Nothing to do if it is already installed; this avoids useless backups
    if [[ -e $dst ]] && cmp -s "$src" "$dst"
    then
        echo "unchanged: $dst"
        return
    fi

    # -L also catches a broken symlink, which -e reports as not existing
    if [[ -e $dst || -L $dst ]]
    then
        backup "$dst" -P
    fi

    # Remove first, so that a symlinked .zshrc doesn't overwrite its target
    rm -f "$dst"
    cp "$src" "$dst"
    echo "installed: $dst"
}

# Add the zensh settings to the user's .zshenv without losing existing lines
merge_zshenv()
{
    local src="$repo/.zshenv" dst="$target/.zshenv" new

    # Build the result in a temporary file and compare before writing
    new=$(mktemp)

    # Start from the user's file and append the template only once; the
    # setting name tells whether it is already there
    if [[ -e $dst ]]
    then
        cat "$dst" >"$new"

        if ! grep -q 'ZSH_SHOW_USER_HOST' "$dst"
        then
            printf '\n' >>"$new"
            cat "$src" >>"$new"
        fi
    else
        cat "$src" >"$new"
    fi

    # Apply --user-host: drop older active values, then add the new one
    if [[ -n $user_host ]] && ! grep -qx "ZSH_SHOW_USER_HOST=$user_host" "$new"
    then
        local kept

        # grep fails when no line is left, which is not an error here
        kept=$(grep -vE '^[[:space:]]*(export[[:space:]]+)?ZSH_SHOW_USER_HOST=' "$new" || true)
        printf '%s\nZSH_SHOW_USER_HOST=%s\n' "$kept" "$user_host" >"$new"
    fi

    # Write only when something changed
    if [[ -e $dst ]] && cmp -s "$new" "$dst"
    then
        echo "unchanged: $dst"
    else
        if [[ -e $dst ]]
        then
            backup "$dst" -L
        fi

        # cat instead of mv keeps the file's permissions and any symlink
        cat "$new" >"$dst"
        echo "updated:   $dst"
    fi

    rm -f "$new"
}


# ---------------------------------------------------------------------------
# Run
# ---------------------------------------------------------------------------

# Install the files
mkdir -p "$target"
install_zshrc
merge_zshenv

# Only warn about missing tools; installing packages is left to the user
for tool in zsh git fzf zoxide
do
    if ! command -v "$tool" >/dev/null
    then
        echo "warning:   $tool is not installed"
    fi
done

echo "Done. Run: exec zsh"

