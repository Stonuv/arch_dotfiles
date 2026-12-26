[[ -o interactive ]] || return
(( ${+_arch_dotfiles_loaded} )) && return
typeset -g _arch_dotfiles_loaded=1

: ${HISTFILE:=$HOME/.zsh_history}
HISTSIZE=30000
SAVEHIST=20000
setopt append_history hist_ignore_dups hist_ignore_space
bindkey -e
if (( ! $+functions[compdef] )); then
    autoload -Uz compinit
    compinit
fi
alias ff=fastfetch
alias gs='git status -sb'
alias ll='ls -lah --color=auto'
if (( $+commands[starship] )); then
    export STARSHIP_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
    eval "$(starship init zsh)"
fi
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    if [[ -r /usr/share/zsh/plugins/$plugin/$plugin.zsh ]]; then
        source "/usr/share/zsh/plugins/$plugin/$plugin.zsh"
    fi
done
unset plugin
