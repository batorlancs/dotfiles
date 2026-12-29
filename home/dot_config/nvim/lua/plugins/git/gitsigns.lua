-- Gitsigns: hunk operations + blame.
-- Note: signcolumn is disabled here because mini.diff (plugins/ui/mini.lua)
-- already shows changes, as coloured line numbers. Gitsigns is used purely for actions.

vim.pack.add { 'https://github.com/lewis6991/gitsigns.nvim' }

require('gitsigns').setup {
  signcolumn = false,
  numhl = false,
  linehl = false,
  current_line_blame = false,
  on_attach = function(bufnr)
    local gitsigns = require 'gitsigns'

    local function map(mode, l, r, opts)
      opts = opts or {}
      opts.buffer = bufnr
      vim.keymap.set(mode, l, r, opts)
    end

    -- Hunk navigation
    map('n', ']c', function()
      if vim.wo.diff then
        vim.cmd.normal { ']c', bang = true }
      else
        gitsigns.nav_hunk 'next'
      end
    end, { desc = 'Jump to next git [c]hange' })

    map('n', '[c', function()
      if vim.wo.diff then
        vim.cmd.normal { '[c', bang = true }
      else
        gitsigns.nav_hunk 'prev'
      end
    end, { desc = 'Jump to previous git [c]hange' })

    -- Hunk actions under <leader>gh*
    map('v', '<leader>ghs', function()
      gitsigns.stage_hunk { vim.fn.line '.', vim.fn.line 'v' }
    end, { desc = 'git [h]unk [s]tage' })
    map('v', '<leader>ghr', function()
      gitsigns.reset_hunk { vim.fn.line '.', vim.fn.line 'v' }
    end, { desc = 'git [h]unk [r]eset' })

    map('n', '<leader>ghs', gitsigns.stage_hunk, { desc = 'git [h]unk [s]tage' })
    map('n', '<leader>ghr', gitsigns.reset_hunk, { desc = 'git [h]unk [r]eset' })
    map('n', '<leader>ghS', gitsigns.stage_buffer, { desc = 'git [h]unk [S]tage buffer' })
    map('n', '<leader>ghR', gitsigns.reset_buffer, { desc = 'git [h]unk [R]eset buffer' })
    map('n', '<leader>ghp', gitsigns.preview_hunk, { desc = 'git [h]unk [p]review' })

    -- Blame
    map('n', '<leader>gB', gitsigns.blame_line, { desc = 'git [B]lame line' })

    -- Git toggles under <leader>gt*
    map('n', '<leader>gtb', gitsigns.toggle_current_line_blame, { desc = 'git [t]oggle inline [b]lame' })
    map('n', '<leader>gtD', gitsigns.preview_hunk_inline, { desc = 'git [t]oggle inline [D]eleted' })
  end,
}
