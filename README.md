# pi-drivers

Linux kernel modules for my Raspberry Pi 1 Model B+ (`pie-o-near`, ARMv6, Raspberry Pi OS Lite 32-bit).
The code lives on the Mac (git, VS Code); building and running happen on the Pi over SSH.

```
Mac: ~/Projects/pi-drivers  ──rsync──▶  pie:~/pi-drivers  ──make──▶  hello.ko, myled.ko
     (edit, git)                         (build, insmod)
```

## Modules
| Folder | What it does |
|---|---|
| `hello/` | Hello world with a `times` parameter: messages in the kernel log on load and unload |
| `myled/` | Character device `/dev/myled`: write `1`/`0`, read back the state (no GPIO yet) |

## Daily use in VS Code
| Action | How |
|---|---|
| Build all modules on the Pi | **Cmd+Shift+B** ("Pi: build all") |
| Other tasks | Cmd+Shift+P → **Tasks: Run Task** → `Pi: …` |
| Build / reload / load / unload one module | Open a file of that module, then run "Pi: … current module" |
| Watch the kernel log | "Pi: kernel log (follow)" (its own terminal panel) |

Compiler errors appear in the **Problems** panel and link to the files on the Mac.
`insmod` and `rmmod` need root: `sudo` on the Pi asks for the password in the terminal panel,
then remembers it for a few minutes.

## The same from Terminal
```bash
scripts/pi.sh build              # sync + build all (or: build hello)
scripts/pi.sh load hello times=3 # sudo insmod + last kernel messages
scripts/pi.sh unload hello
scripts/pi.sh reload myled       # build + unload + load
scripts/pi.sh log                # follow the kernel log (Ctrl+C stops)
scripts/pi.sh shell              # SSH into ~/pi-drivers on the Pi
```

Try `myled` after loading it (on the Pi, no sudo needed):
```bash
echo 1 > /dev/myled; cat /dev/myled; echo 0 > /dev/myled; dmesg | tail -2
```

## Code completion
`.pi-headers/` holds a copy of the Pi's kernel headers (not in git, ~61 MB) used by
`.vscode/c_cpp_properties.json`. After a kernel update on the Pi (`uname -r` changes), run
"Pi: fetch kernel headers" (`scripts/fetch-headers.sh`), and rebuild the modules.

## New module
1. `mkdir foo`, add `foo/foo.c` and a `foo/Makefile` (copy `hello/Makefile`, change `obj-m += foo.o`).
2. Add `foo` to `MODULES` in the top `Makefile`.

## Requirements
- `ssh pie` works with a key (`~/.ssh/config` entry `Host pie`).
- On the Pi: `build-essential` and the headers for the running kernel
  (`linux-headers-rpi-v6`, provides `/lib/modules/$(uname -r)/build`).
- Building is slow on the B+: about 25–45 s per module.
- Settings: `PI_HOST` (default `pie`) and `REMOTE_DIR` (default `pi-drivers`) environment variables.

## Notes
- Code is GPL-2.0 (required to use most kernel functions).
- A buggy module can freeze the Pi: everything important stays on the Mac, in git.
