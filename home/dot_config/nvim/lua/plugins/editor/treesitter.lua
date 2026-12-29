-- Treesitter parsers. Highlighting is started for every filetype by the
-- FileType autocmd in config/autocmds.lua. Query overrides: queries/<lang>/.
-- `:TSUpdate` runs after plugin updates (build hook in config/pack.lua).
vim.pack.add { { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' } }

---@diagnostic disable-next-line: missing-fields
require('nvim-treesitter').setup {
  install_dir = vim.fn.stdpath 'data' .. '/site',
}

require('nvim-treesitter').install {
  'bash',
  'c',
  'css',
  'diff',
  'html',
  'javascript',
  'json',
  'lua',
  'luadoc',
  'markdown',
  'markdown_inline',
  'python',
  'query',
  'tsx',
  'typescript',
  'vim',
  'vimdoc',
}
