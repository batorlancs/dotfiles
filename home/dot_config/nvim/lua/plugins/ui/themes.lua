-- Colorschemes. Active: kanagawa (dragon, transparent), remapped onto the
-- reduced palette in config/colors.lua. Loaded first by config/pack.lua.

vim.pack.add {
  'https://github.com/Mofiqul/vscode.nvim',
  'https://github.com/morhetz/gruvbox',
  'https://github.com/sainnhe/everforest',
  'https://github.com/sainnhe/gruvbox-material',
  'https://github.com/folke/tokyonight.nvim',
  { src = 'https://github.com/projekt0n/github-nvim-theme', name = 'github-theme' },
  'https://github.com/oskarnurm/koda.nvim',
  { src = 'https://github.com/catppuccin/nvim', name = 'catppuccin' },
  'https://github.com/rebelot/kanagawa.nvim',
}

local c = require 'config.colors'
local none = 'NONE'

-- UI groups shared by every colorscheme below (statusline blocks, popups,
-- messages, comments, tags). Everything references config/colors.lua.
local custom_highlights = function()
  return {
    -- statusline (plugins/ui/mini.lua) and incline
    StatuslineDimPath = { fg = c.muted, bg = c.bg_popup },
    StatuslineBrightFile = { fg = c.text, bg = c.bg_popup },
    StatuslineInactiveFile = { fg = c.muted, bg = c.bg_popup },
    -- a bg_popup row, a little lighter than the pane; the mode letter is a block in its colour
    MiniStatuslineFilename = { fg = c.subtext, bg = c.bg_popup },
    MiniStatuslinePath = { fg = c.faint, bg = c.bg_popup },
    MiniStatuslineModified = { fg = c.subtext, bg = c.bg_popup },
    MiniStatuslineInactive = { fg = c.muted, bg = c.bg_popup },
    MiniStatuslineInactiveModified = { fg = c.subtext, bg = c.bg_popup },
    StatusLine = { fg = c.muted, bg = c.bg_popup },
    MiniStatuslineModeNormal = { fg = c.bg1, bg = c.blue, bold = true },
    MiniStatuslineModeInsert = { fg = c.bg1, bg = c.green, bold = true },
    MiniStatuslineModeVisual = { fg = c.bg1, bg = c.violet, bold = true },
    MiniStatuslineModeReplace = { fg = c.bg1, bg = c.orange, bold = true },
    MiniStatuslineModeCommand = { fg = c.bg1, bg = c.red, bold = true },
    MiniStatuslineModeOther = { fg = c.bg1, bg = c.aqua, bold = true },

    -- tabline (config/tabline.lua): every tab is a block, the current one brighter (bg3, bold text)
    TabLine = { fg = c.muted, bg = c.bg_popup },
    TabLineSel = { fg = c.text, bg = c.bg3, bold = true },
    TabLineFill = { bg = none },

    -- cmdline / messages (config/options.lua ui2)
    CmdlineArea = { fg = c.text, bg = none },
    MessageDim = { fg = c.muted, bg = none },
    MsgArea = { fg = c.text, bg = none },
    MsgSeparator = { fg = c.bg3, bg = none },
    ModeMsg = { fg = c.muted },
    MoreMsg = { fg = c.muted },

    -- popups, menus, floats
    Pmenu = { fg = c.text, bg = c.bg_popup },
    PmenuSel = { bg = c.bg3 },
    PmenuSbar = { bg = c.bg_popup },
    PmenuThumb = { bg = c.bg3 },
    NormalFloat = { fg = c.text, bg = c.bg_popup },
    FloatBorder = { fg = c.bg3, bg = c.bg_popup },
    FloatTitle = { fg = c.subtext, bg = c.bg_popup },
    BlinkCmpDoc = { bg = c.bg_popup },
    BlinkCmpDocBorder = { bg = c.bg_popup, fg = c.bg3 },
    BlinkCmpMenu = { bg = c.bg_popup },
    BlinkCmpMenuSelection = { bg = c.bg3 },
    BlinkCmpMenuBorder = { bg = c.bg_popup, fg = c.bg3 },
    BlinkCmpSignatureHelp = { bg = c.bg_popup },
    BlinkCmpSignatureHelpBorder = { bg = c.bg_popup, fg = c.bg3 },
    BlinkCmpLabel = { fg = c.text },
    BlinkCmpSignatureHelpActiveParameter = { fg = c.yellow },

    -- search and selection: one neutral surface, yellow marks the match
    Visual = { bg = c.bg3 },
    Search = { fg = c.yellow, bg = c.bg3 },
    CurSearch = { fg = c.bg1, bg = c.yellow },
    IncSearch = { fg = c.bg1, bg = c.yellow },
    Substitute = { fg = c.bg1, bg = c.red },
    MatchParen = { fg = c.yellow, bold = true },
    CursorLine = { bg = c.bg2 }, -- kanagawa's bg3 is too bright for the current line
    LineNr = { fg = c.ghost }, -- dim, so the code leads
    CursorLineNr = { fg = c.subtext, bold = true },
    WinSeparator = { fg = c.bg3 },

    -- diagnostics: undercurls in the accent of their severity
    DiagnosticUnderlineError = { undercurl = true, sp = c.red },
    DiagnosticUnderlineWarn = { undercurl = true, sp = c.yellow },
    DiagnosticUnderlineInfo = { undercurl = true, sp = c.blue },
    DiagnosticUnderlineHint = { undercurl = true, sp = c.aqua },
    DiagnosticUnderlineOk = { undercurl = true, sp = c.green },
    DiagnosticDeprecated = { strikethrough = true, sp = c.muted },
    SpellBad = { undercurl = true, sp = c.red },

    -- git / diff text colours (nvim defaults are neon)
    Added = { fg = c.green },
    Changed = { fg = c.orange },
    Removed = { fg = c.red },
    GitSignsChange = { fg = c.orange },
    MiniDiffSignChange = { fg = c.orange },
    DiffChange = { bg = c.bg2 },

    -- comments and docstrings: dim, so they recede behind the code
    Comment = { fg = c.comment },
    ['@comment'] = { fg = c.comment },
    ['@comment.line'] = { fg = c.comment },
    ['@comment.block'] = { fg = c.comment },
    ['@comment.documentation'] = { fg = c.comment },
    ['@string.documentation'] = { fg = c.comment },
    ['@string.documentation.python'] = { fg = c.comment },
    ['@lsp.type.comment'] = { fg = c.comment },
    ['@lsp.type.comment.python'] = { fg = c.comment },
    Todo = { fg = c.bg1, bg = c.violet },

    -- plugins that ship their own hardcoded colours
    CopilotSuggestion = { fg = c.muted },
    PHerror = { fg = c.red }, -- pretty_hover
    PHwarning = { fg = c.yellow },
    PHinfo = { fg = c.blue },
    OkMsg = { fg = c.green },
    TodoBgFIX = { fg = c.bg1, bg = c.red, bold = true }, -- todo-comments
    TodoBgWARN = { fg = c.bg1, bg = c.yellow, bold = true },
    TodoBgHACK = { fg = c.bg1, bg = c.yellow, bold = true },
    TodoBgTODO = { fg = c.bg1, bg = c.blue, bold = true },
    TodoBgNOTE = { fg = c.bg1, bg = c.aqua, bold = true },
    TodoBgPERF = { fg = c.bg1, bg = c.violet, bold = true },
    TodoBgTEST = { fg = c.bg1, bg = c.violet, bold = true },
    CodeDiffCharInsert = { bg = c.diff_add }, -- codediff
    CodeDiffCharDelete = { bg = c.diff_delete },
    CodeDiffCharMove = { bg = c.diff_text },
    CodeDiffMoveFrom = { fg = c.violet },
    CodeDiffMoveTo = { fg = c.violet },
    CodeDiffFiller = { fg = c.faint },

    -- JSX/HTML tags
    ['@tag.javascript'] = { fg = c.blue },
    ['@tag.tsx'] = { fg = c.blue },
    ['@tag.delimiter'] = { fg = c.subtext },
    TagDelimiterStandalone = { fg = c.subtext },

    -- markdown: each kind of text has its own accent, so rendered prose is not shades of
    -- grey. Headings alternate warm and cool, so neighbouring levels differ; markview
    -- builds its heading palettes from them (its other groups: plugins/lang/markview.lua).
    Title = { fg = c.violet, bold = true },
    ['@markup.heading'] = { fg = c.yellow, bold = true },
    ['@markup.heading.1.markdown'] = { fg = c.yellow, bold = true },
    ['@markup.heading.2.markdown'] = { fg = c.blue, bold = true },
    ['@markup.heading.3.markdown'] = { fg = c.green, bold = true },
    ['@markup.heading.4.markdown'] = { fg = c.pink, bold = true },
    ['@markup.heading.5.markdown'] = { fg = c.aqua, bold = true },
    ['@markup.heading.6.markdown'] = { fg = c.violet, bold = true },
    ['@markup.strong'] = { fg = c.yellow, bold = true },
    ['@markup.italic'] = { fg = c.aqua, italic = true },
    ['@markup.strikethrough'] = { fg = c.muted, strikethrough = true },
    ['@markup.link'] = { fg = c.violet },
    ['@markup.link.url'] = { fg = c.violet, underline = true },
    ['@markup.link.label'] = { fg = c.blue, underline = true },
    ['@markup.raw'] = { fg = c.subtext },
    ['@markup.raw.markdown_inline'] = { fg = c.text }, -- inline code (rendered: MarkviewInlineCode)
    ['@markup.raw.block'] = { fg = c.text },
    ['@markup.quote'] = { fg = c.subtext, italic = true },
    ['@markup.list'] = { fg = c.violet },
    ['@markup.list.checked'] = { fg = c.green },
    ['@markup.list.unchecked'] = { fg = c.muted },
  }
end

-- Transparent background for the main editor groups.
local clear_backgrounds = function()
  for _, group in ipairs {
    'Normal',
    'NormalNC',
    'SignColumn',
    'FoldColumn',
    'LineNr',
    'CursorLineNr',
    'TabLineFill',
    'WinSeparator',
    'EndOfBuffer',
  } do
    local hl = vim.api.nvim_get_hl(0, { name = group })
    hl.bg = nil
    vim.api.nvim_set_hl(0, group, hl)
  end
end

local apply_custom_highlights = function()
  for group, hl in pairs(custom_highlights()) do
    vim.api.nvim_set_hl(0, group, hl)
  end
  clear_backgrounds()
end

-- [[ Tokyo Night ]]
require('tokyonight').setup {
  styles = {
    comments = { italic = false },
  },
}

-- [[ GitHub Theme ]]
require('github-theme').setup {}

-- [[ Gruvbox Material ]]
vim.g.gruvbox_material_transparent_background = 1

-- [[ Catppuccin ]]  (not active; :colorscheme catppuccin still gets the UI groups above)
require('catppuccin').setup {
  flavour = 'mocha',
  transparent_background = true,
  no_italic = true,
  no_bold = true,
  custom_highlights = custom_highlights,
}

-- [[ Kanagawa ]]  (active: dragon variant, transparent)
-- `palette` maps every kanagawa colour the dragon theme uses onto the reduced
-- palette, so diagnostics, diffs, borders, pmenu and terminal colours all come
-- from config/colors.lua. Syntax keeps kanagawa's dragon mapping.
require('kanagawa').setup {
  compile = false,
  transparent = true,
  dimInactive = false,
  terminalColors = true,
  commentStyle = { italic = false },
  keywordStyle = { italic = false },
  statementStyle = { bold = false },
  colors = {
    palette = {
      -- backgrounds
      dragonBlack0 = c.bg_popup, -- float bg
      dragonBlack1 = c.bg_popup,
      dragonBlack2 = c.bg1,
      dragonBlack3 = c.bg1,
      dragonBlack4 = c.bg2,
      dragonBlack5 = c.bg3,
      dragonBlack6 = c.faint,
      sumiInk6 = c.bg3, -- float borders
      waveBlue1 = c.bg3, -- visual, pmenu bg
      waveBlue2 = c.bg3, -- search, pmenu selection
      winterBlue = c.bg2, -- diff change
      winterGreen = c.diff_add,
      winterRed = c.diff_delete,
      winterYellow = c.diff_text,
      -- foregrounds
      dragonAsh = c.muted,
      dragonGray3 = c.muted,
      katanaGray = c.muted,
      fujiGray = c.muted,
      dragonGray2 = c.subtext,
      dragonGray = c.subtext,
      oldWhite = c.text,
      fujiWhite = c.text,
      dragonWhite = c.text,
      -- accents (syntax)
      dragonRed = c.red,
      dragonOrange = c.orange,
      dragonOrange2 = c.orange,
      dragonYellow = c.yellow,
      dragonGreen = c.green,
      dragonGreen2 = c.green,
      dragonAqua = c.aqua,
      dragonBlue = c.blue,
      dragonBlue2 = c.blue,
      dragonViolet = c.violet,
      dragonTeal = c.violet,
      dragonPink = c.pink,
      -- accents (diagnostics, vcs, bright terminal colours)
      samuraiRed = c.red,
      autumnRed = c.red,
      waveRed = c.red,
      roninYellow = c.yellow,
      autumnYellow = c.yellow,
      carpYellow = c.yellow,
      springGreen = c.green,
      autumnGreen = c.green,
      waveAqua1 = c.aqua,
      waveAqua2 = c.aqua,
      springBlue = c.blue,
      springViolet1 = c.violet,
    },
    theme = {
      all = {
        ui = {
          bg_gutter = 'none',
          float = { bg = c.bg_popup, fg_border = c.bg3, bg_border = c.bg_popup },
          pmenu = { bg = c.bg_popup, bg_sel = c.bg3, bg_thumb = c.bg3, bg_sbar = c.bg_popup },
        },
      },
    },
  },
  overrides = custom_highlights,
  theme = 'dragon',
  background = { dark = 'dragon', light = 'lotus' },
}

vim.cmd.colorscheme 'kanagawa-dragon'
vim.api.nvim_create_autocmd('ColorScheme', { callback = apply_custom_highlights })
apply_custom_highlights()
