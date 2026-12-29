-- opencode.nvim: send context to opencode.  <leader>o*, go/goo operator.
-- Requires `autoread` (set in config/options.lua). snacks.nvim is in plugins/ui/snacks.lua.
vim.pack.add { 'https://github.com/NickvanDyke/opencode.nvim' }

---@type opencode.Opts
vim.g.opencode_opts = {}

local map = vim.keymap.set
map({ 'n', 'x' }, '<leader>oa', function()
  require('opencode').ask('@this: ', { submit = true })
end, { desc = 'Ask opencode…' })
map({ 'n', 'x' }, '<leader>ob', function()
  require('opencode').ask('@buffer ', { submit = true })
end, { desc = 'Ask opencode with buffer...' })
map({ 'n', 'x' }, '<leader>od', function()
  require('opencode').ask('@diagnostics ', { submit = true })
end, { desc = 'Ask opencode with diagnostics...' })
map({ 'n', 'x' }, '<leader>oo', function()
  require('opencode').select()
end, { desc = 'Execute opencode action…' })

-- Operator: `go{motion}` adds a range, `goo` adds the current line.
map({ 'n', 'x' }, 'go', function()
  return require('opencode').operator '@this '
end, { desc = 'Add range to opencode', expr = true })
map('n', 'goo', function()
  return require('opencode').operator '@this ' .. '_'
end, { desc = 'Add line to opencode', expr = true })
