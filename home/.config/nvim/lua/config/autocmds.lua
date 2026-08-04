-- Filetype indentations
vim.api.nvim_create_autocmd("FileType", {
  pattern = {"html", "css", "lua" },
  callback = function()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
    vim.opt_local.softtabstop = 2
  end,
  pattern = {"asm", "s"},
  callback = function()
    vim.opt_local.tabstop = 8
    vim.opt_local.shiftwidth = 8
    vim.opt_local.softtabstop = 8
  end,
})

-- WezTerm title sync
vim.api.nvim_create_autocmd({ "BufEnter", "BufLeave", "VimEnter" }, {
  callback = function()
    local title = vim.fn.bufname() ~= '' and vim.fn.fnamemodify(vim.fn.bufname(), ':t') or 'nvim'
    vim.fn.system('wezterm cli set-tab-title --pane-id $WEZTERM_PANE ' .. vim.fn.shellescape(title))
  end,
})

