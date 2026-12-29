-- User commands and command-line abbreviations.

local command = vim.api.nvim_create_user_command

-- Typo-tolerant write/quit (:W, :Q, :Wq, :Wqa)
command('W', function()
  vim.cmd 'w'
end, {})
command('Q', function()
  vim.cmd 'q'
end, {})
command('Wq', function()
  vim.cmd 'wq'
end, {})
command('Wqa', function()
  vim.cmd 'wqa'
end, {})

-- :lspinfo -> :checkhealth vim.lsp
vim.cmd [[cnoreabbrev <expr> lspinfo (getcmdtype() == ':' && getcmdline() ==# 'lspinfo') ? 'checkhealth vim.lsp' : 'lspinfo']]
