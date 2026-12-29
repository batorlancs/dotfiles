-- pretty_hover: LSP hover (K) in a styled float.
vim.pack.add { 'https://github.com/Fildo7525/pretty_hover' }

require('pretty_hover').setup {
  border = 'rounded',
  max_width = nil,
  max_height = nil,
  toggle = false,
}

local function apply_highlights()
  local c = require 'config.colors'
  vim.api.nvim_set_hl(0, 'PrettyHoverNormal', { fg = c.subtext, bg = c.bg_popup })
  vim.api.nvim_set_hl(0, 'PrettyHoverBorder', { fg = c.bg3, bg = c.bg_popup })
  vim.api.nvim_set_hl(0, 'PrettyHoverSeparator', { fg = c.bg2 })
end
vim.api.nvim_create_autocmd('ColorScheme', { callback = apply_highlights })
apply_highlights()

vim.api.nvim_create_autocmd('FileType', {
  pattern = 'markdown',
  callback = function(ev)
    local win = vim.fn.bufwinid(ev.buf)
    if win ~= -1 then
      local win_config = vim.api.nvim_win_get_config(win)
      if win_config.relative ~= '' then
        vim.fn.matchadd('PrettyHoverSeparator', '^[─━┄┅┈┉═]\\+$')
      end
    end
  end,
})

vim.keymap.set('n', 'K', function()
  require('pretty_hover').hover()
end, { desc = 'LSP: Hover Documentation (Pretty)' })
