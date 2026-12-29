-- General (non-plugin) keymaps. Plugin keymaps live in their plugin spec;
-- the full map of every <leader> prefix is in AGENTS.md ("Keymaps").
local map = vim.keymap.set
local util = require 'config.util'

-- [[ Editing / movement ]]
map('n', '<Esc>', '<cmd>nohlsearch<CR>', { desc = 'Clear search highlight' })
map('n', '<c-d>', util.lazy_feed '<c-d>zz', { desc = 'Scroll down half screen' })
map('n', '<c-u>', util.lazy_feed '<c-u>zz', { desc = 'Scroll up half screen' })

-- [[ Terminal ]]
map('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- [[ Windows ]]  (<C-h/j/k/l> navigation: plugins/editor/pane-nav.lua)
map('n', '<leader>-', '<C-w>s', { desc = 'Split window horizontal' })
map('n', '<leader>|', '<C-w>v', { desc = 'Split window vertical' })
map('n', '<leader>wd', '<C-w>c', { desc = '[W]indow [D]elete' })
map('n', '<leader>z', util.toggle_zoom, { desc = 'Toggle window zoom' })

-- [[ Tabs ]]  (the tabline itself: config/tabline.lua)
map('n', 'te', '<cmd>tab split<CR>', { desc = 'Open this file in a new tab' })
map('n', 'tw', '<cmd>tabclose<CR>', { desc = 'Close this tab' })
map('n', '<Tab>', '<cmd>tabnext<CR>', { desc = 'Next tab' })
map('n', '<S-Tab>', '<cmd>tabprevious<CR>', { desc = 'Previous tab' })
-- <Tab> and <C-i> are one key to a terminal without the kitty keyboard protocol; with
-- it, this keeps <C-i> as jump forward.
map('n', '<C-i>', '<C-i>', { desc = 'Jump forward' })

-- [[ Files ]]  <leader>f
map('n', '<leader>fd', util.delete_file, { desc = '[F]ile [D]elete', silent = true })
map('n', '<leader>fr', util.rename_file, { desc = '[F]ile [R]ename', silent = true })

-- [[ AI: copy file references ]]  <leader>a
map('n', '<leader>ac', util.copy_git_path, { desc = '[A]I [C]opy git path' })
map('x', '<leader>ac', function()
  util.copy_git_path(vim.fn.line 'v', vim.fn.line '.')
end, { desc = '[A]I [C]opy git path with lines' })
map('n', '<leader>ap', util.copy_path, { desc = '[A]I Copy [P]ath' })
map('x', '<leader>ap', function()
  util.copy_path(vim.fn.line 'v', vim.fn.line '.')
end, { desc = '[A]I Copy [P]ath with lines' })

-- [[ LSP ]]  (buffer-local LSP maps: plugins/lsp/lspconfig.lua, goto pickers: plugins/ui/snacks.lua)
map('n', '<leader>c', vim.lsp.buf.code_action, { desc = 'LSP Code Action' })

-- [[ Markdown ]]  <leader>m (buffer-local)
vim.api.nvim_create_autocmd('FileType', {
  desc = 'Markdown reading keymaps',
  pattern = { 'markdown', 'mdx' },
  callback = function(event)
    map('n', '<leader>mw', function()
      local enabled = not vim.wo.wrap
      vim.opt_local.wrap = enabled
      vim.opt_local.linebreak = enabled
      vim.opt_local.breakindent = enabled
      vim.notify('Markdown wrap ' .. (enabled and 'enabled' or 'disabled'), vim.log.levels.INFO)
    end, { buffer = event.buf, desc = '[M]arkdown toggle [W]rap' })
    map('n', '<leader>mc', util.code_block_float, { buffer = event.buf, desc = '[M]arkdown [C]ode block in a float' })
    map('n', '<leader>mg', util.glow_view, { buffer = event.buf, desc = '[M]arkdown drawn by [G]low' })
  end,
})
