-- uv.nvim: Python uv integration (commands + picker, no keymaps).
vim.pack.add { 'https://github.com/benomahony/uv.nvim' }

require('uv').setup {
  picker_integration = true,
  keymaps = false,
}
