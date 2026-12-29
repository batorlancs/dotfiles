-- LSP: servers, buffer-local LSP keymaps (gr*, <leader>xh), diagnostics config.
-- Goto/reference pickers (gd, gr, gI, ...) live in plugins/ui/snacks.lua; K hover in pretty-hover.lua.
vim.pack.add {
  -- Automatically install LSPs and related tools to stdpath for Neovim
  'https://github.com/mason-org/mason.nvim',
  'https://github.com/mason-org/mason-lspconfig.nvim',
  'https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim',
  -- Useful status updates for LSP
  'https://github.com/j-hui/fidget.nvim',
  -- Allows extra capabilities provided by blink.cmp (plugins/lsp/blink-cmp.lua)
  { src = 'https://github.com/saghen/blink.cmp', version = vim.version.range '1' },
  'https://github.com/neovim/nvim-lspconfig',
}

-- Mason must be set up before its dependents (mason-lspconfig, mason-nvim-dap).
require('mason').setup()
require('fidget').setup { notification = { window = { winblend = 20 } } }

--  This function gets run when an LSP attaches to a particular buffer.
--    That is to say, every time a new file is opened that is associated with
--    an lsp (for example, opening `main.rs` is associated with `rust_analyzer`) this
--    function will be executed to configure the current buffer
vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
  callback = function(event)
    local map = function(keys, func, desc, mode)
      mode = mode or 'n'
      vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
    end

    map('grn', vim.lsp.buf.rename, '[R]e[n]ame')
    map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })
    map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

    local client = vim.lsp.get_client_by_id(event.data.client_id)

    -- Keep syntax highlighting calmer by disabling LSP semantic tokens.
    -- Diagnostics still report unused variables/args and other issues.
    if client then
      client.server_capabilities.semanticTokensProvider = nil
    end

    -- Highlight references of the word under the cursor on CursorHold.
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
      local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
      vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })

      vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
        buffer = event.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })

      vim.api.nvim_create_autocmd('LspDetach', {
        group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
        callback = function(event2)
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buffer = event2.buf }
        end,
      })
    end

    -- Toggle inlay hints
    if client and client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
      map('<leader>xh', function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
      end, 'Toggle Inlay [H]ints')
    end
  end,
})

-- Diagnostic Config
vim.diagnostic.config {
  severity_sort = true,
  float = false,
  virtual_text = false,
  underline = true,
  signs = {
    -- No sign text, so no gutter: the line number takes the severity's colour (numhl).
    text = {
      [vim.diagnostic.severity.ERROR] = '',
      [vim.diagnostic.severity.WARN] = '',
      [vim.diagnostic.severity.INFO] = '',
      [vim.diagnostic.severity.HINT] = '',
    },
    numhl = {
      [vim.diagnostic.severity.ERROR] = 'DiagnosticError',
      [vim.diagnostic.severity.WARN] = 'DiagnosticWarn',
      [vim.diagnostic.severity.INFO] = 'DiagnosticInfo',
      [vim.diagnostic.severity.HINT] = 'DiagnosticHint',
    },
  },
}

-- Diagnostic undercurl highlights (DiagnosticUnderline*) are defined with the
-- other UI groups in plugins/ui/themes.lua, from config/colors.lua.

-- LSP servers and clients are able to communicate to each other what features they support.
local capabilities = require('blink.cmp').get_lsp_capabilities()

-- Enable the following language servers
local servers = {
  ty = {},
  rust_analyzer = {},
  ts_ls = {},
  lua_ls = {
    settings = {
      Lua = {
        completion = {
          callSnippet = 'Replace',
        },
      },
    },
  },
}

-- Ensure the servers and tools above are installed
local ensure_installed = vim.tbl_keys(servers or {})
vim.list_extend(ensure_installed, {
  'stylua', -- Used to format Lua code
  'just-lsp',
})
require('mason-tool-installer').setup { ensure_installed = ensure_installed }

require('mason-lspconfig').setup {
  ensure_installed = {},
  automatic_installation = false,
  handlers = {
    function(server_name)
      local server = servers[server_name] or {}
      server.capabilities = vim.tbl_deep_extend('force', {}, capabilities, server.capabilities or {})
      require('lspconfig')[server_name].setup(server)
    end,
  },
}

vim.lsp.config('just', {
  init_options = {
    rules = {
      ['missing-dependencies'] = 'off',
    },
  },
})

vim.lsp.enable 'just'
