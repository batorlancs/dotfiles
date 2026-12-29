-- General autocommands. See `:help lua-guide-autocommands`.
local autocmd = vim.api.nvim_create_autocmd

-- [[ Treesitter ]]
autocmd('FileType', {
  desc = 'Enable treesitter highlighting',
  callback = function()
    pcall(vim.treesitter.start)
  end,
})

-- [[ Highlighting ]]
autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('kickstart-highlight-yank', { clear = true }),
  callback = function()
    vim.hl.on_yank()
  end,
})

autocmd({ 'FileType', 'BufEnter' }, {
  desc = 'Highlight standalone JSX/HTML tag delimiters',
  callback = function()
    local enabled = vim.tbl_contains({ 'html', 'javascriptreact', 'typescriptreact' }, vim.bo.filetype)
    if vim.w.tag_delimiter_standalone_match then
      pcall(vim.fn.matchdelete, vim.w.tag_delimiter_standalone_match)
      vim.w.tag_delimiter_standalone_match = nil
    end

    if enabled then
      vim.w.tag_delimiter_standalone_match = vim.fn.matchadd('TagDelimiterStandalone', [[^\s*\zs[<>]\ze\s*$]])
    end
  end,
})

-- [[ Markdown ]]  reading settings; markview hides the line numbers and the cursor line while it renders (plugins/lang/markview.lua)
autocmd('FileType', {
  desc = 'Markdown reading settings',
  pattern = { 'markdown', 'mdx' },
  callback = function()
    vim.opt_local.wrap = true -- <leader>mw toggles it (config/keymaps.lua)
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
    vim.opt_local.smoothscroll = true
    vim.opt_local.list = false -- no ·· for the two trailing spaces of a line break
    vim.opt_local.signcolumn = 'no' -- no markview heading icons in a gutter
    vim.b.snacks_indent = false -- indent guides cut through nested lists
  end,
})

-- [[ Reload files changed outside Neovim ]]  (needs `autoread`, set in options.lua)
autocmd({ 'FocusGained', 'BufEnter', 'CursorHold', 'CursorHoldI' }, {
  pattern = '*',
  command = 'checktime',
})

autocmd('FileChangedShellPost', {
  pattern = '*',
  callback = function()
    vim.notify('File changed on disk. Buffer reloaded.', vim.log.levels.WARN)
  end,
})
