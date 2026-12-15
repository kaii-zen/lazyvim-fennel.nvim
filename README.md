# lazyvim-fennel.nvim

Use Fennel and Lua in the same Neovim configuration, with one module namespace
and ordinary `require`. The package integrates Hotpot with lazy.nvim and
optionally LazyVim. It neither ships an editor distribution nor patches upstream
code.

## Requirements

Tested on Neovim 0.13 with Git and Hotpot v2.1.3. Hotpot includes Fennel.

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

The bootstrap installs Hotpot v2.1.3 through `vim.pack`. Hotpot compiles
changed Fennel files automatically into a compiled cache under
`stdpath("data")`. No compiler configuration file is required.

## Let the package run lazy.nvim setup

Use this entry point if you want to write `config.lazy` in Fennel or use the
package with standalone lazy.nvim. Add the following to your `init.lua`.

```lua
vim.pack.add({ "https://github.com/kaii-zen/lazyvim-fennel.nvim" })
require("lazyvim-fennel").setup()
```

Return an options table from `lua/config/lazy.fnl` (or its Lua equivalent):

```fennel
{:spec [{1 :LazyVim/LazyVim :import :lazyvim.plugins}]}
```

The package calls lazy.setup once, preserves the package and runtime search
paths, and appends a named function import for your specs. Remove any old
`import = "plugins"` and direct calls to lazy.setup. For plain lazy.nvim, use your own spec list.

## Configuration

- Add plugin specs under `lua/plugins/` in either language. Each module returns
  one lazy.nvim spec or a list. Files are discovered recursively and imported
  in sorted module order at startup. Keep helper modules outside plugins/.
- Use `lua/config/options.fnl`, `keymaps.fnl` and `autocmds.fnl` for LazyVim
  settings. LazyVim finds the compiled modules through its usual loader.
- Use `(require :example)` or `require("example")` for either language.
  Duplicate names, including a file and a directory's init module, stop startup.
- Name macro source files `.fnlm`. Keep the root `init.lua` as the bootstrap
  and put Fennel configuration modules under `lua/`.
- Restart after adding, deleting or externally changing files. Hotpot updates
  the compiled cache and keeps generated Lua outside the config repository.

## Updating and testing

Use `:packupdate lazyvim-fennel.nvim` to update this package and
`:Lazy update` to update LazyVim and its plugins. Commit both lockfiles.
Restore with `:packupdate ++lockfile` and `:Lazy restore`.
Hotpot's release is pinned by the bootstrap.

Run `sh tests/smoke.sh` and `sh tests/starter.sh` with network access. Both use temporary XDG directories and real plugin checkouts. The starter test also requires the tree-sitter CLI on PATH.
