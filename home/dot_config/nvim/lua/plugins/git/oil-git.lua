-- oil-git.nvim: git status inside oil listings. Colours file and directory
-- names by their status and appends a symbol at the end of the line
-- (+ added, ~ modified, D deleted, ? untracked, -> renamed, ! conflict).
-- Loads itself on FileType oil; this only sets options and palette colours.
vim.pack.add { 'https://github.com/malewicz1337/oil-git.nvim' }

local c = require 'config.colors'

-- Throttle the plugin's `git status`. It repaints on every BufEnter, WinEnter,
-- BufWinEnter and OilEnter of an oil buffer, and each repaint spawns its own
-- `git status --ignored` unless one *finished* in the last 500 ms. The oil
-- float's preview hops between windows on every cursor move, so in a repo
-- where that command is slow (it walks .venv, node_modules, ...) holding j
-- piled up twenty git processes and pinned every core. Here: one run per
-- repository at a time, callers that arrive meanwhile share its result, and
-- the result is reused for STATUS_TTL_MS. The plugin's own invalidations
-- (file written, lazygit closed, gitsigns update, ...) still drop it at once.
local git = require 'oil-git.git'
local STATUS_TTL_MS = 3000
local fetch_status, invalidate_cache = git.get_status_async, git.invalidate_cache
local last ---@type { root: string, at: integer, status: table, trie: table? }?
local waiting = {} ---@type table<string, function[]> callbacks per running root
local generation = 0 -- bumped on invalidation, so a run started before it is not kept

git.invalidate_cache = function()
  last = nil
  generation = generation + 1
  invalidate_cache()
end

git.get_status_async = function(dir, callback)
  git.get_root_async(dir, function(root)
    if not root then
      return callback({}, nil, nil)
    end
    if last and last.root == root and vim.uv.now() - last.at < STATUS_TTL_MS then
      return callback(last.status, last.trie, root)
    end
    if waiting[root] then
      table.insert(waiting[root], callback)
      return
    end
    waiting[root] = { callback }
    local started_in = generation
    fetch_status(dir, function(status, trie, git_root)
      local callbacks = waiting[root]
      waiting[root] = nil
      if git_root and started_in == generation then
        last = { root = git_root, at = vim.uv.now(), status = status, trie = trie }
      end
      for _, cb in ipairs(callbacks) do
        cb(status, trie, git_root)
      end
    end)
  end)
end

-- Coming back to nvim usually means something changed outside it, so start
-- fresh. Defined before setup() so it runs ahead of the plugin's own
-- FocusGained repaint.
vim.api.nvim_create_autocmd('FocusGained', {
  group = vim.api.nvim_create_augroup('user-oil-git-throttle', { clear = true }),
  desc = 'Drop the cached git status when nvim regains focus',
  callback = function()
    git.invalidate_cache()
  end,
})

require('oil-git').setup {
  show_ignored_files = true,
  -- The plugin only defines these when the groups do not exist yet.
  highlights = {
    OilGitAdded = { fg = c.green },
    OilGitModifiedStaged = { fg = c.yellow },
    OilGitModifiedUnstaged = { fg = c.orange },
    OilGitRenamed = { fg = c.violet },
    OilGitCopied = { fg = c.violet },
    OilGitDeleted = { fg = c.red },
    OilGitConflict = { fg = c.red },
    OilGitUntracked = { fg = c.blue },
    OilGitIgnored = { fg = c.muted },
    OilGitBranch = { fg = c.blue },
  },
}

-- oil-git only ever paints the *current* buffer. When oil's float previews a
-- directory, that listing renders in the preview window while the cursor stays
-- in the oil window, so it never gets its statuses. oil announces every
-- finished render with `User OilEnter` and the buffer id; paint that buffer.
vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('user-oil-git-preview', { clear = true }),
  pattern = 'OilEnter',
  desc = 'Apply oil-git statuses to oil buffers rendered in the preview window',
  callback = function(args)
    local buf = args.data and args.data.buf
    if buf and buf ~= vim.api.nvim_get_current_buf() and vim.api.nvim_buf_is_valid(buf) then
      require('oil-git.highlights').apply(buf)
    end
  end,
})
