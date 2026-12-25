#compdef bls

# zsh completion for bls

_bls() {
    _arguments -s -S \
        '(-a --all)'{-a,--all}'[do not ignore entries starting with .]' \
        '(-A --almost-all)'{-A,--almost-all}'[do not list implied . and ..]' \
        '(-d --directory)'{-d,--directory}'[list directories themselves, not their contents]' \
        '(-R --recursive)'{-R,--recursive}'[list subdirectories recursively]' \
        '(-r --reverse)'{-r,--reverse}'[reverse order while sorting]' \
        '(-t)-t[sort by time, newest first]' \
        '(-c)-c[with -lt: sort/show by ctime]' \
        '(-u)-u[with -lt: sort/show by atime]' \
        '(-S)-S[sort by file size, largest first]' \
        '(-X)-X[sort by extension]' \
        '(-U)-U[do not sort; list entries in directory order]' \
        '(-v)-v[natural (version) sort]' \
        '(-h --human-readable)'{-h,--human-readable}'[print sizes like 1K 234M 2G]' \
        '--si[use powers of 1000, not 1024]' \
        '(-i --inode)'{-i,--inode}'[print the index number of each file]' \
        '(-s --size)'{-s,--size}'[print the allocated size of each file, in 1K blocks]' \
        '(-F --classify)'{-F,--classify}'[append indicator (one of */=@|) to entries]' \
        '(-p --file-type)'{-p,--file-type}'[append / to directories]' \
        '(-m)-m[fill width with a comma separated list of entries]' \
        '(-C)-C[list entries by columns]' \
        '(-x)-x[list entries by lines instead of by columns]' \
        '(-1)-1[list one file per line]' \
        '(-w --width)'{-w,--width}'[set output width]:columns:' \
        '(-I --ignore)'{-I,--ignore}'[do not list entries matching shell PATTERN]:pattern:' \
        '--hide[do not list entries matching shell PATTERN]:pattern:' \
        '(-L --dereference)'{-L,--dereference}'[show information for symlink targets]' \
        '(-H --dereference-command-line)'{-H,--dereference-command-line}'[follow symlinks listed on the command line]' \
        '--group-directories-first[group directories before files]' \
        '--tabsize[set tab stops every COLS columns]:columns:' \
        '(-l)-l[use a long listing format]' \
        '(-n --numeric-uid-gid)'{-n,--numeric-uid-gid}'[like -l, but list numeric user and group IDs]' \
        '(-g)-g[like -l, but do not list owner]' \
        '(-o)-o[like -l, but do not list group]' \
        '(-G --no-group)'{-G,--no-group}'[in a long listing, do not print group names]' \
        '--full-time[like -l --time-style=full-iso]' \
        '--time[select the time field to show or sort by]:field:(mtime modify atime access use ctime status)' \
        '--time-style[select the date format]:style:(full-iso long-iso iso locale)' \
        '--header[print a column header row in long format]::when:(always auto never)' \
        '--no-header[same as --header=never]' \
        '--color[colorize names and long-format fields]::when:(always auto never)' \
        '--colour[alias for --color]::when:(always auto never)' \
        '--icons[show file-type icons]::when:(always auto never)' \
        '--hyperlink[hyperlink file names]::when:(always auto never)' \
        '--indicator-style[select indicator style]:style:(none slash file-type classify)' \
        '--quoting-style[select quoting style]:style:(literal shell shell-always shell-escape shell-escape-always c escape)' \
        '(-T --tree)'{-T,--tree}'[draw a tree instead of a flat listing]::depth:' \
        '--depth[maximum tree depth]:depth:' \
        '--git[show git branch and per-entry status]::when:(always auto never)' \
        '--hash[show a short content hash]::algorithm:(blake3 xxh64)' \
        '--sort[choose the sort field]:field:(name time size extension ext natural version none)' \
        '--json[emit a machine-readable JSON document]' \
        '--summary[print counts and total size after each listing]' \
        '--du[show recursive apparent size for directories]' \
        '--help[display help and exit]' \
        '--version[output version information and exit]' \
        '*:file:_files'
}

_bls "$@"
