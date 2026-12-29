#!/usr/bin/env bash
# End-to-end tests for bls.
#
# Part 1 diffs bls against GNU ls (/usr/bin/ls) on a shared fixture tree.
# Part 2 checks the features GNU ls does not have.
#
# Run from anywhere:  bash tests/integration.sh
# Env: BLS_BIN=/path/to/bls to test a prebuilt binary, GNU_LS=/path/to/ls.

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BLS="${BLS_BIN:-$ROOT/bls}"
GNU_LS="${GNU_LS:-/usr/bin/ls}"
BLOOD="${BLOOD:-$HOME/.blood/bin/blood}"

if [ ! -x "$BLS" ]; then
    echo "building bls with $BLOOD build ..."
    (cd "$ROOT" && PATH="$HOME/.blood/bin:$PATH" "$BLOOD" build) || exit 1
fi
if [ ! -x "$GNU_LS" ]; then
    echo "GNU ls not found at $GNU_LS" >&2
    exit 1
fi

VERSION=$(sed -n 's/^pub const VERSION: str = "\([^"]*\)"/\1/p' "$ROOT/options.blood")
CURRENT_USER=$(id -un)

PASS=0
FAIL=0
TMP="$(mktemp -d "${TMPDIR:-/tmp}/bls-test.XXXXXX")"
trap 'chmod -R u+rwX "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT

ok() { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; }

assert_eq() { # label got want
    if [ "$2" = "$3" ]; then ok "$1"; else
        bad "$1"
        printf '       got:  %q\n' "$2"
        printf '       want: %q\n' "$3"
    fi
}

assert_contains() { # label haystack needle
    case "$2" in
        *"$3"*) ok "$1" ;;
        *) bad "$1"; printf '       missing: %q\n       in: %s\n' "$3" "$2" ;;
    esac
}

assert_not_contains() { # label haystack needle
    case "$2" in
        *"$3"*) bad "$1"; printf '       unexpected: %q\n' "$3" ;;
        *) ok "$1" ;;
    esac
}

# ---------------------------------------------------------------------------
# Fixture tree
# ---------------------------------------------------------------------------
FX="$TMP/fx"
mkdir -p "$FX/dir1/sub" "$FX/empty" "$FX/with space"
printf 'hello' > "$FX/apple.txt"
printf 'hidden' > "$FX/.hidden"
printf '1' > "$FX/a1.txt"
printf '22' > "$FX/a2.txt"
printf '333' > "$FX/a10.txt"
python3 - "$FX/banana.log" <<'PY'
import sys
open(sys.argv[1], 'wb').write(b'x' * 1234)
PY
printf '#!/bin/sh\necho hi\n' > "$FX/exec.sh"
chmod 755 "$FX/exec.sh"
printf 'inner' > "$FX/dir1/inner.txt"
printf 'deep' > "$FX/dir1/sub/deep.txt"
printf 'with space' > "$FX/space name.txt"
printf 'z' > "$FX/Zeta.md"
mkdir -p "$FX/pkg"
printf 'fn main() {}\n' > "$FX/pkg/hello.blood"
printf 'print(1)\n' > "$FX/pkg/run.py"
printf '[package]\nname = "x"\n' > "$FX/pkg/Cargo.toml"
ln -s apple.txt "$FX/link"
ln -s nope "$FX/broken"
ln -s dir1 "$FX/linkdir"
mkfifo "$FX/pipe"
# Deterministic timestamps: apple.txt is old, everything else recent-looking.
touch -d '2020-01-02 03:04:05Z' "$FX/apple.txt"

# Names that exercise shell / C / escape quoting (ASCII only, so the
# comparison does not depend on the locale's character classification).
QFX="$TMP/qfx"
mkdir -p "$QFX"
touch "$QFX/plain" "$QFX/with space" "$QFX/it's" "$QFX/a*b" "$QFX/foo#bar" \
      "$QFX/tilde~" "$QFX/dollar$" "$QFX/semi;" "$QFX/amp&" "$QFX/hash#x" \
      "$QFX/normal-_.+@%,:=" "$QFX/a=b" "$QFX/bracket[1]" \
      "$QFX/new"$'\n'"line" "$QFX/tab"$'\t'"here"

echo "== GNU ls compatibility ($("$GNU_LS" --version | head -1)) =="

norm_gnu() {
    # GNU ls adds a SELinux/ACL indicator (. + @) after the 10-char mode.
    sed -E 's/([-dlbcps][-rwxsStT]{9})[.+@]/\1/g'
}
norm_err() {
    sed -E 's/^(ls|bls): /PROG: /'
}

cmp_gnu() {
    local label="$1"
    shift
    local g_out b_out g_err b_err g_rc b_rc
    g_out=$(cd "$FX" && LC_ALL=C TZ=UTC COLUMNS=80 "$GNU_LS" "$@" 2>"$TMP/g.err" | norm_gnu)
    g_rc=${PIPESTATUS[0]}
    b_out=$(cd "$FX" && LC_ALL=C TZ=UTC COLUMNS=80 "$BLS" "$@" 2>"$TMP/b.err" | norm_gnu)
    b_rc=${PIPESTATUS[0]}
    g_err=$(norm_err < "$TMP/g.err")
    b_err=$(norm_err < "$TMP/b.err")
    if [ "$g_out" = "$b_out" ] && [ "$g_err" = "$b_err" ] && [ "$g_rc" = "$b_rc" ]; then
        ok "$label"
    else
        bad "$label (args: $*)"
        if [ "$g_rc" != "$b_rc" ]; then
            echo "       exit: gnu=$g_rc bls=$b_rc"
        fi
        if [ "$g_out" != "$b_out" ]; then
            echo "       --- stdout diff (gnu vs bls) ---"
            diff <(printf '%s\n' "$g_out") <(printf '%s\n' "$b_out") | sed 's/^/       /' | head -30
        fi
        if [ "$g_err" != "$b_err" ]; then
            echo "       --- stderr diff (gnu vs bls) ---"
            diff <(printf '%s\n' "$g_err") <(printf '%s\n' "$b_err") | sed 's/^/       /' | head -20
        fi
    fi
}

cmp_gnu "default listing" .
cmp_gnu "-a" -a .
cmp_gnu "-A" -A .
cmp_gnu "-1" -1 .
cmp_gnu "-l" -l .
cmp_gnu "-ln" -ln .
cmp_gnu "-lg" -lg .
cmp_gnu "-lo" -lo .
cmp_gnu "-lG" -lG .
cmp_gnu "-lh" -lh .
cmp_gnu "-l --si" -l --si .
cmp_gnu "-l --time-style=long-iso" -l --time-style=long-iso .
cmp_gnu "-l --time-style=iso" -l --time-style=iso .
cmp_gnu "-l --time-style=full-iso" -l --time-style=full-iso .
cmp_gnu "--full-time" --full-time .
cmp_gnu "-lu" -lu .
cmp_gnu "-lc" -lc .
cmp_gnu "-li" -li .
cmp_gnu "-ls" -ls .
cmp_gnu "-lis" -lis .
cmp_gnu "-lgs" -lgs .
cmp_gnu "-lS" -lS .
cmp_gnu "-lt" -lt .
cmp_gnu "-lt" -lt .
cmp_gnu "-lX" -lX .
cmp_gnu "-U" -U .
cmp_gnu "-v" -v .
cmp_gnu "-r" -r .
cmp_gnu "-d" -d .
cmp_gnu "-d operands" -d apple.txt dir1 .
cmp_gnu "-R" -R .
cmp_gnu "-lR" -lR .
cmp_gnu "-aR" -aR .
cmp_gnu "-h" -h .
cmp_gnu "-s" -s .
cmp_gnu "-s -h" -s -h .
cmp_gnu "-s -h -C" -s -h -C .
cmp_gnu "-s -C" -s -C .
cmp_gnu "-s -x" -s -x .
cmp_gnu "-s -m" -s -m .
cmp_gnu "-F" -F .
cmp_gnu "-p" -p .
cmp_gnu "-C" -C .
cmp_gnu "-x" -x .
cmp_gnu "-m" -m .
cmp_gnu "-C -w 30" -C -w 30 .
cmp_gnu "-C -w 80" -C -w 80 .
cmp_gnu "-CF -w 80" -CF -w 80 .
cmp_gnu "-CF -w 79" -CF -w 79 .
cmp_gnu "-CF -w 81" -CF -w 81 .
cmp_gnu "-C -w0" -C -w0 .
cmp_gnu "-x -w0" -x -w0 .
cmp_gnu "-m -w0" -m -w0 .
cmp_gnu "-m -w 40" -m -w 40 .
cmp_gnu "-s -m" -s -m .
cmp_gnu "--tabsize=0 -C" --tabsize=0 -C .
cmp_gnu "-CF" -CF .
cmp_gnu "-I pattern" -I '*.txt' .
cmp_gnu "-I still applies with -a" -a -I '*.txt' .
cmp_gnu "--hide pattern" --hide 'a*' .
cmp_gnu "--hide is overridden by -a" -a --hide '*.txt' .
cmp_gnu "multiple file and dir operands" apple.txt dir1 .
cmp_gnu "multiple dir operands" dir1 empty .
cmp_gnu "missing operand keeps listing" nonexistent .
cmp_gnu "only missing operand" nonexistent
cmp_gnu "symlink to file" link
cmp_gnu "long symlink to file" -l link
cmp_gnu "symlink to dir lists contents" linkdir
cmp_gnu "long symlink to dir" -l linkdir
cmp_gnu "long symlink to dir with slash" -l linkdir/
cmp_gnu "-H follows command-line symlink" -lH linkdir
cmp_gnu "-L on a clean tree" -lL dir1
cmp_gnu "group directories first" --group-directories-first .
cmp_gnu "group directories first -r" --group-directories-first -r .
cmp_gnu "group directories first -S -r" --group-directories-first -S -r .
cmp_gnu "--sort=size" --sort=size .
cmp_gnu "--sort=version" --sort=version .
cmp_gnu "--time=atime -t" --time=atime -t .
cmp_gnu "--group-directories-first -l" -l --group-directories-first .

# Quoting styles, compared on the ASCII-only quoting fixture.
cmp_quote() {
    local label="$1"
    shift
    local g b
    g=$(cd "$QFX" && LC_ALL=C "$GNU_LS" -1 "$@" | norm_gnu)
    b=$(cd "$QFX" && LC_ALL=C "$BLS" -1 "$@" | norm_gnu)
    if [ "$g" = "$b" ]; then ok "$label"; else
        bad "$label"
        diff <(printf '%s\n' "$g") <(printf '%s\n' "$b") | sed 's/^/       /'
    fi
}
cmp_quote "quoting literal" --quoting-style=literal
cmp_quote "quoting shell" --quoting-style=shell
cmp_quote "quoting shell-always" --quoting-style=shell-always
cmp_quote "quoting shell-escape" --quoting-style=shell-escape
cmp_quote "quoting shell-escape-always" --quoting-style=shell-escape-always
cmp_quote "quoting c" --quoting-style=c
cmp_quote "quoting escape" --quoting-style=escape

# Permissions / exit codes on an unreadable directory (skip if root).
if [ "$(id -u)" != "0" ]; then
    ERR="$TMP/err"
    mkdir -p "$ERR/locked"
    touch "$ERR/ok"
    chmod 000 "$ERR/locked"
    g_out=$("$GNU_LS" -R "$ERR" 2>"$TMP/g.err"); g_rc=$?
    b_out=$("$BLS" -R "$ERR" 2>"$TMP/b.err"); b_rc=$?
    assert_eq "-R unreadable subdir exit code" "$b_rc" "$g_rc"
    assert_eq "-R unreadable subdir stdout" "$b_out" "$g_out"
    assert_eq "-R unreadable subdir message" "$(norm_err < "$TMP/b.err")" "$(norm_err < "$TMP/g.err")"
    "$GNU_LS" "$ERR/locked" >/dev/null 2>"$TMP/g.err"; g_rc=$?
    "$BLS" "$ERR/locked" >/dev/null 2>"$TMP/b.err"; b_rc=$?
    assert_eq "unreadable dir operand exit code" "$b_rc" "$g_rc"
    assert_eq "unreadable dir operand message" "$(norm_err < "$TMP/b.err")" "$(norm_err < "$TMP/g.err")"
    chmod 755 "$ERR/locked"
fi

# A dangling symlink during -lL is a minor problem (exit 1), like GNU ls.
if [ "$(id -u)" != "0" ]; then
    B="$TMP/brokenlist"
    mkdir -p "$B"
    ln -s nope "$B/broken"
    touch "$B/ok"
    "$GNU_LS" -lL "$B" >/dev/null 2>"$TMP/g.err"; g_rc=$?
    "$BLS" -lL "$B" >/dev/null 2>"$TMP/b.err"; b_rc=$?
    assert_eq "-lL dangling symlink exit code" "$b_rc" "$g_rc"
    assert_eq "-lL dangling symlink message" "$(norm_err < "$TMP/b.err")" "$(norm_err < "$TMP/g.err")"
fi

# Symlink loops must terminate, like GNU ls -RL.
LOOP="$TMP/loop"
mkdir -p "$LOOP/a"
ln -s .. "$LOOP/a/up"
ln -s . "$LOOP/self"
g_out=$(cd "$LOOP" && LC_ALL=C timeout 5 "$GNU_LS" -RL . 2>"$TMP/g.err"); g_rc=$?
b_out=$(cd "$LOOP" && LC_ALL=C timeout 5 "$BLS" -RL . 2>"$TMP/b.err"); b_rc=$?
assert_eq "-RL loop exit code" "$b_rc" "$g_rc"
assert_eq "-RL loop stdout" "$b_out" "$g_out"
assert_eq "-RL loop message" "$(norm_err < "$TMP/b.err")" "$(norm_err < "$TMP/g.err")"
tree_loop=$(cd "$LOOP" && LC_ALL=C timeout 5 "$BLS" --tree -L . 2>"$TMP/b.err"); rc_loop=$?
assert_contains "--tree -L reports loop entries" "$(cat "$TMP/b.err")" "not listing already-listed directory"
assert_contains "--tree -L still renders the tree" "$tree_loop" "├── a"
json_loop=$(cd "$LOOP" && LC_ALL=C timeout 5 "$BLS" --json -RL . 2>"$TMP/b.err")
if python3 - "$json_loop" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
assert [g["path"] for g in d["groups"]] == [".", "./a"]
PY
then ok "--json -RL terminates on a loop"; else bad "--json -RL terminates on a loop"; fi

echo
echo "== bls extensions =="

# --header
hdr_default=$(cd "$FX" && LC_ALL=C TZ=UTC "$BLS" -l --time-style=long-iso)
assert_not_contains "header is off for piped -l by default" "$hdr_default" "Permissions"
hdr_never=$(cd "$FX" && LC_ALL=C TZ=UTC "$BLS" -l --header=never --time-style=long-iso)
assert_not_contains "--header=never hides the header" "$hdr_never" "Permissions"
hdr_always=$(cd "$FX" && LC_ALL=C TZ=UTC "$BLS" -l --header=always --time-style=long-iso)
hdr_first=$(printf '%s\n' "$hdr_always" | head -1)
hdr_second=$(printf '%s\n' "$hdr_always" | sed -n '2p')
assert_eq "--header=always first line is the title row" "$hdr_first" "Permissions Links User    Group   Size Date Modified    Name"
assert_contains "--header=always puts total under the title" "$hdr_second" "total "
hdr_is=$(cd "$FX" && LC_ALL=C TZ=UTC "$BLS" -l --header=always -i -s --time-style=long-iso)
assert_contains "--header=always adds Inode and Blocks titles" "$(printf '%s\n' "$hdr_is" | head -1)" "Inode Blocks Permissions"
hdr_col=$(cd "$FX" && LC_ALL=C TZ=UTC "$BLS" -l --header=always --color=always --time-style=long-iso)
assert_contains "--header=always is bold when colored" "$hdr_col" $'\x1b[1mPermissions\x1b[0m'
hdr_tree=$(cd "$FX" && LC_ALL=C TZ=UTC "$BLS" --tree -l --header=always --depth 1)
assert_contains "--tree -l --header=always starts with the title row" "$hdr_tree" "Permissions"
assert_contains "--tree -l --header=always still draws the tree" "$hdr_tree" "├── Zeta.md"

# --tree
tree_out=$(cd "$FX" && LC_ALL=C "$BLS" --tree)
tree_expected='├── Zeta.md
├── a1.txt
├── a10.txt
├── a2.txt
├── apple.txt
├── banana.log
├── broken
├── dir1
│   ├── inner.txt
│   └── sub
│       └── deep.txt
├── empty
├── exec.sh
├── link
├── linkdir
├── pipe
├── pkg
│   ├── Cargo.toml
│   ├── hello.blood
│   └── run.py
├── space name.txt
└── with space'
assert_eq "--tree draws the whole tree" "$tree_out" "$tree_expected"

depth_out=$(cd "$FX" && LC_ALL=C "$BLS" --tree --depth 1)
assert_contains "--tree --depth 1 hides grandchildren" "$depth_out" "├── dir1"$'\n'"├── empty"
assert_not_contains "--tree --depth 1 has no inner.txt" "$depth_out" "inner.txt"

T_out=$(cd "$FX" && LC_ALL=C "$BLS" -T --depth=1)
assert_eq "-T is an alias for --tree" "$T_out" "$depth_out"

tree_a=$(cd "$FX" && LC_ALL=C "$BLS" --tree -a --depth 1)
assert_contains "--tree -a includes hidden files" "$tree_a" ".hidden"
assert_not_contains "--tree -a does not descend into . or .." "$tree_a" ".."

tree_l=$(cd "$FX" && LC_ALL=C "$BLS" --tree -l --time-style=long-iso --depth 1)
assert_contains "--tree -l keeps long metadata on every row" "$tree_l" "drwxr-xr-x"
assert_contains "--tree -l shows connectors after metadata" "$tree_l" "├── Zeta.md"

tree_i=$(cd "$FX" && LC_ALL=C "$BLS" --tree -i -s --depth 1)
assert_contains "--tree -i -s keeps inline columns" "$tree_i" "├── Zeta.md"

# --summary
sum_out=$(cd "$FX" && LC_ALL=C "$BLS" --summary)
sum_expected='Zeta.md
a1.txt
a10.txt
a2.txt
apple.txt
banana.log
broken
dir1
empty
exec.sh
link
linkdir
pipe
pkg
space name.txt
with space
Summary: 8 files, 4 directories, 3 symlinks, 1 other, 1274 bytes'
assert_eq "--summary counts files and totals sizes" "$sum_out" "$sum_expected"

tree_sum=$(cd "$FX" && LC_ALL=C "$BLS" --tree --summary)
assert_contains "--summary --tree counts nested nodes" "$tree_sum" "Summary: 13 files, 5 directories, 3 symlinks, 1 other, 1326 bytes"

sum_R=$(cd "$FX" && LC_ALL=C "$BLS" -R --summary)
assert_contains "-R --summary prints a summary per directory" "$sum_R" "Summary: 1 file, 1 directory, 0 symlinks, 0 others, 5 bytes"

# --du
du_out=$(cd "$FX" && LC_ALL=C "$BLS" -l --du -h --time-style=long-iso)
assert_contains "--du shows recursive apparent size for dir1" "$du_out" "   9 "
assert_contains "--du shows 0 for an empty directory" "$du_out" "   0 "
tree_du=$(cd "$FX" && LC_ALL=C "$BLS" --tree --du -l --time-style=long-iso --depth 1)
assert_contains "--du works with --tree" "$tree_du" "dir1"

# --hash
H="$TMP/hello.txt"
printf 'hello' > "$H"
h1=$("$BLS" -l --hash --time-style=long-iso "$H")
assert_contains "--hash uses BLAKE3 by default" "$h1" "ea8f163db386"
h2=$("$BLS" -l --hash=xxh64 --time-style=long-iso "$H")
assert_contains "--hash=xxh64 uses xxHash64" "$h2" "26c7827d889f6da3"
h3=$("$BLS" --hash "$H")
assert_contains "--hash alone implies long format" "$h3" "-rw-r--r--"
hd=$("$BLS" -l --hash --time-style=long-iso "$FX" | grep ' dir1$')
assert_eq "directories get an empty hash column" "${hd##* }" "dir1"

# --icons
ic=$(cd "$FX" && LC_ALL=C "$BLS" --icons=always -1)
assert_contains "--icons=always shows folder glyph" "$ic" $'\uf07b dir1'
assert_contains "--icons=always shows markdown glyph" "$ic" $'\ue609 Zeta.md'
ic_bare=$(cd "$FX" && LC_ALL=C "$BLS" --icons -1)
assert_contains "--icons without a value enables icons" "$ic_bare" $'\uf07b dir1'
BINFX="$TMP/binfx"
mkdir -p "$BINFX"
printf '\x7fELF' > "$BINFX/assembleml"
chmod 755 "$BINFX/assembleml"
printf 'x' > "$BINFX/libtest.so"
printf 'x' > "$BINFX/obj.o"
printf 'x' > "$BINFX/data.bin"
printf 'x' > "$BINFX/plain.xyz"
ic_bin=$(cd "$BINFX" && LC_ALL=C "$BLS" --icons=always -1)
assert_contains "--icons=always uses the gear for executables" "$ic_bin" $'\uf085 assembleml'
assert_contains "--icons=always uses the gear for .so files" "$ic_bin" $'\uf085 libtest.so'
assert_contains "--icons=always uses the gear for .o files" "$ic_bin" $'\uf085 obj.o'
assert_contains "--icons=always uses the gear for .bin files" "$ic_bin" $'\uf085 data.bin'
assert_contains "--icons=always keeps the plain file icon for unknown extensions" "$ic_bin" $'\uf15b plain.xyz'
ic_pkg=$(cd "$FX" && LC_ALL=C "$BLS" --icons=always -1 pkg)
assert_contains "--icons=always shows blood glyph" "$ic_pkg" $'\uf0c3 hello.blood'
assert_contains "--icons=always shows python glyph" "$ic_pkg" $'\ue606 run.py'
ic_auto=$(cd "$FX" && LC_ALL=C "$BLS" -1)
assert_not_contains "icons are off when not a tty" "$ic_auto" $'\uf07b'

# --color
col=$(cd "$FX" && LS_COLORS='di=01;31:ex=01;32:*.txt=04;33:or=40;31;01' "$BLS" --color=always -1)
assert_contains "--color=always colors directories" "$col" $'\x1b[01;31mdir1\x1b[0m'
assert_contains "--color=always colors extensions" "$col" $'\x1b[04;33ma1.txt\x1b[0m'
assert_contains "--color=always colors executables" "$col" $'\x1b[01;32mexec.sh\x1b[0m'
assert_contains "--color=always colors orphan symlinks" "$col" $'\x1b[40;31;01mbroken\x1b[0m'
PERM="$TMP/permdirs"
mkdir -p "$PERM/world" "$PERM/sticky" "$PERM/stickyonly" "$PERM/plain"
chmod 777 "$PERM/world"
chmod 1777 "$PERM/sticky"
chmod 1755 "$PERM/stickyonly"
pcol=$(cd "$PERM" && env -u LS_COLORS "$BLS" --color=always -1)
assert_contains "world-writable directories use foreground color, not a fill" "$pcol" $'\x1b[01;35mworld\x1b[0m'
assert_contains "sticky world-writable directories use foreground color, not a fill" "$pcol" $'\x1b[01;35msticky\x1b[0m'
assert_contains "sticky-only directories use foreground color, not a fill" "$pcol" $'\x1b[01;36mstickyonly\x1b[0m'
assert_not_contains "default palette has no green background fill" "$pcol" $'\x1b[34;42m'
assert_not_contains "default palette has no sticky background fill" "$pcol" $'\x1b[30;42m'
assert_not_contains "default palette has no blue background fill" "$pcol" $'\x1b[37;44m'
nocol=$(cd "$FX" && LS_COLORS='di=01;31' "$BLS" --color=never -1)
assert_not_contains "--color=never emits no escapes" "$nocol" $'\x1b'
autocol=$(cd "$FX" && LS_COLORS='di=01;31' "$BLS" -1)
assert_not_contains "color auto is off when piped" "$autocol" $'\x1b'

# long-format field colors
lcol=$(cd "$FX" && TZ=UTC LS_COLORS='di=01;31:*.txt=04;33' "$BLS" --color=always -l --time-style=long-iso)
assert_contains "--color=always -l colors dir type char" "$lcol" $'\x1b[1;34md\x1b[0m'
assert_contains "--color=always -l colors read bit" "$lcol" $'\x1b[1;33mr\x1b[0m'
assert_contains "--color=always -l colors write bit" "$lcol" $'\x1b[1;31mw\x1b[0m'
assert_contains "--color=always -l colors execute bit" "$lcol" $'\x1b[1;32mx\x1b[0m'
assert_contains "--color=always -l colors link count" "$lcol" $'\x1b[35m1\x1b[0m'
assert_contains "--color=always -l colors owner/group" "$lcol" $'\x1b[33m'"$CURRENT_USER"$'\x1b[0m'
assert_contains "--color=always -l colors sizes" "$lcol" $'\x1b[1;32m1234\x1b[0m'
assert_contains "--color=always -l colors dates" "$lcol" $'\x1b[34m2020-01-02 03:04\x1b[0m'
assert_contains "--color=always -l still colors names" "$lcol" $'\x1b[04;33ma1.txt\x1b[0m'
lcol_never=$(cd "$FX" && "$BLS" --color=never -l --time-style=long-iso)
assert_not_contains "--color=never -l emits no escapes" "$lcol_never" $'\x1b'
lcol_auto=$(cd "$FX" && "$BLS" -l --time-style=long-iso)
assert_not_contains "color auto is off for piped -l" "$lcol_auto" $'\x1b'
tree_col=$(cd "$FX" && "$BLS" --color=always --tree -l --depth 1)
assert_contains "--tree -l --color colors metadata" "$tree_col" $'\x1b[1;33mr\x1b[0m'

# --hyperlink
hl=$(cd "$FX" && PWD="$FX" "$BLS" --hyperlink=always -1 apple.txt)
assert_contains "--hyperlink wraps names in OSC 8" "$hl" $'\x1b]8;;file://'"$FX"/'apple.txt'$'\x1b\\apple.txt\x1b]8;;\x1b\\'
no_hl=$(cd "$FX" && PWD="$FX" "$BLS" -1 apple.txt)
assert_not_contains "hyperlink auto is off when piped" "$no_hl" $'\x1b]8'

# --sort=natural / --sort=size
nat=$(cd "$FX" && LC_ALL=C "$BLS" --sort=natural -1 | grep -E '^a[0-9]')
nat_expected='a1.txt
a2.txt
a10.txt'
assert_eq "--sort=natural orders a2 before a10" "$nat" "$nat_expected"
nat_v=$(cd "$FX" && LC_ALL=C "$BLS" -v -1 | grep -E '^a[0-9]')
assert_eq "-v orders a1, a2, a10" "$nat_v" "$nat_expected"

sized=$(cd "$FX" && LC_ALL=C "$BLS" --sort=size -1 | head -1)
assert_eq "--sort=size puts the largest file first" "$sized" "banana.log"

# --json
json_out=$(cd "$FX" && LC_ALL=C "$BLS" --json)
if EXPECTED_VERSION="$VERSION" python3 - "$json_out" <<'PY'
import json, os, sys
d = json.loads(sys.argv[1])
assert d["version"] == os.environ["EXPECTED_VERSION"]
g = d["groups"][0]
assert g["path"] == "."
assert g["summary"]["files"] == 8
assert g["summary"]["directories"] == 4
assert g["summary"]["symlinks"] == 3
assert g["summary"]["others"] == 1
by = {e["name"]: e for e in g["entries"]}
assert by["apple.txt"]["type"] == "file"
assert by["apple.txt"]["size"] == 5
assert by["apple.txt"]["mode"] == "-rw-r--r--"
assert by["apple.txt"]["mode_octal"] == "0644"
assert by["dir1"]["type"] == "directory"
assert by["link"]["type"] == "symlink"
assert by["link"]["target"] == "apple.txt"
assert by["broken"]["type"] == "symlink"
assert by["broken"]["target"] == "nope"
assert by["exec.sh"]["mode"] == "-rwxr-xr-x"
assert by["dir1"]["children"] == []
PY
then ok "--json emits a complete document with metadata"; else bad "--json emits a complete document with metadata"; fi

json_tree=$(cd "$FX" && LC_ALL=C "$BLS" --json --tree)
if python3 - "$json_tree" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
g = d["groups"][0]
by = {e["name"]: e for e in g["entries"]}
assert [c["name"] for c in by["dir1"]["children"]] == ["inner.txt", "sub"]
assert [c["name"] for c in by["dir1"]["children"][1]["children"]] == ["deep.txt"]
assert g["summary"]["files"] == 13
assert g["summary"]["directories"] == 5
PY
then ok "--json --tree nests children"; else bad "--json --tree nests children"; fi

json_R=$(cd "$FX" && LC_ALL=C "$BLS" --json -R)
if python3 - "$json_R" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
assert [g["path"] for g in d["groups"]] == [".", "./dir1", "./dir1/sub", "./empty", "./pkg", "./with space"]
PY
then ok "--json -R emits one group per directory"; else bad "--json -R emits one group per directory"; fi

json_hash=$(cd "$FX" && LC_ALL=C "$BLS" --json --hash "$H")
if python3 - "$json_hash" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
e = d["groups"][0]["entries"][0]
assert e["hash"] == "ea8f163db386"
assert e["size"] == 5
PY
then ok "--json includes hashes"; else bad "--json includes hashes"; fi

# --git (needs git)
if command -v git >/dev/null 2>&1; then
    GR="$TMP/gitrepo"
    mkdir -p "$GR/sub"
    (
        cd "$GR"
        git init -q -b main
        git config user.email test@example.com
        git config user.name Test
    )
    echo 'one' > "$GR/tracked.txt"
    echo 'sub' > "$GR/sub/inside.txt"
    echo 'keep' > "$GR/clean.txt"
    git -C "$GR" add .
    git -C "$GR" commit -qm init
    echo 'two' >> "$GR/tracked.txt"
    echo 'new' > "$GR/new.txt"
    echo 'changed' >> "$GR/sub/inside.txt"
    echo 'untracked' > "$GR/sub/extra.txt"
    echo '*.ignored' > "$GR/.gitignore"
    echo 'x' > "$GR/a.ignored"
    git -C "$GR" add .gitignore
    git -C "$GR" commit -qm gitignore

    git_out=$(cd "$GR" && LC_ALL=C "$BLS" --git)
    assert_contains "--git prints the branch" "$git_out" "On branch main"
    assert_contains "--git marks modified files" "$git_out" "tracked.txt -M"
    assert_contains "--git marks untracked files" "$git_out" "new.txt -N"
    assert_contains "--git marks ignored files" "$git_out" "a.ignored -I"
    assert_contains "--git marks clean files" "$git_out" "clean.txt --"
    assert_contains "--git aggregates dirty subdirectories" "$git_out" "sub -M"

    git_l=$(cd "$GR" && LC_ALL=C "$BLS" --git -l --time-style=long-iso)
    assert_contains "--git -l adds a status column" "$git_l" "-M tracked.txt"
    assert_contains "--git -l marks untracked" "$git_l" "-N new.txt"
    assert_contains "--git -l marks clean files" "$git_l" "-- clean.txt"

    git_sub=$(cd "$GR/sub" && LC_ALL=C "$BLS" --git)
    assert_contains "--git in a subdirectory maps paths relative to it" "$git_sub" "inside.txt -M"
    assert_contains "--git in a subdirectory marks untracked" "$git_sub" "extra.txt -N"

    git_tree=$(cd "$GR" && LC_ALL=C "$BLS" --git --tree)
    assert_contains "--git --tree marks nested entries" "$git_tree" "extra.txt -N"
    assert_contains "--git --tree shows connectors" "$git_tree" "├──"
    assert_contains "--git --tree shows branch" "$git_tree" "On branch main"

    git_hdr=$(cd "$GR" && LC_ALL=C TZ=UTC "$BLS" -l --header=always --git --time-style=long-iso)
    assert_contains "--header=always adds Git when --git is active" "$git_hdr" "Git Name"

    git_col=$(cd "$GR" && LC_ALL=C "$BLS" --git --color=always -l --time-style=long-iso)
    assert_contains "--git colors modified status" "$git_col" $'\x1b[33m-M\x1b[0m'
    assert_contains "--git colors untracked status" "$git_col" $'\x1b[32m-N\x1b[0m'
    assert_contains "--git colors ignored status" "$git_col" $'\x1b[90m-I\x1b[0m'
    assert_contains "--git colors clean status" "$git_col" $'\x1b[2m--\x1b[0m'


    git_json=$(cd "$GR" && LC_ALL=C "$BLS" --git --json)
    if python3 - "$git_json" <<'PY'
import json, sys
d = json.loads(sys.argv[1])
g = d["groups"][0]
assert g["git_branch"] == "main"
by = {e["name"]: e for e in g["entries"]}
assert by["tracked.txt"]["git"] == "-M"
assert by["new.txt"]["git"] == "-N"
assert by["sub"]["git"] == "-M"
assert by["clean.txt"]["git"] == "--"
assert by["a.ignored"]["git"] == "-I"
PY
    then ok "--git --json emits branch and statuses"; else bad "--git --json emits branch and statuses"; fi

    # outside a repo, --git must not fail
    out_nogit=$(cd "$TMP" && LC_ALL=C "$BLS" --git "$H"); rc_nogit=$?
    assert_eq "--git outside a repo still succeeds" "$rc_nogit" "0"
    assert_eq "--git outside a repo omits the git column" "$out_nogit" "$H"
else
    echo "  skip --git tests (git not installed)"
fi

# CLI help/version/errors
help_out=$("$BLS" --help)
assert_contains "--help mentions Usage" "$help_out" "Usage: bls [OPTION]... [FILE]..."
assert_contains "--help documents --tree" "$help_out" "--tree"
assert_contains "--help documents --git" "$help_out" "--git"
assert_contains "--help documents --hash" "$help_out" "--hash"
assert_contains "--help documents --json" "$help_out" "--json"
assert_contains "--help documents --tabsize" "$help_out" "--tabsize"
assert_eq "--version prints name and version" "$("$BLS" --version)" "bls $VERSION"

"$BLS" --definitely-not-an-option >"$TMP/o" 2>"$TMP/e"; rc=$?
assert_eq "unknown option exits 2" "$rc" "2"
assert_contains "unknown option message" "$(cat "$TMP/e")" "bls: unrecognized option '--definitely-not-an-option'"
assert_contains "unknown option hint" "$(cat "$TMP/e")" "Try 'bls --help' for more information."

"$BLS" "$TMP/nonexistent" >"$TMP/o" 2>"$TMP/e"; rc=$?
assert_eq "missing operand exits 2" "$rc" "2"
assert_eq "missing operand message" "$(cat "$TMP/e")" "bls: cannot access '$TMP/nonexistent': No such file or directory"
assert_eq "missing operand writes nothing to stdout" "$(cat "$TMP/o")" ""

# parse error on bad long option value
"$BLS" --sort=nope . >"$TMP/o" 2>"$TMP/e"; rc=$?
assert_eq "bad option value exits 2" "$rc" "2"
assert_contains "bad option value message" "$(cat "$TMP/e")" "invalid argument 'nope' for '--sort'"

# multiple operands: file group first, then sorted directory headers
multi2=$(cd "$FX" && LC_ALL=C "$BLS" -1 apple.txt dir1)
assert_contains "multiple operands prints dir header" "$multi2" "dir1:"
assert_contains "multiple operands prints file first" "$multi2" "apple.txt"

# man page and shell completions
if command -v groff >/dev/null 2>&1; then
    man_txt=$(groff -man -Tutf8 "$ROOT/man/bls.1" 2>"$TMP/man.err"); rc=$?
    assert_eq "man page renders with groff" "$rc" "0"
    assert_eq "man page has no groff errors" "$(cat "$TMP/man.err")" ""
    assert_contains "man page documents --tree" "$man_txt" "--tree"
    assert_contains "man page documents --header" "$man_txt" "--header"
    assert_contains "man page documents --git" "$man_txt" "--git"
fi
assert_contains "man page source documents --tree" "$(cat "$ROOT/man/bls.1")" "tree"
assert_contains "man page source documents --header" "$(cat "$ROOT/man/bls.1")" "header"
bash -n "$ROOT/completions/bls.bash" 2>"$TMP/bash.err"; rc=$?
assert_eq "bash completion parses" "$rc" "0"
if command -v fish >/dev/null 2>&1; then
    fish -n "$ROOT/completions/bls.fish" 2>"$TMP/fish.err"; rc=$?
    assert_eq "fish completion parses" "$rc" "0"
fi

echo
echo "passed=$PASS failed=$FAIL"
if [ "$FAIL" -ne 0 ]; then
    exit 1
fi
exit 0
