# AGENTS.md

Nvim config loaded **live** from this checkout — edit a file under `lua/` or
`after/` and restart nvim. Plugins are installed natively with Neovim's
built-in `vim.pack`; Nix only supplies the nightly binary and the prebuilt
tree-sitter grammars (via the wrapper in `nixos-work/modules/home/neovim.nix`).

## Ownership (read before editing)

- **This repo**: the Lua config (`lua/`, `after/`, `init.lua`) and the plugin
  set — `lua/plugins.lua` declares plugins, `nvim-pack-lock.json` pins their
  revisions. `vim.pack` installs them into `stdpath("data")/site/pack/core/opt`
  and loads them before `lua/config/*` runs (`lua/config/init.lua` calls
  `require("plugins").setup()`).
- **Nix (not this repo)**: `nixos-work` wraps the nightly binary with
  `nvim-treesitter.withAllGrammars`; `lib/default.nix` in this repo mirrors
  that minimal wrapper for the flake outputs. Nix does **not** manage other
  plugins, formatters, linters, debug adapters or LSP binaries.
- **Tool binaries** (formatters, LSPs, debug adapters, `jq`/`curl`/`pandoc`)
  must be on `PATH` from the system or a project devShell. The config skips
  missing binaries so writing/opening a file never errors on a machine without
  them.

### Plugins and tree-sitter

- To add/remove a plugin, edit `lua/plugins.lua`; restart nvim to install new
  entries (lockfile is updated automatically — commit it). Update pinned
  plugins with `:lua vim.pack.update()` and commit the lockfile.
- `nvim-treesitter` itself is skipped in `vim.pack` when it is already on the
  runtimepath (Nix wrapper). On non-Nix installs `lua/plugins.lua` adds it via
  `vim.pack` and builds missing parsers from `M.treesitter` when the
  `tree-sitter` CLI exists (otherwise highlighting falls back to regex).
- Nix `mkNeovim` has two modes: `embedConfig=false` (default = live config,
  this checkout, with snapshot fallback) and `embedConfig=true` (standalone
  snapshot).

## Layout / wiring

- `init.lua` → `require("config")` → `lua/config/init.lua`, which sets the
  leader and `_G.Config` (with a shared autocmd helper) and loads modules in a
  fixed order at lines 35-51. **New feature modules must be `require`d there**
  (or pulled in via lazydev/plenary — there is no lazy loader; plugins are all
  loaded eagerly by `vim.pack`). A new `lua/config/<name>.lua` is *not* loaded
  by path.
- **LSP split**: `lua/config/lsp.lua` calls `vim.lsp.enable({...})` with the
  server names. Per-server settings go in matching `after/lsp/<name>.lua`
  files returned as `vim.lsp.Config` tables (auto-loaded by enabled name).
  Buffer-agnostic defaults use `vim.lsp.config("*")` in `lsp.lua`. Conform
  (formatters) and nvim-lint config also live in `lsp.lua`.
- **Project-sensitive servers** (gopls, clangd, pyright, rust-analyzer, `tsc`)
  come from each project's own devShell; editor-adjacent servers (lua, nixd,
  marksman) must be available on `PATH`.

## Formatting / linting / diagnostics

- Formatting via conform on save: `lua`→stylua, `nix`→nixfmt, `go`→gofumpt,
  `python`→black, JS/TS/JSON/CSS/HTML→biome, `templ`→templ. JS/TS diagnostics
  come from the `biome` LSP (`biome lsp-proxy`); nvim-lint only runs ruff for
  python. Missing formatters/linters are pruned at startup.
- Format Lua with `stylua` (already on PATH). `.luarc.json` configures
  lua-language-server (LuaJIT runtime, `diagnostics.globals` = vim/map/require).
- Nix formatting uses alejandra (`nix fmt`, flake formatter), and the dev
  shell provides `just`. `.gitignore` excludes `after/syntax` (generated),
  `/.direnv`, `/result`.

## Debugging

- `lua/config/dap.lua` declares **adapters only**; launch configurations come
  from each project's `.vscode/launch.json`, read automatically by nvim-dap
  (`:help dap-providers`). The UI is `nvim-dap-view` (single shared window,
  winbar keymap hints); Go/Python defaults come from `nvim-dap-go` /
  `nvim-dap-python`. C/C++ uses `lldb-dap`; JS/TS uses `js-debug`
  (`pwa-node`/`pwa-chrome`/`node`/`chrome`). Adapters whose binary is missing
  are skipped.

## AI config

- `lua/config/ai.lua` drives CodeCompanion: **deepseek** (direct HTTP) is the
  chat default — API key at `~/.config/deepseek/api_key` (`chmod 600`, no
  `.env` support). **opencode** backend runs the `opencode` CLI over Agent
  Client Protocol for repo-level questions; authenticate with
  `opencode auth login`. Prompts live in `ai.lua` and can be edited live.

## Workflow / gotchas

- Scratch configs: `NVIM_APPNAME=nvim-test nvim` isolates a copy under
  `~/.config/nvim-test` (respected via `stdpath`). Useful to test changes
  without touching your real config.
- `after/ftplugin/*.lua` and `after/snippets/` load by filetype — filetype
  changes require the matching autocmd, not manual requires.
- Emacs-style workflows (`:Compile`/`:Recompile`, scratch buffers,
  embark-act at `g.`) are defined in `lua/config/{compile,snacks,act}.lua`.
- Offline docs: `lua/config/devdocs.lua` sets up `devdocs.nvim`
  (`<leader>h` group); docs download to `stdpath("data")/devdocs`.
- Hotpot/Fennel is an optional future add-on: add `hotpot-nvim` to
  `lua/plugins.lua`, restart once, then `require("hotpot")` at the top of
  `init.lua`; `.fnl` files compile on the fly.
