#!/bin/sh
# Integration test using the upstream starter's unmodified lazy.lua.
set -eu
command -v tree-sitter >/dev/null || { echo "This test requires the tree-sitter CLI on PATH." >&2; exit 1; }
repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data"
export XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state"
export NVIM_APPNAME=starter
config=$XDG_CONFIG_HOME/starter
export TEST_REPO="$repo"
git clone --quiet --depth=1 https://github.com/LazyVim/starter "$config"
cd "$config"
sed '1i\
vim.pack.add({ "file://" .. vim.env.TEST_REPO }, { confirm = false })\
require("lazyvim-fennel")
' init.lua >init.new
mv init.new init.lua
check() {
  nvim --headless -i NONE '+lua
    local registry = require("mason-registry")
    local treesitter = require("nvim-treesitter")
    local parsers = LazyVim.opts("nvim-treesitter").ensure_installed
    local function ready()
      for _, name in ipairs({"stylua", "shfmt"}) do
        local package = registry.get_package(name)
        if not package:is_installed() or package:is_installing() then return false end
      end
      local installed = treesitter.get_installed("parsers")
      for _, lang in ipairs(parsers) do
        if not vim.tbl_contains(installed, lang) then return false end
      end
      return true
    end
    if vim.v.errmsg ~= "" or not vim.wait(120000, ready, 200) then
      vim.cmd("cquit 1")
    end
  ' "+lua if not ($1) then vim.cmd('cquit 1') end" +qa
}
check 'package.loaded["lazyvim-fennel"] and vim.g.lazy_did_setup' 2>"$tmp/startup.log" || {
  cat "$tmp/startup.log" >&2
  exit 1
}
git diff --exit-code -- lua
echo 'vim.g.starter_lua_spec = true; return {}' >lua/plugins/lua_probe.lua
echo '(set vim.g.starter_fennel_spec true) []' >lua/plugins/fnl_probe.fnl
check 'vim.g.starter_lua_spec and vim.g.starter_fennel_spec and package.loaded.hotpot'
git diff --exit-code -- lua/config/lazy.lua lua/config/options.lua
sed '1,2s/^/-- /' init.lua >init.off
mv init.lua init.on
mv init.off init.lua
nvim --headless -i NONE '+lua if vim.v.errmsg ~= "" or vim.g.starter_fennel_spec or not vim.g.starter_lua_spec then vim.cmd("cquit 1") end' +qa
mv init.on init.lua
rm lua/config/options.lua
echo '(set vim.o.scrolloff 7)' >lua/config/options.fnl
check 'vim.o.scrolloff == 7'
echo 'vim.o.scrolloff = 4' >lua/config/options.lua
echo 'vim.g.selected_spec = (vim.g.selected_spec or "") .. "lua"; return {}' >lua/plugins/collision.lua
echo '(set vim.g.selected_spec (.. (or vim.g.selected_spec "") "fnl")) []' >lua/plugins/collision.fnl
nvim --headless -i NONE +qa >"$tmp/duplicate.log" 2>&1
grep -q 'Duplicate module' "$tmp/duplicate.log"
cat >lua/config/lazy.fnl <<'FNL'
(set vim.g.used_fennel_lazy true)
(dofile (.. (vim.fn.stdpath :config) "/lua/config/lazy.lua"))
FNL
export TEST_DUPLICATE_POLICY=lua
sed '1i\
vim.g.lazyvim_fennel_duplicate_modules = vim.env.TEST_DUPLICATE_POLICY
' init.lua >init.new
mv init.new init.lua
check 'vim.o.scrolloff == 4 and vim.g.selected_spec == "lua" and not vim.g.used_fennel_lazy'
export TEST_DUPLICATE_POLICY=fnl
check 'vim.o.scrolloff == 7 and vim.g.selected_spec == "fnl" and vim.g.used_fennel_lazy'
git diff --exit-code -- lua/config/lazy.lua
echo 'Stock starter integration passed.'
