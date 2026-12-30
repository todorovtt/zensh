# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

if [[ -f "/opt/homebrew/bin/brew" ]] then
  # If you're using macOS, you'll want this enabled
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# Select the keymap before anything adds bindings to it
bindkey -e

# Set the directory we want to store zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet
if [[ ! -f "$ZINIT_HOME/zinit.zsh" ]]; then
  mkdir -p "${ZINIT_HOME:h}"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

# Source/Load zinit
if [[ -f "$ZINIT_HOME/zinit.zsh" ]]; then
  source "$ZINIT_HOME/zinit.zsh"
else
  print -u2 "zshrc: Zinit is not installed in $ZINIT_HOME, skipping plugins"
fi

if (( $+functions[zinit] )); then
  # Add in Powerlevel10k
  zinit ice depth=1; zinit light romkatv/powerlevel10k

  # Must be loaded before compinit
  zinit light zsh-users/zsh-completions

  # Add in snippets
  zinit snippet OMZL::git.zsh
  zinit snippet OMZP::git
  zinit snippet OMZP::sudo
  (( $+commands[pacman] )) && zinit snippet OMZP::archlinux
  zinit snippet OMZP::aws
  # Kubernetes plugins: never in Termux-like setups, elsewhere only if kubectl exists
  if [[ ! -d /data/data/com.termux && $(uname -r) != *PRoot-Distro* ]]; then
    if (( $+commands[kubectl] )); then
      zinit snippet OMZP::kubectl
      zinit snippet OMZP::kubectx
    fi
  fi
  zinit snippet OMZP::command-not-found
fi

# Load completions; -i ignores insecure files instead of prompting
autoload -Uz compinit && compinit -i

if (( $+functions[zinit] )); then
  zinit cdreplay -q
  # After compinit, before plugins that wrap widgets
  (( $+commands[fzf] )) && zinit light Aloxaf/fzf-tab
fi

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Keybindings
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[w' kill-region

# History
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

# Completion styling
if [[ -z "$LS_COLORS" ]] && (( $+commands[dircolors] )); then
  eval "$(dircolors -b)"
fi
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'

# Aliases
alias ls='ls --color=auto'
alias vim='nvim'
alias c='clear'

# Shell integrations
(( $+commands[fzf] )) && eval "$(fzf --zsh)"
(( $+commands[zoxide] )) && eval "$(zoxide init --cmd cd zsh)"

# These wrap widgets, so load them last; syntax highlighting goes at the very end
if (( $+functions[zinit] )); then
  zinit light zsh-users/zsh-autosuggestions
  zinit light zsh-users/zsh-syntax-highlighting
fi
