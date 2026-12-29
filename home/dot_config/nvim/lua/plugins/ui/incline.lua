-- incline.nvim: floating file name (+ modified flag, error and warning counts) in the
-- top right of each window. The statusline is global (laststatus = 3), so this is what
-- labels each split and shows its own state. Colours: a bg3 block.
vim.pack.add {
  'https://github.com/nvim-mini/mini.icons',
  'https://github.com/b0o/incline.nvim',
}

local c = require 'config.colors'
require('incline').setup {
  highlight = {
    groups = {
      InclineNormal = { guifg = c.text, guibg = c.bg3 },
      InclineNormalNC = { guifg = c.subtext, guibg = c.bg3 },
    },
  },
  window = {
    margin = { vertical = 0, horizontal = 1 },
    zindex = 10,
  },
  hide = {
    cursorline = 'smart',
  },
  render = function(props)
    local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ':t')
    if filename == '' then
      filename = '[No Name]'
    end
    local modified = vim.bo[props.buf].modified and '[+] ' or ''

    local icon, hl = require('mini.icons').get('file', filename)
    local label = { ' ', modified, { icon, group = hl }, ' ', filename, ' ' }
    local severity = vim.diagnostic.severity
    for _, item in ipairs { { severity.ERROR, c.red }, { severity.WARN, c.yellow } } do
      local n = #vim.diagnostic.get(props.buf, { severity = item[1] })
      if n > 0 then
        table.insert(label, { '● ' .. n .. ' ', guifg = item[2] })
      end
    end
    return label
  end,
}
