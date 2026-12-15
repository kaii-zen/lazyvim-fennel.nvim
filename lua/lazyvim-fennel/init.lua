local config = vim.fn.stdpath("config")
-- Hotpot can generate a root init.lua from init.fnl. This package uses init.lua as its bootstrap.
assert(not vim.uv.fs_stat(config .. "/init.fnl"), "Place Fennel config modules under lua/ instead of using a root init.fnl")

vim.pack.add({
  { src = "https://github.com/rktjmp/hotpot.nvim", version = "v2.1.3" },
}, { confirm = false })
require("hotpot")
local context = assert(require("hotpot.api").context(config))
local synced, sync_error = context.sync()
assert(synced ~= false, sync_error)

local source = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)) .. "/setup.fnl"
local ok, result = context.eval(table.concat(vim.fn.readfile(source), "\n"))
assert(ok, result)
return result
