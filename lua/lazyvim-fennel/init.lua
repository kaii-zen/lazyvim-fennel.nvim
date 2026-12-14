-- Thyme reads its configuration as soon as it is required.
local cfg = vim.fn.stdpath("config") .. "/.nvim-thyme.fnl"
local defaults = { "{:fnl-dir :lua}" }
if not vim.uv.fs_lstat(cfg) then
  -- Publish a complete file without replacing a concurrent user's configuration.
  local fd, tmp = vim.uv.fs_mkstemp(cfg .. ".XXXXXX")
  assert(fd, tmp)
  vim.uv.fs_close(fd)
  local ok, err = pcall(function()
    assert(vim.fn.writefile(defaults, tmp) == 0, "Cannot write " .. tmp)
    local linked, msg, code = vim.uv.fs_link(tmp, cfg)
    assert(linked or code == "EEXIST", msg)
  end)
  vim.uv.fs_unlink(tmp)
  assert(ok, err)
end
assert(vim.fn.filereadable(cfg) == 1, "Cannot read " .. cfg)
if vim.deep_equal(vim.fn.readfile(cfg), defaults) then
  assert(vim.secure.trust({ action = "allow", path = cfg }))
end

-- Thyme searches the user's lua/ directory. Evaluate our own entry point by filename.
vim.pack.add({ "https://github.com/aileot/nvim-thyme" }, { confirm = false })
local source = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)) .. "/setup.fnl"
vim.opt.rtp:prepend(vim.fn.stdpath("cache") .. "/thyme/compiled")
return require("thyme").fennel.eval(table.concat(vim.fn.readfile(source), "\n"), { filename = source })
