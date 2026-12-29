-- GitHub Copilot inline suggestions. Accept with <C-l> in insert mode.
vim.g.copilot_no_tab_map = true

vim.pack.add { 'https://github.com/github/copilot.vim' }

vim.keymap.set('i', '<C-l>', 'copilot#Accept("\\<CR>")', {
  expr = true,
  replace_keycodes = false,
  silent = true,
  desc = 'Accept Copilot suggestion',
})
