# Retain existing confirmation behavior; never block non-TTY / CI shells.
if [[ -o interactive && -o shinstdin && -t 0 && -t 1 && -z ${TMUX:-} && ${CI:-} != true && ${ZSH_TMUX_PROMPT:-1} == 1 ]] && (( $+commands[tmux] )); then
    if tmux has-session 2>/dev/null; then
        print 'There are tmux sessions:'
        print '---------------------------------'
        tmux ls
        print '---------------------------------'
        if read -r '_zsh_tmux_answer?Attach? [Y/n] '; then
            case $_zsh_tmux_answer in
                ''|y|Y|yes|YES) tmux attach ;;
            esac
        fi
        unset _zsh_tmux_answer
    fi
fi
