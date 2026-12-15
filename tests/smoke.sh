#!/bin/sh
# Integration test against real vim.pack, Hotpot, Fennel and lazy.nvim.
set -eu
repo=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data"
export XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state"
export NVIM_APPNAME=smoke
config=$XDG_CONFIG_HOME/smoke
cd "$tmp"
mkdir -p "$config/lua/config" "$config/lua/plugins"
cd "$config"
export TEST_REPO="$repo"
cat >init.lua <<'LUA'
vim.opt.rtp:prepend(vim.env.TEST_REPO)
require("lazyvim-fennel")
require("config.lazy")
LUA
cat >lua/config/lazy.fnl <<'FNL'
(local path (.. (vim.fn.stdpath :data) "/lazy/lazy.nvim"))
(when (not (vim.uv.fs_stat path))
  (assert (= 0 (. (: (vim.system [:git :clone "--filter=blob:none" "https://github.com/folke/lazy.nvim" path]) :wait) :code))))
(: vim.opt.rtp :prepend path)
((. (require :lazy) :setup)
 {:spec [{:name :test-specs :import (require :lazyvim-fennel)}]
  :rocks {:enabled false}
  :performance {:reset_packpath false :rtp {:reset false}}})
FNL
echo 'return 40' >lua/peer.lua
echo '(+ (require :peer) 2)' >lua/answer.fnl
check() {
  nvim --headless -i NONE "+lua if not (vim.v.errmsg == '' and ($1)) then vim.cmd('cquit 1') end" +qa
}
check 'vim.pack.get({"hotpot.nvim"})[1].active and require("answer")==42'
test ! -e .hotpot.fnl
test ! -e .nvim-thyme.fnl
out="$XDG_DATA_HOME/smoke/site/pack/hotpot/opt/hotpot-config-cache/lua/answer.lua"
test -f "$out"
stamp=$(nvim --headless -u NONE -i NONE "+lua io.write(vim.uv.fs_stat([[$out]]).mtime.sec)" +qa)
sleep 1
check 'require("answer")==42'
test "$stamp" = "$(nvim --headless -u NONE -i NONE "+lua io.write(vim.uv.fs_stat([[$out]]).mtime.sec)" +qa)"
mkdir -p lua/plugins/extra
echo 'vim.g.lua_spec=require("answer"); return {"folke/lazy.nvim"}' >lua/plugins/extra/init.lua
echo '(set vim.g.fnl_spec (require :answer)) [{1 :folke/lazy.nvim}]' >lua/plugins/sample.fnl
check 'vim.g.lua_spec==42 and vim.g.fnl_spec==42'
echo '(+ (require :peer) 3)' >lua/answer.fnl
check 'vim.g.lua_spec==43 and vim.g.fnl_spec==43'
mkdir -p lua/answer
echo 'return 99' >lua/answer/init.lua
nvim --headless -i NONE +qa >duplicate.log 2>&1 || true
grep -q 'Duplicate module answer:' duplicate.log
rm lua/answer.fnl
check 'vim.g.lua_spec==99 and vim.g.fnl_spec==99'
test ! -e lua/answer.lua
test ! -e lua/config/lazy.lua
echo 'Mixed-language smoke tests passed.'
