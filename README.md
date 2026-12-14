# lazyvim-fennel.nvim

Use Fennel and Lua in the same Neovim configuration, with one module namespace
and ordinary `require`. The package integrates nvim-thyme with lazy.nvim and
optionally LazyVim. It neither ships an editor distribution nor patches upstream
code.

## Requirements

Tested on Neovim 0.13, Fennel 1.6.1 and Git. Neovim must be able to
`require("fennel")` before plugin setup. Check with
`nvim -u NONE --headless '+lua print(require("fennel").version)' +qa`.

## Add Fennel to an existing LazyVim starter

Prepend these two lines to `init.lua`, above the existing `require("config.lazy")`.

```lua
vim.pack.add({ "https://github.com/kaii-zen/lazyvim-fennel.nvim" }, { confirm = false })
require("lazyvim-fennel").prepare()
```

Restart Neovim. The starter still calls lazy.setup. Its existing plugins import
uses the package's built-in module to discover both Lua and Fennel specs.
Comment out the two lines and restart to return to the standard Lua loader.
Any Lua code you add that requires Fennel modules will depend on those lines.

On first launch, the package installs nvim-thyme and creates
`.nvim-thyme.fnl` in your Neovim configuration directory if absent.
It contains only `{:fnl-dir :lua}`, so Thyme looks for Fennel alongside Lua.
Existing files are preserved. Commenting out the bootstrap leaves this file
on disk. The stock starter ignores it.

## Let the package run lazy.nvim setup

Use this entry point if you want to write `config.lazy` in Fennel or use the
package with standalone lazy.nvim. Add the following to your `init.lua`.

```lua
vim.pack.add({ "https://github.com/kaii-zen/lazyvim-fennel.nvim" })
require("lazyvim-fennel").setup()
```

This entry point uses the same automatic Thyme setup. The default file contains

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

Use `:packupdate lazyvim-fennel.nvim` for this package. Both entry points install Thyme through `vim.pack`.
Commit both lockfiles. Use `:packupdate nvim-thyme` for Thyme and
`:Lazy update` for lazy.nvim and its plugins. Restore with
`:packupdate ++lockfile` and `:Lazy restore`. Review the updates before saving.

Run `sh tests/smoke.sh` and `sh tests/starter.sh` with network access. Both use temporary XDG directories and real plugin checkouts. The starter test also requires the tree-sitter CLI on PATH.
