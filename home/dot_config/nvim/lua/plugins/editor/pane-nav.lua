-- <C-h/j/k/l> (and <C-arrows>, and option+cmd+arrows, <M-D-arrows>) move
-- across nvim splits and Rex panes: nvim moves between its own splits and, at
-- an edge, asks Rex to focus the neighbouring pane. The other half is the
-- ctrl+h/j/k/l and alt+cmd+arrow bindings in ~/.config/rex/init.lua, which
-- hand these keys to nvim in the first place.
-- Outside Rex only the splits move.

local nav = require 'config.nav'

local function navigate(wincmd, direction)
  return function()
    local before = vim.api.nvim_get_current_win()
    vim.cmd('wincmd ' .. wincmd)
    if vim.api.nvim_get_current_win() == before then
      nav.focus_pane(direction)
    end
  end
end

local left = navigate('h', 'left')
local down = navigate('j', 'down')
local up = navigate('k', 'up')
local right = navigate('l', 'right')

for lhs, rhs in pairs {
  ['<c-h>'] = left,
  ['<c-j>'] = down,
  ['<c-k>'] = up,
  ['<c-l>'] = right,
  ['<c-left>'] = left,
  ['<c-down>'] = down,
  ['<c-up>'] = up,
  ['<c-right>'] = right,
  ['<M-D-Left>'] = left,
  ['<M-D-Down>'] = down,
  ['<M-D-Up>'] = up,
  ['<M-D-Right>'] = right,
  ['<c-\\>'] = '<cmd>wincmd p<cr>',
} do
  vim.keymap.set('n', lhs, rhs)
end
