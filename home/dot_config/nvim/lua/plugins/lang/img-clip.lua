-- img-clip.nvim: paste images from the clipboard (e.g. into markdown).
vim.pack.add { 'https://github.com/HakonHarnes/img-clip.nvim' }

require('img-clip').setup {}

vim.keymap.set('n', '<leader>p', '<cmd>PasteImage<cr>', { desc = 'Paste image from system clipboard' })
