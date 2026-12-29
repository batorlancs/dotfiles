-- markdown-preview.nvim: live browser preview of one markdown buffer (Mermaid, KaTeX,
-- highlighted code).  <leader>mp
-- `yarn install` runs after install/update (build hook in config/pack.lua).
-- The tab follows the cursor and closes itself when the buffer is left (mkdp_auto_close,
-- on by default) or nvim quits.
vim.g.mkdp_filetypes = { 'markdown' }
vim.g.mkdp_theme = 'dark'
vim.g.mkdp_page_title = '${name}'

-- The page looks like a recap page (~/code/recap), not like the system palette: its
-- font, colours and layout are in markdown-preview/markdown.css.tmpl and highlight.css
-- beside this config. It opens dark (mkdp_theme above); the sun/moon button that shows
-- with the pointer on the file name row changes that page only.
local css = vim.fn.stdpath 'config' .. '/markdown-preview/'
vim.g.mkdp_markdown_css = css .. 'markdown.css'
vim.g.mkdp_highlight_css = css .. 'highlight.css'

-- Mermaid as recap draws it (`maid` goes to mermaid.initialize): the `base` theme in
-- the dark values of recap's variables, which are in markdown.css.tmpl. Only dark: the
-- page draws a diagram once and its CSS inverts the picture in light mode. The diagrams
-- inside Neovim have their own colours (plugins/lang/mermaid.lua).
local node, ink, soft, muted, line, canvas = '#252525', '#e3e3e3', '#c8c8c8', '#999999', '#333333', '#151515'
vim.g.mkdp_preview_options = {
  maid = {
    theme = 'base',
    fontFamily = '"Inter Variable", ui-sans-serif, system-ui, sans-serif',
    -- drawn at its own size; the page's CSS fits a wide one to the column
    flowchart = { useMaxWidth = false },
    sequence = { useMaxWidth = false },
    themeVariables = {
      darkMode = true,
      background = canvas,
      primaryColor = node,
      primaryTextColor = ink,
      primaryBorderColor = muted,
      lineColor = muted,
      secondaryColor = node,
      tertiaryColor = '#1b1b1b', -- the page
      mainBkg = node,
      nodeBorder = muted,
      clusterBkg = 'transparent',
      clusterBorder = line,
      titleColor = soft,
      edgeLabelBackground = canvas,
      actorBkg = node,
      actorBorder = muted,
      signalColor = soft,
      signalTextColor = ink,
      labelBoxBkgColor = node,
      noteBkgColor = node,
      noteTextColor = ink,
      fontSize = '13px',
      -- flat nodes: Mermaid 12 gives them a drop shadow and gradients by default
      dropShadow = 'none',
      useGradient = false,
    },
  },
}

vim.pack.add { 'https://github.com/iamcco/markdown-preview.nvim' }

vim.api.nvim_create_autocmd('FileType', {
  desc = 'Markdown browser preview keymap',
  pattern = 'markdown',
  callback = function(event)
    vim.keymap.set('n', '<leader>mp', '<cmd>MarkdownPreviewToggle<cr>', { buffer = event.buf, desc = '[M]arkdown [P]review in browser' })
  end,
})
