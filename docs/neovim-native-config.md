# Native Neovim config (0.13, vim.pack)

Status: done, all phases complete. Switched on desktob; workstations use the `neovim`
aspect (`modules/editors/neovim.nix`, installs `nvim`/`vi`/`vim`, no `NVIM_APPNAME`, bind
mounts `~/Projects/nvim-config`). The LazyVim path and the generated config are gone. Shell,
server, iso and RPi hosts import `neovim-minimal` (`modules/editors/neovim-minimal/`, stock
nixpkgs, catppuccin, oil, gitsigns, mini icons/pairs/statusline, quicker, treesitter with 11
parsers), which turns itself off when `neovim` is imported (checks `config.antob ? neovim`).
Directories: `~/Projects/nvim-config` is the former `nvim-native` (initial commit 4ff2a88, no
remote yet); the LazyVim config is kept as `~/Projects/nvim-config-lazyvim-bak`.
The sections below are kept as the record of the migration; "Current state" describes the
setup before the switch, and `nvn`/`nvim-native` no longer exist.
Last updated 2026-12-03.

## Decisions

- **A1** Neovim 0.13 from the `neovim-nightly-overlay` flake input, using
  `packages.${system}.default` (not the overlay).
- **B1** Hybrid. vim.pack owns pure Lua plugins, `nvim-pack-lock.json` committed in the
  config repo. Nix owns everything that is a binary or needs a build step: nvim, LSP
  servers, formatters, linters, CLI tools, treesitter parsers + queries, and plugins with
  native build steps (blink.cmp fuzzy lib). No Mason, no runtime
  compilation.
- **C1** Side by side. New config runs as `nvn` with `NVIM_APPNAME=nvim-native`.
  LazyVim on 0.12 stays as `nvim` until the switch.

## Current state (before the switch)

### Nix module (`modules/editors/neovim/default.nix`)

- `workstation` sets `antob.neovim.localConfig = true`: HM `programs.neovim` with
  `neovim-unwrapped` 0.12.6, `sideloadInitLua = true`, `~/Projects/nvim-config` bind
  mounted at `~/.config/nvim`, persists `.local/share/nvim`, `.local/state/nvim`,
  `.config/github-copilot`.
- Most of the local path exists to let LazyVim/Mason download and compile at runtime:
  nix-ld library list, `envfs`, `nvim-depends-*` buildEnvs, CPATH/LIBRARY_PATH/
  PKG_CONFIG_PATH wrapper args, gcc/cmake/cargo/go/luarocks/yarn, `patchelf`.
  `neovim-remote` is there for lazygit, `fd`/`ripgrep` for pickers.
- The generated (non-local) config used by `common`/`server`/`iso` is already close to
  native (`vim.lsp.config`/`vim.lsp.enable`, blink, mini, snacks, oil, gitsigns, conform,
  quicker, treesitter main branch). Useful source for options, keymaps and LSP configs.
  Note: it maps `Q` to `<nop>`, which would hide 0.13's native multicursor.

### LazyVim config (`~/Projects/nvim-config`, ~980 lines Lua)

Own code is small. Most behaviour comes from LazyVim defaults and extras.

- Extras (`lazyvim.json`): ai.copilot, formatting.prettier, lang.json, lang.markdown,
  lang.nix, lang.python, lang.ruby, lang.rust, lang.sql, lang.toml, lang.typescript,
  lang.typescript.tsc.
- Options: `snacks_animate = false`, `ai_cmp = true` (Copilot shown as blink menu items,
  not ghost text), `asmsyntax = asm68k`, `showtabline = 0`, m68k LSP config with format
  case settings.
- Autocmds: spell off for text/markdown/gitcommit/typst (keeps soft wrap).
- Keymaps: `=` format (force), `<leader>\` vsplit, `U` redo, `<leader>jb/jd/jr` run
  just recipes in a bottom terminal (`run_just`, self-contained, port verbatim).
  Everything else is LazyVim's default keymap layout (muscle memory).
- Plugin overrides:
  - blink.cmp: doc window 120 wide, max height 40.
  - bufferline: `auto_toggle_bufferline = false` (with `showtabline = 0`, effectively unused).
  - c64.nvim (`antob/c64.nvim` fork, ft kickass): kickass_ls settings, memory map from
    `$KICKASS_LS_CONFIG_DIR`, semantic token highlights. Depended on telescope (removed on `main` in 8a51f5a).
  - conform: `_` fallback, LSP format if available else `trim_whitespace`/`trim_newlines`.
  - nvim-lint: markdownlint-cli2 with `.markdownlint-cli2.yaml` (MD013 off).
  - oil: custom columns (permissions with per-char highlight, size, mtime, icons),
    trash deletes, own keymap set, `<leader>o` cwd / `<leader>O` root.
  - lualine: globalstatus, full path when `columns >= 160`, location in place of clock.
  - noice: classic cmdline view, hides pyright progress, confirm-duplicate fix.
  - nil_ls: `nix.flake.autoArchive = true`.
  - ruby: rubocop LSP disabled (ruby_lsp runs it).
  - snacks picker: custom `grep_selected` action on `<a-g>`.
  - catppuccin: transparent, float transparent, color overrides, large `hl_overrides.lua`
    (many groups for plugins that go away: noice, flash, trouble, bufferline, yanky,
    highlight-undo, which-key, treesitter-context).
  - llama.vim: disabled. mini.animate: disabled.
- Runtime files: `ftdetect/kickass.vim` (`*.asm`), `ftdetect/m68k.vim` (`*.s` ->
  asm68k), `ftplugin/{asm68k,kickass}.vim` (commentstring). Port as
  `vim.filetype.add` + `after/ftplugin/*.lua`.
- Repo files to keep: `stylua.toml`, `.markdownlint-cli2.yaml`. Drop `.neoconf.json`
  (replaced by `lua_ls` settings), `lazyvim.json`, `lazy-lock.json`, `lua/plugins/example.lua`.
  README is stale (mentions super-tab and `<C-CR>`, not in the config).

Plugins in `lazy-lock.json` (44): LazyVim SchemaStore.nvim blink-copilot blink.cmp
bufferline.nvim c64.nvim catppuccin conform.nvim copilot.lua crates.nvim flash.nvim
friendly-snippets gitsigns.nvim grug-far.nvim lazy.nvim lazydev.nvim llama.vim
lualine.nvim markdown-preview.nvim mason-lspconfig.nvim mason.nvim mini.ai mini.icons
mini.pairs noice.nvim nui.nvim nvim-lint nvim-lspconfig nvim-treesitter
nvim-treesitter-textobjects nvim-ts-autotag oil.nvim persistence.nvim plenary.nvim
render-markdown.nvim rustaceanvim snacks.nvim telescope.nvim todo-comments.nvim
tokyonight.nvim trouble.nvim ts-comments.nvim venv-selector.nvim vim-dadbod
vim-dadbod-completion vim-dadbod-ui which-key.nvim

Mason tools installed: codelldb copilot-language-server erb-format erblint just-lsp
lua-language-server m68k-lsp-server markdownlint-cli2 markdown-toc marksman nil prettier
pyright rubocop ruby-lsp ruff shfmt sqlfluff statix stylua taplo tsc
vscode-json-language-server.

Treesitter parsers installed: bash c diff dtd html javascript jsdoc json json5 lua luadoc
luap markdown markdown_inline ninja nix printf python query regex ron rst ruby rust sql
toml tsx typescript vim vimdoc xml yaml.

## Upstream facts (checked 2026-12-03)

- Latest release 0.12.7, nixpkgs 0.12.6. 0.13 is `v0.13.0-dev` (milestone "Batteries
  Included", no date). Breaking changes still land on master (`news-breaking-dev`).
  `vim.pack` is marked experimental.
- 0.13 dev adds: `:packupdate`/`:packdel`, `'packlockfile'` (default
  `$XDG_CONFIG_HOME/$NVIM_APPNAME/nvim-pack-lock.json`, so it lands in the config repo),
  packspec `pkg.json`, multicursor (`Q`, `gQ`, `zq`), `dir` browser (read only),
  `vim.ui.img`, `vim.async`, watcher-based `'autoread'`, cmdwin as normal buffer,
  `:restart` with session, `]N`/`[N`, `v_al`/`v_il`, `vim.hl.hl_op()`.
- Already in 0.12: `vim.pack`, `'autocomplete'`, `vim.lsp.completion` autotrigger,
  `vim.lsp.inline_completion`, ui2 (`require('vim._core.ui2').enable({})`), default
  statusline with diagnostics/progress, treesitter `an`/`in`, `:lsp`, default LSP maps
  (`grn`, `gra`, `grr`, `gri`, `grt`, `gO`, `K`).
- nvim-treesitter: archived 2026-04-03, resurrected upstream (main). nixpkgs
  `vimPlugins.nvim-treesitter` is `0.10.0-unstable-2026-11-18` with `withPlugins`.
- `neovim-nightly-overlay`: daily updates, README advises `packages.default` over the
  overlay (tree-sitter vendor hash mismatches). Cache: nix-community cachix.

## Target plugin set

### From Nix (on the packpath via the wrapper, not managed by vim.pack)

| Package                                   | Why Nix                          |
| ----------------------------------------- | -------------------------------- |
| `nvim-treesitter.withPlugins (p: [...])`  | compiled parsers + matching queries |
| `blink-cmp`                               | prebuilt Rust fuzzy lib          |

The `comment` grammar is in `withPlugins` (phase 3, rebuilt on desktob) for TODO/FIXME
highlighting, replacing todo-comments.

### From vim.pack (after phase 2a)

| Plugin                           | Replaces / notes                                       |
| -------------------------------- | ------------------------------------------------------ |
| snacks.nvim                      | picker (keep `grep_selected`), lazygit, terminal, indent guides |
| catppuccin                       | trim `hl_overrides` to plugins that remain             |
| oil.nvim                         | port config verbatim, `<leader>O` needs own root fn    |
| conform.nvim                     | port `_` fallback; formatters from Nix                 |
| nvim-lint                        | markdownlint-cli2                                      |
| gitsigns.nvim                    | config exists in generated module                      |
| nvim-lspconfig                   | config data only (`lsp/*.lua` it ships); no setup calls |
| nvim-treesitter-textobjects      | main branch, keymaps exist in generated module         |
| mini.nvim                        | mini.pairs, mini.icons, mini.clue (leader popup)       |
| SchemaStore.nvim                 | jsonls schemas                                         |
| render-markdown.nvim             | markdown rendering                                     |
| crates.nvim                      | Cargo.toml versions                                    |
| quicker.nvim                     | editable quickfix, replaces trouble and grug-far       |
| c64.nvim (fork)                  | default branch (`main` at 8a51f5a, telescope dropped). Pickers use `vim.ui.select`, so keep snacks `picker.ui_select` on. New commands `:C64Reference`, `:C64MemoryMap`, `:C64Registers`, `:C64U*` replace `:Telescope c64*` |
| friendly-snippets                | snippets for blink                                     |

### Dropped

| Plugin                         | Reason                                                 |
| ------------------------------ | ------------------------------------------------------ |
| lazy.nvim, LazyVim             | vim.pack + own config                                  |
| mason, mason-lspconfig         | Nix                                                    |
| noice.nvim, nui.nvim           | ui2 (pyright progress filter and confirm fix go away)  |
| lualine.nvim                   | custom statusline (D4)                                 |
| copilot.lua, blink-copilot     | native inline completion (D2)                          |
| flash.nvim, vim-dadbod (+ui, +completion) | not used (D8)                               |
| markdown-preview.nvim          | render-markdown in the buffer is enough (D7)           |
| bufferline.nvim                | already effectively disabled                           |
| ts-comments.nvim               | builtin `gc` with treesitter commentstring; re-add if tsx comments break |
| tokyonight.nvim                | unused                                                 |
| rustaceanvim                   | plain `rust_analyzer` via `vim.lsp.enable`             |
| venv-selector.nvim             | direnv/devshells                                       |
| trouble.nvim                   | quicker.nvim + native diagnostics                      |
| llama.vim, mini.animate        | already disabled                                       |
| codelldb                       | no nvim-dap installed                                  |
| telescope.nvim, plenary.nvim   | only needed by c64.nvim, dropped there in 8a51f5a      |
| mini.ai                        | native `an`/`in`/`al`/`il` + treesitter textobjects (2a) |
| which-key.nvim                 | mini.clue (2a)                                         |
| snacks notifier/input/scope/words/bigfile/dashboard | ui2, small autocmds (2a) |
| todo-comments.nvim             | `comment` treesitter grammar (2a)                      |
| grug-far.nvim                  | `:grep` + `:cdo` + quicker (2a)                        |
| persistence.nvim               | `:mksession` autocmd with `vim.fs.slug()` (2a)         |
| nvim-ts-autotag                | `vim.lsp.linked_editing_range` (2a), re-add if auto-close is missed |
| lazydev.nvim                   | `lua_ls` library settings (2a)                         |

## Nix packages for the new config

LSP: lua-language-server, nixd, statix, ty, ruff, ruby-lsp, rubocop,
typescript (7.x, provides `tsc --lsp`), vscode-langservers-extracted,
taplo, marksman, bash-language-server, just-lsp, m68k-lsp-server, copilot-language-server.
Tools: prettier, stylua, shfmt, nixfmt, sqlfluff, markdownlint-cli2, markdown-toc,
`rubyPackages.erb-formatter`, ripgrep, fd, lazygit, neovim-remote, git.
Not in nixpkgs under obvious names: erblint (use per project via bundler).
rust-analyzer, kickass, kickass_ls, x64 come from project devshells, as today.

All of the above exist in the pinned nixpkgs (checked with `nix eval`).

## Decisions, round 2

- **D1 Completion:** blink.cmp from Nix, with friendly-snippets. Keep the doc window
  settings (120 wide, max height 40).
- **D2 Copilot:** native `vim.lsp.inline_completion` with copilot-language-server.
  Drop copilot.lua and blink-copilot.
- **D3 Keymaps:** recreate the LazyVim leader layout for the keys in use, native `gr*`
  LSP maps, no `Q` nop.
- **D4 Statusline:** small custom `'statusline'` using `vim.diagnostic.status()`,
  `vim.ui.progress_status()` and the full-path-at-160-columns rule. Drop lualine.
- **D5 Nix LSP:** nixd, with `options` pointing at this flake's
  `nixosConfigurations.<host>.options` and the Home Manager submodule options, nixfmt
  for formatting, statix through nvim-lint. Drop nil.
- **D6 Python/TS LSP:** `tsc` (TypeScript 7 native `tsc --lsp`, nvim-lspconfig
  `lsp/tsc.lua`, same server as the LazyVim tsc extra in use today, nixpkgs `typescript`
  7.0.2). Python: ty + ruff (ty 0.0.99 is pre-1.0; fallback basedpyright 1.39.8).
- **D7 Markdown:** drop markdown-preview.nvim, keep render-markdown.nvim.
- **D8:** drop vim-dadbod (+ui, +completion) and flash.nvim.

## Phase 2a: plugins vs native (0.13 nightly docs, checked 2026-12-03)

Rec: **keep**, **drop** (native replaces it), **swap** (other plugin or Nix data).

| Plugin | Native in 0.13 | Lost when going native | Rec |
| --- | --- | --- | --- |
| blink.cmp | `'autocomplete'` + `'complete'=o,.,w,b` (LSP via omnifunc + buffer words), `'completeopt'` fuzzy/popup/preselect, `'pumborder'`, `vim.lsp.completion` (trigger chars, commit chars, LSP snippets via `vim.snippet`), cmdline via `wildtrigger()` | Rust fuzzy/frecency sort, VSCode snippet loading, auto signature help (native is `<C-s>` only), sized/bordered doc window, kind icons and columns, path source | keep (D1); native is now viable, revisit later |
| friendly-snippets | none (`vim.snippet` only expands LSP snippets) | all non-LSP snippets | keep with blink |
| mini.ai | `an`/`in` (treesitter node, LSP selection range fallback), `]N`/`[N`, `al`/`il`, classic `i(` `i"` `it` | `q` (any quote), `b` (any bracket), search ahead for brackets. Its `in`/`il` next/last prefixes collide with native `an`/`in`/`al`/`il` | drop; textobjects plugin covers function/class/param/call |
| mini.pairs | none | auto-closing pairs | keep (or drop if you never liked it) |
| mini.icons | none | icons in oil, snacks, blink | keep |
| which-key | none (`:map <leader>`) | leader popup with groups | swap to mini.clue (already in mini.nvim), or keep for the familiar look |
| gitsigns | `nvim.difftool` (`:DiffTool`, dir/file diff), `:diffthis` | gutter signs, hunk nav/stage/reset/preview, blame | keep (mini.diff is the lighter swap, no blame) |
| oil.nvim | `dir` browser (read only, `-` for parent) | rename/create/delete by editing, trash, custom columns | keep |
| snacks picker | `:find` + `'findfunc'` (fd + `matchfuzzy()`), fuzzy `'wildoptions'`, `wildtrigger()`, `:grep` (rg default) to quickfix, `gO` symbols | live grep, preview, `grep_selected`, git/LSP/help pickers, one UI | keep |
| snacks lazygit | `:terminal lazygit` + lazygit `os.editPreset: nvim-remote` | float handling, theme sync. Free while snacks stays | keep (snacks stays for picker) |
| snacks terminal | `:terminal` + ~20-line toggle | float toggle convenience | keep while snacks stays, or native |
| snacks notifier, input | ui2 message window, `vim.ui.input` on ui2 cmdline | notification history picker, floating input box | drop (ui2) |
| snacks indent, scope | `'listchars'` `leadmultispace` | scope highlight, guides on blank lines | drop scope; indent re-enabled after testing (the `leadmultispace` guides broke on blank lines and had no scope highlight) |
| snacks words | `vim.lsp.buf.document_highlight()` on CursorHold (~10 lines) | `]]`/`[[` jump between references | drop |
| snacks bigfile, quickfile, dashboard, statuscolumn, scroll, zen | BufReadPre size autocmd (~15 lines), default `'statuscolumn'` | dashboard, zen | drop |
| conform.nvim | `vim.lsp.buf.format()`, `'formatprg'` + `gq` | non-LSP formatters with async + fallback (prettier, stylua, shfmt, sqlfluff, erb-format), the `_` trim fallback | keep |
| nvim-lint | `:compiler`/`:make` to quickfix | live diagnostics from markdownlint-cli2, statix | keep |
| todo-comments | treesitter `comment` parser highlights TODO/FIXME/NOTE (add `comment` grammar), search via picker grep | signs, `]t`/`[t`, todo picker | drop, add `comment` grammar |
| grug-far | `:grep` + `:cdo s/../../ \| update`, editable quickfix via quicker | live replace preview, UI for flags | drop |
| quicker.nvim | native quickfix | editable quickfix (needed for grug-far replacement), context expand, formatting | keep |
| persistence.nvim | `:mksession`, `:restart` restores session, `vim.fs.slug()` for per-cwd session files (~15-line autocmd) | ready-made `<leader>qs`/`ql` | drop, small autocmd |
| render-markdown | markdown treesitter conceal (`'conceallevel'`) | heading/code backgrounds, tables, checkboxes, callouts | keep (D7) |
| nvim-ts-autotag | `vim.lsp.linked_editing_range` (paired tag rename with html LSP; tsc JSX support unverified) | auto-close on `>` | drop, try linked editing, re-add if missed |
| lazydev.nvim | `lua_ls` settings: `workspace.library` = `$VIMRUNTIME`, `${3rd}/luv/library`, plugin paths | load-on-require library list, auto plugin types | drop |
| SchemaStore.nvim | manual `json.schemas` in `lsp/jsonls.lua` | catalog of all schemas | keep (data only) |
| nvim-lspconfig | own `lsp/<name>.lua` per server | upstream cmd/root/settings upkeep (tsc has non-trivial logic) | keep as data only |
| nvim-treesitter (Nix) | parsers + queries alone via `grammarPlugins`/`queries` | treesitter `indentexpr` (native has none) | keep (from Nix, no config) |
| nvim-treesitter-textobjects | `an`/`in`, `]N`/`[N` | function/class/param/call objects, `]m`/`]f` moves | keep |
| crates.nvim | none (taplo has no crate versions) | Cargo.toml versions/features | keep |
| catppuccin | built-in colorschemes | the theme and `hl_overrides` | keep |
| c64.nvim | none | own plugin | keep |

No plugin was in use for these, now free: multicursor (`Q`, 0.13), `:Undotree`
(`packadd nvim.undotree`), `:DiffTool`, `:restart`, ui2, `vim.ui.img`.

Result if all recommendations are taken: vim.pack plugins go from ~25 to 15 (snacks,
catppuccin, oil, conform, nvim-lint, gitsigns, nvim-lspconfig, textobjects, mini.nvim,
render-markdown, quicker, SchemaStore, crates, c64, friendly-snippets), Nix keeps
blink-cmp and nvim-treesitter. telescope and plenary are gone with the c64.nvim change.

Decided: all recommendations taken (mini.clue, keep mini.pairs, every drop confirmed).

## Phase 2b: LazyVim settings

Source: LazyVim 0fa4a847 (2026-11-08, pinned in `lazy-lock.json`), `config/options.lua`,
`config/keymaps.lua`, `config/autocmds.lua` and the plugin specs for plugins that stay.
Compared with Nvim 0.13 defaults (`:h nvim-defaults`, `:h default-mappings`) and the
generated config (`modules/editors/neovim/_files/`). Gen = generated config.

### Options

| Option | LazyVim | 0.13 default | Gen | Rec |
| --- | --- | --- | --- | --- |
| mapleader / maplocalleader | `" "` / `"\"` | `\` | `" "` / `" "` | keep LazyVim |
| autowrite | on | off | - | keep |
| clipboard | `unnamedplus` (empty over SSH, OSC 52) | empty | `unnamedplus` | keep LazyVim |
| completeopt | `menu,menuone,noselect` | `menu,popup` | same as LazyVim | drop (blink ignores it) |
| conceallevel | 2 | 0 | - | keep |
| confirm | on | off | - | keep |
| cursorline | on | off | on | keep |
| expandtab, shiftwidth, tabstop | on, 2, 2 | off, 8, 8 | same + softtabstop 2 | keep LazyVim |
| shiftround | on | off | - | keep |
| fillchars | fold icons, `fold: `, `diff:╱`, `eob: ` | `vert:│,fold:·,foldsep:│` | `eob: ` | keep `eob`, `diff`, `fold`; fold icons only matter with a fold column, drop |
| foldlevel | 99 | 0 | - | keep |
| foldmethod / foldexpr | `indent`, then `expr` with treesitter or LSP when available | `manual` | - | keep: `expr` with `vim.treesitter.foldexpr()` on treesitter start, `vim.lsp.foldexpr()` on LspAttach |
| foldtext | `""` | `foldtext()` | - | keep |
| formatexpr | LazyVim formatter | `""` | - | keep as `require('conform').formatexpr()` |
| formatoptions | `jcroqlnt` | `tcqj` | - | keep (ftplugins adjust it) |
| grepprg / grepformat | `rg --vimgrep` / `%f:%l:%c:%m` | `rg --vimgrep -uu` (searches ignored files) | - | keep LazyVim (respects .gitignore, needed for the grug-far replacement) |
| ignorecase, smartcase | on | off | on | keep |
| inccommand | `nosplit` | `nosplit` | `nosplit` | drop (default) |
| jumpoptions | `view` | `clean` | - | keep as `clean,view` |
| laststatus | 3 | 2 | 3 | keep |
| linebreak | on | off | - | keep |
| list / listchars | on / default | off / `tab:> ,trail:-,nbsp:+` | on / `»`, `·`, `␣` | keep on (indent guides come from snacks indent) |
| mouse | `a` | `nvi` | `a` | keep |
| number, relativenumber | on | off | on | keep |
| pumblend | 10 | 0 | - | drop (blink has its own windows) |
| pumheight | 10 | 0 | 20 | keep 10 (native cmdline pum) |
| ruler | off | on | off | keep off |
| scrolloff / sidescrolloff | 4 / 8 | 0 / 0 | 8 / - | keep LazyVim |
| sessionoptions | buffers,curdir,tabpages,winsize,help,globals,skiprtp,folds | default | - | keep (session autocmd) |
| shortmess | `+WIcC` | `ltToOCF` | `+sI` | keep `+WIc` (`C` is default) |
| showmode | off | on | off | keep off, statusline shows mode (D4) |
| signcolumn | `yes` | `auto` | `yes` | keep |
| smartindent | on | off | on | keep |
| smoothscroll | on | off | - | keep |
| spelllang | `en` | `en` | - | drop (default) |
| splitbelow, splitright, splitkeep | on, on, `screen` | off, off, `cursor` | on, on, - | keep |
| statuscolumn | LazyVim (snacks) | `""` | - | drop (default) |
| termguicolors | on | auto-detected | on | drop (default) |
| timeoutlen | 300 | 1000 | 1000 | keep 300 |
| undofile, undolevels | on, 10000 | off, 1000 | on, 10000 | keep |
| updatetime | 200 | 4000 | 250 | keep 200 (CursorHold for document highlight, diagnostics `current_line`) |
| virtualedit | `block` | `""` | - | keep |
| wildmode | `longest:full,full` | `full` | - | change to `noselect:lastused,full` + `wildtrigger()` (native cmdline autocompletion, see K5) |
| winminwidth | 5 | 1 | - | keep |
| wrap | off | on | off | keep |
| winborder | - | `""` | `rounded` | set `rounded` (hover, diagnostics, `vim.pack` UI) |
| g:markdown_recommended_style | 0 | 1 | - | keep |
| g:no_ruby_maps, no_python_maps, no_rust_maps | - | unset | 1 | keep (ftplugin `]m`/`[[` maps clash with textobject moves) |
| g:autoformat (format on save) | on, `<leader>uf`/`uF` toggles | - | - | keep, implement with conform `format_on_save` |
| g:root_spec | lsp, `.git`/`lua`, cwd | - | - | replace with a small `root()` helper on `vim.fs.root` |
| Gen only: swapfile off, backup off, whichwrap, numberwidth, cursorlineopt, cmdheight, breakindent | - | - | set | drop, except `breakindent` (pairs with linebreak) |

LazyVim's diagnostic config (via lspconfig opts): `underline`, `virtual_text`
(spacing 4, source if_many, prefix `●`), `severity_sort`, sign icons, inlay hints on
(except vue), codelens off, LSP folds on. Keep all; set `jump.on_jump` to open the float
(replaces LazyVim's `]d` float wrapper). Gen uses tiny-inline-diagnostic instead: drop.

### Autocmds

| Autocmd | Source | Rec |
| --- | --- | --- |
| checktime on FocusGained/TermClose/TermLeave | LazyVim | drop (0.13 `'autoread'` uses file watchers) |
| highlight on yank (`vim.hl.hl_op()`) | LazyVim | keep |
| resize splits on VimResized (all tabs) | LazyVim, Gen | keep |
| restore last cursor position (not gitcommit) | LazyVim | keep |
| close with `q` | LazyVim, Gen | keep for `checkhealth`, `help`, `qf`, `gitsigns-blame`; drop plugin types that are gone |
| man buffers unlisted | LazyVim | keep |
| wrap + spell for text/markdown/gitcommit/typst | LazyVim + user override (spell off) | keep as wrap only |
| conceallevel 0 for json | LazyVim | keep |
| create missing dirs on write | LazyVim | keep |
| picker on start without args | Gen | drop |
| cursorline only in active window | Gen | drop |
| dotenv -> bash treesitter | Gen | keep |
| New: treesitter start + folds on FileType, LspAttach (inlay hints, LSP folds, document highlight, linked editing, inline completion), bigfile, session save | 2a | add |

### Keymaps

Keep (LazyVim core, no native equivalent): `j`/`k`/`<Up>`/`<Down>` wrapped moves,
`<C-h/j/k/l>` windows (K2), `<C-arrows>` resize, `<A-j>`/`<A-k>` move lines,
`<S-h>`/`<S-l>` buffers, `<leader>bb`, ``<leader>` ``, `<leader>bd/bo/bi/bD` (snacks
bufdelete), `<Esc>` clears hlsearch and stops snippet, `n`/`N` direction-stable + `zv`,
undo break points on `,` `.` `;`, `<`/`>` reselect, `gco`/`gcO`,
`<leader>fn`, `<leader>xl`/`<leader>xq` toggles, `<leader>cf` format, `<leader>cd` line
diagnostics, `]e` `[e` `]w` `[w`, `<leader>qq`, `<leader>ui`/`uI`, `<leader>fT`/`ft`/`<C-/>`
terminal, `<leader>-` `<leader>|` `<leader>wd` `<leader>wm` windows, `<leader><tab>*`
tabs, `<leader>gg`/`gG` lazygit, `<leader>gL/gb/gf/gl/gB/gY` git pickers and browse.

Keep from the user config: `=` format (overrides the `=` operator, deliberate),
`<leader>\` vsplit, `U` redo, `<leader>jb/jd/jr` just recipes, `<leader>o`/`<leader>O` oil.

Toggles (snacks toggle, free while snacks stays): keep `uf` `uF` `us` `uw` `uL` `ud` `ul`
`uc` `uh` `uT` `ub` `uG` `uC`, zoom `uZ`. Drop `ug` (indent), `uD` (dim), `ua`/`uS`
(animate/scroll), `uA` (tabline), `uz` (zen), profiler `dpp`/`dph`.

Drop (native default or plugin gone): `[b` `]b` `[q` `]q` (native), `]d` `[d` (native +
`on_jump`), `<leader>ur` (native `<C-L>`, but see K2), `<leader>K`, `<leader>l` (Lazy),
`<leader>L` (changelog), `<localleader>r`, bufferline `<leader>b*`, noice `<leader>sn*`,
`<leader>n` (notifier, use `g<` / `:messages`), `<leader>sp` (lazy specs), `<leader>e`/`E`
(snacks explorer, oil has `<leader>o`/`O`), `]]` `[[` `<A-n>` `<A-p>` (snacks words).

Picker (snacks): keep all LazyVim picker keys (`<leader><space>` `<leader>,` `<leader>/`
`<leader>:` `<leader>f*` `<leader>s*` `<leader>gd/gD/gs/gS`). Changes: `<leader>st`/`sT`
become a grep for TODO/FIXME keywords, `<leader>su` opens native `:Undotree`,
`<leader>gi/gI/gp/gP` (GitHub issues/PRs) dropped (K7), `<leader>fc` finds files in
`stdpath('config')`.

LSP (D3, native `gr*`): keep `gd` (snacks definitions), `gD` declaration, `K` (native),
`<leader>cl` (snacks lsp_config), `<leader>cR` rename file, `<leader>cA` source action,
`<leader>co` organize imports, `<leader>ss`/`sS` symbols, `gai`/`gao` calls. Insert
signature help is native `<C-s>` (K3); LazyVim's `<C-k>` is dropped, so `<C-k>` stays
native digraph entry. Replace LazyVim's `gr` `gI` `gy` `<leader>ca` `<leader>cr` `<leader>cc` with
native `grr` `gri` `grt` `gra` `grn` `grx`, with `grr`/`gri`/`grt` rebound to snacks pickers
(K1).

Plugins:
- gitsigns: LazyVim set, `]h` `[h` `]H` `[H`, `<leader>gh{s,r,S,u,R,p,b,B,d,D}`, `ih`.
  Gen has its own set: use LazyVim's.
- conform: `<leader>cF` (injected languages).
- sessions (own autocmd): `<leader>qs` (cwd), `<leader>ql` (last), `<leader>qd` (stop),
  `<leader>qS` (snacks picker over session files).
- treesitter-textobjects moves: `]f` `[f` `]F` `[F` (function), `]c` `[c` `]C` `[C` (class).
  Parameter moves `]a` `[a` `]A` `[A` dropped, native arglist navigation stays (K4);
  `aa`/`ia` selection still available.
- textobject selects, replacing LazyVim's mini.ai letters: `af`/`if` function, `ac`/`ic`
  class, `ao`/`io` block/conditional/loop, `au`/`iu` call, `aa`/`ia` parameter, `ag`/`ig`
  whole buffer (alias of native `al`). Native `at`/`it` tags. Dropped: `d` digits, `e`
  word-case, `q`, `b`. Gen's `am`/`im`, `a=`/`i=`, `]m`, `]]` sections are not carried over.
- mini.pairs: plain defaults. LazyVim's wrapper adds `skip_ts` (string nodes),
  `skip_unbalanced` and markdown code fence handling; lost unless re-added (~40 lines).
- blink: LazyVim preset `enter`, `<C-y>` select_and_accept, `<Tab>` = snippet forward,
  then accept the inline (Copilot) suggestion, then fallback. Doc window 120 x 40
  (user). Auto-brackets on. Sources lsp, path, snippets, buffer. Cmdline off (K5).
  Enable `signature` (auto popup; manual trigger is native Insert `<C-s>`).
- mini.clue: triggers `<leader>`, `g`, `[`, `]`, `z`, `<C-w>`, `"`, `'`, `` ` ``, `<C-r>`;
  groups from LazyVim which-key: `<leader><tab>` tabs, `c` code, `f` file/find, `g` git,
  `gh` hunks, `q` quit/session, `s` search, `u` ui, `x` diagnostics/quickfix, `b` buffer,
  `w` windows (`<C-w>` proxy), `j` just.

### Conflicts (decided)

- **K1 `gr`:** drop LazyVim's `gr`; native `grr`/`gri`/`grt`/`gra`/`grn`/`grx`, with
  `grr`/`gri`/`grt` opening snacks pickers.
- **K2 `<C-l>`:** window right. `<leader>ur` runs the saved default `<C-L>` mapping
  (captured with `maparg()` before overriding): nohlsearch, diffupdate, clear multicursors.
- **K3 `<C-s>`:** no save mapping. Native Insert `<C-s>` signature help stays.
- **K4 `]a`/`[a`:** native arglist navigation stays; no parameter moves.
- **K5 Cmdline completion:** native `wildtrigger()` with `wildmode=noselect:lastused,full`,
  blink cmdline off.
- **K6 Scratch buffers:** dropped.
- **K7 GitHub pickers:** dropped, no `gh` in the Nix tools.

## Config layout

```text
init.lua             leader, ui2, require config.options, vim.pack.add({...}), colorscheme
lua/config/*.lua     options, colorscheme (need to run before plugin/)
plugin/*.lua         auto-sourced alphabetically: autocmds, diagnostics, lsp, completion,
                     treesitter, later keymaps and one file per plugin setup
after/lsp/<name>.lua server overrides (lua_ls, nixd, tsc, m68k, ruff). after/ because
                     lsp/*.lua files merge in runtimepath order and lspconfig's would win
after/ftplugin/*.lua per-filetype settings (asm68k, kickass commentstring)
syntax/kickass.vim   Vim syntax for kickass (from the generated config). No tree-sitter
                     parser exists; without it only kickass_ls semantic tokens color
                     real buffers and picker previews stay plain
lua/util/*.lua       small helpers (project root, run_just)
nvim-pack-lock.json  committed
stylua.toml, .markdownlint-cli2.yaml
```

Reference config built on vim.pack: nvim-mini/MiniMax.

## Phases

1. **Nix** (done, this repo). `neovim-nightly-overlay` input in `flake.nix` (no
   nixpkgs follows). `neovim-native` aspect in `modules/editors/neovim-native.nix`,
   imported by the `workstation` profile:
   - `wrapNeovimUnstable` over the nightly with `wrapRc = false`, Nix plugins
     (`nvim-treesitter.withPlugins` with 40 grammars, `blink-cmp`) on the packpath,
     `NVIM_APPNAME=nvim-native`, LSP/tools suffixed to PATH (devshells win).
   - Installed as `nvn` (symlink to the wrapper), so `nvim` stays LazyVim on 0.12.
   - Bind mount `~/Projects/nvim-native` -> `~/.config/nvim-native`, tmpfiles for both
     dirs, persists `.local/share/nvim-native` and `.local/state/nvim-native`.
   - `.config/github-copilot` is still persisted by the `neovim` aspect (localConfig);
     move it to `neovim-native` in phase 5.
   - neovim-remote left out: snacks.lazygit uses `nvim --server`.
   - TypeScript 7 is also exposed as `tsgo`: lspconfig's tsc config tries `tsc` then
     `tsgo`, and an older project `tsc` earlier on PATH (no `--lsp`) hid the Nix one.
     LazyVim did not hit this because Mason prepends its bin dir.
   - Caveat: `NVIM_APPNAME` is inherited by children, so `nvim` started inside an `nvn`
     `:terminal` uses the native config with the 0.12 binary. Handle in phase 3 if it
     matters (e.g. set `NVIM_APPNAME` to empty for terminal jobs).
2. **Evaluate** (read only, results go into this doc, decisions by the user before
   phase 3).
   - **2a. Plugins vs native.** For every plugin in the target set (from Nix and from
     vim.pack), check what 0.13 nightly offers natively and list: native replacement (if
     any), what is lost, extra config needed, recommendation. Candidates include
     blink.cmp (`'autocomplete'` + `vim.lsp.completion`), friendly-snippets
     (`vim.snippet`), mini.ai (`an`/`in`, `al`/`il`, textobjects), mini.pairs,
     which-key (mini.clue or nothing), gitsigns (`:diffthis`, mini.diff), oil (`dir`),
     snacks picker (`:find` + `'findfunc'`, fuzzy `'wildoptions'`, `wildtrigger()`),
     snacks words (`vim.lsp.buf.document_highlight`), snacks notifier/input (ui2),
     snacks indent (`'listchars'`), snacks terminal/lazygit (`:terminal`), snacks
     bigfile, conform (`vim.lsp.buf.format`, `'formatprg'`), nvim-lint (`:compiler`,
     `'makeprg'`, LSP diagnostics), todo-comments (treesitter `comment` parser),
     grug-far (`:grep` + `:cdo`), quicker (native quickfix), persistence (`:mksession`,
     `:restart`), render-markdown (treesitter conceal), nvim-ts-autotag, lazydev
     (`lua_ls` library settings), SchemaStore, nvim-lspconfig (own `lsp/*.lua`),
     nvim-treesitter (parsers + queries only), mini.icons, catppuccin.
   - **2b. LazyVim settings.** Go through LazyVim's `config/options.lua`,
     `config/keymaps.lua` and `config/autocmds.lua` (version pinned in
     `~/Projects/nvim-config/lazy-lock.json`) plus the per-plugin keymaps of the plugins
     that stay. For each item: LazyVim value, Nvim 0.13 default, value in the generated
     config (`modules/editors/neovim/_files/`), and keep / drop / already default.
     Output: the option, keymap and autocmd lists for the skeleton.
3. **Skeleton** (done).
   - vim.pack: catppuccin, nvim-lspconfig, nvim-treesitter-textobjects (main),
     friendly-snippets. `nvim-pack-lock.json` was created by the headless test run.
   - Options and autocmds from 2b, native cmdline autocompletion (K5), diagnostics with
     `on_jump` float, ui2.
   - LSP: 15 servers enabled; LspAttach turns on inlay hints, LSP folds, linked editing
     and document highlight. lua_ls gets the runtimepath as library only inside the
     config dir (inode check, since it is bind mounted). nixd gets NixOS and Home Manager
     options from this flake for the current hostname.
   - blink.cmp (Nix) with LazyVim's options, user doc window, signature on, cmdline off.
   - Treesitter start/folds/indent on FileType, textobjects `af` `ac` `ao` `au` `aa` `ag`
     and moves `]f` `]c` (`]c` keeps the native diff jump in diff mode).
   - Headless test with a temp data dir: plugins install, catppuccin loads, lua_ls and
     nixd attach, treesitter highlight, LSP folds, inlay hints, no messages.
   - `comment` grammar added to the Nix list (rebuilt, available in `nvn`).
4. **Port** (done). 15 vim.pack plugins, ~1550 lines Lua.
   - `lua/config/snacks.lua` (setup from init.lua so `Snacks` exists for all plugin
     files): picker with `ui_select` and `grep_selected`, lazygit, terminal.
     `plugin/snacks.lua`: LazyVim picker/git/terminal/buffer keys, LSP pickers on
     `gd`/`grr`/`gri`/`grt`, toggles. `<leader>ua` toggles Copilot (LazyVim's animate key).
   - `plugin/keymaps.lua`: 2b core keymaps, user keys (`U`, `<leader>\`, just recipes via
     `lua/util/just.lua`), `<leader>ur` runs the saved default `<C-L>`.
   - `plugin/formatting.lua`: conform with LazyVim's formatters (prettier, markdown chain,
     stylua, shfmt, nixfmt, rubocop, erb_format, sqlfluff), the user's `_` fallback,
     `vim.g.autoformat`/`vim.b.autoformat` + `<leader>uf`/`uF`, `=` and `<leader>cf`/`cF`.
   - `plugin/lint.lua` (markdownlint-cli2 with repo config, statix, sqlfluff),
     `plugin/git.lua` (LazyVim gitsigns), `plugin/oil.lua` (user config verbatim),
     `plugin/mini.lua` (icons + devicons mock, pairs, clue with LazyVim groups),
     `plugin/markdown.lua`, `plugin/quickfix.lua`, `plugin/crates.lua`,
     `plugin/sessions.lua` (`<leader>qs/ql/qd/qS`, files named with `vim.fs.slug`),
     `plugin/copilot.lua` (native inline completion, `<M-]>`/`<M-[>`, `<Tab>` accept via
     blink), `after/lsp/jsonls.lua` (SchemaStore).
   - `lua/config/statusline.lua`: recreates LazyVim's lualine with the catppuccin lualine
     colors per mode: a = mode, b = branch, c = root dir, diagnostics, filetype icon +
     pretty path (full at >= 160 columns), x = LSP progress, attached LSP clients in
     `Special` (Copilot included, its name turns warn/error from `didChangeStatus`),
     gitsigns diff, z = progress + location. Thin ` ⃒` separators. `lua/config/hl_overrides.lua`: trimmed.
   - Bigfile (> 1.5 MB) skips syntax, treesitter and LSP. `vim.g.loaded_nvim_dir_plugin`
     so oil owns directory buffers. Filetypes `*.asm` kickass, `*.s` asm68k +
     `after/ftplugin` commentstrings.
   - c64.nvim is set up on the first kickass buffer (like LazyVim's `ft`), since setup
     starts kickass_ls. **Fixed upstream** in `antob/c64.nvim` 297a91c (`vim.lsp.with`
     removed, no global diagnostic override), pinned in `nvim-pack-lock.json`. Tested on a real
     kickass buffer.
   - **Fixed bug, live grep input jumbled** (`<leader>sg`, typing `test` gave `estt`). The
     `redrawstatus` autocmd in `lua/config/statusline.lua` (ModeChanged, LspProgress, ...)
     ran synchronously while the snacks prompt input entered insert mode, so the first typed
     character did not advance the cursor. Only live pickers with a prompt input showed it
     (grep yes, files and LSP symbols no). Fix: the callback is wrapped in
     `vim.schedule_wrap`. Found by bisecting a copy of the config with
     `XDG_CONFIG_HOME=/tmp/cfg nvn`; a clean nvim with only snacks was fine.
   - Headless test (temp data dir): all 15 plugins install, no startup messages, lua_ls +
     copilot attach, keymaps present, `formatexpr` set. Not testable headless: snacks
     `ui_select` (applied on UIEnter), completion, inline completion, lazygit.
5. **Switch** (done). Point `nvim` at the new config, retire LazyVim and `~/Projects/nvim-config`,
   delete the nix-ld/envfs/nvim-depends/compiler parts and the LazyVim `localConfig` path.
