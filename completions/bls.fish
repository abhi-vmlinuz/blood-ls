# fish completion for bls

complete -c bls -f

# Core listing options
complete -c bls -s a -l all -d 'do not ignore entries starting with .'
complete -c bls -s A -l almost-all -d 'do not list implied . and ..'
complete -c bls -s d -l directory -d 'list directories themselves, not their contents'
complete -c bls -s R -l recursive -d 'list subdirectories recursively'
complete -c bls -s r -l reverse -d 'reverse order while sorting'
complete -c bls -s t -d 'sort by time, newest first'
complete -c bls -s c -d 'with -lt: sort/show by ctime'
complete -c bls -s u -d 'with -lt: sort/show by atime'
complete -c bls -s S -d 'sort by file size, largest first'
complete -c bls -s X -d 'sort by extension'
complete -c bls -s U -d 'do not sort; list entries in directory order'
complete -c bls -s v -d 'natural (version) sort'
complete -c bls -s h -l human-readable -d 'print sizes like 1K 234M 2G'
complete -c bls -l si -d 'use powers of 1000, not 1024'
complete -c bls -s i -l inode -d 'print the index number of each file'
complete -c bls -s s -l size -d 'print the allocated size of each file, in 1K blocks'
complete -c bls -s F -l classify -d 'append indicator (one of */=@|) to entries'
complete -c bls -s p -l file-type -d 'append / to directories'
complete -c bls -s m -d 'fill width with a comma separated list of entries'
complete -c bls -s C -d 'list entries by columns'
complete -c bls -s x -d 'list entries by lines instead of by columns'
complete -c bls -s 1 -d 'list one file per line'
complete -c bls -s w -l width -x -a '40 60 80 100 120' -d 'set output width'
complete -c bls -s I -l ignore -r -F -d 'do not list entries matching shell PATTERN'
complete -c bls -l hide -r -F -d 'do not list entries matching shell PATTERN'
complete -c bls -s L -l dereference -d 'show information for symlink targets'
complete -c bls -s H -l dereference-command-line -d 'follow symlinks listed on the command line'
complete -c bls -l group-directories-first -d 'group directories before files'
complete -c bls -l tabsize -x -a '0 4 8' -d 'set tab stops every COLS columns'

# Long format
complete -c bls -s l -d 'use a long listing format'
complete -c bls -s n -l numeric-uid-gid -d 'like -l, but list numeric user and group IDs'
complete -c bls -s g -d 'like -l, but do not list owner'
complete -c bls -s o -d 'like -l, but do not list group'
complete -c bls -s G -l no-group -d 'in a long listing, do not print group names'
complete -c bls -l full-time -d 'like -l --time-style=full-iso'
complete -c bls -l time -x -a 'mtime modify atime access use ctime status' -d 'select the time field to show or sort by'
complete -c bls -l time-style -x -a 'full-iso long-iso iso locale' -d 'select the date format'
complete -c bls -l header -a 'always auto never' -d 'print a column header row in long format'
complete -c bls -l no-header -d 'same as --header=never'

# Display and color
complete -c bls -l color -a 'always auto never' -d 'colorize names and long-format fields'
complete -c bls -l colour -a 'always auto never' -d 'alias for --color'
complete -c bls -l icons -a 'always auto never' -d 'show file-type icons'
complete -c bls -l hyperlink -a 'always auto never' -d 'hyperlink file names'
complete -c bls -l indicator-style -x -a 'none slash file-type classify' -d 'select indicator style'
complete -c bls -l quoting-style -x -a 'literal shell shell-always shell-escape shell-escape-always c escape' -d 'select quoting style'

# bls extensions
complete -c bls -s T -l tree -d 'draw a tree instead of a flat listing'
complete -c bls -l depth -x -a '1 2 3 4 5 6' -d 'maximum tree depth'
complete -c bls -l git -a 'always auto never' -d 'show git branch and per-entry status'
complete -c bls -l hash -a 'blake3 xxh64' -d 'show a short content hash'
complete -c bls -l sort -x -a 'name time size extension ext natural version none' -d 'choose the sort field'
complete -c bls -l json -d 'emit a machine-readable JSON document'
complete -c bls -l summary -d 'print counts and total size after each listing'
complete -c bls -l du -d 'show recursive apparent size for directories'
complete -c bls -l help -d 'display help and exit'
complete -c bls -l version -d 'output version information and exit'

# Positional file operands
complete -c bls -F -d 'file or directory'
