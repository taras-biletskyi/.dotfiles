# Fedora 43 → 45 upgrade notes (for future LLM / human sessions)

Written 2026-12-28 on branch `f45-upgrade`. Sections 0-10 were written **before** the upgrade (research on the F43 machine), 11-20 are the log of
the upgrade day, 21-22 are the plan and review list for the next session.

> **READ FIRST (status at the end of day 1, 2026-12-28):** the upgrade to Fedora 45 is **done and working** (Hyprland 0.57.2 on the Lua config, nvim 0.13 with
> nvim-treesitter `main`, all tracked dotfile tools checked). The file is chronological, so early sections contain "expected / UNVERIFIED / still to do" statements
> that were resolved later; they are marked **[DONE]**, **[RESOLVED]** or **[SUPERSEDED]**. **The only live to-do list is §21** (plan for tomorrow, including
> the decisions the user has to make); §22 is the what's-new/deprecated review it refers to. Where an early section and a later one disagree, the later one wins.

## 0. Machine / context

- Host `autism-machine`, user `taras`. ThinkPad E14 Gen 7 AMD (Ryzen, amdgpu, Intel AX210 BT). Hyprland + GDM, GNOME also installed.
- `/` and `/home` are btrfs subvolumes (`root`, `home`) on LUKS. `/boot` is ext4 (~1.4 GB free).
- Upgrade path: F43 → F45 directly (F43 EOL was 2026-12-02; F45 released 2026-11-03). `dnf system-upgrade download --releasever=45` + `dnf offline reboot`.
- Fallback sessions: **GNOME** (select in GDM) if Hyprland won't start. Old F43 kernels stay in `/boot`.
- Backup (made before the upgrade): external Seagate, LUKS + btrfs, label `backup`, holds read-only snapshots
  `root-f43-pre-upgrade` and `home-f43-pre-upgrade` (btrfs send/receive). The same snapshots also exist on the internal
  filesystem top-level (mount with `-o subvolid=5`). Rollback idea: snapshot the `root-f43-pre-upgrade` subvolume to a new
  rw subvolume and boot with `rootflags=subvol=<name>` (also fix fstab/crypttab paths).
- The Hyprland packages came from the **solopasha/hyprland COPR, which is abandoned** (rawhide only). That is why the Hyprland
  stack has to be replaced rather than upgraded. The replacement is **lionheartp/Hyprland** COPR (the one the official wiki recommends for Fedora;
  has F44/F45 chroots, no F43 chroot).

## 1. Upgrade procedure (order matters) - [DONE, kept as a record and as a template for the next release upgrade]

1. Commit/stash dotfiles. Refresh `fedora/installed_packages.txt`. Backup + snapshots done.
2. `sudo dnf upgrade --refresh` on F43, reboot.
3. Remove solopasha Hyprland packages + repo (otherwise `distro-sync` to F45 fails on libhyprutils/libdisplay-info deps; with `--allowerasing` it
   silently removes hyprland, hyprlock, hypridle, hyprpicker, aquamarine, xdg-desktop-portal-hyprland, nwg-panel):
   `hyprland hyprland-uwsm uwsm hyprlock hypridle hyprpicker aquamarine xdg-desktop-portal-hyprland swww nwg-panel hyprland-qtutils` and the `hypr*` libs
   (`dnf list installed | grep -i solopasha`). Remove `/etc/yum.repos.d/_copr:copr.fedorainfracloud.org:solopasha:hyprland.repo`.
   Work from the GNOME session during this window.
4. Re-run `sudo dnf --releasever=45 distro-sync --assumeno` until clean (a dry run on F43 showed 2270 upgrades, 130 installs, ~4 GiB download).
5. `sudo dnf system-upgrade download --releasever=45` → `sudo dnf offline reboot` (keep on AC).
6. After F45: `sudo dnf copr enable lionheartp/Hyprland`, install `hyprland hyprlock hypridle hyprpicker xdg-desktop-portal-hyprland awww hyprland-guiutils`
   (check each exists in the COPR; Hyprland there was 0.57.2). Install ashell 0.12.x (section 3). Link configs (`move_script.sh` / `files_to_track.txt`).
7. Run the verification checklist in section 10.

Other F45 package facts: PostgreSQL stays 18.3; `mysql` becomes a 9.7 **client only** (no server installed here); Python → 3.15; golang → 1.27;
RPM 6.1 enforces package signatures (Slack repo has `gpgcheck=0` – fix or expect a failure); `zoom` and `bottom` are `@commandline` installs (won't update);
oo7 replaces gnome-keyring (automatic migration – check Chrome/gh/JetBrains/Slack logins).

## 2. Hyprland 0.51 → 0.57 (the big one)

Files: `fedora/hyprland.conf` (old, hyprlang), **`fedora/hyprland.lua` (new)**, `files_to_track.txt` (maps both into `~/.config/hypr/`).

**Hyprland ≥ 0.57 does not read `hyprland.conf` at all.** Without `~/.config/hypr/hyprland.lua` it generates a default one and ignores the `.conf`.
Hyprland 0.51 (F43) ignores `.lua`, so both files can sit side by side. Keep `hyprland.conf` until the Lua config is proven.
No automatic converter exists. `hyprctl reload full-reset` switches between Lua and hyprlang at runtime.

Breaking changes crossed (0.51→0.57):
- 0.53: `windowrulev2` removed → `hl.window_rule({ match = {...}, effect = ... })`.
- 0.54: `togglesplit` dispatcher removed → `hl.dsp.layout("togglesplit")`.
- 0.55: `dwindle:pseudotile` and `decoration:shadow:ignore_window` removed.
- 0.57: Lua config only. `tap-to-click` is now `tap_to_click`. Regexes are RE2 (**no lookahead** – the old `class:^jetbrains-(?!toolbox)` never worked and was redundant).
- `start-hyprland` is the new launch wrapper; `hyprland-guiutils` replaces `hyprland-qtutils` (hard dependency).
- **`hyprctl keyword …` is not in the 0.57 docs** (assume gone). Use `hyprctl eval '<lua>'`, `hyprctl dispatch 'hl.dsp...'`, `hyprctl switchxkblayout`.
  `hyprctl dispatch dpms on` became `hyprctl dispatch 'hl.dsp.dpms({ action = "enable" })'`.

Translation done in `hyprland.lua` (binds: `binde`→`{repeating=true}`, `bindl`→`{locked=true}`, `bindel`→both, `bindm`→`{mouse=true}`; `exec-once`→`hl.on("hyprland.start", …)`;
workspace selectors `m~N`, `r±1`, `e±1`, `previous_per_monitor`, `empty` are unchanged and passed as strings to `hl.dsp.focus/window.move({workspace=…})`).

**Verified before the upgrade (2026-12-28):** `hyprland.lua` was parsed by the real Hyprland 0.57.2 from the lionheartp COPR inside a throwaway
Fedora 45 container: `config ok`, exit 0. Reproduce (needs rootless podman; no sudo):
```
podman run --rm -v ~/.dotfiles/fedora:/cfg:ro,Z registry.fedoraproject.org/fedora:45 bash -c '
 dnf -y copr enable lionheartp/Hyprland && dnf -y install hyprland
 mkdir -p /tmp/xdg && chmod 700 /tmp/xdg; export XDG_RUNTIME_DIR=/tmp/xdg
 Hyprland --i-am-really-stupid --verify-config -c /cfg/hyprland.lua   # first run segfaults (container artifact); run it twice'
```
This checks syntax, option names/limits and dispatcher constructors only – **not runtime behaviour**. It caught two real problems that are already fixed:
`extend_border_grab_area` max is 100 (the old conf had 300), and `window.resize` rejects `"5%"` strings (now pixel steps of 60 in `resizeStep`; the old conf resized by 5%).
A deliberately broken copy (unknown option, missing dispatcher) was flagged correctly, so the check is not vacuous.

**Was UNVERIFIED at runtime - [RESOLVED: the user tested all binds in the first 0.57 session (§15), everything works, monitor switching and resize included]. Only if a bind misbehaves later, check these first:**
- `SUPER+ALT+hjkl` resize now moves by 60 px instead of 5 % of the window; adjust `resizeStep`.
- `hl.dsp.focus({ monitor = "-1" })` / `window.move({ monitor = "-1" })` as "previous monitor" (legacy `focusmonitor -1`, `movewindow mon:-1`). Fall back to `"left"/"right"` or monitor names.
- `follow = true` on `window.move` was set explicitly to mimic `movetoworkspace` (which follows). Default is undocumented.
- The `SUPER + C` "move to empty workspace" bind was already flagged BUG in the old config.
- `hyprctl switchxkblayout all 0` is used instead of `hyprctl keyword input:kb_layout us` for "reset to US before locking". Works because layouts are `us,ru,ua` (index 0 = us).
- Whether `hyprlock` / `hypridle` from the COPR still accept the existing `hyprlock.conf` / `hypridle.conf` (hyprlang, should be unchanged).
- `awww-daemon && random_wallpaper.sh` in autostart (same pattern as the old swww line).

Compat helpers (work on both 0.51 and 0.57, version-detected via `hyprctl version -j`): `fedora/hypr_compat.sh` (`dpms on|off`, `opacity A I`),
used by `hypridle.conf` and `toggle_opacity.sh`. `switch_keyboard_layout.sh` is now just `hyprctl switchxkblayout all next`.

Debug: `hyprctl configerrors`, `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua`, `journalctl --user -b | grep -i hypr`,
`~/.cache/hyprland/hyprlandCrashReport*.txt`, `hyprctl repl 'hl.get_active_window().class'`.

## 3. Status bar, wallpaper, notifications, lock

- **ashell** (`/usr/local/bin/ashell`, hand-installed, config `fedora/ashell/config.toml`): installed 0.8.0 **breaks on Hyprland 0.57 workspaces** [DONE: 0.12.1 is installed and running, the only open item is the config-warning check in §21 B]; fixed in **0.12.x**
  ("support Hyprland 0.57 workspace identity", 0.12.1). The 0.8.0 binary also links versioned libs (`libpulsecommon-17.0`, `libFLAC.so.14`, …) that may not exist on F45 → replace it with the 0.12.1 release asset (RPM/tar.xz from github.com/MalpenZibo/ashell).
  Config compat 0.8→0.12 **unchecked**. Known breaking items: 0.10 added a `[logging]` section (top-level `log_level` may now belong there), PascalCase enums for `ToastPosition`/`TrayClickAction` (not used here), 0.9 refactored palette config
  (our `[appearance.*]` blocks may warn). Since 0.10 unknown fields only log warnings. Run `ashell` from a terminal and read the output.
  `lock_cmd` in the config already updated to `hyprctl switchxkblayout all 0 && …`.
- **swww → awww**: same project, renamed (Codeberg `LGFae/awww`), same CLI/flags; binaries `awww`, `awww-daemon`. 0.12 BREAKING: cache moved to `$XDG_CACHE_HOME/awww/<version>` (set a wallpaper once).
  `awww query` also has `--json`. `random_wallpaper.sh` picks `awww` if present else `swww`, and still parses `image: ` from `query`. [VERIFIED 2026-12-28: the timer changes the wallpaper on both outputs.]
  The systemd user units `random-wallpaper.service/.timer` (created per `fedora_wayland_stuff.sh`) call that script and should keep working.
- **swaync** 0.10.1 → 0.12.6 (used for notifications via `swaync-client` in ashell). No swaync config is tracked in this repo (`~/.config/swaync` absent). 0.12 deprecated the JSON icon-size properties (moved to CSS) – only matters if a custom config appears.
- `mako` config is tracked but ashell uses swaync; ignore unless swaync is dropped.
- **hyprlock/hypridle**: configs are hyprlang; unchanged; `hypridle` is running. [The power button works since the user's logind fix, §15.]

## 4. Neovim 0.11.6 → 0.13.0  (config adapted on this branch; the finish steps below are [DONE], the final state is in §19)

F45 ships neovim 0.13.0 (F43: 0.11.6). Files: `nvim/lua/plugins.lua`, `nvim/lua/plugins/tree.lua`, `nvim/lua/plugins/tree_textobjects.lua`, `nvim/lua/plugins/lsp_cmp.lua`, `nvim/lazy-lock.json`.

**Why it would have broken:** `nvim-treesitter` was pinned to `branch = "master"` (lock: `42fc28b`, the archive commit). That branch is frozen and incompatible with Neovim >= 0.12
(errors such as `attempt to call method 'range' (a nil value)` in `query_predicates.lua`, `module 'nvim-treesitter.configs' not found`, `attempt to call field 'install' (a nil value)`).
`main` is a full rewrite: Neovim >= 0.12 and `tree-sitter-cli` >= 0.26.1 **from the package manager, not npm**. `nvim-treesitter-textobjects` was already on `main` (lazy picked the default branch) but
`tree_textobjects.lua` still used the old `require("nvim-treesitter.configs")` table, which `main` ignores, so the textobject maps were already dead on 0.11.

**What changed (4 commits, `git log --oneline -- nvim`), explained for the human:**
1. `tree_textobjects.lua` rewritten for the `main` API: `require("nvim-treesitter-textobjects").setup({select=…, move=…})` + one `vim.keymap.set` per mapping. Same keys as before:
   select `ak ik af if ac ic al il as`, move `]k ]f ]] ]l ]s ]z` / `]K ]F ][ ]L ]S ]Z` / `[k [f [[ [l [s [z` / `[K [F [] [L [S [Z`.
   Only difference: `@scope` is now `@local.scope` (query group `locals`); `@fold` uses group `folds`. Works on 0.11.6 today too (tested headless: `vaf` selects the whole function linewise, maps exist).
2. `tree.lua` now branches on `vim.fn.has("nvim-0.12")`. On 0.11 it is the old `nvim-treesitter.configs` setup (unchanged behaviour, size guard and markdown regex highlighting kept).
   On >= 0.12 it calls `require("nvim-treesitter").install({ ~53 languages })` (async, skips installed ones) and a `FileType` autocmd does `vim.treesitter.start(buf)` + `indentexpr`,
   with the same 2 MB size guard, and `vim.bo.syntax = "ON"` for markdown (replaces `additional_vim_regex_highlighting` for the obsidian plugin). `zsh → bash` parser registration kept.
3. `plugins.lua`: `branch = vim.fn.has("nvim-0.12") == 1 and "main" or "master"` for nvim-treesitter.
4. `lsp_cmp.lua`: `require("lspconfig.ui.windows")` wrapped in `pcall` (newer nvim-lspconfig removed it with `:LspInfo`; use `:checkhealth vim.lsp`).

**Tested before the upgrade** (sandbox in `/tmp/opencode/nv13`, official neovim 0.13.0 tarball + `nvim-treesitter` `main` + textobjects `main`, isolated XDG dirs, using the real `tree.lua`/`tree_textobjects.lua`):
all 53 requested parsers install (`jsonc` and `tmux` are not valid in `main`, removed from the list); Lua/zsh(bash)/markdown highlighting active; `indentexpr` set; markdown with fenced code blocks parses
with injections without error (this is the case that crashed `master` on 0.12); `vaf` selects the function; `]f` and `as` mapped.
**Was NOT tested then:** the complete config with all plugins on 0.13. [RESOLVED: the user ran the full config and two `:checkhealth` runs on the real 0.13.0, §16 and §19.]

**Finish steps after the F45 upgrade [DONE 2026-12-28: `tree-sitter-cli` is the RPM 0.26.11, the npm one is removed, parsers are on `main`, see §19]:**
1. `sudo dnf install tree-sitter-cli` (0.26.11) and **`sudo npm rm -g tree-sitter-cli`**: the npm 0.26.7 in `/usr/local/bin` shadows the RPM (works, but the plugin docs say not to use npm).
   Needs a C compiler (`gcc`) as well.
2. Start `nvim`; lazy will complain that treesitter's lock entry is on `master` → see §16 for the exact switch procedure (`lazy-lock.json` is **gitignored**, there is nothing to commit for it). Do **not** blanket `:Lazy update` first. `:Lazy restore` re-pins everything to the lockfile.
3. Wait for the async parser installs (`:checkhealth nvim-treesitter`), reopen files. Add more languages to the `install({…})` list in `tree.lua` as needed (old `master` had ~300 parsers installed in `~/.local/share/nvim/lazy/nvim-treesitter/parser`; `~/.local/share/nvim/tree-sitter-*` dirs are leftovers of old parser builds).
4. `:checkhealth` and `:messages`; try `vaf`, `]f`, and open a markdown file with code blocks, a `.zsh` file, Go/Java/Scala/Python files (LSPs: gopls, jdtls, metals, pyright, lua_ls, clangd, expert).
5. If neovim 0.13 itself is the problem, a 0.11.6 build is already unpacked at `~/.local/opt/nvim-0.11` (run `~/.local/opt/nvim-0.11/bin/nvim`; official tarball, verified to start); with it the `master` code path in `tree.lua` is used automatically (but `lazy-lock.json` may then pin `main`, so `:Lazy restore` after switching).
- Other 0.12/0.13 breaking changes checked against this config by grep (none hit): `vim.diagnostic.disable/is_disabled` and `sign_define` for diagnostic signs removed; `vim.diff` → `vim.text.diff`; `BufModifiedSet` removed; `vim.opt` can't chain infix operators;
  `client.stop()` must be `client:stop()`; `stdpath("log")` moved; `:terminal` now uses libghostty (colors 16-255 follow xterm). The LSP setup already uses `vim.lsp.config()`/`vim.lsp.enable()`.
- The user-level uncommitted edits in `nvim/lua/plugins.lua` (markdown-preview `build = "cd app && yarn install"`) and `gitsigns.lua` are the user's own and were deliberately not committed on this branch.

## 5. CLI / TUI tools (F43 → F45) and their dotfiles

| Tool (config in repo) | F43 | F45 | Risk / notes |
|---|---|---|---|
| neovim | 0.11.6 | 0.13.0 | **See §4** |
| tmux (`.tmux.conf`) | 3.5a | 3.8 | Config uses only basic options + tpm + tmux-resurrect; nothing found in release notes that breaks it. Verify plugins load after upgrade (`prefix + I`). `pbcopy` in copy-pipe is a macOS leftover. |
| lazygit (`lazygit/config.yml`) | 0.60.0 | 0.68.0 (also COPR `dejan/lazygit` 0.66.2 is enabled; the Fedora build is newer) | 0.64 renamed `git.pagers` → `git.diffRenderers`; **lazygit auto-migrates and rewrites `~/.config/lazygit/config.yml` in place** (symlink → this repo showed a diff; **committed** as `b23c104`). 0.62: submit-commit-from-description key changed to ctrl-enter. |
| k9s (`k9s/config.yml`/`config.yaml`) | 0.50.18 | 0.51.0 | No breaking notes found. Note repo has both `config.yml` (untracked) and `config.yaml`; `files_to_track.txt` maps `config.yml` → `~/.config/k9s/config.yaml`. |
| alacritty (`alacritty.toml`) | 0.16.1 | 0.17.0 | Only terminfo fix; config format unchanged. Emoji workaround font in `~/.local/share/fonts` stays. |
| wofi | 1.5.3 | 1.5.3 | unchanged. |
| zsh / oh-my-zsh / p10k (`.zshrc`, `oh-my-zsh.sh`, `.p10k.zsh`) | 5.9 | 5.9.2 | `source <(fzf --zsh)` needs fzf ≥ 0.48 (F45: 0.76 ok). Completions dir `~/.config/zsh/completions`. |
| fzf / ripgrep / jq | 0.67 / 14.1.1 / 1.8.1 | 0.76 / 15.2.0 / 1.8.2 | ripgrep 15 minor flag changes; telescope/fzf-lua use basic flags. |
| uv | 0.10.6 | 0.13.14 | uv-managed pythons/tools (serena) are independent of system Python. If `uv tool` complains, `uv tool upgrade --all` / reinstall. |
| helm | 3.19.0 | **4.3.3 (major)** | Not configured in the repo except an opencode permission rule and p10k kube context. Helm 4 renames/changes some flags (e.g. atomic/force semantics, plugin system) – read the Helm 4 release notes before scripting. |
| podman | 5.8.1 | **6.2.1 (major)** | Docker (docker-ce) is the daily driver and keeps its repo; re-check `docker` service enabled. |
| docker-ce, kubectl (1.35), terraform, tailscale, Chrome, claude-code, gh | – | repos have F45 content | gh 2.87→2.104; kubectl stays at the 1.35 client package. |
| PostgreSQL client/server libs | 18.3 | 18.3 | unchanged. `mysql` becomes 9.7 client only. |
| Java | 25 (openjdk) | 25 | unchanged. `palantir-java-format`, `jdtls`, `nvim-java` are user-installed. |
| Go | 1.26.1 (already from rawhide fc45) | 1.27.5 | `~/go/bin` tools (lazydocker, etc.) are Go binaries: keep working; rebuild (`go install …@latest`) only if a library problem appears. |
| Rust/cargo | 1.94 | 1.100 | `~/.cargo/bin` is empty of dynamically linked tools at check time. |
| Node | 22.22 | 22.23 | Global npm packages (prefix `/usr/local/lib`): `@openai/codex`, `bash-language-server`, `dockerfile-language-server-nodejs`, `opencode-vibeguard`, `prettier`, `tree-sitter-cli`, `vim-language-server`, `vscode-langservers-extracted`, `yaml-language-server`, `yarn` – unaffected by node 22→22. |

## 6. Hand-installed / user-installed binaries (not owned by RPMs)

- `/usr/local/bin/ashell` – [DONE] replaced by 0.12.1 (§3, §14).
- `/usr/local/bin/kmonad` – static, fine. Service is the **user** unit `~/.config/systemd/user/kmonad.service` (config `kmonad/`); verify with `systemctl --user status kmonad`.
- `/usr/local/bin/aws` (AWS CLI v2, bundles its own libs) – fine. `k3d`, `expert`, `shfmt` static – fine.
- `~/.local/bin`: `bluetui` (libdbus/libsystemd, fine), `stylua`, `taplo`, `hyprls`, `lua-language-server`, `palantir-java-format`, `nrfutil`, `serena*` (uv tool, own Python), `python3.13` (uv).
- **`pyright`, `pyright-langserver`, `nodeenv`** (`~/.local/bin`, shebang `/usr/bin/python3`, libs in `~/.local/lib/python3.14`) **would break** with system Python 3.15. [DONE: the user reinstalled both with `uv tool install`; `pyright 1.1.414` and `nodeenv 1.12.0` run from `~/.local/share/uv/tools/`. Only the stale directory `~/.local/lib/python3.14` is left to delete, §21 B.]
- `~/.opencode/bin/opencode` and `opencode2` – self-contained.
- `ldd` scan of the above found no other soname-fragile links.

## 7. System services & misc

- User units: `kmonad.service`, `random-wallpaper.service` + `.timer`. System: `docker`, `bluetooth`, `power-profiles-daemon`, `firewalld`. (`prochot_fix.service` was listed here by mistake: it never existed on this AMD machine, see §13.)
- `fedora_wayland_stuff.sh` is a setup log (not meant to be run as a script). Its `### swww ###` section is historical; units still call `random_wallpaper.sh`.
- `fedora/installed_packages.txt` lists `swww` and `hyprland-qtutils` – outdated after the upgrade (→ `awww`, `hyprland-guiutils`). Refresh it afterwards.

## 8. Known pre-existing audio problems (baseline – not caused by the upgrade, check if the upgrade changes them)

PipeWire 1.4.10 → 1.6.12, WirePlumber 0.5.13 → 0.5.19, bluez 5.86 (check version) all change in F45.
- **Internal mic (acp63 DMIC, `alsa_input.pci-0000_64_00.6.HiFi__Mic1__source`)**: every cold stream start gives ~1 s of full-scale pop + DC offset (first 0.25 s clips at about −10 dBFS). Speech level is only about −40…−50 dBFS, so do **not** lower `pdm_gain`. A second stream opened while another is running has no pop → source suspend/resume is the trigger.
  Untested fix: WirePlumber rule `session.suspend-timeout-seconds = 0` for that node (drop in `~/.config/wireplumber/wireplumber.conf.d/`). The `api.alsa.acp.device could not be loaded` boot error is likely a red herring.
- **AirPods Pro mic** (`bluez_card.F8_D3_F0_96_FD_6F`, profiles `a2dp-sink`, `headset-head-unit` (mSBC), `headset-head-unit-cvsd`): recording works ~3 s then the stream turns into digital silence. Log: `RFCOMM receive command but modem not available: AT+NREC=0`. Suspects: (a) idle A2DP sink suspend degrading the uplink,
  (b) mSBC SCO race (workaround: `bluez5.codecs = [ sbc sbc_xq aac cvsd ]` to disable mSBC), (c) WirePlumber `bluetooth.autoswitch-to-headset-profile`. Test: `pactl set-card-profile <card> headset-head-unit`, `wpctl status` to find the `bluez_input` node, `pw-record --target <id> out.wav`, then back to `a2dp-sink`.
  The user has no dictation tool yet; this was only investigated for future voice dictation.
- [SCHEDULED] To be done on the new PipeWire in the next session: **§21 A** has the concrete steps.

## 9. Things that were checked and found OK

kmonad (static), aws, k3d, lazydocker (Go), podman/docker coexist, PostgreSQL 18 unchanged, Node 22 unchanged, Java 25 unchanged, `fzf --zsh`, tmux config, alacritty config, wofi, grim/slurp/swappy/wl-clipboard/clipman (same versions), brightnessctl, playerctl, hyprlock/hypridle configs (hyprlang; only the `hyprctl` calls inside them changed).

## 10. Post-upgrade verification checklist - [DONE on 2026-12-28, results in §13-§20; kept as a template for the next upgrade]

```
hyprctl version; hyprctl configerrors
ls ~/.config/hypr/                 # hyprland.lua present?  (move_script.sh / files_to_track.txt)
ashell 2>&1 | head                  # config warnings, workspaces render
awww query; ~/.dotfiles/fedora/random_wallpaper.sh
~/.dotfiles/fedora/hypr_compat.sh opacity 1.0 1.0   # then restore: opacity 0.96 0.69
# binds to try: SUPER+{1..9,0,C,N,P,D,S}, SUPER+CTRL+{1..9,N,P,D}, SUPER+ALT+{H,J,K,L}, SUPER+TAB, SUPER+O, SUPER+SPACE, power button (lock), lid close, Fn media/brightness keys
nvim --version; nvim +checkhealth +'TSInstallInfo'  # treesitter, §4
python3 --version; pyright --version               # §6
systemctl --user status kmonad random-wallpaper.timer
systemctl status docker
journalctl -p err -b | head -50
pactl list short sources; wpctl status                # then re-run the mic tests in §8
dnf repolist; dnf check; rpm -qa | grep -i '\.fc4[0-3]'   # leftover old-release packages
```
Remove obsolete things afterwards: `dnf remove --duplicates`, old COPRs (`solopasha`, possibly `dejan/lazygit`), `swww` leftovers, `~/.local/lib/python3.14`, the `/tmp/opencode` scratch audio files (they contain recorded voice).

## 11. Progress log (branch `f45-upgrade`) - [SUPERSEDED by §21 State]

Everything from the original plan is done: backup, F43 update, Hyprland repo swap, `system-upgrade`, Hyprland/ashell/awww install, nvim treesitter switch, per-app checks.
Still open: mic tests, cleanup, the user's decisions, merge (all in §21). The branch is **not merged and not pushed**.
Uncommitted user changes that were never touched: `.zshrc`, `nvim/lua/plugins/gitsigns.lua`, the markdown-preview hunk in `nvim/lua/plugins.lua`, `opencode/vibeguard.config.json`, untracked `k9s/config.yml`, `nvim/spell/`.

## 12. Gotchas found while actually upgrading (2026-12-28)

- **Removing the solopasha Hyprland stack with `dnf remove` also removes "unused dependencies" you still use**: `brightnessctl grim slurp playerctl wofi` (plus `kitty*`, `wlr-randr`, `libseat`, `newt`, ...),
  because `hyprland` was their only requirer. They are used by `hyprland.lua` (brightness keys, screenshots, media keys, launcher). Reinstall explicitly (`sudo dnf install brightnessctl grim slurp playerctl wofi`) so they are marked user-installed.
  `kitty` was dropped on purpose (terminal is alacritty).
- **`distro-sync --releasever=45` needs `--allowerasing`** even after the Hyprland packages are gone: F43's compat packages `gpgme2` / `gpgme2pp` don't exist in F45 (`poppler` moves to `gpgme` 2.x + `gpgmepp`).
  The same dry run also drops the old `kernel 6.17.1` (just an old installonly kernel; 6.19.7 and 7.3.6 stay) and `low-memory-monitor` (gone in F45, harmless), and **downgrades `postgresql*` 18.6 → 18.3** (F45 repo lags F43 updates; same major version, data dir compatible) and `tmux` 3.8-3 → 3.8-2.
  Use: `sudo dnf system-upgrade download --releasever=45 --allowerasing`. Dry run output: 117 install, 2253 upgrade, 7 remove, 5 downgrade, 3 GiB download.
- A F43 kernel 7.3.6 was installed by the pre-upgrade `dnf upgrade`; the machine was booted on it for the removal step.

## 13. Upgrade result (2026-12-28 ~01:09)

- Offline upgrade **succeeded**: `Fedora release 45`, kernel `7.3.11-300.fc45`, booted into GNOME, no failed system or user units, kmonad running.
- Leftovers still on fc43/fc44 (harmless, clean later with `sudo dnf remove --duplicates` / old kernels): `kernel*` 6.19.7 and 7.3.6 (fc43), `erlang-doc`, `libgdata`, `linux-atm-libs` (fc43), `jemalloc jsoncpp libvisual simdutf zimg` (fc44).
- Boot errors that are **pre-existing / not caused by the upgrade** (present in F43 boots too): `thinkpad_acpi: ACPI Error ... ECRD ... fan status and control unavailable` (EC access misbehaving, fan/thermal sensors via thinkpad_acpi disabled; `k10temp`/`acpitz` sensors work),
  `ucsi_acpi PPM init failed`, `TDX not supported`, `59-vial.rules: Failed to resolve group '1000'` (rule references a numeric group; fix by using a real group name), `firewalld NAME_CONFLICT docker-forwarding`.
- `prochot_fix.service` **does not exist on this machine and never did** (not in the pre-upgrade backup either). It is an Intel MSR (0x1a2) hack from `fedora_wayland_stuff.sh` that belongs to another machine; this is an AMD laptop. Ignore that section.
- `random-wallpaper.service` failed with 127 until `awww` was installed [RESOLVED, §14/§20].
- `brightnessctl grim slurp playerctl wofi` were reinstalled (F45 builds). `ashell` was still 0.8.0 at that point [RESOLVED: 0.12.1 since §14].
- lionheartp/Hyprland COPR has F45 x86_64 builds of: hyprland hyprlock hypridle hyprpicker xdg-desktop-portal-hyprland awww hyprland-guiutils hyprlauncher hyprpolkitagent hyprshutdown uwsm (and more).

## 14. Hyprland reinstall on F45 (2026-12-28 ~01:15)

- Installed from lionheartp/Hyprland: hyprland 0.57.2-5, hyprlock 0.9.8, hypridle 0.1.8, hyprpicker 0.4.8, xdg-desktop-portal-hyprland 1.5.0, hyprland-guiutils 0.2.2, awww 0.12.1, aquamarine 0.16, hyprutils 0.14.5, hyprtoolkit, hyprwire, uwsm 0.27.2.
  Weak deps pulled in `kitty`, `hyprland-uwsm` and `shader-slang` (65 MB, can be removed with `--setopt=install_weak_deps=False` next time; kitty is unused, alacritty is the terminal).
- Vendor-policy prompt: answered default (4, allow vendor change both directions) for the COPR; GPG key `97E2 3476 ... 2C4B2995` imported.
- `ln -s ~/.dotfiles/fedora/hyprland.lua ~/.config/hypr/hyprland.lua` done. `hyprland.conf` is still linked beside it (ignored by 0.57).
- `Hyprland --verify-config -c ~/.config/hypr/hyprland.lua` on the real machine: `config ok`.
- GDM sessions: `hyprland.desktop` (Exec=/usr/bin/start-hyprland) and `hyprland-uwsm.desktop`. Use the plain **Hyprland** one (the old setup used plain `Hyprland`; uwsm is not used by this config).
- ashell 0.12.1 downloaded from the GitHub release (`ashell-x86_64-unknown-linux-gnu.tar.xz`), runs, no missing libs. Install to `/usr/local/bin/ashell` (replaces 0.8.0). Config compat 0.8 → 0.12 still to be checked inside a Hyprland session.

## 15. First Hyprland 0.57 session (2026-12-28)

User tested everything in the checklist: bar, workspaces, wallpaper, binds (incl. monitor switching and resize), screenshots, volume/brightness all work. **Only the power button does not work.**
Likely cause (unchecked): `/etc/systemd/logind.conf.d/` does not exist and no `HandlePowerKey` is set anywhere, so logind handles the button itself (poweroff/GNOME dialog) before the `XF86PowerOff` bind
in `hyprland.lua` ever matters. `fedora_wayland_stuff.sh` has a header "turn off default power button behaviour" with only a link and no commands, i.e. the setting was never recorded (or lost with the fresh F45 state).
Fix to try: `sudo mkdir -p /etc/systemd/logind.conf.d && printf '[Login]\nHandlePowerKey=ignore\n' | sudo tee /etc/systemd/logind.conf.d/power-key.conf`, then reboot (do not restart systemd-logind in a live session). The user said they will handle this themselves.
**[RESOLVED]** `/etc/systemd/logind.conf.d/power-key.conf` with `HandlePowerKey=ignore` now exists (created by the user) and the power button works.
Also in GNOME, gsd-power may still grab the key; that only matters in the GNOME session.

## 16. First `:checkhealth` on nvim 0.13.0 (2026-12-28) - [SUPERSEDED by §19 for the treesitter and LSP state; kept for the reasoning]

Result: config loads, no startup crash. Findings and what was done:
- **[DONE, see §19] nvim-treesitter was still the old `master` checkout at that time** (`42fc28b`, ABI-14 parsers under `~/.local/share/nvim/lazy/nvim-treesitter/parser`). The version-switching spec picks `main`, but lazy never re-checks-out an existing clone, and `lazy-lock.json` pinned the old commit.
  The `nvim-treesitter` and `nvim-colorizer.lua` entries were deleted from the (local, gitignored) lockfile so lazy cannot restore the old commits.
  **To finish the switch** (user step): `rm -rf ~/.local/share/nvim/lazy/nvim-treesitter ~/.local/share/nvim/lazy/nvim-colorizer.lua`, open `nvim`, run `:Lazy install` (clones `main` and the colorizer fork), restart nvim, wait for the async parser installs (~1-2 min; `:checkhealth nvim-treesitter` should now show a different layout, parsers in `~/.local/share/nvim/site/parser`).
  `tree-sitter` CLI found was the npm 0.26.7 (health OK, it worked in the sandbox); optionally `sudo dnf install tree-sitter-cli && sudo npm rm -g tree-sitter-cli`.
  Only ~53 languages are auto-installed now (list in `tree.lua`); the old setup had ~300. Add languages to that list when a file type lacks highlighting (`:TSInstall <lang>` also works).
- **Deprecation warnings (plugin-side, not our code):** `vim.tbl_flatten` in `norcalli/nvim-colorizer.lua` (removed in 0.13 → replaced with the maintained fork `catgoose/nvim-colorizer.lua`, same `require("colorizer").setup()` API);
  `vim.F.if_nil` in plenary/LuaSnip and `vim.validate{}` in cmp-buffer (removed only in 0.15/1.0) – fixed by `:Lazy update` of those plugins when upstream releases; harmless now.
- **Pre-existing, not caused by the upgrade** (checked against the pre-upgrade backup): language servers `gopls`, `cmake-language-server`, `docker-compose-langserver`, `nixd`, `terraform-ls`, `typescript-language-server` were not installed (the config enables them anyway → warnings). [Now installed except `cmake-language-server` and `nixd`, which are skipped on purpose, §19.];
  `python3_host_prog = /usr/local/bin/python3` did not exist (now only set if the file exists); `$TERM` in tmux differs from `default-terminal` because `.zshrc:186` does `export TERM="xterm-256color"` (remove that line if colors look off in tmux; it is an uncommitted `.zshrc` file so not touched);
  `fd`, `jsregexp`, node/perl/ruby providers, `dressing.nvim`, `mini.icons` are optional (`sudo dnf install fd-find` is the only useful one for telescope).
- `copilot: Copilot LSP client not available` is expected if checked before Copilot loaded (it attaches on insert); recheck inside a buffer in insert mode if it still fails.
- Lesson recorded: `git commit -- <path>` commits the *whole file* ignoring the staged hunk; a commit accidentally included the user's unrelated markdown-preview edit and was redone (`git reset --soft` + `git add -p`). Use `git add -p` then plain `git commit`.

## 17. ashell 0.12 shows Fahrenheit (2026-12-28)

ashell >= 0.9 derives the unit system from `region` (default `$LC_TIME`/`$LANG`); this machine has `en_US.UTF-8` → Fahrenheit and mph, whereas 0.8 always used Celsius.
Fix in `fedora/ashell/config.toml`: top-level `region = "en-GB"` (metric units, English text; covers the weather badge, which has no own temperature option) and `[system_info.temperature] units = "Celsius"`.
The thresholds (69/80) are interpreted in the configured unit. Applies on ashell restart (or its config hot reload). If the bar ever falls back to default look, a parse error in this file is the cause (ashell then ignores the *whole* file); run `ashell` from a terminal to see it.

## 18. What changed per app (F43 -> F45) - review list (the `[ ]` boxes are for the user's own reading, none are ticked yet; §22 already summarises the most used apps)

Generated 2026-12-28 from dnf history (transactions 62, 63, 65) and the current rpm database, not typed by hand. "F43" = the version actually installed before the upgrade.
Fedora-level changes to read once: https://fedoraproject.org/wiki/Releases/44/ChangeSet and https://fedoraproject.org/wiki/Releases/45/ChangeSet
Review idea: go top to bottom, read the linked notes only for the version range shown, and for each change decide: adopt (add to dotfiles), ignore, or pin. Tick items off in the `[ ]` column.

| done | package | F43 | F45 | where to read what's new |
|---|---|---|---|---|
| | **Editor & terminal tools** | | | |
| [ ] | neovim | 0.11.6-1 | 0.13.0-2 | https://github.com/neovim/neovim/releases (v0.12.0, v0.13.0; in nvim: `:help news`, `:help deprecated`) |
| [ ] | tree-sitter-cli | 0.25.10-1 | 0.26.11-1 | https://github.com/tree-sitter/tree-sitter/releases (0.26.x) |
| [ ] | tmux | 3.5a-7 | 3.8-2 | https://github.com/tmux/tmux/blob/master/CHANGES |
| [ ] | alacritty | 0.16.1-2 | 0.17.0-2 | https://github.com/alacritty/alacritty/blob/master/CHANGELOG.md |
| [ ] | zsh | 5.9-18 | 5.9.2-3 | https://zsh.sourceforge.io/releases.html (NEWS) |
| [ ] | fzf | 0.67.0-1 | 0.76.0-1 | https://github.com/junegunn/fzf/blob/master/CHANGELOG.md (0.67 -> 0.76: many new options) |
| [ ] | ripgrep | 14.1.1-3 | 15.2.0-1 | https://github.com/BurntSushi/ripgrep/blob/master/CHANGELOG.md (14 -> 15) |
| [ ] | jq | 1.8.1-1 | 1.8.2-5 | https://github.com/jqlang/jq/blob/master/NEWS.md |
| [ ] | git | 2.53.0-1 | 2.98.0-1 | https://github.com/git/git/tree/master/Documentation/RelNotes |
| [ ] | git-delta | 0.18.2-13 | 0.23.0-2 | https://github.com/dandavison/delta/releases (lazygit pager uses it) |
| [ ] | lazygit | 0.60.0-1 | 0.68.0-1 | https://github.com/jesseduffield/lazygit/releases (0.62 keybinding change, 0.64 pagers -> diffRenderers auto-migration) |
| [ ] | k9s | 0.50.18-1 | 0.51.0-3 | https://github.com/derailed/k9s/releases |
| [ ] | gh | 2.87.3-1 | 2.104.0-1 | https://github.com/cli/cli/releases |
| [ ] | uv | 0.10.6-1 | 0.13.14-2 | https://github.com/astral-sh/uv/blob/main/CHANGELOG.md |
| [ ] | claude-code | 2.1.326-1 | 2.1.352-1 | https://github.com/anthropics/claude-code/blob/main/CHANGELOG.md |
| | **Hyprland desktop stack (solopasha COPR -> lionheartp COPR)** | | | |
| [ ] | hyprland | 0.51.1-3 | 0.57.2-5 | https://github.com/hyprwm/Hyprland/releases (0.52..0.57.2) + https://wiki.hypr.land (Lua config docs, `hl.*` API) |
| [ ] | hyprlock | 0.9.2-3 | 0.9.8-2 | https://github.com/hyprwm/hyprlock/releases |
| [ ] | hypridle | 0.1.7-3 | 0.1.8-1 | https://github.com/hyprwm/hypridle/releases |
| [ ] | hyprpicker | 0.4.5-4 | 0.4.8-1 | https://github.com/hyprwm/hyprpicker/releases |
| [ ] | hyprland-guiutils | (new; F43 had hyprland-qtutils) | 0.2.2-5 | new package (replaces hyprland-qtutils): https://github.com/hyprwm/hyprland-guiutils |
| [ ] | xdg-desktop-portal-hyprland | 1.3.11-1 | 1.5.0-4 | https://github.com/hyprwm/xdg-desktop-portal-hyprland/releases |
| [ ] | aquamarine | 0.9.5-2 | 0.16.0-1 | https://github.com/hyprwm/aquamarine/releases |
| [ ] | hyprutils | 0.10.0-1 | 0.14.5-1 | https://github.com/hyprwm/hyprutils/releases |
| [ ] | hyprlang | 0.6.4-12 | 0.6.8-4 | https://github.com/hyprwm/hyprlang/releases |
| [ ] | hyprcursor | 0.1.13-1 | 0.1.14-1 | https://github.com/hyprwm/hyprcursor/releases |
| [ ] | hyprgraphics | 0.2.0-11 | 0.9.0-1 | https://github.com/hyprwm/hyprgraphics/releases |
| [ ] | uwsm | 0.23.3-3 | 0.27.2-1 | https://github.com/Vladimir-csp/uwsm/releases (installed as a weak dep, session not used) |
| [ ] | awww | (new; F43 had swww 0.11.2) | 0.12.1-1 | replaces swww (0.11.2): https://codeberg.org/LGFae/awww/releases (0.12.0 breaking: cache dir, `query` format, `--json`) |
| [ ] | wofi | 1.5.3-1 | 1.5.3-3 | https://hg.sr.ht/~scoopta/wofi (rebuild only) |
| [ ] | grim | 1.5.0-2 | 1.5.0-4 | https://git.sr.ht/~emersion/grim/refs (rebuild only) |
| [ ] | slurp | 1.5.0-5 | 1.5.0-7 | https://github.com/emersion/slurp/releases (rebuild only) |
| [ ] | swappy | 1.5.1-7 | 1.5.1-9 | https://github.com/jtheoof/swappy/releases (rebuild only) |
| [ ] | wl-clipboard | 2.2.1-5 | 2.3.0-2 | https://github.com/bugaevc/wl-clipboard/releases |
| [ ] | clipman | 1.6.4-5 | 1.6.4-10 | https://github.com/chmouel/clipman/releases (rebuild only) |
| [ ] | SwayNotificationCenter | 0.10.1-2 | 0.12.6-1 | https://github.com/ErikReider/SwayNotificationCenter/releases (0.12: icon sizes moved to CSS) |
| [ ] | brightnessctl | 0.5.1-14 | 0.5.1-17 | rebuild only |
| [ ] | playerctl | 2.4.1-11 | 2.4.1-13 | rebuild only |
| [ ] | nm-connection-editor | 1.36.0-6 | 1.36.0-8 | rebuild only |
| | **Dev toolchains & containers** | | | |
| [ ] | golang-bin | 1.26.1-1 | 1.27.5-2 | https://go.dev/doc/go1.27 (F43 already had 1.26 from rawhide) |
| [ ] | rust | 1.94.0-1 | 1.100.1-1 | https://github.com/rust-lang/rust/blob/master/RELEASES.md (1.94 -> 1.100) |
| [ ] | cargo | 1.94.0-1 | 1.100.1-1 | same as rust |
| [ ] | python3 | 3.14.3-1 | 3.15.3-1 | https://docs.python.org/3.15/whatsnew/3.15.html (3.14 -> 3.15; pyright/nodeenv break, use `uv tool install`) |
| [ ] | nodejs | 22.22.0-2 | 22.23.4-5 | https://nodejs.org/en/blog/release (22.x LTS patch releases) |
| [ ] | java-25-openjdk-headless | 25.0.2.0.10-3 | 25.0.5.1.2-1.1 | https://openjdk.org/projects/jdk/25/ (patch updates) |
| [ ] | terraform | 1.15.8-1 | 1.17.3-1 | https://github.com/hashicorp/terraform/blob/main/CHANGELOG.md (1.15 -> 1.17) |
| [ ] | kubernetes1.35-client | 1.35.2-1 | 1.35.12-1 | https://github.com/kubernetes/kubernetes/blob/master/CHANGELOG/CHANGELOG-1.35.md |
| [x] no action | helm | 3.19.0-1 | 4.3.3-2 | https://github.com/helm/helm/releases (3 -> 4 major: https://helm.sh/docs/overview/) |
| [x] no action | podman | 5.8.1-1 | 6.2.1-1 | https://github.com/containers/podman/releases (5 -> 6 major) |
| [ ] | docker-ce | 29.3.1-1 | 29.10.2-1 | https://docs.docker.com/engine/release-notes/29/ |
| [ ] | postgresql | 18.3-1 | 18.3-12 | https://www.postgresql.org/docs/release/ (client libs only; F45 repo lags F43 updates: 18.6 -> 18.3) |
| [ ] | mysql | 8.4.8-1 | 9.7.4.1-1 | https://dev.mysql.com/doc/relnotes/mysql/9.7/en/ (8.4 server+client -> 9.7 client only) |
| | **Audio, Bluetooth, system** | | | |
| [ ] | pipewire | 1.4.10-1 | 1.6.12-1 | https://gitlab.freedesktop.org/pipewire/pipewire/-/blob/master/NEWS (1.4 -> 1.6) |
| [ ] | wireplumber | 0.5.13-1 | 0.5.19-1 | https://gitlab.freedesktop.org/pipewire/wireplumber/-/blob/master/NEWS.rst |
| [ ] | bluez | 5.86-4 | 5.88-1 | https://git.kernel.org/pub/scm/bluetooth/bluez.git/tree/ChangeLog |
| [ ] | kernel-core | 7.3.6-100 | 7.3.11-300 | https://kernelnewbies.org/LinuxChanges (F43 already ran 7.3.6; 7.3.11 is a patch bump, the stable F44/F45 kernel is the same series) |
| [ ] | systemd | 258.7-1 | 262.2-1 | https://github.com/systemd/systemd/blob/main/NEWS (258 -> 262) |
| [ ] | NetworkManager | 1.54.3-2 | 1.58.1-4 | https://gitlab.freedesktop.org/NetworkManager/NetworkManager/-/blob/main/NEWS |
| [ ] | firewalld | 2.3.2-1 | 2.5.2-1 | https://github.com/firewalld/firewalld/releases |
| [ ] | glibc | 2.42-10 | 2.44-3 | https://sourceware.org/glibc/wiki/Release |
| [ ] | gcc | 15.2.1-7 | 16.2.1-3 | https://gcc.gnu.org/gcc-16/changes.html |
| [ ] | mesa-dri-drivers | 25.3.6-2 | 26.3.2-2 | https://docs.mesa3d.org/relnotes.html (25.3 -> 26.3) |
| [ ] | gdm | 49.2-2 | 51.2-1 | https://release.gnome.org/ (GNOME 50 and 51) |
| [ ] | gnome-shell | 49.4-2 | 51.2-1 | https://release.gnome.org/ |
| [ ] | firefox | 148.0.2-1 | 162.0.2-1 | https://www.mozilla.org/firefox/releases/ (148 -> 162) |
| [ ] | google-chrome-stable | 146.0.7680.80-1 | 159.0.8154.112-1 | https://chromereleases.googleblog.com/ |
| [ ] | slack | 4.47.69-0.1.el8 | 4.53.304-0.1.el8 | vendor repo (gpgcheck=0) |
| [ ] | tailscale | 1.98.8-1 | 1.106.6-1 | https://tailscale.com/changelog |
| [ ] | ashell (hand-installed, not rpm) | 0.8.0 | 0.12.1 | https://github.com/MalpenZibo/ashell/releases (0.9 palette refactor, 0.10 `[logging]` + unknown-field warnings, 0.12 region/units, Hyprland 0.57 support) |
| [ ] | neovim plugins | per `lazy-lock.json` (local) | not updated yet | run `:Lazy update` deliberately, then read each plugin's releases; old lock copy is in the backup snapshot `home-f43-pre-upgrade` |
| [ ] | kmonad, aws-cli, k3d, bluetui, stylua, taplo, lua-language-server, opencode, serena | unchanged | unchanged | hand-installed binaries, update on your own schedule |

## 19. nvim 0.13 second `:checkhealth`, treesitter switch done (2026-12-28)

- **nvim-treesitter is now on `main`**: parsers and queries live in `~/.local/share/nvim/site/{parser,queries}` (320 parsers, more than the 53 in `tree.lua`, so a bigger set was installed by hand), `tree-sitter-cli` is Fedora's 0.26.11 (`/usr/bin/tree-sitter`), `:checkhealth nvim-treesitter` is all OK (the legend H L F I J is only the layout of the new health page). The `vim.treesitter` section is OK too.
- Still only deprecation warnings from plugins, none of ours: `vim.F.if_nil` (plenary, via telescope; removed in nvim 0.15) and `vim.validate{}` (cmp-buffer; removed in 1.0). Nothing to do until upstream releases.
- **Language servers [DONE]:** `gopls`, `terraform-ls` (`sudo dnf install gopls terraform-ls`) and `docker-compose-langserver` (`sudo npm i -g @microsoft/compose-language-service`) are installed and no longer flagged by `:checkhealth vim.lsp`; `typescript-language-server` is found too. Only `cmake-language-server` and `nixd` still warn: skipped on purpose.
- `copilot`: client runs, but "NotSignedIn" although `~/.config/github-copilot/auth.db` exists -> run `:Copilot auth signin` once (the new language server 1.582 may not read the old token).
- `dap.adapters.lldb` pointed at a macOS Homebrew path. Now uses `lldb-dap` from `$PATH` when present (`sudo dnf install lldb`), else the old path.
- Python provider: the ERROR in `:checkhealth vim.provider` is only "no `neovim` module" for `/usr/bin/python3`. Nothing in the config uses the provider. Options (a decision for the user, §21 D): ignore it, `uv tool install pynvim` (nvim 0.12+ should detect it without config, **untested here**), or `vim.g.loaded_python3_provider = 0`.
- tmux `$TERM` ERROR remains: `.zshrc:186` `export TERM="xterm-256color"` (the user's uncommitted file). Remove it, tmux sets `tmux-256color` itself.
- Cosmetic leftovers: `sqlfluff` for conform's sql formatter, `jsregexp` for LuaSnip, `mini.icons`, `dressing.nvim`/`diffview-plus` for gitlab.nvim, the which-key overlap warnings.


## 20. Sweep of the other tracked apps (2026-12-28)

Checked against `files_to_track.txt` after the upgrade, nothing needed changing:
- `alacritty` 0.17: `alacritty migrate --dry-run` reports no deprecated keys. `tmux` 3.8 loads `.tmux.conf` with no errors. `zsh -n ~/.zshrc` and `git config --list` are fine. k9s 0.51 uses the linked `config.yaml`, lazydocker runs.
- Running as expected: `kmonad.service`, `swaync.service`, `hypridle`, `awww-daemon`, `ashell`. `random-wallpaper.timer` fires every ~30 min and `awww query` shows the new wallpaper on both outputs.
- Stale `files_to_track.txt` entries (pre-existing, harmless): `~/.config/hyprpanel/config.json`, `~/.config/mako/config` (mako is not installed, swaync is used), the two `opencode/postgres-dev-*` files, and `~/.oh-my-zsh/oh-my-zsh.sh` (oh-my-zsh updates itself, the repo copy is an older customised version, so it is intentionally not linked). `k9s/config.yml` in the repo is an untracked leftover, the live file is `k9s/config.yaml`.

## 21. NEXT SESSION PLAN (start here tomorrow, written 2026-12-28)

State at the end of day 1: Fedora 45 runs fine, Hyprland 0.57.2 (Lua config) works, nvim 0.13 + nvim-treesitter `main` work, all dotfile tools checked (§20). Branch `f45-upgrade` is **not merged and not pushed** (latest commits are docs and small nvim/lazygit/ashell fixes; `git log --oneline main..f45-upgrade`). The user's own uncommitted files (`.zshrc`, `nvim/lua/plugins/gitsigns.lua`, the markdown-preview hunk in `nvim/lua/plugins.lua`, `opencode/vibeguard.config.json`, untracked `k9s/config.yml`, `nvim/spell/`) must stay untouched; use `git add -p`, never `git commit -- <file>` (§16).
The agent cannot use sudo: print privileged commands for the user to run.

### A. Microphones (the main topic of the day)
Setup: PipeWire 1.6.12, WirePlumber 0.5.19, BlueZ adapter Intel AX210. No dictation tool is installed yet (wanted later; the voice-recording scratch files `/tmp/opencode/*.wav` can be deleted, they contain the user's voice).
1. **Internal mic pop at the start of recording.** Source `alsa_input.pci-0000_64_00.6.HiFi__Mic1__source` (card 2, acp63 DMIC). The mic itself "works okay". Hypothesis: the source suspends when idle and the pop is the resume. Untested fix: WirePlumber rule in `~/.config/wireplumber/wireplumber.conf.d/51-dmic.conf` (WP 0.5 syntax, `monitor.alsa.rules` matching `node.name = "alsa_input.pci-0000_64_00.6.HiFi__Mic1__source"`, action `update-props` with `session.suspend-timeout-seconds = 0`), then `systemctl --user restart wireplumber`. Do **not** lower `pdm_gain`. Test by recording with `pw-record` / `arecord` after 1 min of idle, listen for the pop. Put the config in `fedora/` and add it to `files_to_track.txt` if it works.
2. **AirPods Pro mic ("Taras's AirPods Pro", card `bluez_card.F8_D3_F0_96_FD_6F`).** Recording in headset (HFP) profile cuts to digital silence after ~3 s. Re-test on the new stack first (BlueZ and PipeWire both changed a lot). If it still happens, try in this order: `bluetooth.autoswitch-to-headset-profile`, the mSBC workaround `bluez5.codecs = [ sbc sbc_xq aac cvsd ]` (disables mSBC, falls back to CVSD), checking `bluetoothctl` + `journalctl -b -u bluetooth` while it cuts, then a firmware/kernel angle (AX210 `btusb`).
3. Record the findings in this file as §23.

### B. Cleanup (checked on 2026-12-28, the agent cannot sudo)
- **Old kernels:** `kernel-core` 6.19.7-200.fc43 and 7.3.6-100.fc43 are still installed besides 7.3.11-300.fc45 (`sudo dnf remove kernel-core-6.19.7-200.fc43 kernel-core-7.3.6-100.fc43`, dnf takes the matching `kernel`, `kernel-modules*` along; keep the running 7.3.11; with `installonly_limit=3` dnf would drop the oldest at the next kernel update anyway).
- **Other leftovers from F43/F44 (18 packages incl. the kernels):** `erlang-doc`, `libgdata`, `linux-atm-libs` (fc43), `jemalloc`, `jsoncpp`, `libvisual`, `simdutf`, `zimg` (fc44). `dnf repoquery --duplicates` reports none, so `dnf remove --duplicates` is a no-op here. Look first: `sudo dnf autoremove --assumeno`, and `rpm -q --whatrequires <pkg>` for each, then remove what nothing needs.
- **COPR `dejan/lazygit`** is still enabled but not needed: the installed lazygit 0.68.0 comes from Fedora `updates`. `sudo dnf copr disable dejan/lazygit` (the `lionheartp/Hyprland` COPR stays).
- Delete the stale directory `~/.local/lib/python3.14` (pyright and nodeenv already run from `uv tool`, nothing uses it any more; `rm -rf` is safe after `pyright --version` and `nodeenv --version` work, which they do now).
- Refresh `fedora/installed_packages.txt` (still lists `swww`, `hyprland-qtutils`; the new list also has `awww`, `hyprland-guiutils`, `gopls`, `terraform-ls`, `lldb` if installed).
- Run `ashell` once from a terminal and read its output for config warnings (the 0.8 -> 0.12 compat of `fedora/ashell/config.toml` was never fully verified; 0.10+ only logs unknown fields, and a *parse* error makes it ignore the whole file).
- Scratch: delete `/tmp/opencode/rn`, `/tmp/opencode/fix_notes*.py`, `/tmp/opencode/*.wav` (voice recordings), the `/tmp/opencode/nv13` sandbox.
- Optional: remove stale entries from `files_to_track.txt` (`hyprpanel`, `mako`, the two `opencode/postgres-dev-*` files) and the legacy `~/.config/hypr/hyprland.conf` symlink once `fedora/hyprland.conf` is deleted (E).

### C. Small actions for the user that are not decisions (nobody has done them yet)
- `:Copilot auth signin` in nvim (the language server reports `NotSignedIn`).
- `sudo dnf install lldb` if C/C++ debugging in nvim is wanted (dap `lldb` adapter then finds `lldb-dap`; otherwise `:checkhealth dap` keeps its one ERROR).
- Remove `export TERM="xterm-256color"` at `.zshrc:186` (tmux then keeps `tmux-256color`; clears the `:checkhealth` tmux ERROR). It is in the user's uncommitted `.zshrc`, so the agent does not touch it.

Already done by the user on day 1 (do not redo): power button fix (`/etc/systemd/logind.conf.d/power-key.conf`), `pyright`/`nodeenv` via `uv tool`, `gopls`/`terraform-ls`/compose language server/typescript-language-server, removal of the npm `tree-sitter-cli`, nvim treesitter switch, `fd-find`.

### D. DECISIONS FOR THE USER (go through these with the user, one by one: adopt / ignore / later; details and sources in §22)
1. nvim `init.lua:60`: replace `vim.highlight.on_yank` by `vim.hl.hl_op` (deprecated API, warns after the first yank)?
2. nvim `lsp_cmp.lua:175-176`: replace `vim.diagnostic.jump({ float = true })` by `on_jump = ...` (deprecated since 0.12)?
3. nvim 0.13 `Q` is now multicursor instead of macro replay: keep the new behaviour or restore the old with the mapping from `:help news-breaking`? (Ask whether `Q` is used for macros.)
4. nvim: try the built-in LSP **inline completion** with the already running copilot-language-server instead of the copilot.lua plugin? (Optional experiment.)
5. nvim: built-in `:Undotree`/`:DiffTool`/`vim.pack` vs the `undotree`/`diffview`/lazy.nvim plugins: probably ignore; `:Lazy update` of all plugins: when? (They are still at the pre-upgrade versions; update deliberately, read the changelogs, `lazy-lock.json` is gitignored.)
6. nvim python provider: ignore, `uv tool install pynvim`, or `vim.g.loaded_python3_provider = 0`?
7. tmux `.tmux.conf:30`: `pbcopy` does not exist on Linux, so `y` in copy mode copies nothing. Use `wl-copy`, or `set -g set-clipboard on` (OSC 52)?
8. tmux: enable `extended-keys` so lazygit's new keybindings (0.62+, e.g. `ctrl+enter` to commit) work inside tmux? And keep tmux 3.8's new default colours or `set -g theme terminal` for the old ones?
9. lazygit: install 0.69.0 now (GitHub release into `/usr/local/bin`, overrides the Fedora RPM) or wait for Fedora? Keep delta as diff renderer or use the new built-in one? Keep the old one-line-per-commit-body branch log (`git.branchLogs` with `customLogCommand`) or take the new default? `gui.separateStagedAndUnstagedFiles` on or off?
10. k9s: 0.60.0 is out (Fedora has 0.51): install the binary or wait? Run `k9s` once and look at `~/.local/state/k9s/k9s.log` for skin-validation warnings regardless.
11. The "Not researched yet" apps at the end of §22 (git, zsh, fzf, ripgrep, delta, swaync, podman 6, helm 4, ...): research them too, or only when something breaks?
12. Dictation: which tool, if any, after the mics work (not chosen yet, see A)?
13. Merge: `f45-upgrade` into `main` (user's call, see E).

### E. Finish
When the user is satisfied: merge `f45-upgrade` into `main` (ask first, user's call), delete `fedora/hyprland.conf` and its entry in `files_to_track.txt` (the Lua config is proven), keep the user's uncommitted files out of it, final notes update (add the results of A as §23). Do not push unless asked.

## 22. What is new / deprecated in the most used apps (research, 2026-12-28)

Sources: nvim `runtime/doc/news.txt`, `news-0.12.txt`, `deprecated.txt` (tag v0.13.0), tmux `CHANGES` (3.8), alacritty `CHANGELOG.md`, lazygit release notes 0.61 - 0.69, Hyprland release notes 0.52 - 0.57, k9s 0.60 notes. Items marked **[config]** were found in the user's own files.

### Neovim 0.11 -> 0.13
**Deprecated / removed - touches the user's config**
- **[config]** `nvim/init.lua:60` `vim.highlight.on_yank {...}`: `vim.highlight` is the old name of `vim.hl`, and `vim.hl.on_yank()` is deprecated in 0.13 in favour of `vim.hl.hl_op()` (it also covers the new `TextPutPost`). The deprecation warning only shows after the first yank (`:checkhealth vim.deprecated`). Replace it, check the `hl_op` signature in `:help vim.hl.hl_op()` first.
- **[config]** `nvim/lua/plugins/lsp_cmp.lua:175-176` `vim.diagnostic.jump({ count = ..., float = true })`: `float` is deprecated since 0.12, use `on_jump = function(_, bufnr) vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false }) end` (or set `jump = { on_jump = ... }` in `vim.diagnostic.config`).
- Plugin-side (nothing to do now): `vim.F.if_nil` (plenary via telescope), `vim.validate{}` table form (cmp-buffer), `norcalli/nvim-colorizer.lua` used the removed `vim.tbl_flatten` (replaced by the `catgoose` fork).
- Other deprecations to grep for when adding config: `vim.uri_to_fname`/`vim.uri_from_fname` etc. -> `vim.uri.*`, `vim.F.*` -> `vim.nonnil`/`vim.npcall`, `vim.treesitter.get_captures_at_pos` -> `get_captures`, `nvim_win_set_height/width` -> `nvim_win_resize`, `BufModifiedSet` -> `OptionSet modified`, `rpcrequest/rpcnotify` -> `vim.rpcrequest/rpcnotify`, `vim.lsp.stop_client`, `vim.lsp.get_log_path`, `vim.lsp.set_log_level`, `vim.lsp.semantic_tokens.start/stop`, `vim.lsp.codelens.refresh/clear` (0.12). `vim.diff` is now `vim.text.diff`. Autocmd API: use key `buf` instead of `buffer` (old name still accepted).
**Behaviour changes that can surprise (0.13 breaking)**
- `Q` / visual `Q` now add a **multicursor** instead of replaying the last recorded macro. If the user replays macros with `Q`, restore with the mapping in `:help news-breaking`. `gQ` restores cursors, `q=` follow mode, `zq` cursors at motion targets.
- `ins-repeat` (`.` after an insert) replays the whole insert session including cursor moves, visual-repeat is "semantic", `:restart` now saves/restores the session (`:restart!` = old), `ZR` restarts nvim, `stdpath("log")` moved to `stdpath("state")/logs`, cmdwin (`q:`) is a normal window, `vim.opt` no longer chains `+ a + b`.
**New things worth a look**
- 0.12: built-in plugin manager `vim.pack` (could replace lazy.nvim someday, not needed), `:Undotree` and `:DiffTool` built-in (the `undotree` and `diffview` plugins overlap), **LSP inline completion** `vim.lsp.inline_completion` (copilot-language-server is already running as LSP client via copilot.lua, so Copilot ghost text may work without the plugin), `:lsp` command to manage clients, LSP selection-range `v_an`/`v_in`, linked editing, document colors, on-type formatting, pull diagnostics, code lens redone (`grx` runs it), default `grt` (type definition) mapping, 'autocomplete' option (built-in auto-completion popup), 'pumborder', `ui2` messages (experimental: `require('vim._core.ui2').enable()`, no more "Press ENTER"), `:iput`, `:uniq`, `:retab -indentonly`, `vim.diagnostic.status()` in the default statusline, treesitter markdown highlighting on by default, `diffopt` default `inline:char` + `indent-heuristic`, `'exrc'` also read from parent directories (needs `:trust`).
- 0.13: **multicursor** (`Q`, `<C-LeftMouse>`), `:restart` keeps your session, `:connect ssh://host` and `:detach!` (reattach after a lost ssh), 'autoread' with file-system watchers, text objects `al`/`il` (whole buffer / line), `]N`/`[N` and `vim.treesitter.select()` for treesitter node selection, `vim.async` (structured concurrency), `vim.ui.img` (images, not in tmux), `:uptime`, `:log`, `commitCharacters` in LSP completion, nested snippets, `vim.pack` manifest/lockfile, `:packupdate`. Faster `:sort` (10x), `:global` (20x), treesitter highlighting of big injection-heavy files (+50-100%).
- nvim-treesitter is on the **`main` branch** now (rewrite): `:TSInstall`/`:TSUpdate` still exist but highlighting/indent are enabled by our `FileType` autocmd in `plugins/tree.lua`, and `ensure_installed`/`modules` no longer exist.
- Python provider setup is now `uv tool install pynvim` (no config). `:checkhealth` also checks `vim.ui.open`.

### tmux 3.5a -> 3.8
- **[config]** `.tmux.conf:30` `copy-pipe-and-cancel pbcopy`: `pbcopy` does not exist on Linux, so `y` in copy mode copies nothing to the system clipboard (pre-existing since macOS days). Replace with `wl-copy` (installed) or use `set -g set-clipboard on` (OSC 52, works through ssh too).
- 3.8: **built-in light/dark themes**, `theme` option (`set -g theme terminal` restores the old colours; the user's explicit `status-style` is unaffected), `mouse` now defaults to on (the user already sets it), a **switch-mode** bound to `Tab` / `BTab` for windows (check it does not clash with the prefix table), a `C-b T` binding to retitle a pane, **floating panes** (3.7 added `new-pane`, bound to `*`; 3.8: titles/borders, modal panes `new-pane -O`, move/resize with mouse or `resize-pane`, `C-b g` bindings, JSON layout strings), `remain-on-exit failed-key`, `capture-pane -I` (timestamps), `copy-mode-current-line-style`, scrollbars with auto-hide, `clear-on-attach`, show-options `-F`, per-feature disabling of terminal features with `@`.
- 3.6/3.7 small ones: `selection-mode`, `-k` for `display-popup`, `kill-session -g`, case-insensitive search in tree modes, `tiled-layout-max-columns`, `run-shell` args as `#{1}`.
- **Lazygit 0.62+ needs extended keys inside tmux** for the new richer keybindings (`ctrl+enter` etc.): consider `set -s extended-keys on` and `set -as terminal-features 'xterm*:extkeys'`; see the terminal compatibility section of lazygit's `docs/keybindings/Custom_Keybindings.md`.

### lazygit 0.60 -> 0.68 (installed) -> 0.69.0 (released 2026-12-25, Fedora still on 0.68)
- 0.61 GitHub PR icons next to branches (shift-G opens the PR in the browser; needs `gh` auth, which exists). 0.62 "keybinding revamp" (richer key syntax; **breaking:** committing from the description editor is now `ctrl+enter` on Linux instead of `alt+enter`, restore with `keybinding.universal.confirmInEditor: [<alt+enter>, <ctrl+s>]`). 0.64 new concurrency model (possible regressions: report them) and GitHub check status for PRs, `git.pagers` -> `git.diffRenderers` (auto-migrated, committed). 0.66 biggest release: **staging hunks directly in the main view** (space = stage hunk/lines, left/right = hunk, `n`/`N` = file, `e` edit, `d` discard), stacked-branch push/pull, dark/light themes, better commit graph. 0.68: no more 300-commit limit, much better on big repos, blame-like navigation (`enter` on a `-` line in a diff).
- 0.69: **built-in diff renderer** (no longer needs delta for a nice diff; delta stays useful for syntax highlighting and side-by-side), staged and unstaged changes in **separate sections** (`gui.separateStagedAndUnstagedFiles: false` to go back), fixed "whole graph" view (`git.log.wholeGraphBranches`), branch logs are rendered by lazygit and show one line per commit: **[config]** `git.branchLogCmd` in `lazygit/config.yml` becomes `git.branchLogs: [{customLogCommand: ..., wrapLines: false}]` after 0.69 (the old key will probably be auto-migrated, like `pagers` was). Install 0.69 from GitHub releases into `/usr/local/bin` only if wanted, else wait for Fedora.

### alacritty 0.15 -> 0.17
- No breaking changes. `alacritty migrate --dry-run` finds nothing in the user's `alacritty.toml`. New: `alacritty msg get-config` (0.16), vi motions `*` `#` `{` `}` and `Y` (0.16), `/etc/alacritty/alacritty.toml` fallback, `window.level = "AlwaysOnTop"`, mouse bindings for `WheelUp`/`WheelDown`, TOML 1.1 syntax, `window.resize_increments` on Wayland, built-in font for more block symbols. Default URL hints stop before backslashes. Kitty keyboard protocol fixes (relevant for lazygit's new keys).

### Hyprland 0.51 -> 0.57.2 (config is already ported to Lua and verified, see §2)
- Already handled: windowrule overhaul (0.53), `togglesplit`/`swapsplit` removed (0.54; our Lua uses `hl.dsp.layout("togglesplit")`), `dwindle:pseudotile`, `decoration:shadow:ignore_window`, `render:cm_fs_passthrough` removed (0.55), Lua config introduced as the primary format (0.55), `misc:disable_hyprland_qtutils_check` -> `...guiutils_check` (0.52). **Check `hyprctl configerrors` after each Hyprland update.**
- 0.57 deprecation notices: `special_scale_factor` is deprecated (not used in our config), a new `layers` config category takes 2 options from `misc` (neither is set in our config), `created` Lua event split into `created_early` + `created`. New in 0.56/0.57: `hyprctl` interactive Lua REPL, `hl.reload_config()`, `hl.get_devices()`, minimize event, custom live gestures in Lua, window rules `no_xdg_drags`, `no_glow`, `active_border`/`inactive_border`, `cursor:warp_on_monitor_change`, `hl.clear_crashed_lockscreen()` (useful if hyprlock crashes). The legacy `hyprland.conf` still loads but is a fallback only: delete `fedora/hyprland.conf` when merging (§21 E).
- Wiki for the Lua API: https://wiki.hypr.land (Configuring -> Lua), example config `/usr/share/hypr/hyprland.lua`.

### k9s 0.50.18 -> 0.51.0 (installed) -> 0.60.0 (released 2026-12-06, Fedora on 0.51)
- 0.60 mostly skins and plugins: skin schema validation for table/xray/yaml/logs sections (**[config]** `k9s/skin.yml`, `k9s/skins/skin.yml` may now log validation warnings: run `k9s` and check `~/.local/state/k9s/k9s.log`), new plugins (scale daemonsets, kcp workspaces), a stray top-level `noIcons` was removed from the README example (the user's `noIcons: false` sits under `k9s.ui`, which is the valid place), aliases lock fix. Nothing breaking found for 0.51 -> 0.60, but only the 0.60 notes were readable; 0.52-0.59 had no release notes in the API.

### Not researched yet (add if wanted)
git (2.53 -> 2.98), zsh, fzf (0.67 -> 0.76), ripgrep 15, delta, kmonad, swaync 0.10 -> 0.12 (icon sizes moved to CSS; there is no `~/.config/swaync`, so it runs on defaults; check the notification look), wofi, hyprlock/hypridle 0.9.x/0.1.8, awww 0.12 (cache dir and `query` format changed), podman 5 -> 6 and helm 3 -> 4 (major bumps, check scripts and aliases that call them; docker-ce is only 29.3 -> 29.10).

## 23. Day 2 wrap-up (2026-12-28): ashell, audio, dictation, cleanup

- **Status**: branch `f45-upgrade` finished; not pushed. `fedora/hyprland.conf` (old hyprlang config) deleted together with its `files_to_track.txt` entry and `~/.config/hypr/hyprland.conf` symlink; only `hyprland.lua` is used.
- **ashell** (`fedora/ashell/config.toml`): `layer = "Top"` fixes the bar's resize cursor/click problem (caused by Hyprland `extend_border_grab_area = 100`); keyboard backlight slider (hardware has only 3 levels); `PeripheralBattery` indicator; workspaces `indicator_format = "NameAndIcons"`. AirPods battery does not show (BlueZ 5.88 `Battery1` missing even with `Experimental`, which is reverted/commented out).
- **Internal mic pop**: `fedora/wireplumber/51-dmic.conf` (`session.suspend-timeout-seconds = 0` for the digital mic source). A faint cold-start pop and DC offset remain. AirPods mic works fine on the new stack (a2dp -> headset profile switch).
- **Dictation**: Voxtype 1.4.5 (RPM from GitHub, checksum + GPG verified), user service `voxtype.service`, config `fedora/voxtype/config.toml`.
  - Model Whisper `medium.en`, `on_demand_loading = true`, `initial_prompt` with the vocabulary (Zigbee, Matter, MQTT, Kafka, Flink, StarRocks, ...). large-v3 gave no gain, turbo/parakeet/cohere were worse on rare words.
  - Bind `SUPER+W` = `voxtype record toggle` in `hyprland.lua`. Hold-to-talk (release binds) did not fire reliably.
  - `pause_media = true`. With AirPods the start beep comes about 1 s late (profile switch): wait for the beep.
  - Gotcha: a `pre_output_command` that switched Hyprland to an empty submap made the first typed character vanish. Do not do that. Hyprland Lua dispatch from the shell: `hyprctl dispatch 'hl.dsp.submap("reset")'`.
  - Known miss: "StarRocks" sometimes becomes "StarRock" (could add `[text] replacements`).
- **Cleanup**: stale `complete -C /usr/local/bin/terraform` removed from `.zshrc` (the `/usr/bin` one remains). Terraform experiment files moved out of the repo to `/tmp/opencode/terraform-experiments` (tfplan may hold secrets).
- **helm 4 / podman 6**: not configured in the repo, no action needed.
