-- Thyme searches the user's lua/ directory. Evaluate our own entry point by filename.
vim.pack.add({ "https://github.com/aileot/nvim-thyme" }, { confirm = false })
local source = vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)) .. "/setup.fnl"
vim.opt.rtp:prepend(vim.fn.stdpath("cache") .. "/thyme/compiled")
return require("thyme").fennel.eval(table.concat(vim.fn.readfile(source), "\n"), { filename = source })
