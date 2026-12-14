# lazyvim-fennel.nvim

Use Fennel and Lua in the same Neovim configuration, with one module namespace
and ordinary `require`. The package integrates nvim-thyme with lazy.nvim and
optionally LazyVim. It neither ships an editor distribution nor patches upstream
code.

## Requirements

Tested on Neovim 0.13, Fennel 1.6.1 and Git. Neovim must be able to
`require("fennel")` before plugin setup. Check with
`nvim -u NONE --headless '+lua print(require("fennel").version)' +qa`.

## Install

Add this to your `init.lua`:

```lua
vim.pack.add({ "https://github.com/kaii-zen/lazyvim-fennel.nvim" })
require("lazyvim-fennel").setup()
```

Both this package and Thyme must be available before lazy.nvim reads your Fennel settings. Register this package with `vim.pack` and let it install Thyme.

Put exactly this line in `.nvim-thyme.fnl` at the configuration root:

```fennel
{:fnl-dir :lua}
```

The bootstrap trusts only that exact single-line setting automatically.
Review any other Thyme configuration yourself using Neovim's trust prompt.
Keep the source directory set to lua.

Return an options table from `lua/config/lazy.fnl` (or its Lua equivalent):

```fennel
{:spec [{1 :LazyVim/LazyVim :import :lazyvim.plugins}]}
```

The package calls lazy.setup once, preserves the package and runtime search
paths, and appends a named function import for your specs. Remove any old
`import = "plugins"` and direct calls to lazy.setup. To use plain lazy.nvim,
pass `{ lazyvim = false }` to setup and use your own spec list.

## Configuration

- Add plugin specs under `lua/plugins/` in either language. Each module returns
  one lazy.nvim spec or a list. Files are discovered recursively and imported
  in sorted module order at startup. Keep helper modules outside plugins/.
- Use `lua/config/options.fnl`, `keymaps.fnl` and `autocmds.fnl` for LazyVim
  settings. The integration listens for the three LazyVim defaults events.
  Lua equivalents continue through LazyVim's usual loader.
- Use `(require :example)` or `require("example")` for either language.
  Duplicate names, including a file and a directory's init module, stop startup.
- Restart after adding, deleting or externally changing files. Source changes
  invalidate Thyme's compiled cache under stdpath("cache"). No generated Lua
  belongs in the configuration.

## Updating and testing

First use downloads Thyme via vim.pack and lazy.nvim via Git.
Commit both lockfiles. Use `:packupdate nvim-thyme` for Thyme and
`:Lazy update` for lazy.nvim and its plugins. Restore with
`:packupdate ++lockfile` and `:Lazy restore`. Review the updates before saving.

Run `sh tests/smoke.sh` with network access. It uses temporary XDG directories
and real plugin checkouts. It does not install anything into your default profile.
