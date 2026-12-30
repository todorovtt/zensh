# Zensh

This is the zsh configuration for the Dreams of Autonomy YouTube Channel.

This configuration prioritizes zen and calm in order to reduce distractions and 
maintain momentum when working inside of the terminal.

## Setup

Requires `zsh` and `git`. `fzf` (0.48 or newer) and `zoxide` are optional.

Clone the repository, or download and unpack its archive, then run the
installer from that folder:

```sh
bash install.sh                 # or: bash install.sh --user-host left
exec zsh
```

The installer replaces `~/.zshrc` and adds missing settings to `~/.zshenv`.
Before changing an existing file, it saves a `.bak-<date>-<time>` copy next to
it. Put your own aliases and settings in `~/.zshrc.local`, which the installer
never touches.

The first start needs internet access to download the plugins.

## Show user@hostname in the prompt

This is off unless you turn it on. Use `./install.sh --user-host left`, or set
this line in your own `~/.zshenv`, then run `exec zsh`:

```sh
ZSH_SHOW_USER_HOST=left   # or: right
```

