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
require("lazyvim-fennel")
```

Restart Neovim. The starter still calls lazy.setup. Its existing plugins import
uses the package's built-in module to discover both Lua and Fennel specs.
Comment out the two lines and restart to return to the standard Lua loader.
Any Lua code you add that requires Fennel modules will depend on those lines.

The bootstrap installs Hotpot v2.1.3 through `vim.pack`. Hotpot compiles
changed Fennel files automatically into a compiled cache under
`stdpath("data")`. No compiler configuration file is required.

## Move config.lazy to Fennel

Keep the existing `require("config.lazy")` as the last line of `init.lua`.
When you migrate, replace `lua/config/lazy.lua` with
`lua/config/lazy.fnl` and keep the lazy.nvim bootstrap and
`lazy.setup` call in your configuration. Keep the starter's
`{:import :plugins}` entry. The package scans both source languages
before loading your plugin specs.

## Configuration

- Add plugin specs under `lua/plugins/` in either language. Each module returns
  one lazy.nvim spec or a list. Files are discovered recursively and imported
  in sorted module order at startup. Keep helper modules outside plugins/.
- Use `lua/config/options.fnl`, `keymaps.fnl` and `autocmds.fnl` for LazyVim
  settings. LazyVim finds the compiled modules through its usual loader.
- Use `(require :example)` or `require("example")` for either language.
  Duplicate module names stop startup by default. To keep one Lua and one
  Fennel version side by side while migrating, set
  `vim.g.lazyvim_fennel_duplicate_modules = "lua"` or `"fnl"` before
  `require("lazyvim-fennel")`. Restart after changing the policy. Only the
  selected module runs. Use `"error"` to restore strict checking. Two files
  in the same language that resolve to one module still cause an error.
  Keep both versions syntactically valid while migrating. Hotpot still scans
  and compiles the Fennel source.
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
