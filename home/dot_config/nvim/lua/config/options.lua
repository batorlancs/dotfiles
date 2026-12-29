-- Editor options. See `:help vim.o` / `:help option-list`.

-- [[ UI ]]
vim.o.number = true
vim.o.relativenumber = true
-- The number column, right-aligned on every line: Neovim's own left-aligns the
-- current line's absolute number, leaving a gap after short numbers. Empty
-- while 'number' and 'relativenumber' are off (markview's rendered markdown)
-- and on wrapped or virtual lines. %s keeps a breakpoint sign (signcolumn auto).
-- Colours stay Neovim's: LineNr, CursorLineNr, a git change's or diagnostic's numhl.
-- A window with another one to its left starts with one blank cell, so its text
-- doesn't touch the split line (half a cell + one cell ≈ Rex's 10pt pane padding);
-- the leftmost window already has Rex's padding, floats keep their own.
vim.o.statuscolumn = [[%{win_gettype() !=# 'popup' && win_screenpos(0)[1] > 1 ? ' ' : ''}%s%=%{v:virtnum || !(&nu || &rnu) ? '' : (&rnu && v:relnum ? v:relnum : (&nu ? v:lnum : 0)) . ' '}]]
vim.o.mouse = 'a'
vim.o.showmode = false -- mode is shown in the statusline
vim.o.laststatus = 3 -- one global statusline; per-window file names come from incline
vim.o.pumblend = 0
vim.o.winblend = 0
vim.o.signcolumn = 'auto' -- no gutter: git changes and diagnostics colour the line number; only a sign with nowhere else to go (a dap breakpoint) opens it
vim.o.cursorline = true
vim.o.wrap = false
vim.o.breakindent = true
vim.o.scrolloff = 10
vim.o.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.opt.fillchars:append {
  eob = ' ', -- no ~ on the empty lines past the end of the buffer
  diff = '╱', -- a light hatch for the empty side of a diff, not a row of dashes
  fold = ' ', -- no dots after a closed fold's text
}
vim.o.inccommand = 'split' -- live preview of :substitute
vim.o.cmdheight = 0 -- no cmdline row; tiny-cmdline floats it (plugins/ui/tiny-cmdline.lua)

-- [[ Behaviour ]]
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.updatetime = 250
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.confirm = true -- ask to save instead of failing on :q
vim.o.autoread = true -- reload changed files (see autocmds.lua; also required by opencode.nvim)

-- Sync with the OS clipboard (scheduled to keep startup fast).
vim.schedule(function()
  vim.o.clipboard = 'unnamedplus'
end)

-- [[ ui2: experimental cmdline/messages UI ]]
-- Typed command text stays bright (CmdlineArea) while messages like ":write"
-- confirmations are dimmed (MessageDim). Highlight groups: plugins/ui/themes.lua.
local function set_cmdline_highlight(active)
  local ok, ui2 = pcall(require, 'vim._core.ui2')
  local win = ok and ui2.wins and ui2.wins.cmd
  if win and vim.api.nvim_win_is_valid(win) then
    local search_hide = 'Search:,CurSearch:,IncSearch:'
    local normal = active and 'CmdlineArea' or 'MessageDim'
    vim.api.nvim_set_option_value('winhighlight', 'Normal:' .. normal .. ',' .. search_hide, { win = win })
  end
end

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'cmd', 'msg' },
  callback = function()
    vim.wo.winhighlight = 'Normal:MessageDim,Search:,CurSearch:,IncSearch:'
  end,
})

vim.api.nvim_create_autocmd('CmdlineEnter', {
  callback = function()
    set_cmdline_highlight(true)
  end,
})

vim.api.nvim_create_autocmd('CmdlineLeave', {
  callback = function()
    vim.schedule(function()
      set_cmdline_highlight(false)
    end)
  end,
})

vim.schedule(function()
  pcall(require('vim._core.ui2').enable)
end)
