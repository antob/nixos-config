# Umbriel + Noctalia (and later Luciole)

Goal: try the Umbriel compositor with the Noctalia shell, both from their upstream
flakes, next to the existing Hyprland session, with Hyprland's key bindings carried
over as closely as Umbriel allows. Luciole comes after that.

## Current state

- Noctalia is already in use: `modules/desktop/addons/noctalia/default.nix` sets
  `programs.noctalia.enable` from the **nixpkgs** module (package v5.6.0, upstream is at
  v5.7.0 and main). It is imported by `hyprland` and `niri`, and themed from Stylix.
- nixpkgs also has `umbriel` (0-unstable-2026-11-18) and a `programs.umbriel` module.
  The upstream flake module disables it (`disabledModules`), same for Noctalia's.
- Hyprland starts via getty autologin on tty1 + `uwsm start` in `loginShellInit`
  (`uwsm check may-start` only allows tty1). No display manager.
- Hyprland bindings: `modules/desktop/hyprland/bindings.nix` (apps, menus, Noctalia,
  scratchpads) and `bindings-layout.nix` (layout, focus, workspaces, monitors, groups).

## Upstream flakes

| Repo     | Outputs used                                             | Cache                                                                 |
| -------- | -------------------------------------------------------- | --------------------------------------------------------------------- |
| umbriel  | `nixosModules.default`, `homeModules.default`             | `noctalia.cachix.org`, branch `cachix` = last cached commit           |
| noctalia | `nixosModules.default` (`homeModules.default` not needed) | `noctalia.cachix.org`                                                 |
| luciole  | `nixosModules.default`                                    | none documented                                                       |

Cache only matches if the input does **not** follow our `nixpkgs`. That adds two extra
nixpkgs copies to `flake.lock` (umbriel, noctalia). Luciole can follow `nixpkgs`.

The Umbriel NixOS module installs the package, registers the session
(`services.displayManager.sessionPackages`), adds `xdg-desktop-portal-umbriel` via
`xdg.portal.configPackages` (desktop-specific `umbriel-portals.conf`, so Hyprland's
`config.common` stays the fallback) and ships `umbriel.service`. The HM module writes
`~/.config/umbriel/config.toml` from a `settings` attrset (TOML). Config is live
reloaded; `umbriel config validate` checks it.

## Status

Work happens on branch `umbriel-noctalia`. Decided: laptob first, Noctalia from the
flake for all hosts, global named workspaces 1..9, Umbriel started from tty2.

- [x] Phase 1: builds and switches on laptob. Noctalia needs a session restart
      to actually run 5.7.0.
- [x] Phase 2: session runs on laptob tty2. Only state is `~/.cache/umbriel/umbriel.log`,
      nothing to persist.
- [x] Phase 3: tested on laptob, committed with phases 1 and 2 on `umbriel-noctalia`.
      Polkit prompts in Umbriel are untested without Hyprland logged in (deferred).
- [x] Phase 4: Luciole tested on laptob under Umbriel (Mod+E, theme, file picker).

## Decisions (recommendation first)

1. **Host to try it on**: one host first, imported in `modules/hosts/<host>/default.nix`,
   not in `workstation`. Which one: open.
2. **Noctalia source**: switch the existing `noctalia` aspect to the flake (affects
   Hyprland too, same binary). Alternative: keep nixpkgs and only override the package
   on the test host. Recommend the former; v5.7/main likely has the Umbriel backend.
3. **Workspaces**: Hyprland uses global numbered workspaces. Umbriel defaults to
   per-output positional slots (`--index N`). Options: (a) `--index` like Umbriel's
   defaults, (b) global named `"1".."9"` with `--create`, closest to Hyprland.
   Recommend (b) for muscle memory parity across monitors.
4. **Session start**: log in on tty2 and run `start-umbriel`. No DM, tty1 keeps
   autologin into Hyprland. Later, if Umbriel sticks, decide on autologin target.

## Phases

### Phase 1: inputs and Noctalia from the flake

- `flake.nix`: add
  - `umbriel.url = "github:noctalia-dev/umbriel/cachix";` (no follows)
  - `noctalia.url = "github:noctalia-dev/noctalia";` (no follows)
- `modules/desktop/addons/noctalia/default.nix`: add
  `inputs.noctalia.nixosModules.default` to `imports`; outer args become
  `{ inputs, config, ... }`. `programs.noctalia.enable` stays; package defaults to the
  flake's.
- `modules/base/nix.nix`: add `https://noctalia.cachix.org` and
  `noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=` (or put them in
  the noctalia aspect with list merging).
- Check: `nix eval .#nixosConfigurations.<host>.config.programs.noctalia.package.version`
- User: `just build <host>`, switch, confirm Hyprland + Noctalia still behave (IPC
  commands in bindings, palette, vpn-status plugin, peek bar).

### Phase 2: `umbriel` aspect, session only

New `modules/desktop/umbriel/default.nix` (folder, multi-file like hyprland):

- NixOS half: `imports = [ inputs.umbriel.nixosModules.default ] ++ (with nixos; [ gtk nautilus noctalia rofi ])`,
  `programs.umbriel.enable = true`, `home-manager.sharedModules = [ homeManager.umbriel ]`,
  same extra packages as Hyprland where relevant (`wl-clipboard`, `libnotify`, `jq`, ...).
- HM half: `imports = [ inputs.umbriel.homeModules.default ]`,
  `programs.umbriel.enable = true` (package null at HM level is fine, system has it),
  `programs.umbriel.settings` with:
  - `general.autostart = [ "noctalia" ]`
  - `input.keyboard`: `layout = "se"`, `variant = "us"`, `options = "caps:ctrl_modifier"`,
    `repeat_rate = 40`, `repeat_delay = 200`; touchpad `natural_scroll = true`,
    `scroll_factor = 0.4`
  - `layout`: `mode = "scrolling"`, `extent_presets = [ 0.333 0.5 0.667 1.0 ]`,
    `scrolling.default_extent_fraction = 1.0` (Hyprland `column_width = 1.0`), gaps
    5/10, border 3, corner radius 4
  - colours from Stylix (`base0C` active border, `base02` inactive)
  - layer rules for `noctalia-*` (copy from Umbriel's example config) and window rules
    ported from `hyprland/rules.nix`: `TUI.float*` floating sizes, `dev.noctalia.Noctalia`,
    PiP, opacity groups, Bitwarden `block_capture`, Steam/gamescope idle inhibit if available
  - Outputs: declarative `antob.umbriel.outputs` set in the host file (laptob: eDP-1,
    DP-1 copied from nwg-displays' `monitors.lua`; DP-1 starts columns at 0.667).
    Listed outputs get `workspaces = "global"`. Unlisted monitors stay dynamic, because
    an `[output.X]` section may enable stale connectors.
- Persistence: check for Umbriel state under `~/.local/state` after first run.
- Initial keybinds: terminal, launcher, session menu, lock, close, quit (Mod+Shift+Q,
  asks first), focus arrows, Mod+1..9 / Mod+Shift+1..9, media keys, Mod+K cheatsheet.
- Not ported: games idle inhibit (Umbriel only honours app inhibitors), hiding the
  browsers' sharing indicator (needs a named scratchpad, phase 3), XWayland drag fix,
  no-anim rules.

Files: `modules/desktop/umbriel/{default,rules,bindings}.nix`, import in
`modules/hosts/laptob/default.nix`.

Validate a config without a session:
`nix eval --json .#nixosConfigurations.laptob.config.home-manager.users.tob.programs.umbriel.settings`
→ `remarshal -if json -of toml` → `umbriel config validate -c <file>`.
- Check with `nix eval` (`programs.umbriel.package`, generated `config.toml` text via
  `home-manager.users.<user>.xdg.configFile."umbriel/config.toml".source`).
- User: build, switch, tty2 → `start-umbriel`, `umbriel config validate`.

### Phase 3: key bindings parity

Done in `modules/desktop/umbriel/bindings.nix` plus scripts in
`modules/desktop/umbriel/_files/scripts/`:

- `cmd-umbriel-scratchpad toggle|hide|next|prev`: one named scratchpad `scratch` holding
  the music web app and `kitty --class scratchpad`, shown one window at a time
  (`scratchpad-window-show-next/previous`), so switching apps keeps the backdrop up.
  Window rules send both apps to the pad on every launch (also from a launcher) and
  show it. The script launches a missing app and remembers the last one in
  `$XDG_RUNTIME_DIR/umbriel-scratchpad-last`. Mod+Left/Right go through it, so every
  plain focus move costs one `umbriel windows --json` call. (First version used two
  pads; switching flashed the backdrop.)
- Pop-out (`cmd-umbriel-pop-out`) was dropped: Mod+V already floats, and Mod+O now
  opens the workspace overview (`overview-toggle`).
- `cmd-umbriel-swap-workspace ±1`: Mod+Alt+Page_Up/Down via `workspace-swap`.
- A third scratchpad `hidden` swallows the browsers' sharing indicator windows.
- `cmd-peek-bar` now lives in `modules/desktop/_scripts/cmd-peek-bar.nix` (copy of the
  uncommitted version in `hyprland/bindings.nix`). Hyprland still has its inline copy;
  switch it over once that change is committed.

Not ported: Mod+Alt+O (monocle), Mod+BackSpace (swap with master), Ctrl+grave
(scratchpad overview, only one scratchpad can show per output), Mod+Shift+P
(nwg-displays has no Umbriel support).

Findings from the live session:

- `uwsm app` keeps the caller's environment, so the `uwsm app --` launch prefix works
  under Umbriel.
- `start-umbriel` imports Umbriel's `WAYLAND_DISPLAY` and `XDG_CURRENT_DESKTOP` into the
  systemd user manager. While both sessions run, D-Bus activated apps and user services
  started from Hyprland may open in Umbriel. Quit Umbriel after testing.
- `umbriel workspaces` (text) crashes while its VT is in the background (null output);
  `--json` works. Upstream bug.

Mod = Super. Umbriel's example config binds many of the same keys differently; our
`settings.keybinds` replaces the packaged config entirely, so only what we list exists.

Direct equivalents:

| Hyprland                         | Umbriel action                                                     |
| -------------------------------- | ------------------------------------------------------------------ |
| Mod+Space/S/Comma/X/U            | `spawn noctalia msg ...` (same IPC commands)                       |
| Mod+L (lock or screen off)       | same, reuse `antob.hyprland.lockEnabled`                           |
| Alt+Tab                          | `spawn noctalia msg window-switcher hold` (verify hold on Umbriel) |
| Super_L release (peek bar)       | `"Mod" = "spawn cmd-peek-bar"` (modifier-only binds are release)   |
| Media / brightness keys          | `spawn noctalia msg ...`, `allow_when_locked = true`               |
| Mod+Return / Shift / Alt+Return  | `spawn` kitty tmux / kitty / dm-herdr-session                      |
| Mod+E/W/Shift+W/N/B/T            | `spawn` (Nautilus, later Luciole)                                  |
| Mod+D, Mod+Ctrl+E, Mod+P         | rofi, rofimoji, dm-vpn                                             |
| Mod+K (keybindings menu)         | `cheatsheet-toggle` (dm-keybindings is hyprctl-only)               |
| Print, Mod+Shift+S, Mod+Print    | screenshot-region, hyprpicker (verify screencopy)                  |
| Mod+H press/release (voxtype)    | `{ action = ...; release = ...; }`                                 |
| Mod+Q / V / F / Shift+V          | `window-close`, `window-toggle-floating`, `window-toggle-fullscreen`, `window-focus-switch-floating` |
| Mod+M                            | `window-toggle-maximize`                                           |
| Mod+Up / Down                    | `window-focus-or-workspace-up/down`                                |
| Mod+Left / Right                 | `window-focus-left/right`                                          |
| Mod+Shift+Left / Right           | `column-move-left/right`                                           |
| Mod+Shift+Up / Down              | `window-move-or-workspace-up/down`                                 |
| Mod+[ / ]                        | `window-consume-or-expel-left/right`                               |
| Mod+- / = (column width)         | `window-modify-primary-extent -0.1 / +0.1`                          |
| Mod+Shift+- / = (height)         | `window-modify-secondary-extent -0.1 / +0.1`                        |
| Mod+R                            | `window-cycle-primary-extent`                                      |
| Mod+1..9 / Mod+Shift+1..9        | `workspace-switch` / `window-move-to-workspace` (see decision 3)  |
| Mod+PgUp/PgDn, Mod+Wheel         | `workspace-previous/next` (`cooldown_ms = 150` on wheel)           |
| Mod+Ctrl+PgUp/PgDn, +Wheel       | `window-move-to-workspace-previous/next`                           |
| Mod+Alt+PgUp/PgDn (shift ws)     | `workspace-move-up/down`                                           |
| Alt+grave                        | `workspace-focus-last`                                             |
| Mod+Alt+arrows                   | `output-focus-*`                                                   |
| Mod+Alt+Shift+arrows             | `window-move-to-output-*`                                          |
| Mod+Alt+Ctrl+arrows              | `workspace-move-to-output-*`                                       |
| Mod+backslash                    | `output-focus-next`                                                |
| Mod+Alt+M / S                    | `workspace-set-layout master / scrolling`                          |
| Mod+Ctrl+Left / Right (group)    | `column-focus-tab-previous/next`                                   |
| 3-finger swipes                  | `input.touchpad.gestures.three_finger` (`"workspaces"` vertical)   |

Approximations (need a small `umbriel msg` script or a different behaviour):

- Mod+O pop out (float, 1300x900, center, pin): dropped, see above.
- Mod+Tab / Shift+Tab (wrap-around column focus): `window-focus-next/previous`.
- Mod+period (expel): `window-consume-or-expel-right`.
- Mod+G (group toggle): `column-toggle-tabbed`. Mod+Ctrl+Shift+Left/Right (into group):
  `window-consume-left/right`.
- Mod+Alt+O (monocle): no monocle layout. Use `workspace-set-layout stacking` or tabbed
  column, or drop it.
- Mod+BackSpace (swap with master): no direct action; `window-swap-previous` or drop.
- Mod+LMB/RMB drag/resize: verify Umbriel's built-in pointer move/resize modifier.

Scratchpads (Mod+grave, Ctrl+grave overview, Mod+Escape, Mod+Left/Right while open):
Umbriel has native named scratchpads with `spawn_when_empty`, `default_scratchpad`
window rules and `scratchpad-window-cycle`. Plan: one scratchpad `pads` holding the
music web app and the scratchpad terminal (`proportional_size`, width 0.7), Mod+grave =
`scratchpad-toggle pads`, Mod+Escape = hide, Mod+Left/Right while open needs a script
that checks visibility via `umbriel` IPC, else plain focus. The grid overview
(Ctrl+grave) maps to the scratchpad's `layout.mode = "dwindle"` or is dropped. Settle
after phase 2 once the IPC output is visible.

### Phase 4: Luciole

- `flake.nix`: `luciole.url = "github:noctalia-dev/luciole/cachix"` without `follows`;
  Luciole is on noctalia.cachix.org too (the plan first assumed no cache).
- New aspect `modules/desktop/addons/luciole.nix`: `inputs.luciole.nixosModules.default`,
  `programs.luciole.enable = true`, persists `.config/luciole` (GUI `settings.toml`,
  template `colors.toml`) and `.local/state/luciole` (sidebar, per-folder views).
  GTK bookmarks (`.config/gtk-3.0`) are persisted by the `nautilus` aspect;
  `services.gvfs.enable` comes from the `desktop` profile.
- Theming: the HM half writes `~/.config/noctalia/luciole.toml` enabling Noctalia's
  built-in `luciole` template, which renders the Stylix palette to
  `~/.config/luciole/colors.toml`.
- File picker: the package is added to `xdg.portal.extraPortals`.
  `umbriel-portals.conf` already prefers `FileChooser=luciole;gtk`, so Umbriel uses it;
  Hyprland's `portals.conf` does not list it and is unchanged.
- Umbriel: imports `luciole`, Mod+E opens Luciole, window rules make
  `dev.noctalia.luciole` opaque and float `dev.noctalia.luciole-chooser` at 1100x700.
- Left for later: `inode/directory` default and Hyprland's Mod+E (done, see below).

### Phase 5: Umbriel as the workstation desktop, Luciole default

- The `workstation` profile imports `umbriel` instead of `hyprland`, so desktob and
  laptob both run Umbriel. A host's compositor is whichever aspect it imports; each
  aspect starts itself from the tty1 login shell. Import only one: both add the tty1
  getty autologin override and a start snippet.
- Moved from the Hyprland aspect into the Umbriel aspect: the getty autologin
  override, `NIXOS_OZONE_WL` and `QT_QPA_PLATFORMTHEME` in `antob.system.env`, the
  tools (sushi, impala, bluetui, wiremix, pamixer, libqalculate, ...), the dconf
  interface settings and `hyprtoolkit.conf` (themes the hyprpolkitagent dialog).
  Left out: nwg-displays, uwsm and its env files, xdg-desktop-portal-gnome.
- `antob.umbriel.lockEnabled` replaces `antob.hyprland.lockEnabled` (desktob sets it
  to false). Without uwsm, `antob.rofi.launchPrefix` is empty.
- tty1 runs `exec start-umbriel`. `start-umbriel` re-enters a login shell
  (`$SHELL -l -c`) with `UMBRIEL_LOGIN_REENTRY=1` to load the profile; the snippet
  skips that shell.
- desktob has no `antob.umbriel.outputs` yet, so its monitors use Umbriel's dynamic
  workspaces until its outputs are added (copy them from its nwg-displays
  `~/.config/hypr/monitors.lua`).
- Luciole is the `inode/directory` default (HM `xdg.mimeApps`). The Hyprland aspect
  imports `luciole` too, Mod+E runs `uwsm app -- luciole` and its opaque-apps rule
  includes `dev.noctalia.luciole`.
- With Hyprland no longer logged in, the tty1 Umbriel session is the display session,
  so the deferred polkit check in Umbriel can be done now.
- Display management: Mod+Shift+P opens wdisplays (wlr-output-management, app ID `wdisplays`, floats at
  1100x700). Its changes last until Umbriel restarts or an output setting in the config
  changes.
- Display layouts: kanshi (`modules/desktop/umbriel/displays.nix`, on
  `graphical-session.target`) applies the first profile whose monitors match the
  connected set. Mode, position and scale live only there; `antob.umbriel.outputs`
  keeps Umbriel-only settings (global workspaces, extent fraction), so the two don't
  fight. Profiles:
  - From Nix: `antob.umbriel.displayProfiles` (laptob: `laptop`, `desk` with the Dell
    matched by identity `Dell Inc. AW3926QW 5WCR7K4`, so any port works).
  - Saved: wdisplays' "Save to kanshi Config" (on via dconf) makes Apply write the
    layout to `~/.local/state/kanshi/profiles` (persisted, `WDISPLAYS_KANSHI_CONFIG`
    in Umbriel's environment) and reload kanshi. It updates the saved profile for the
    connected monitors or adds an unnamed one. That file is included before the Nix
    profiles, so a saved layout wins. To go back to a Nix profile, delete its block
    from the file and `systemctl --user reload kanshi`.
  - No match (unknown set): kanshi does nothing, Umbriel places new outputs to the
    right. No centre-above script.
- Dropped: a lid-sync hook per profile (a profile applied while the lid is closed
  turns the panel back on until the lid is next opened and closed), and the
  Mod+Ctrl+P save / Mod+Ctrl+Shift+P forget scripts.
- The kanshi unit creates the saved-profiles file before start and reload: kanshi
  refuses to load a config whose include is missing.
- Lid: `antob.umbriel.lidOutput` (laptob: `eDP-1`) sets `[events] lid_close` /
  `lid_open` to `umbriel msg output-disable/enable`. Docked, logind ignores the lid
  (`HandleLidSwitchDocked` default) and the panel's windows move to the external
  monitor; undocked, the lid still suspends (`suspend-then-hibernate`).

## Noctalia 5.7 review

Locked rev `7468f8f` is v5.7.0 plus 6 commits. Checked against the release notes, the
docs in the pinned source and the live settings in `~/.local/state/noctalia/settings.toml`.
Applied on the branch: items 1 to 4 (Nix side) and both additions. Left for the GUI:
replace the `oldirtty/color_picker` bar widget with the built-in `color_picker` and
disable the plugin.

Still valid, no change needed:

- Every `noctalia msg` command used in Hyprland, niri, Umbriel and
  `wake-desktob-guard` exists in 5.7.
- Removed screenshot keys (`close_on_copy`, `close_on_save`, `copy_on_close`) are not
  set anywhere.
- `vpn-status` plugin passes `noctalia plugins lint` (plugin_api 3 still supported).
- Hyprland's layer rule (no_anim, blur for `noctalia-*`) matches Noctalia's Hyprland
  page; Umbriel's layer rules match its Umbriel page.

Can be replaced or removed:

1. Colour picker: 5.7 has a built-in `color-pick` IPC command and `color_picker` bar
   widget. They replace the community plugin `oldirtty/color_picker` (enabled in
   settings, needs hyprpicker, grim and slurp) and the hyprpicker binds (Hyprland and
   Umbriel Mod+Print, niri Shift+Print). The bar widget and plugin are GUI settings, so
   they are switched in Noctalia's settings, not in Nix.
2. Noctalia aspect `environment.systemPackages`: grim, slurp, hyprpicker, tesseract,
   zbar, translate-shell, wl-screenrec, ffmpeg, imagemagick, curl, jq, wl-clipboard.
   None is used by Noctalia 5.7 or the enabled plugins once (1) is done. They look like
   v4 plugin leftovers. ffmpeg and imagemagick are also in the `common` profile; jq and
   wl-clipboard are added by the Hyprland, niri and Umbriel aspects.
3. `swappy` import in the Noctalia aspect: no bind uses swappy; Noctalia's own
   annotation editor is on (`shell.screenshot.annotate = true`).
4. Empty `mkIf (config.antob ? networkd-vpn) { }` block in the Noctalia NixOS half.

Worth adding:

- `Alt+Shift+Tab` → `window-switcher hold reverse` (Noctalia's Hyprland and Umbriel
  pages both bind it; neither config does).
- Umbriel `input.cursor.follows_focus = true`: since 5.7 the window switcher no longer
  warps the pointer and leaves it to this setting. Hyprland warps the cursor on
  keyboard focus by default (`cursor.no_warps` unset), so this is also closer parity.

Worth checking:

- 5.7 unifies focus colours: `primary` marks the selection, `secondary` marks keyboard
  focus. Our palette sets `mSecondary = base0A` (yellow), so keyboard focus rings turn
  yellow. Change it if that looks wrong.
- The palette uses the legacy format 1 keys (`mPrimary`, ...). Still supported; format 2
  (`version = 2`, snake_case) is optional.

Not from the release notes, found in `~/.cache/noctalia/noctalia.log`:

- Under Umbriel, Noctalia's polkit agent fails to register: "Passed session and the
  session the caller is in differs". Umbriel's systemd start runs the compositor in
  the user manager (`app-umbriel-*.scope`), outside logind session 4 (tty2), while
  Noctalia passes `XDG_SESSION_ID`. Polkit prompts in Umbriel may have no agent. Test
  with `pkexec true` in an Umbriel terminal.
- In Hyprland, Noctalia's agent (`shell.polkit_agent = true`) and `hyprpolkitagent`
  both try to register for the same session. Keep one.

Confirmed after the switch (`pkexec true` in Umbriel shows no prompt):

- `loginctl show-user tob` gives `Display=1` (Hyprland on tty1). Processes in the user
  manager have no logind session, so polkit maps them to the display session.
- `hyprpolkitagent` registers for session 1 first; Hyprland's Noctalia then fails with
  "agent already exists".
- Umbriel's Noctalia passes `XDG_SESSION_ID=3` (tty2) but polkit sees it in session 1:
  "session differs". `pkexec` in an Umbriel terminal is also mapped to session 1, so its
  prompt goes to the agent on Hyprland's screen.
- This only happens while Hyprland is logged in as well. With Umbriel as the only
  session, its display session is tty2 and Noctalia's agent should register.

Scratchpad switching flashes the backdrop: the script hides one pad and shows the
other, and each modal pad fades its own backdrop. Switching members inside one pad
(`scratchpad-window-show-next`) keeps the pad and its backdrop up.

Decided and applied: one scratchpad (see phase 3), and `services.hyprpolkitagent`
removed from the Hyprland aspect so Noctalia's agent (`shell.polkit_agent = true`) is
the only one. Polkit prompts in Umbriel stay unavailable while Hyprland is also
logged in.

That removal broke prompts in Hyprland too (`pkcheck ... -u`: "no agent is
available"). After the Hyprland relogin, logind elected the tty2 session (3) as
`Display`; Hyprland is now session 5. Noctalia passes its own `XDG_SESSION_ID` (5), polkit
maps every user-manager process to the display session (3), so registration fails.
Noctalia's agent only works when its session is the display session.
`hyprpolkitagent` registers with its own process as subject, which polkit maps the same
way as the callers, so it works whichever session is the display. It starts on
`graphical-session.target`, which `umbriel.service` also binds to, so it covers Umbriel
too (the earlier note that it only runs under Hyprland was wrong).

Applied: `services.hyprpolkitagent.enable = true` in both the Hyprland and the Umbriel
HM halves, Noctalia's `shell.polkit_agent` turned off in its settings. Verified in
Hyprland on laptob with `pkcheck -a org.freedesktop.policykit.exec -p $$ -u`. Not yet
tested in Umbriel.

## Risks and checks

- `antob.rofi.launchPrefix` is `uwsm app -- ` globally (set by Hyprland) and is baked
  into `dm-firefox-profile`, `cmd-launch-webapp` and rofi. Under Umbriel there is no
  uwsm session. Umbriel publishes its environment to the systemd user manager, so
  `uwsm app` may still work; if not, make the prefix a runtime wrapper that uses
  `uwsm app --` only when `uwsm check is-active` succeeds.
- `services.hyprpolkitagent` (HM, Hyprland aspect) starts on `graphical-session.target`;
  check whether Umbriel reaches that target and whether Noctalia's own polkit agent
  conflicts.
- Hyllan's nightly cache build has no `noctalia.cachix.org` substituter, so it would
  compile Umbriel and Noctalia from source unless added there.
- Noctalia's compositor list does not name Umbriel explicitly; workspace widget may
  rely on `ext-workspace-v1`. Check the bar after first start.
