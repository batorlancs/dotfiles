-- markview.nvim: in-buffer markdown rendering.  <leader>mt / <leader>ms
-- Completion for blink.cmp comes from plugins/lsp/blink-cmp.lua (loaded earlier).
-- markview blends its heading/code backgrounds from Normal's bg; Normal is
-- transparent here, and the fallback is Catppuccin's #1e1e2e. Point it at
-- our background instead (must be set before the plugin loads).
vim.g.markview_dark_bg = require('config.colors').bg1
vim.g.markview_light_bg = require('config.colors').bg1

vim.pack.add { 'https://github.com/OXY2DEV/markview.nvim' }

-- Headings all start at the left edge: markview indents each one by its level, but the
-- number icon and the colour already show it.
require('markview').setup { markdown = { headings = { shift_width = 0 } } }

-- Code block / inline code backgrounds ignore markview_dark_bg and always
-- derive from Catppuccin's #1E1E2E when Normal is transparent (groups "8"
-- and "9" in markview/highlights.lua). Replace them with palette colours; the
-- override is merged into markview's group table, so it survives the
-- ColorScheme re-setup. CodeFg/Icon* inherit from MarkviewCode.
--
-- The other groups link to palettes markview derives from the heading colours,
-- which gives a violet "error" callout and yellow table borders. Each is set to
-- the accent its meaning has everywhere else (red error, yellow warning, ...).
local c = require 'config.colors'
require('markview.highlights').setup {
  ['8'] = { { group_name = 'MarkviewCode', value = { bg = c.bg_popup } } },
  ['9'] = {
    {
      group_name = 'MarkviewInlineCode',
      value = { bg = c.bg2, fg = c.text },
    },
  },
  CodeInfo = { fg = c.muted, bg = c.bg_popup }, -- the language label of a code block
  -- Headings: markview links MarkviewHeadingN to MarkviewPaletteN, which
  -- carries a tinted row background. Link to the Fg-only variant instead so
  -- headings keep their colour (from @markup.heading.N) without a highlighted row.
  heading = (function()
    local out = {}
    for h = 1, 6 do
      out[#out + 1] = { group_name = ('MarkviewHeading%d'):format(h), value = { link = ('MarkviewPalette%dFg'):format(h) } }
      out[#out + 1] = { group_name = ('MarkviewHeading%dSign'):format(h), value = { link = ('MarkviewPalette%dSign'):format(h) } }
    end
    return out
  end)(),
  -- block quotes and callouts: the bar, icon and title
  BlockQuoteDefault = { fg = c.muted },
  BlockQuoteNote = { fg = c.blue },
  BlockQuoteOk = { fg = c.green },
  BlockQuoteSpecial = { fg = c.violet },
  BlockQuoteWarn = { fg = c.yellow },
  BlockQuoteError = { fg = c.red },
  CheckboxUnchecked = { fg = c.muted },
  CheckboxChecked = { fg = c.green },
  CheckboxPending = { fg = c.yellow },
  CheckboxProgress = { fg = c.orange },
  CheckboxCancelled = { fg = c.faint },
  -- one bullet colour for -, + and *
  ListItemMinus = { fg = c.violet },
  ListItemPlus = { fg = c.violet },
  ListItemStar = { fg = c.violet },
  -- tables: quiet lines, a coloured header
  TableHeader = { fg = c.blue, bold = true },
  TableBorder = { fg = c.faint },
  TableAlignLeft = { fg = c.faint },
  TableAlignCenter = { fg = c.faint },
  TableAlignRight = { fg = c.faint },
}

-- Code blocks: markdown buffers wrap (config/autocmds.lua), and with wrap markview
-- always draws a code block in its "simple" style, a background with the code at the
-- window's edge; the padded "block" style needs nowrap. So after markview draws one,
-- its code lines get the block style's left padding (pad_amount, 2 cells: about the
-- height of the empty fence row above and below the code).
local renderer = require 'markview.renderers.markdown'
local code_block = renderer.code_block
renderer.code_block = function(buf, item)
  code_block(buf, item)
  local utils = require 'markview.utils'
  local config = require('markview.spec').get({ 'markdown', 'code_blocks' }, { eval_args = { buf, item } })
  local win = utils.buf_getwin(buf)
  local simple = not win or config.style == 'simple' or item.uses_tab or vim.wo[win].wrap
  if not simple then
    return
  end
  local pad = (' '):rep(config.pad_amount or 2)
  local range = item.range
  for l = range.row_start + 1, range.row_end - 2 do
    local line = item.text[l - range.row_start + 1]
    -- a line's colour, as markview picks it (a diff block's +/- lines are green/red)
    local fallback = { block_hl = config.border_hl }
    local hl = utils.match(config, item.language, { eval_args = { buf, line }, def_fallback = fallback, fallback = fallback }).block_hl
    vim.api.nvim_buf_set_extmark(buf, renderer.ns, l, line ~= '' and range.col_start or 0, {
      undo_restore = false,
      invalidate = true,
      virt_text_pos = 'inline',
      virt_text = { { pad, utils.set_hl(hl) } },
    })
  end
end

-- No line numbers and no highlighted cursor line while markview renders a buffer;
-- <leader>mt back to raw text brings them back. setlocal, so other buffers in the
-- same window keep theirs.
local function sync_numbers(buf, win)
  local state = require('markview.state').get_buffer_state(buf, false)
  local show = not (state and state.enable)
  for _, name in ipairs { 'number', 'relativenumber', 'cursorline' } do
    vim.api.nvim_set_option_value(name, show, { scope = 'local', win = win })
  end
end

-- snacks.image (plugins/ui/snacks.lua) draws math and images only while markview
-- renders: raw text shows the source. Its inline renderer has no per-buffer switch,
-- so its lookup finds nothing in a buffer markview is not rendering, and the update
-- that follows a toggle closes the images on screen. Mermaid blocks ("chart") are left
-- to plugins/lang/mermaid.lua, which draws them without their code.
local find_visible = Snacks.image.doc.find_visible
Snacks.image.doc.find_visible = function(buf, cb)
  local state = require('markview.state').get_buffer_state(buf, false)
  if not (state and state.enable) then
    return cb {}
  end
  return find_visible(buf, function(imgs)
    cb(vim.tbl_filter(function(img)
      return img.type ~= 'chart'
    end, imgs))
  end)
end

vim.api.nvim_create_autocmd('User', {
  pattern = { 'MarkviewEnable', 'MarkviewDisable' },
  callback = function(event)
    for _, win in ipairs(event.data.windows) do
      sync_numbers(event.data.buffer, win)
    end
    local group = 'snacks.image.inline.' .. event.data.buffer
    if pcall(vim.api.nvim_get_autocmds, { group = group }) then
      vim.api.nvim_exec_autocmds('BufWinEnter', { group = group, buffer = event.data.buffer })
    end
  end,
})

vim.api.nvim_create_autocmd('BufWinEnter', {
  callback = function(event)
    if vim.list_contains({ 'markdown', 'mdx' }, vim.bo[event.buf].filetype) then
      sync_numbers(event.buf, vim.api.nvim_get_current_win())
    end
  end,
})

vim.keymap.set('n', '<leader>mt', '<cmd>Markview toggle<cr>', { desc = 'Markview Toggle' })
vim.keymap.set('n', '<leader>ms', '<cmd>Markview splitToggle<cr>', { desc = 'Markview Split Toggle' })
