-- which-key: shows pending keybinds. `spec` below is the registry of <leader>
-- groups — keep it in sync with the keymap table in AGENTS.md.
vim.pack.add { 'https://github.com/folke/which-key.nvim' }

require('which-key').setup {
  delay = 0,
  icons = {
    mappings = vim.g.have_nerd_font,
    keys = {},
  },

  spec = {
    { '<leader>a', group = '[A]I' },
    { '<leader>b', group = '[B]uffer' },
    { '<leader>d', group = '[D]iagnostics' },
    { '<leader>f', group = '[F]ile' },
    { '<leader>g', group = '[G]it' },
    { '<leader>gh', group = '[H]unk' },
    { '<leader>gt', group = '[T]oggle' },
    { '<leader>h', group = '[H]arpoon' },
    { '<leader>m', group = '[M]arkdown' },
    { '<leader>o', group = '[O]pencode' },
    { '<leader>s', group = '[S]earch' },
    { '<leader>w', group = '[W]indows' },
    { '<leader>x', group = '[X]tras' },
  },
}
