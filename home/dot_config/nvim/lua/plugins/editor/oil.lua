-- oil.nvim: edit directories as buffers. `-` opens the parent directory in the
-- current window; `<leader>e` opens a float with a live preview pane beside it
-- (h = parent, q = close); `<leader>E` does the same at the project root and
-- `<leader>ge` at the git root. Loaded at startup so it can replace netrw for `nvim <dir>`.
vim.pack.add {
  'https://github.com/nvim-mini/mini.icons',
  'https://github.com/stevearc/oil.nvim',
}

require('mini.icons').setup()

-- A brighter cursor line for oil listings only. The editor's CursorLine (bg2)
-- is one step above the float's background (bg_popup) and barely shows there.
local function apply_highlights()
  local c = require 'config.colors'
  vim.api.nvim_set_hl(0, 'OilCursorLine', { bg = c.bg3 })
end
apply_highlights()
vim.api.nvim_create_autocmd('ColorScheme', { callback = apply_highlights })

-- Float geometry. Below STACK_BELOW_COLUMNS the preview goes under oil instead
-- of beside it. FLOAT_GAP is both the outer margin and the gap between the two
-- panes (oil uses one value for both). FLOAT_HEIGHT is the share of the editor
-- height the float takes; the width is derived so each pane looks square.
local STACK_BELOW_COLUMNS = 120
local FLOAT_GAP = 6
-- Rows are about twice as tall as columns, so the stacked layout needs a
-- smaller gap to look the same as the side-by-side one.
local STACKED_GAP = 4
local FLOAT_HEIGHT = 0.75
-- A cell is roughly twice as tall as wide, so a pane reads as a square when it
-- is about CELL_ASPECT times wider than it is tall.
local CELL_ASPECT = 2.1

---@module 'oil'
---@type oil.SetupOpts
require('oil').setup {
  default_file_explorer = true,
  view_options = {
    show_hidden = true,
  },
  win_options = {
    winhighlight = 'CursorLine:OilCursorLine',
  },
  keymaps = {
    ['h'] = { 'actions.parent', mode = 'n' },
    ['q'] = { 'actions.close', mode = 'n' },
    -- <C-h/l> belong to split/pane navigation (see the FileType autocmd below).
    ['<C-h>'] = false,
    ['<C-l>'] = false,
    ['gr'] = 'actions.refresh',
  },
  float = {
    border = 'rounded',
    padding = FLOAT_GAP,
    max_height = FLOAT_HEIGHT,
    win_options = { winblend = 0 },
    -- Shape the float: side by side, cap the width so the two panes come out
    -- as visual squares; stacked, use the full width. Re-centre horizontally
    -- and sit the float a little above centre so there is air over the statusline.
    override = function(conf)
      local layout = require 'oil.layout'
      local editor_w, editor_h = layout.get_editor_width(), layout.get_editor_height()
      if vim.o.columns >= STACK_BELOW_COLUMNS then
        local pane_w = math.floor(conf.height * CELL_ASPECT)
        conf.width = math.min(conf.width, pane_w * 2 + FLOAT_GAP)
      end
      conf.col = math.floor((editor_w - conf.width) / 2) - 1
      conf.row = math.floor((editor_h - conf.height) * 0.4)
      return conf
    end,
  },
  preview_win = {
    update_on_cursor_moved = true,
  },
}

vim.keymap.set('n', '-', '<cmd>Oil<CR>', { desc = 'Open parent directory' })

-- Cursor placement when a listing is entered. Two jobs:
--
-- 1. Focus the file the float was opened from. oil tries this itself with a
--    deferred jump, but that jump targets the first window showing the oil
--    buffer, and while the preview pane is being built it shows the oil buffer
--    too, so on a freshly rendered listing the jump lands in the preview and
--    the listing keeps whatever line it had. `open_float_preview` records the
--    file in `pending_focus` and we place the cursor before the preview opens.
-- 2. Otherwise start on the first real entry, not on `../`. When oil leaves
--    the cursor on line 1 it had nothing to restore (going up lands on the
--    directory you came from, and revisits are remembered), so step down.
--
-- Fresh listings announce themselves with OilEnter after rendering; a listing
-- the preview already rendered is reused silently, so BufEnter covers that.
local pending_focus ---@type { url: string, name: string }?

-- Move the cursor to the entry called `name` in the current oil buffer.
local function cursor_to_entry(name)
  local oil = require 'oil'
  for lnum = 1, vim.api.nvim_buf_line_count(0) do
    local entry = oil.get_entry_on_line(0, lnum)
    if entry and entry.name == name then
      local line = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, true)[1]
      local col = line:find(name, 1, true) or 1
      vim.api.nvim_win_set_cursor(0, { lnum, col - 1 })
      return true
    end
  end
  return false
end

local function place_cursor()
  if vim.bo.filetype ~= 'oil' or not vim.b.oil_ready or vim.api.nvim_buf_line_count(0) < 2 then
    return
  end
  -- Only on arrival. Preview refreshes hop into the preview window and back,
  -- firing BufEnter again; without this the cursor could never rest on `../`.
  local buf = vim.api.nvim_get_current_buf()
  if vim.w.user_oil_placed == buf then
    return
  end
  vim.w.user_oil_placed = buf
  local focus = pending_focus
  pending_focus = nil
  if focus and focus.url == vim.api.nvim_buf_get_name(0) and cursor_to_entry(focus.name) then
    return
  end
  local entry = require('oil').get_cursor_entry()
  if vim.api.nvim_win_get_cursor(0)[1] == 1 and entry and entry.name == '..' then
    vim.api.nvim_win_set_cursor(0, { 2, 0 })
  end
end

local place_group = vim.api.nvim_create_augroup('user-oil-place-cursor', { clear = true })
vim.api.nvim_create_autocmd('User', {
  group = place_group,
  pattern = 'OilEnter',
  desc = 'Focus the current file, or skip ../, when oil renders a listing',
  callback = function(args)
    if args.data and args.data.buf == vim.api.nvim_get_current_buf() then
      place_cursor()
    end
  end,
})
-- Registered after oil's own BufEnter handler, so it runs after oil has
-- restored any remembered position.
vim.api.nvim_create_autocmd('BufEnter', {
  group = place_group,
  pattern = 'oil://*',
  desc = 'Focus the current file, or skip ../, when re-entering a rendered listing',
  callback = place_cursor,
})

-- Open the oil float with the preview pane. oil reads `float.preview_split`
-- each time the preview opens, so pick the direction from the terminal size:
-- preview to the right when there is room, otherwise oil on top, preview below.
local function preview_direction()
  return vim.o.columns < STACK_BELOW_COLUMNS and 'below' or 'right'
end

-- Point oil's float config at the layout for the current terminal size.
local function set_float_layout()
  local float = require('oil.config').float
  float.preview_split = preview_direction()
  float.padding = float.preview_split == 'below' and STACKED_GAP or FLOAT_GAP
end

local function open_float_preview(dir)
  set_float_layout()
  local oil = require 'oil'
  -- Same resolution oil uses: with no dir, the current file's parent and name.
  local url, name = oil.get_url_for_path(dir)
  pending_focus = name and { url = url, name = name } or nil
  oil.open_float(dir, { preview = {} }, function()
    -- Runs once the preview is up. oil's own deferred jump may still fire
    -- after this, so re-check on the next tick and correct if it went astray.
    vim.schedule(function()
      if name and vim.w.is_oil_win and vim.bo.filetype == 'oil' then
        local entry = oil.get_cursor_entry()
        if not entry or entry.name ~= name then
          cursor_to_entry(name)
        end
      end
    end)
  end)
end

-- oil does not react to terminal resizes, so re-run its own layout maths for
-- the float and the preview whenever the editor size changes. The direction
-- is recomputed too, so the pair flips between side-by-side and stacked live.
local function relayout_float()
  local oil_win
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.w[win].is_oil_win and vim.api.nvim_win_get_config(win).relative ~= '' then
      oil_win = win
      break
    end
  end
  if not oil_win then
    return
  end
  local config = require 'oil.config'
  local layout = require 'oil.layout'
  -- Start from the fullscreen geometry, then carve out the preview if present.
  set_float_layout()
  vim.api.nvim_win_set_config(oil_win, layout.get_fullscreen_win_opts())
  local preview_win = require('oil.util').get_preview_win()
  if not preview_win then
    return
  end
  set_float_layout()
  local oil_dim, preview_dim = layout.split_window(oil_win, config.float.preview_split, config.float.padding)
  local function apply(win, dim)
    vim.api.nvim_win_set_config(win, {
      relative = 'editor',
      width = dim.width,
      height = dim.height,
      row = dim.row,
      col = dim.col,
    })
  end
  apply(oil_win, oil_dim)
  apply(preview_win, preview_dim)
end

local augroup = vim.api.nvim_create_augroup('user-oil-float', { clear = true })

vim.api.nvim_create_autocmd('VimResized', {
  group = augroup,
  desc = 'Re-fit the oil float and preview to the new editor size',
  callback = relayout_float,
})

-- Close the floating oil window together with its preview pane. oil's own
-- close only removes the oil window and can leave the preview behind.
local function close_float()
  local preview_win = require('oil.util').get_preview_win()
  if preview_win and vim.api.nvim_win_is_valid(preview_win) then
    vim.api.nvim_win_close(preview_win, true)
  end
  require('oil').close()
end

-- <C-h/j/k/l> (and the arrow variants) inside the float. A `wincmd` from a float lands in whatever split
-- is behind it, so pane-nav.lua believes it moved and never asks Rex, while
-- oil's WinLeave closes its window and orphans the preview. In Rex the keys
-- go straight to Rex and the float stays open; outside Rex, close the float
-- and navigate nvim's splits.
-- Buffer-local, so the plain `-` oil buffer keeps ordinary split navigation.
local nav_keys = {
  ['<c-h>'] = 'left',
  ['<c-j>'] = 'down',
  ['<c-k>'] = 'up',
  ['<c-l>'] = 'right',
  ['<c-left>'] = 'left',
  ['<c-down>'] = 'down',
  ['<c-up>'] = 'up',
  ['<c-right>'] = 'right',
  ['<M-D-Left>'] = 'left',
  ['<M-D-Down>'] = 'down',
  ['<M-D-Up>'] = 'up',
  ['<M-D-Right>'] = 'right',
}
vim.api.nvim_create_autocmd('FileType', {
  group = augroup,
  pattern = 'oil',
  desc = 'Close the oil float before navigating to another split or Rex pane',
  callback = function(ev)
    if vim.b[ev.buf].user_oil_nav_maps then
      return
    end
    vim.b[ev.buf].user_oil_nav_maps = true
    -- Global normal-mode mappings keyed by their raw key sequence.
    local globals = {}
    for _, map in ipairs(vim.api.nvim_get_keymap 'n') do
      globals[vim.keycode(map.lhs)] = map
    end
    for lhs, direction in pairs(nav_keys) do
      local global = globals[vim.keycode(lhs)] or {}
      vim.keymap.set('n', lhs, function()
        if vim.w.is_oil_win then
          if require('config.nav').focus_pane(direction) then
            return
          end
          close_float()
        end
        if global.callback then
          global.callback()
        else
          local keys = vim.api.nvim_replace_termcodes(global.rhs or lhs, true, false, true)
          vim.api.nvim_feedkeys(keys, global.rhs and 'm' or 'n', false)
        end
      end, { buffer = ev.buf, desc = global.desc or ('navigate ' .. lhs) })
    end
  end,
})

vim.keymap.set('n', '<leader>e', function()
  open_float_preview(nil)
end, { desc = 'Oil float with preview' })

-- Open the oil float at the nearest ancestor of the current buffer that
-- contains one of `markers` (see :h vim.fs.root). `fallback` is used when
-- nothing matches; nil means notify and do nothing.
local function open_root(markers, fallback)
  local root = vim.fs.root(0, markers) or fallback
  if not root then
    return vim.notify('oil: not inside a git repository', vim.log.levels.WARN)
  end
  open_float_preview(root)
end

-- Project root: nearest manifest or .git, so a subproject inside a monorepo
-- wins over the repository root. Falls back to nvim's cwd.
local project_markers =
  { '.git', 'package.json', 'pyproject.toml', 'Cargo.toml', 'go.mod', 'flake.nix', 'Makefile', '.chezmoiroot' }
vim.keymap.set('n', '<leader>E', function()
  open_root(project_markers, vim.uv.cwd())
end, { desc = 'Oil float at project root' })

-- Git root: the repository root only.
vim.keymap.set('n', '<leader>ge', function()
  open_root { '.git' }
end, { desc = 'oil [E]xplorer at git root' })
