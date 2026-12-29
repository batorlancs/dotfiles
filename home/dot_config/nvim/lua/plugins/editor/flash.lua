-- flash.nvim: jump motions. f = jump, <leader><CR> = treesitter select, <C-s> in / search.
vim.pack.add { 'https://github.com/folke/flash.nvim' }

local flash = require 'flash'
---@type Flash.Config
flash.setup {}

vim.keymap.set({ 'n', 'x', 'o' }, 'f', function()
  flash.jump()
end, { desc = 'Flash' })

vim.keymap.set({ 'n', 'x' }, '<leader><CR>', function()
  flash.treesitter()
end, { desc = 'Flash Treesitter' })

vim.keymap.set('c', '<c-s>', function()
  flash.toggle()
end, { desc = 'Toggle Flash Search' })
