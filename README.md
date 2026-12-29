# bls

`bls` is an alternative to [eza](https://github.com/eza-community/eza) and GNU `ls`, written in
[Blood](https://blood-lang.org) (v0.0.19). It keeps the familiar GNU `ls` flag surface and adds the
things I keep reaching for another tool to do: a built-in tree view, git status per entry, content
hashes, opt-in Nerd Font icons, JSON output, directory totals, recursive sizes, hyperlinks, column
headers and colored long-format fields.

It uses only the Blood standard library. The manifest adds `ffi: Ffi {}` for `std.os.Libc`, which is
how it reaches `lstat`/`stat`.

## Installation

Requires Blood v0.0.19 and Clang 16+ on Linux x86-64.

### From source

```sh
git clone https://github.com/abhi-vmlinuz/blood-ls.git
cd blood-ls
make build
make install        # installs to ~/.local by default
bls --help
```

`make install` installs the binary, man page and shell completions under `$(PREFIX)`, which defaults
to `$HOME/.local`:

- `$(PREFIX)/bin/bls`
- `$(PREFIX)/share/man/man1/bls.1`
- `$(PREFIX)/share/bash-completion/completions/bls`
- `$(PREFIX)/share/fish/vendor_completions.d/bls.fish`
- `$(PREFIX)/share/zsh/site-functions/_bls`

Make sure `$HOME/.local/bin` is on your `PATH`. To install system-wide instead, build as your user and
copy only the already-built files as root:

```sh
make build
sudo make install-only PREFIX=/usr/local
```

### Prebuilt packages

Every [GitHub release](https://github.com/abhi-vmlinuz/blood-ls/releases) is built and signed by
[ship](https://github.com/abhi-vmlinuz/ship) and provides linux/amd64 assets:

- tarball: `blood-ls_<version>_linux_amd64.tar.gz` (`bls`, `README.md`, `man/bls.1`, `completions/`)
- Debian/Ubuntu: `bls_<version>_amd64.deb`
- Fedora/RHEL: `bls-<version>-1.x86_64.rpm`
- Void Linux: `bls-<version>_1.x86_64.xbps`

Examples:

```sh
sudo apt install ./bls_<version>_amd64.deb
sudo dnf install ./bls-<version>-1.x86_64.rpm
```

For a compressed install, download a tarball from the releases page and copy `bls` into a directory on
your `PATH`; the `man/` and `completions/` directories inside the archive can be copied to the paths
listed above.

### Make targets

```sh
make help          # list targets
make build         # compile ./bls
make check         # typecheck and ownership check
make lint          # Blood lints
make test          # Blood unit tests
make integration   # GNU ls differential suite (builds first)
make install       # build and install binary, man page and completions
make uninstall     # remove installed files from $(PREFIX)
make clean         # remove ./bls
```

The binary is not installed over `/usr/bin/ls`; run it as `./bls` or use `make install`.

## Tests

```sh
make test            # 43 Blood unit tests
make integration     # CLI + GNU ls differential suite
make lint
```

`tests/integration.sh` builds a fixture tree, diffs stdout, stderr and exit codes against `/usr/bin/ls`
over a wide set of flag combinations, then asserts the output of every `bls` extension. It exits non-zero
on the first failing category and prints the diff.

## Packaging and releases

Packaging and releases are managed with [ship](https://github.com/abhi-vmlinuz/ship). `ship.toml`
is committed in this repository and the project is registered with ship on this machine.

```sh
ship status blood-ls        # branch, tag, adapter, targets and version sources
ship version blood-ls       # current version read from package.blood and options.blood
ship release blood-ls --dry-run   # full plan without changing anything
ship release blood-ls       # bump, build, package, sign, tag and publish
ship verify blood-ls        # re-download and verify the published signature/checksums
```

Configuration in `ship.toml`:

- Forge/repo: `github` / `abhi-vmlinuz/blood-ls`
- Adapter: `generic`, running
  `PATH="$HOME/.blood/bin:$PATH" blood build --release -o "$OUT_DIR/bls"`
- Targets: `linux/amd64` (add `linux/arm64` once a compatible aarch64 linker/sysroot is available)
- Version sources: `package.blood` (`version: "{{version}}"`), `options.blood`
  (`pub const VERSION: str = "{{version}}"`) and `man/bls.1` (`bls {{version}}`), so `ship version`
  and `ship release` bump all three
- Package formats: `tar.gz`, `deb`, `rpm`, `xbps`
- Payload: `README.md`, `man/` (`man/bls.1`) and `completions/` (`bls.bash`, `bls.fish`,
  `bls.zsh`). Native packages install them through ship's conventional paths:
  `/usr/share/man/man1/bls.1`, bash, fish and zsh completion directories.
- Signing key: uses the global ship key from `~/.config/ship/config.toml`

No GitHub Actions workflow is required; ship builds, signs and publishes the release from the
machine with `gh` authenticated.

## What it does

### Coming from eza

`bls` follows GNU `ls` semantics where eza differs, so a few flags need a small translation:

- `-h` is human-readable sizes (GNU). The column header is automatic on a terminal; use
  `--header=always` for a header in a pipe, or `--header=never` to hide it.
- `-a` includes `.` and `..`. Use `-A` to include hidden entries without those two rows.
- Icons are off by default. Pass `--icons` (or `--icons=auto` / `--icons=always`).
- `--tree` (or `-T`) is built in; `--depth=N` is the tree depth limit.
- `--git` uses eza-style two-character status codes (`-M`, `M-`, `-N`, `N-`, `-I`, `-D`, `R-`, `-U`,
  `--`) and prints `On branch NAME` when inside a repository.
- `--color=always` colors both names and long-format fields. `--header=always` works together with
  `--git`, `--hash`, `-i` and `-s`.
- eza-only flags such as `--git-ignore`, `--only-dirs`, `--only-files`, `--mounts`, `--absolute`,
  `--octal-permissions`, `--color-scale` and `EZA_COLORS` themes are not implemented.

Common alias translation:

```sh
# eza
eza -lah --git --group-directories-first
# bls, eza-like (hidden entries without . and ..)
bls -lAh --git --group-directories-first
# bls, GNU-like (includes . and ..)
bls -lah --git --group-directories-first
```

### The GNU ls baseline

Common flags behave like GNU `ls`:

```
-a -A -1 -C -x -m -w/--width -l -n -o -g -G -d -R -r -t -c -u -S -X -U -v
-h --si -i -s -F -p -I/--ignore --hide --color --group-directories-first
--full-time --time --time-style --tabsize --sort --quoting-style --indicator-style
-L -H --help --version
```

Long format prints the mode string, link count, owner and group (resolved from `/etc/passwd` and
`/etc/group`, numeric with `-n`), human-readable sizes, GNU-style dates, `total N` lines, symlink
targets, device major/minor numbers and the classic permission/type bits. Column output matches GNU's
`calculate_columns` fitting and tab/space padding, including `-C`, `-x`, `-m`, `-F`, `-i`, `-s` and
`-w0` (unlimited width). `-C`/`-x`/`-m` also support `COLUMNS` and the terminal width.

### Features GNU ls does not have

| Flag | Behavior |
|---|---|
| `-T`, `--tree[=DEPTH]`, `--depth=N` | Draws a tree with `├──`/`└──`/`│` connectors. Works with `-l`, colors, icons, git status, hashing and `--du`. `-a` includes hidden entries but never descends into `.` or `..`. |
| `--git[=WHEN]` | Runs `git status --porcelain=v2 -z` once per listed directory (plus `git rev-parse --show-prefix` for subdirectories) and adds a status column (`M`, `A`, `D`, `R`, `U`, `??`, `!!`). Prints `On branch NAME` and aggregates directory status. Default `never`; bare `--git` means `always`. |
| `--hash[=blake3\|xxh64]` | Adds a short content-hash column for regular files. BLAKE3 is truncated to 12 hex digits, XXH64 prints all 16. Files are streamed in 64 KiB chunks. Bare `--hash` selects BLAKE3 and implies long format when no format flag was given. |
| `--icons[=auto\|always\|never]` | Nerd Font icon before each name, chosen by file type and extension. Off by default; `--icons` turns icons on, `--icons=auto` shows them on a terminal only. Executables and common binary files (`.o`, `.a`, `.so`, `.bin`, `.elf`, `.exe`, `.dll`, `.dylib`, `.wasm`, `.class`, `.jar`, `.pyc`, `.pyd`, `.deb`, `.rpm`) use a gear icon. |
| `--json` | Emits one JSON document describing every operand group, entry and summary. See the schema below. |
| `--summary` | Prints a totals line after each listing: `Summary: 3 files, 1 directory, 2 symlinks, 0 others, 43 bytes`. In tree mode it counts every node in the tree. |
| `--du` | Replaces a directory's own size with the recursive apparent size of its contents (regular file sizes plus symlink lengths, never following symlinks). Combine with `-h` for `1.3K` style totals. |
| `--sort=name\|time\|size\|ext\|natural\|none` | Adds `natural` (digit runs compared by value). `-v` is the same natural order. |
| `--hyperlink[=auto\|always\|never]` | Wraps names in OSC 8 `file://` links. Auto on a terminal. |
| `--header[=auto\|always\|never]`, `--no-header` | Prints a column title row in long format (`Permissions`, `Links`, `User`, `Group`, `Size`, `Date Modified`, `Git`, `Hash`, `Name`, plus `Inode`/`Blocks` when selected). Auto is on for terminal long listings and off for pipes. |

On a terminal, `bls` defaults to colored columns with hyperlinks; icons stay off until `--icons` is
passed. When the output is piped, colors and hyperlinks default to off too, so scripts see plain names.
`--color=always` selects the GNU default name palette (or `LS_COLORS`), `--color=never` disables
escapes, and `--icons=always` / `--hyperlink=always` force those features into a pipe.

Long listings color more than the file name. Permission bits get their own colors: read bits yellow,
write bits red, execute bits green, special bits magenta, absent bits dim, and the leading type character
follows the file kind. Link counts and inodes are purple, blocks are cyan, owners and groups are yellow,
sizes are green, timestamps are blue, and tree guides are dim. `LS_COLORS` still controls the name,
file-type and extension colors. The built-in default palette is foreground-only: world-writable and
sticky directories (for example mode `0777` or `1777`) get magenta/cyan foreground text instead of
GNU ls's default background fills. An explicit `LS_COLORS` value containing background codes is still
honored. The long-format field palette is fixed; `--color=never` and `--color=auto` on a pipe turn all
of it off.

### Examples

```sh
# Tree with details, two levels deep
bls --tree -l --depth 2

# Git status column plus branch header
bls --git -l

# Find duplicate files by content hash
bls -l --hash *.tar.gz

# Machine-readable listing
bls --json --icons=never | python3 -m json.tool

# Directory sizes and a summary
bls -l --du -h --summary
```

Tree output:

```
├── Zeta.md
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
└── with space
```

Git status in a repo with a modified file, a deleted file and an untracked directory:

```
On branch main
total 4
-rw-r--r-- 1 user user   7 2026-12-24 19:07 M  a.txt
drwxr-xr-x 3 user user 100 2026-12-24 19:07 D  sub
```

`--git -l` uses eza-style two-character status codes: first character is the
staged/index state, second is the worktree state. `-M` means modified in the
worktree, `M-` means staged modified, `-N` means untracked/new, `N-` staged
new, `-I` ignored, `-D`/`D-` deleted, `R-` renamed, `-U` conflict, and `--`
clean. Outside a git repository `--git` is a no-op and no Git column is shown.

`--hash -l`:

```
-rw-r--r-- 1 user user    5 2020-01-02 08:34 ea8f163db386 apple.txt
```

### JSON schema

```json
{
  "version": "0.1.0",
  "groups": [
    {
      "path": "dir",
      "git_branch": "",
      "summary": {
        "files": 3,
        "directories": 1,
        "symlinks": 0,
        "others": 0,
        "total_size": 43
      },
      "entries": [
        {
          "name": "file.txt",
          "path": "dir/file.txt",
          "type": "file",
          "mode": "-rw-r--r--",
          "mode_octal": "0644",
          "inode": 12345,
          "nlink": 1,
          "uid": 1000,
          "gid": 1000,
          "owner": "user",
          "group": "user",
          "size": 12,
          "blocks": 8,
          "mtime": 1700000000,
          "mtime_ns": 0,
          "ctime": 1700000000,
          "atime": 1700000000,
          "target": "",
          "git": "",
          "hash": "",
          "du_size": 0,
          "children": []
        }
      ]
    }
  ]
}
```

- `path` in an entry is the path used to reach it (for a directory operand's entries it is `operand/name`).
- `mode` is the 10-character mode string; `mode_octal` is the four-digit permission word.
- `blocks` is raw `st_blocks` (512-byte units).
- `target`, `git` and `hash` are empty strings when not applicable.
- `du_size` is populated only when `--du` was given.
- `children` is populated only in `--tree` mode.
- `--json -R` emits one group per directory in the same order as the text listing.
- `type` is one of `file`, `directory`, `symlink`, `fifo`, `socket`, `char_device`, `block_device`, `other`.

## Source layout

| File | Responsibility |
|---|---|
| `main.blood` | Entry point, option resolution, operand classification, flat/tree/recursive orchestration, JSON dispatch, error/exit-status handling. |
| `options.blood` | `Options` model and the argv parser (bundled short flags, `--opt=value`, `--opt value`, `--`, help/version text). |
| `model.blood` | `Entry`, `StatInfo`, `Summary`, `EntryKind`, `st_mode` type bits, shared constants. |
| `listing.blood` | `lstat`/`stat` via `std.os.Libc` + `std.sys.stat_*`, symlink target reads, cycle keys, `list_dir`, ignore globs, recursive `--du` sizing. |
| `users.blood` | `/etc/passwd` and `/etc/group` lookup tables. |
| `sorting.blood` | Name, time, size, extension, natural and directory-first ordering, reverse handling. |
| `theme.blood` | `LS_COLORS` parser, default palette, file-type/extension color selection, Nerd Font icons, quoting styles, display width, classifier suffix. |
| `render.blood` | `Ctx`, permission/mode/octal formatting, GNU-style human sizes, block counts, date/time styles, long-format rows, summaries. |
| `columns.blood` | GNU `calculate_columns` port for `-C`/`-x`, tab-aware `indent`, `-m` comma wrapping, inline inode/block prefixes. |
| `tree.blood` | Recursive tree construction with depth limit, `--du` accumulation, git/hash decoration, and rendering. |
| `gitinfo.blood` | Git invocation and porcelain-v2 parser (ordinary, rename, unmerged, untracked, ignored records). |
| `hashing.blood` | Streamed BLAKE3 and XXH64 file hashing. |
| `jsonout.blood` | JSON string escaping and schema emission. |
| `bls_tests.blood` | Blood unit tests for parsers, formatters, layout, quoting, colors, git parsing and `--du`/hash glue. |
| `tests/integration.sh` | GNU `ls` differential tests and extension assertions. |

## GNU compatibility notes and deliberate differences

- `-T` is repurposed as `--tree`; GNU's `-T/--tabsize` is available as `--tabsize=COLS`.
- `--hash` implies long format only when no explicit format flag (`-1`, `-C`, `-x`, `-m`, `-l`) was given.
- File names that are not valid UTF-8 are skipped, because `std.os.list_dir` yields UTF-8 names only.
- SELinux/ACL indicators after the mode string (`.`, `+`, `@`) are not printed.
- With `-L`, a dangling symlink is reported on standard error and left out; GNU prints an `l??????????` placeholder row.
- `bls` handles `-RL` and `--tree -L` directory loops with an active-directory check and reports
  `not listing already-listed directory`, matching GNU's message for recursive listings.
- `--color` supports the common `LS_COLORS` keys (`di ln ex fi or mi su sg tw ow st bd cd pi so do rs mh`
  and `*.suffix`, matched case-insensitively). `ln=target`, capability (`ca`) and multi-hardlink (`mh`)
  special coloring are not implemented. Long-format field colors (permissions, links, owner, group,
  size, date, inode, blocks) are built in and are not read from `LS_COLORS`.
- Quoting matches GNU for `literal`, `shell`, `shell-always`, `shell-escape`, `shell-escape-always`, `c`
  and `escape` on ASCII names. Non-ASCII characters are printed as UTF-8 rather than octal-escaped.
- Date formatting uses the `std.time` civil-date engine (English month/weekday names, TZ respected) and
  supports `locale`, `iso`, `long-iso`, `full-iso` and `+FORMAT` with the `std.time.push_civil`
  directives plus `%z`. It is not the full `strftime` grammar.
- Tree listings do not print a `total` line; `--summary` adds the totals footer.
- GNU flags not implemented: `-D/--dired`, `-Z/--context`, `-b/--escape`, `-B/--ignore-backups`, `-f`,
  `-k`, `-N/--literal`, `-q/--hide-control-chars`, `--show-control-chars`, `-Q/--quote-name`,
  `--format=WORD`, `--block-size=SIZE`, `--author`, `--zero`,
  `--dereference-command-line-symlink-to-dir`, and `--sort=width`.
