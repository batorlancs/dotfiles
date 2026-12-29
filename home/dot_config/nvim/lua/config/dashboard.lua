-- The start screen (`nvim` without a file), drawn by snacks.dashboard: the wave
-- above a menu for the repository nvim was started in (changed files and recent
-- files). Outside a repository the menu is recent files and projects.
-- plugins/ui/snacks.lua uses `opts`.
local M = {}

local WIDTH = 60
local MAX_CHANGED = 4
local MAX_RECENT = 5

local function apply_highlights()
  local c = require 'config.colors'
  local groups = {
    WaveFoam = { fg = c.text },
    WaveSpray = { fg = c.aqua },
    WaveCrest = { fg = c.blue },
    WaveDeep = { fg = c.violet },
    WaveBoat = { fg = c.orange },
    Project = { fg = c.text, bold = true },
    Branch = { fg = c.violet },
    Title = { fg = c.muted },
    Icon = { fg = c.muted },
    Desc = { fg = c.subtext },
    Dir = { fg = c.faint },
    File = { fg = c.text },
    Key = { fg = c.yellow },
    Added = { fg = c.green },
    Deleted = { fg = c.red },
  }
  for name, hl in pairs(groups) do
    vim.api.nvim_set_hl(0, 'SnacksDashboard' .. name, hl)
  end
end

-- [[ Repository ]]

--- What git says about the repository at `root`: branch, counts, and the changed
--- files that exist, last edited first.
local function read_git(root)
  local function git(...)
    return vim.system({ 'git', '--no-optional-locks', ... }, { cwd = root, text = true })
  end
  -- Started together; a repository too slow to answer only loses these lines.
  local jobs = {
    status = git('status', '--porcelain=v2', '--branch', '-z'),
    numstat = git('diff', '--numstat', '--no-renames', '-z', 'HEAD'),
  }
  local out = {}
  for name, job in pairs(jobs) do
    local result = job:wait(500)
    out[name] = result.code == 0 and result.stdout or ''
  end

  local lines = {}
  for added, deleted, path in out.numstat:gmatch '([%d-]+)\t([%d-]+)\t(%Z+)' do
    lines[path] = { added = tonumber(added) or 0, deleted = tonumber(deleted) or 0 }
  end

  local info = { files = {} }
  local staged, changed, untracked, ahead, behind = 0, 0, 0, 0, 0
  local function add(path)
    local stat = vim.uv.fs_stat(root .. '/' .. path)
    if stat then
      table.insert(info.files, { path = path, mtime = stat.mtime.sec, lines = lines[path] })
    end
  end

  local entries = vim.split(out.status, '\0', { plain = true, trimempty = true })
  local i = 1
  while i <= #entries do
    local entry = entries[i]
    local kind = entry:sub(1, 2)
    if kind == '# ' then
      info.branch = entry:match '^# branch%.head (.+)$' or info.branch
      local a, b = entry:match '^# branch%.ab %+(%d+) %-(%d+)$'
      if a then
        ahead, behind = tonumber(a), tonumber(b)
      end
    elseif kind == '? ' then
      untracked = untracked + 1
      add(entry:sub(3))
    else
      staged = staged + (entry:sub(3, 3) ~= '.' and 1 or 0)
      changed = changed + (entry:sub(4, 4) ~= '.' and 1 or 0)
      -- The path follows 8 fields (9 for a rename, 10 for a conflict).
      local fields = ({ ['1 '] = 8, ['2 '] = 9, ['u '] = 10 })[kind]
      add((entry:gsub('^' .. ('%S+ '):rep(fields), '')))
      if kind == '2 ' then
        i = i + 1 -- a rename's old path is an entry of its own
      end
    end
    i = i + 1
  end
  table.sort(info.files, function(a, b)
    return a.mtime > b.mtime
  end)

  -- The same short form as Rex's pickers.
  local counts = {}
  for _, p in ipairs { { '+', staged }, { '~', changed }, { '?', untracked }, { '↑', ahead }, { '↓', behind } } do
    if p[2] > 0 then
      table.insert(counts, p[1] .. p[2])
    end
  end
  info.counts = #counts > 0 and table.concat(counts, ' ') or 'clean'
  return info
end

-- [[ Menu ]]

local function title(text)
  return { text = { { text, hl = 'title' } } }
end

local blank = { text = '' }

--- A file row: icon, path relative to `root` (its start cut when too long), and
--- `suffix`, a list of { text, hl }. The key is the next free digit.
local function file_item(path, root, suffix)
  local name = vim.fn.fnamemodify(path, ':t')
  local shown = root and path:sub(#root + 2) or vim.fn.fnamemodify(path, ':~')
  if path:sub(-1) == '/' then -- an untracked directory
    name = vim.fn.fnamemodify(path, ':h:t') .. '/'
  end
  local dir = shown:sub(1, #shown - #name)
  local room = WIDTH - 10 - vim.api.nvim_strwidth(name)
  for _, part in ipairs(suffix or {}) do
    room = room - vim.api.nvim_strwidth(part[1])
  end
  local dir_width = vim.api.nvim_strwidth(dir)
  if dir_width > room then
    dir = room > 1 and '…' .. vim.fn.strcharpart(dir, dir_width - room + 1) or ''
  end
  local desc = { { dir, hl = 'dir' }, { name, hl = 'file' } }
  vim.list_extend(desc, suffix or {})
  return {
    icon = Snacks.dashboard.icon(path, path:sub(-1) == '/' and 'directory' or 'file'),
    desc = desc,
    indent = 2,
    autokey = true,
    action = function()
      vim.cmd.edit(vim.fn.fnameescape(path))
    end,
  }
end

local function recent_items(root, skip)
  local items = {}
  local filter = root and { [root] = true, [root .. '/.git'] = false } or nil
  for file in Snacks.dashboard.oldfiles { filter = filter } do
    if #items >= MAX_RECENT then
      break
    end
    if not skip[file] then
      table.insert(items, file_item(file, root))
    end
  end
  return items
end

local function repo_menu(root)
  local git = read_git(root)
  -- A worktree lives in <repo>.worktrees/<branch>: name the repository.
  local name = root:match '([^/]+)%.worktrees/' or vim.fs.basename(root)
  local menu = {
    {
      text = {
        { name, hl = 'SnacksDashboardProject' },
        { '  ' .. (git.branch or ''), hl = 'SnacksDashboardBranch' },
        { '  ' .. git.counts, hl = 'title' },
      },
    },
  }

  local shown = {}
  if #git.files > 0 then
    table.insert(menu, blank)
    table.insert(menu, title 'Changed')
    for i = 1, math.min(MAX_CHANGED, #git.files) do
      local file = git.files[i]
      local path = root .. '/' .. file.path
      local suffix = {}
      if not file.lines then
        suffix = { { '  new', hl = 'SnacksDashboardAdded' } }
      else
        if file.lines.added > 0 then
          table.insert(suffix, { '  +' .. file.lines.added, hl = 'SnacksDashboardAdded' })
        end
        if file.lines.deleted > 0 then
          table.insert(suffix, { '  -' .. file.lines.deleted, hl = 'SnacksDashboardDeleted' })
        end
      end
      shown[path] = true
      table.insert(menu, file_item(path, root, suffix))
    end
  end

  local recent = recent_items(root, shown)
  if #recent > 0 then
    table.insert(menu, blank)
    table.insert(menu, title 'Recent')
    vim.list_extend(menu, recent)
  end

  return menu
end

local function home_menu()
  local menu = {
    { text = { { vim.fn.fnamemodify(vim.fn.getcwd(), ':~'), hl = 'SnacksDashboardProject' } } },
  }
  local recent = recent_items(nil, {})
  if #recent > 0 then
    table.insert(menu, blank)
    table.insert(menu, title 'Recent')
    vim.list_extend(menu, recent)
  end
  local projects = Snacks.dashboard.sections.projects { limit = 4 }
  if #projects > 0 then
    table.insert(menu, blank)
    table.insert(menu, title 'Projects')
    for _, project in ipairs(projects) do
      project.indent = 2
      table.insert(menu, project)
    end
  end
  return menu
end

-- [[ Layout ]]

local function art_item()
  local art = require 'config.dashboard_art'
  local text = {}
  for row, line in ipairs(art.rows) do
    if row > 1 then
      table.insert(text, { '\n' })
    end
    -- One text per run of cells with the same colour.
    local from = 1
    local colours = line[2]
    while from <= #colours do
      local to = colours:find('[^' .. colours:sub(from, from) .. ']', from) or #colours + 1
      table.insert(text, { vim.fn.strcharpart(line[1], from - 1, to - from), hl = art.groups[colours:sub(from, from)] })
      from = to
    end
  end
  return { text = text }, #art.rows
end

--- The wave above the menu, however wide the window is, and left out when the
--- window is too narrow or too low for both. Runs again on every resize.
local function sections(self)
  local root = vim.fs.root(vim.fn.getcwd(), '.git')
  local menu = root and repo_menu(root) or home_menu()
  local size = self._size
  local art, art_height = art_item()
  if size.width >= WIDTH and size.height >= art_height + 2 + #menu then
    art.padding = 2
    table.insert(menu, 1, art)
  end
  return menu
end

M.opts = {
  enabled = true,
  width = WIDTH,
  sections = { sections },
}

vim.api.nvim_create_autocmd('ColorScheme', { callback = apply_highlights })
apply_highlights()

return M
