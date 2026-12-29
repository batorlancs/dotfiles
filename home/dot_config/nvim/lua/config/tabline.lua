-- Tabline: one label per tab page (icon, file name, [+] when modified), shown only when
-- there are two or more tabs. Every tab is a block: the current one bg3 with bright bold
-- text, the others bg_popup with dim text. Keymaps (te, tw, <Tab>, <S-Tab>): config/keymaps.lua.
-- Highlights (TabLine, TabLineSel, TabLineFill): plugins/ui/themes.lua.
local M = {}

-- An icon keeps its own colour on the current tab, so it needs a group with that
-- foreground and TabLineSel's background. Made on first use, dropped on ColorScheme.
local icon_groups = {}
vim.api.nvim_create_autocmd('ColorScheme', {
  callback = function()
    icon_groups = {}
  end,
})

local function icon_group(hl)
  local name = 'TabLineSel' .. hl
  if not icon_groups[name] then
    vim.api.nvim_set_hl(0, name, {
      fg = vim.api.nvim_get_hl(0, { name = hl, link = false }).fg,
      bg = vim.api.nvim_get_hl(0, { name = 'TabLineSel', link = false }).bg,
    })
    icon_groups[name] = true
  end
  return name
end

-- The tab's focused window, or its first normal window while a float (picker, oil) has focus.
local function tab_window(tab)
  local win = vim.api.nvim_tabpage_get_win(tab)
  if vim.api.nvim_win_get_config(win).relative == '' then
    return win
  end
  for _, other in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
    if vim.api.nvim_win_get_config(other).relative == '' then
      return other
    end
  end
  return win
end

local function label(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].filetype == 'oil' then
    return 'directory', vim.fn.fnamemodify((name:gsub('^oil://', '')), ':h:t') .. '/'
  end
  name = vim.fn.fnamemodify(name, ':t')
  return 'file', name ~= '' and name or '[No Name]'
end

function M.render()
  local current = vim.api.nvim_get_current_tabpage()
  local out = {}
  for index, tab in ipairs(vim.api.nvim_list_tabpages()) do
    local buf = vim.api.nvim_win_get_buf(tab_window(tab))
    local category, name = label(buf)
    local selected = tab == current
    local text_hl = selected and 'TabLineSel' or 'TabLine'
    local icon, icon_hl = require('mini.icons').get(category, name)
    table.insert(out, table.concat {
      '%' .. index .. 'T', -- a click goes to this tab
      '%#' .. text_hl .. '#  ',
      '%#' .. (selected and icon_group(icon_hl) or text_hl) .. '#' .. icon,
      '%#' .. text_hl .. '# ' .. name:gsub('%%', '%%%%'),
      vim.bo[buf].modified and ' [+]' or '',
      '  ',
    })
  end
  return table.concat(out) .. '%#TabLineFill#%T'
end

vim.o.showtabline = 1
vim.o.tabline = "%!v:lua.require'config.tabline'.render()"

return M
