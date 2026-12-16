# nvim

Neovim with the nightly binary and tree-sitter grammars supplied by Nix and the
Lua config + plugins loaded **live** from `~/.config/nvim`.

## Setup

Clone this repo to the standard config location:

```bash
git clone https://github.com/L-PDufour/nvim ~/.config/nvim
```

That's it. The Nix-built `nvim` (installed via `nixos-work`) looks for
`stdpath("config")/init.lua` at startup and loads it directly — edit any
file under `~/.config/nvim`, restart nvim, done. No rebuild, no flake
update, and the checkout is a plain git repo you commit to like any
dotfiles.

## What Nix still owns

Only the **binary** and the **tree-sitter plugin + parsers**
(`nvim-treesitter.withAllGrammars`), plus the minimal wrapper in
`lib/default.nix` for the flake outputs. Everything else lives in this repo:

- **plugins** — declared in `lua/plugins.lua` and installed natively with
  Neovim 0.12's built-in `vim.pack`. `nvim-pack-lock.json` pins revisions;
  add/remove entries then restart nvim (lockfile updates automatically), and
  run `:lua vim.pack.update()` to bump plugins.
- **tools** (LSPs, formatters, linters, debug adapters, `jq`/`curl`/`pandoc`)
  must be on `PATH` from the system or a project devShell. The config skips
  missing binaries instead of erroring.
- **Lua config** — loaded live from this checkout.

## Package outputs

| output | behavior |
|---|---|
| `default` / `neovim` | live config from `~/.config/nvim`, falls back to the snapshot baked at build time when no checkout exists (so `nix run github:L-PDufour/nvim` works anywhere) |
| `standalone` | config snapshot fully baked into the store (the old behavior — fully reproducible, rebuild per edit) |
| `vimPlugin` | this repo's config packaged as a vim plugin |

`stdpath("config")` respects `NVIM_APPNAME`, so you can test a scratch
config with `NVIM_APPNAME=nvim-test nvim` without touching the main one.

## Emacs-flavored workflows

- **compile / recompile** — `:Compile` (`<leader>mc`) prompts for a shell
  command (last one prefilled, remembered per project across sessions),
  runs it async via overseer and sends errors to the quickfix list;
  `:Recompile` (`<leader>mr`) reruns it without prompting. `make` targets
  stay on `<leader>mb/mt/md/ml/ms`, the overseer task list on `<leader>mo`.
- **\*scratch\*** — `<leader>bs` opens a persistent scratch buffer
  (per project, per filetype, survives restarts; snacks.scratch);
  `<leader>bS` picks among existing scratches. Lua scratches evaluate
  in place with `<CR>`.
- **embark-act** — `g.` pops a context menu of actions for the thing at
  point: diagnostic, URL, file path, git hunk, LSP symbol, plain word
  (`lua/config/act.lua`).
- **embark-export + wgrep** — in any snacks picker, `<Tab>` marks one
  candidate, `<C-a>` marks all, and `<C-q>` sends them to the quickfix
  list; quicker makes that buffer editable, so `:w` there applies your
  edits back to the underlying files.

## AI (DeepSeek + opencode)

CodeCompanion provides one chat-buffer UI with two backends
(`lua/config/ai.lua`):

- **deepseek (http)** — direct API calls, the default for chat/inline and
  the teaching prompts. Put the API key in `~/.config/deepseek/api_key`
  (`chmod 600`). Default model is `deepseek-chat`; switch to
  `deepseek-reasoner` from the chat buffer when you want visible reasoning.
- **opencode (acp)** — CodeCompanion drives the `opencode` CLI over the
  Agent Client Protocol for repo-level questions and multi-file work.
  opencode is installed and configured for DeepSeek in nixos-work
  (`modules/home/ai.nix`); authenticate once with `opencode auth login`.

Keymaps: `<leader>ac` chat toggle, `<leader>ao` chat with the opencode
agent, `<leader>aa` action palette; on a visual selection `<leader>at`
starts a socratic tutor session and `<leader>ae` an in-depth explanation
(prompt library in `ai.lua` — edit live, no rebuild).

## Trying fennel later

Because the config is loaded live, adding [Fennel](https://fennel-lang.org/)
needs one entry in `lua/plugins.lua` (hotpot-nvim) and a restart. After that,
bootstrap it at the top of `init.lua`:

```lua
require("hotpot")
```

and any `fnl/**/*.fnl` file in this repo becomes `require`-able —
hotpot compiles Fennel to Lua on the fly and caches the result, so
iteration stays instant. (Alternative: `nfnl`, which compiles `.fnl` to
committed `.lua` files on save instead.)
