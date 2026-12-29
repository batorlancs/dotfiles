-- snacks.nvim: picker (files/grep/search/LSP goto), dashboard, notifier, indent
-- guides, lazygit, buffer delete. Keymaps: <leader><space> , / | <leader>s* | <leader>b* | g* (LSP)

--- File picker that also shows hidden/ignored files, minus build/cache dirs and
--- any dot-directory in the cwd root (except .git).
local function find_files()
  local root = vim.uv.cwd()
  local excluded_names = {
    '.output',
    '.tanstack',
    '__pycache__',
    'build',
    'coverage',
    'dist',
    'node_modules',
    'target',
    'tmp',
  }
  local exclude = {
    '.DS_Store',
    '**/.DS_Store',
  }

  local function exclude_name(name)
    vim.list_extend(exclude, {
      name,
      name .. '/**',
      '**/' .. name,
      '**/' .. name .. '/**',
    })
  end

  for _, name in ipairs(excluded_names) do
    exclude_name(name)
  end

  if root then
    for name, kind in vim.fs.dir(root) do
      if kind == 'directory' and name:sub(1, 1) == '.' and name ~= '.git' then
        exclude_name(name)
      end
    end
  end

  Snacks.picker.files {
    hidden = true,
    ignored = true,
    exclude = exclude,
  }
end

--- Shorthand: `picker 'grep'` -> function() Snacks.picker.grep() end
local function picker(name)
  return function()
    Snacks.picker[name]()
  end
end

vim.pack.add { 'https://github.com/folke/snacks.nvim' }

local function apply_highlights()
  local c = require 'config.colors'
  vim.api.nvim_set_hl(0, 'SnacksIndent', { fg = c.bg2 })
  vim.api.nvim_set_hl(0, 'SnacksIndentScope', { fg = c.bg3 })
  vim.api.nvim_set_hl(0, 'SnacksPicker', { bg = c.bg_popup })
  vim.api.nvim_set_hl(0, 'SnacksPickerNormal', { bg = c.bg_popup })
  vim.api.nvim_set_hl(0, 'SnacksPickerBorder', { bg = c.bg_popup, fg = c.bg3 })
  vim.api.nvim_set_hl(0, 'SnacksPickerTitle', { bg = c.bg_popup, fg = c.subtext })
  vim.api.nvim_set_hl(0, 'SnacksPickerMatch', { fg = c.yellow })
  vim.api.nvim_set_hl(0, 'SnacksPickerPrompt', { fg = c.violet })
  vim.api.nvim_set_hl(0, 'SnacksPickerDir', { fg = c.muted })
end
vim.api.nvim_create_autocmd('ColorScheme', { callback = apply_highlights })
apply_highlights()

-- Rex runs Ghostty's terminal core (kitty graphics, unicode placeholders) but answers
-- XTVERSION as "rex", which snacks.image does not know: declare it Ghostty.
if vim.env.TERM_PROGRAM == 'rex' then
  vim.env.SNACKS_GHOSTTY = 'true'
end

---@type snacks.Config
require('snacks').setup {
  bufdelete = {},
  -- Images and LaTeX math (tectonic) drawn in markdown buffers, only while markview
  -- renders the buffer (plugins/lang/markview.lua). Mermaid blocks are drawn by
  -- plugins/lang/mermaid.lua with this module's placements.
  image = {},
  input = { enabled = false },
  terminal = {},
  explorer = { enabled = false },
  styles = {
    terminal = {
      wo = {
        winblend = 0,
        winhighlight = 'Normal:NormalFloat,FloatBorder:FloatBorder',
      },
    },
    lazygit = {
      wo = {
        winblend = 0,
        winhighlight = 'Normal:NormalFloat,FloatBorder:FloatBorder',
      },
    },
  },
  indent = {
    enabled = true,
    scope = {
      enabled = true,
      hl = 'SnacksIndentScope',
    },
    animate = {
      enabled = false,
    },
  },
  bigfile = { enabled = true },
  git = { enabled = true },
  notifier = {
    enabled = true,
    style = 'minimal',
    padding = true,
  },
  gitbrowse = { enabled = true },
  gh = {},
  picker = {
    enabled = true,
    sources = {
      -- <leader>t: dotfiles shown from the start; H toggles them, I toggles gitignored files.
      explorer = { hidden = true },
      -- The start screen's `p`: every repository under ~/code, not only recently edited ones.
      projects = { dev = { '~/code' }, max_depth = 3 },
    },
    win = {
      input = { wo = { winhighlight = 'Normal:SnacksPickerNormal,FloatBorder:SnacksPickerBorder' } },
      list = { wo = { winhighlight = 'Normal:SnacksPickerNormal,FloatBorder:SnacksPickerBorder' } },
      preview = { wo = { winhighlight = 'Normal:SnacksPickerNormal,FloatBorder:SnacksPickerBorder' } },
    },
    previewers = {
      diff = {
        style = 'terminal',
        cmd = { 'delta' }, -- example for using `delta` as the external diff command
        wo = {
          breakindent = false,
          wrap = false,
          linebreak = true,
        },
      },
    },
  },
  dashboard = require('config.dashboard').opts,
}

local function map(lhs, rhs, desc, opts)
  opts = opts or {}
  vim.keymap.set(opts.mode or 'n', lhs, rhs, { desc = desc, nowait = opts.nowait })
end

-- [[ Top-level pickers ]]
map('<leader><space>', find_files, 'Find Files')
map('<leader>,', picker 'buffers', 'Buffers')
map('<leader>/', picker 'git_files', 'Find Git Files')
map('<leader>t', function()
  Snacks.explorer()
end, 'Snacks Explorer')

-- [[ Search ]]  <leader>s
map('<leader>sb', picker 'lines', 'Buffer Lines')
map('<leader>sB', picker 'grep_buffers', 'Grep Open Buffers')
map('<leader>sg', picker 'grep', 'Grep')
map('<leader>sw', picker 'grep_word', 'Visual selection or word', { mode = { 'n', 'x' } })
map('<leader>s"', picker 'registers', 'Registers')
map('<leader>s/', picker 'search_history', 'Search History')
map('<leader>sc', picker 'command_history', 'Command History')
map('<leader>sC', picker 'commands', 'Commands')
map('<leader>sd', picker 'diagnostics_buffer', 'Buffer Diagnostics')
map('<leader>sD', picker 'diagnostics', 'Diagnostics')
map('<leader>sk', picker 'keymaps', 'Keymaps')
map('<leader>sn', picker 'notifications', 'Notification History')
map('<leader>sq', picker 'qflist', 'Quickfix List')
map('<leader>sR', picker 'resume', 'Resume')
map('<leader>ss', picker 'lsp_symbols', 'LSP Symbols')
map('<leader>sS', picker 'lsp_workspace_symbols', 'LSP Workspace Symbols')
map('<leader>su', picker 'undo', 'Undo History')

-- [[ Buffers ]]  <leader>b
map('<leader>bd', function()
  Snacks.bufdelete.delete()
end, 'Delete Buffer')
map('<leader>bo', function()
  Snacks.bufdelete.other()
end, 'Delete Other Buffers')
map('<leader>ba', function()
  Snacks.bufdelete.all()
end, 'Delete All Buffers')

-- [[ Git ]]  <leader>g
map('<leader>gg', function()
  Snacks.lazygit()
end, 'Lazygit')

-- [[ Extras ]]  <leader>x
map('<leader>xc', picker 'colorschemes', 'Colorschemes')

-- [[ LSP goto ]]
map('gd', picker 'lsp_definitions', 'Goto Definition')
map('gD', picker 'lsp_declarations', 'Goto Declaration')
map('gr', picker 'lsp_references', 'References', { nowait = true })
map('gI', picker 'lsp_implementations', 'Goto Implementation')
map('gy', picker 'lsp_type_definitions', 'Goto T[y]pe Definition')
map('gai', picker 'lsp_incoming_calls', 'C[a]lls Incoming')
map('gao', picker 'lsp_outgoing_calls', 'C[a]lls Outgoing')
