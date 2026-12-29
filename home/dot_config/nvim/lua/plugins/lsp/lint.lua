-- Linting (nvim-lint). Add linters per filetype in `linters_by_ft`.
vim.pack.add { 'https://github.com/mfussenegger/nvim-lint' }

local lint = require 'lint'
lint.linters_by_ft = {
  markdown = { 'markdownlint' },
}

vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost', 'InsertLeave' }, {
  group = vim.api.nvim_create_augroup('lint', { clear = true }),
  callback = function()
    -- Skip non-modifiable buffers (e.g. LSP hover popups).
    if vim.bo.modifiable then
      lint.try_lint()
    end
  end,
})
