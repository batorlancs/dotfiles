-- Debugging (nvim-dap + dap-ui). Configured for Go (delve).
-- dap/dap-ui/dap-go are set up on the first debug keypress.
vim.pack.add {
  'https://github.com/nvim-neotest/nvim-nio',
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/jay-babu/mason-nvim-dap.nvim',
  'https://github.com/rcarriga/nvim-dap-ui',
  'https://github.com/leoluz/nvim-dap-go',
  'https://github.com/mfussenegger/nvim-dap',
}

local configured = false

--- Returns `require 'dap'`, configuring dap on the first call.
local function get_dap()
  if configured then
    return require 'dap'
  end
  configured = true

  local dap = require 'dap'
  local dapui = require 'dapui'

  require('mason-nvim-dap').setup {
    automatic_installation = true,
    handlers = {},
    ensure_installed = { 'delve' },
  }

  dapui.setup {
    icons = { expanded = '▾', collapsed = '▸', current_frame = '*' },
    controls = {
      icons = {
        pause = '⏸',
        play = '▶',
        step_into = '⏎',
        step_over = '⏭',
        step_out = '⏮',
        step_back = 'b',
        run_last = '▶▶',
        terminate = '⏹',
        disconnect = '⏏',
      },
    },
  }

  dap.listeners.after.event_initialized['dapui_config'] = dapui.open
  dap.listeners.before.event_terminated['dapui_config'] = dapui.close
  dap.listeners.before.event_exited['dapui_config'] = dapui.close

  require('dap-go').setup {
    delve = { detached = true },
  }

  return dap
end

local map = vim.keymap.set
map('n', '<F5>', function()
  get_dap().continue()
end, { desc = 'Debug: Start/Continue' })
map('n', '<F1>', function()
  get_dap().step_into()
end, { desc = 'Debug: Step Into' })
map('n', '<F2>', function()
  get_dap().step_over()
end, { desc = 'Debug: Step Over' })
map('n', '<F3>', function()
  get_dap().step_out()
end, { desc = 'Debug: Step Out' })
map('n', '<F7>', function()
  get_dap()
  require('dapui').toggle()
end, { desc = 'Debug: See last session result.' })
map('n', '<leader>q', function()
  get_dap().toggle_breakpoint()
end, { desc = 'Debug: Toggle Breakpoint' })
map('n', '<leader>Q', function()
  vim.ui.input({ prompt = 'Breakpoint condition: ' }, function(condition)
    if condition then
      get_dap().set_breakpoint(condition)
    end
  end)
end, { desc = 'Debug: Set Breakpoint' })
