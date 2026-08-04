local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
end
vim.opt.rtp:prepend(lazypath)

-- The `{ import = "plugins" }` line tells Lazy to load every .lua file in the lua/plugins folder!
require("lazy").setup({
  spec = {
    { import = "plugins" },
  },
  ui = {
    border = "rounded",
    backdrop = 100, -- Removes the dark dimming behind the lazy window
  },
  install = { colorscheme = { "kanagawa-wave", "habamax" } },
  checker = { enabled = true },
})
