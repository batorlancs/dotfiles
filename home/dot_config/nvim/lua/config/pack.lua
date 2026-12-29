-- Plugin management with the built-in `vim.pack` (`:help vim.pack`).
--
-- Every file under lua/plugins/<category>/ is a plain Lua module that calls
-- `vim.pack.add()` for its plugin(s) and then configures them. This file
-- registers build hooks and then requires each plugin file in order.
--
-- Plugins live in stdpath('data')/site/pack/core/opt; revisions are pinned in
-- nvim-pack-lock.json (commit it). Update with `:PackUpdate` (review, `:w` to
-- apply, `:q` to discard).

local M = {}

-- [[ Build hooks ]]  (run after a plugin is installed or updated)
-- Must be registered before the first `vim.pack.add()` so that installs
-- triggered from the lockfile also run them.
local builds = {
  ['nvim-treesitter'] = function(ev)
    if ev.data.kind == 'update' then
      if not ev.data.active then
        vim.cmd.packadd 'nvim-treesitter'
      end
      vim.cmd 'TSUpdate'
    end
  end,
  LuaSnip = function(ev)
    if vim.fn.has 'win32' == 0 and vim.fn.executable 'make' == 1 then
      vim.system({ 'make', 'install_jsregexp' }, { cwd = ev.data.path })
    end
  end,
  ['markdown-preview.nvim'] = function(ev)
    local function check(what)
      return function(out)
        if out.code ~= 0 then
          vim.schedule(function()
            vim.notify(('markdown-preview.nvim: %s failed\n%s'):format(what, out.stderr), vim.log.levels.ERROR)
          end)
        end
      end
    end
    -- ~/package.json names pnpm as packageManager, so corepack's strict mode refuses yarn below ~
    vim.system({ 'yarn', 'install' }, { cwd = ev.data.path .. '/app', env = { COREPACK_ENABLE_STRICT = '0' } }, check 'yarn install')
    -- The plugin (unchanged since 2023) ships Mermaid 10.2.3, which rejects diagrams newer
    -- Mermaid, GitHub and GitLab draw (a → in an unquoted label). The page loads it from
    -- this one file and only calls initialize, parse and init, so a newer build drops in.
    local mermaid = '12.4.1'
    vim.system({
      'curl',
      '-sfL',
      '-o',
      ev.data.path .. '/app/_static/mermaid.min.js',
      ('https://cdn.jsdelivr.net/npm/mermaid@%s/dist/mermaid.min.js'):format(mermaid),
    }, {}, check('downloading Mermaid ' .. mermaid))
  end,
}

vim.api.nvim_create_autocmd('PackChanged', {
  desc = 'Run plugin build steps',
  callback = function(ev)
    local kind, build = ev.data.kind, builds[ev.data.spec.name]
    if build and (kind == 'install' or kind == 'update') then
      build(ev)
    end
  end,
})

-- [[ Commands ]]
vim.api.nvim_create_user_command('PackUpdate', function(opts)
  vim.pack.update(#opts.fargs > 0 and opts.fargs or nil)
end, { nargs = '*', desc = 'Update plugins (all, or the named ones)' })

vim.api.nvim_create_user_command('PackStatus', function()
  vim.pack.update(nil, { offline = true })
end, { desc = 'Show installed plugins (no download)' })

vim.api.nvim_create_user_command('PackClean', function()
  local inactive = vim
    .iter(vim.pack.get(nil, { info = false }))
    :filter(function(p)
      return not p.active
    end)
    :map(function(p)
      return p.spec.name
    end)
    :totable()
  if #inactive == 0 then
    return vim.notify('No unused plugins', vim.log.levels.INFO)
  end
  if vim.fn.confirm('Delete unused plugins?\n' .. table.concat(inactive, '\n'), '&Yes\n&No', 2) == 1 then
    vim.pack.del(inactive)
  end
end, { desc = 'Delete plugins that are no longer added' })

-- [[ Load plugin files ]]
-- Categories load in this order; files within a category alphabetically.
-- The colorscheme goes first so other plugins' highlight tweaks survive it.
local categories = { 'ui', 'editor', 'lsp', 'git', 'ai', 'lang' }

function M.load()
  require 'plugins.ui.themes'
  local root = vim.fn.stdpath 'config' .. '/lua/plugins/'
  for _, category in ipairs(categories) do
    local files = {}
    for name, kind in vim.fs.dir(root .. category) do
      if kind == 'file' and name:match '%.lua$' then
        table.insert(files, name:sub(1, -5))
      end
    end
    table.sort(files)
    for _, file in ipairs(files) do
      local ok, err = pcall(require, ('plugins.%s.%s'):format(category, file))
      if not ok then
        vim.notify(('plugins/%s/%s.lua: %s'):format(category, file, err), vim.log.levels.ERROR)
      end
    end
  end
end

return M
