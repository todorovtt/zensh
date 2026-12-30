# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]
then
    source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi


# ---------------------------------------------------------------------------
# Basic environment
# ---------------------------------------------------------------------------

# Homebrew (macOS): put its tools on PATH before they are looked up below
if [[ -f "/opt/homebrew/bin/brew" ]]
then
    eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Emacs style key bindings. Selected early, because plugins add their bindings
# to the active keymap and a later switch would lose them
bindkey -e


# ---------------------------------------------------------------------------
# Plugin manager
# ---------------------------------------------------------------------------

# Where the plugin manager (Zinit) is stored
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit on the first start. The file is checked rather than the folder,
# so an incomplete download is noticed
if [[ ! -f "$ZINIT_HOME/zinit.zsh" ]]
then
    mkdir -p "${ZINIT_HOME:h}"
    git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

# Load Zinit. Without it (for example offline) the shell still starts, just
# without plugins
if [[ -f "$ZINIT_HOME/zinit.zsh" ]]
then
    source "$ZINIT_HOME/zinit.zsh"
else
    print -u2 "zshrc: Zinit is not installed in $ZINIT_HOME, skipping plugins"
fi


# ---------------------------------------------------------------------------
# Plugins that must be loaded before the completion system
# ---------------------------------------------------------------------------

if (( $+functions[zinit] ))
then
    # Prompt theme; depth=1 downloads only the latest version
    zinit ice depth=1
    zinit light romkatv/powerlevel10k

    # Extra completions, which compinit has to find
    zinit light zsh-users/zsh-completions

    # Git aliases and the functions they need
    zinit snippet OMZL::git.zsh
    zinit snippet OMZP::git

    # Press Esc twice to put sudo in front of a command
    zinit snippet OMZP::sudo

    # Arch Linux package aliases, only where pacman exists
    if (( $+commands[pacman] ))
    then
        zinit snippet OMZP::archlinux
    fi

    # AWS helpers and completion
    zinit snippet OMZP::aws

    # Kubernetes: skipped in Termux and in proot-distro, where clusters cannot
    # run; elsewhere loaded only if kubectl exists
    if [[ ! -d /data/data/com.termux && $(uname -r) != *PRoot-Distro* ]]
    then
        if (( $+commands[kubectl] ))
        then
            zinit snippet OMZP::kubectl
            zinit snippet OMZP::kubectx
        fi
    fi

    # Suggest a package when a command is not found
    zinit snippet OMZP::command-not-found
fi


# ---------------------------------------------------------------------------
# Completion system
# ---------------------------------------------------------------------------

# Start the completion system. -i ignores insecure files instead of asking,
# because nothing can be answered while the instant prompt is active
autoload -Uz compinit && compinit -i

# Steps that need the completion system
if (( $+functions[zinit] ))
then
    # Register the completions that the plugins asked for earlier
    zinit cdreplay -q

    # Completion menu in fzf. It has to come after compinit and before the
    # plugins that wrap key actions
    if (( $+commands[fzf] ))
    then
        zinit light Aloxaf/fzf-tab
    fi
fi


# ---------------------------------------------------------------------------
# Prompt
# ---------------------------------------------------------------------------

# Prompt settings; run `p10k configure` or edit ~/.p10k.zsh to change them
if [[ -f ~/.p10k.zsh ]]
then
    source ~/.p10k.zsh
fi

# Optional user@hostname: set ZSH_SHOW_USER_HOST=left or right in ~/.zshenv.
# Done here so it overrides ~/.p10k.zsh and survives `p10k configure`
if [[ $ZSH_SHOW_USER_HOST == (left|right) ]]
then
    # Remove the settings that hide user@hostname for a normal local user
    unset -m 'POWERLEVEL9K_CONTEXT_(DEFAULT|SUDO)_(CONTENT|VISUAL_IDENTIFIER)_EXPANSION'

    # Move it from the right side to the start of the left side
    if [[ $ZSH_SHOW_USER_HOST == left ]]
    then
        POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS=(${POWERLEVEL9K_RIGHT_PROMPT_ELEMENTS:#context})
        POWERLEVEL9K_LEFT_PROMPT_ELEMENTS=(context ${POWERLEVEL9K_LEFT_PROMPT_ELEMENTS:#context})
    fi
fi


# ---------------------------------------------------------------------------
# Keys and history
# ---------------------------------------------------------------------------

# Ctrl+P / Ctrl+N search history, Alt+W cuts the selected region
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[w' kill-region

# History: how much is kept and where
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE

# Share history between open shells; a leading space keeps a command out of it
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space

# Do not store or show the same command more than once
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups


# ---------------------------------------------------------------------------
# Completion look
# ---------------------------------------------------------------------------

# Define file colors if the system has not, otherwise completion has none
if [[ -z "$LS_COLORS" ]] && (( $+commands[dircolors] ))
then
    eval "$(dircolors -b)"
fi

# Ignore case for lowercase input, use colors, leave the menu to fzf-tab and
# preview folder contents for cd
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'


# ---------------------------------------------------------------------------
# Aliases and tools
# ---------------------------------------------------------------------------

# Aliases; color=auto keeps color codes out of pipes and files
alias ls='ls --color=auto'
alias vim='nvim'
alias c='clear'

# fzf key bindings and fuzzy completion
if (( $+commands[fzf] ))
then
    eval "$(fzf --zsh)"
fi

# zoxide replaces cd, so that cd can jump to folders visited before
if (( $+commands[zoxide] ))
then
    eval "$(zoxide init --cmd cd zsh)"
fi


# ---------------------------------------------------------------------------
# Personal additions and final plugins
# ---------------------------------------------------------------------------

# The user's own settings, kept across reinstalls
if [[ -r ${ZDOTDIR:-$HOME}/.zshrc.local ]]
then
    source ${ZDOTDIR:-$HOME}/.zshrc.local
fi

# These wrap key actions, so they are loaded last to see all of them; syntax
# highlighting has to be the very last
if (( $+functions[zinit] ))
then
    zinit light zsh-users/zsh-autosuggestions
    zinit light zsh-users/zsh-syntax-highlighting
fi
