# bash completion for bls

_bls() {
    local cur prev
    cur="${COMP_WORDS[COMP_CWORD]}"
    prev=""
    if (( COMP_CWORD > 0 )); then
        prev="${COMP_WORDS[COMP_CWORD - 1]}"
    fi

    local all_opts="
        -a --all -A --almost-all -d --directory -R --recursive -r --reverse
        -t -c -u -S -X -U -v -h --human-readable --si -i --inode -s --size
        -F --classify -p --file-type -m -C -x -1 -w --width
        -I --ignore --hide -L --dereference -H --dereference-command-line
        --group-directories-first --tabsize -l -n --numeric-uid-gid -g -o
        -G --no-group --full-time --time --time-style --header --no-header
        --color --colour --icons --hyperlink --indicator-style --quoting-style
        -T --tree --depth --git --hash --sort --json --summary --du
        --help --version
    "

    local whens="always auto never"

    # Complete --option=value forms.
    if [[ "$cur" == --*=* ]]; then
        local opt="${cur%%=*}"
        local val="${cur#*=}"
        local choices=""
        case "$opt" in
            --sort) choices="name time size extension ext natural version none" ;;
            --time) choices="atime access use ctime status mtime modify" ;;
            --time-style) choices="full-iso long-iso iso locale" ;;
            --color|--colour|--header|--icons|--hyperlink|--git) choices="$whens" ;;
            --hash) choices="blake3 b3 xxh64 xxhash" ;;
            --indicator-style) choices="none slash file-type classify" ;;
            --quoting-style) choices="literal shell shell-always shell-escape shell-escape-always c escape" ;;
        esac
        if [[ -n "$choices" ]]; then
            COMPREPLY=( $(compgen -W "$choices" -P "$opt=" -- "$val") )
            return 0
        fi
    fi

    # Values for options taking a separate argument.
    case "$prev" in
        --sort)
            COMPREPLY=( $(compgen -W "name time size extension ext natural version none" -- "$cur") )
            return 0
            ;;
        --time)
            COMPREPLY=( $(compgen -W "atime access use ctime status mtime modify" -- "$cur") )
            return 0
            ;;
        --time-style)
            COMPREPLY=( $(compgen -W "full-iso long-iso iso locale" -- "$cur") )
            return 0
            ;;
        --indicator-style)
            COMPREPLY=( $(compgen -W "none slash file-type classify" -- "$cur") )
            return 0
            ;;
        --quoting-style)
            COMPREPLY=( $(compgen -W "literal shell shell-always shell-escape shell-escape-always c escape" -- "$cur") )
            return 0
            ;;
        --width|-w|--depth|--tabsize)
            COMPREPLY=()
            return 0
            ;;
        --ignore|-I|--hide)
            COMPREPLY=( $(compgen -f -- "$cur") )
            return 0
            ;;
    esac

    if [[ "$cur" == -* ]]; then
        COMPREPLY=( $(compgen -W "$all_opts" -- "$cur") )
        return 0
    fi

    COMPREPLY=( $(compgen -f -- "$cur") )
}

complete -o filenames -F _bls bls
