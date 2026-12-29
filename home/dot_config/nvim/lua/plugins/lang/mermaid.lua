-- mermaid (no plugin): while markview renders a markdown buffer, each ```mermaid block is
-- only its diagram, drawn by mmdc (brew's mermaid-cli) and placed with snacks.image.
-- The cursor on a block shows its code; leaving it draws the new version.
-- Size follows the diagram's length: a few lines stay small, a long one gets the window's width.
-- The colours are the palette's greys (the browser preview has its own, in markdown-preview.lua).

local ns = vim.api.nvim_create_namespace 'mermaid'
local cache = vim.fn.stdpath 'cache' .. '/mermaid'
local scale = 3 -- render this many times mermaid's size: snacks scales images down, never up
-- Mermaid's `base` theme in the palette's greys, no accents.
local c = require 'config.colors'
local config = vim.json.encode {
  theme = 'base',
  themeVariables = {
    darkMode = true,
    fontFamily = '-apple-system, BlinkMacSystemFont, "Helvetica Neue", sans-serif',
    background = c.bg1,
    primaryColor = c.bg_popup, -- nodes
    primaryTextColor = c.text,
    primaryBorderColor = c.bg4,
    secondaryColor = c.bg2,
    tertiaryColor = c.bg1,
    lineColor = c.muted,
    textColor = c.text,
    clusterBkg = c.bg1,
    clusterBorder = c.bg3,
    edgeLabelBackground = c.bg2,
    noteBkgColor = c.bg2,
    noteTextColor = c.text,
    noteBorderColor = c.bg4,
    actorBorder = c.bg4,
    actorLineColor = c.muted,
    signalColor = c.subtext,
    -- flat nodes: Mermaid 12 gives them a drop shadow and gradients by default
    dropShadow = 'none',
    useGradient = false,
  },
}
local config_file = cache .. '/config.json'

vim.fn.mkdir(cache, 'p')
vim.fn.writefile({ config }, config_file)

-- Every edit of a diagram draws a new file: forget the ones not drawn for 30 days.
vim.defer_fn(function()
  local old = os.time() - 30 * 24 * 3600
  for name in vim.fs.dir(cache) do
    local path = cache .. '/' .. name
    local stat = name:match '%.png$' and vim.uv.fs_stat(path)
    if stat and stat.mtime.sec < old then
      os.remove(path)
    end
  end
end, 5000)

---@class mermaid.Block
---@field first integer 0-indexed row of the opening fence
---@field last integer 0-indexed row of the closing fence
---@field code string

---@class mermaid.Item
---@field mark integer
---@field placement snacks.image.Placement

local state = {} ---@type table<integer, {items: table<string, mermaid.Item>, blocks: mermaid.Block[], open?: integer, update: fun()}>
local rendering = {} ---@type table<string, true> hashes mmdc is drawing
local failed = {} ---@type table<string, true> hashes mmdc could not draw

local query = vim.treesitter.query.parse(
  'markdown',
  [[
  (fenced_code_block
    (info_string (language) @lang)
    (code_fence_content) @code) @block
]]
)

---@param buf integer
---@return mermaid.Block[]
local function find_blocks(buf)
  local ok, parser = pcall(vim.treesitter.get_parser, buf, 'markdown')
  if not ok or not parser then
    return {}
  end
  local blocks = {}
  for _, match in query:iter_matches(parser:parse()[1]:root(), buf) do
    local nodes = {}
    for id, captured in pairs(match) do
      nodes[query.captures[id]] = captured[#captured]
    end
    if vim.treesitter.get_node_text(nodes.lang, buf) == 'mermaid' then
      local first, _, last, last_col = nodes.block:range()
      last = last_col == 0 and last - 1 or last
      local fence = vim.api.nvim_buf_get_lines(buf, last, last + 1, false)[1] or ''
      if last > first and fence:match '^%s*[`~][`~][`~]' then -- closed blocks only
        blocks[#blocks + 1] = { first = first, last = last, code = vim.treesitter.get_node_text(nodes.code, buf) }
      end
    end
  end
  return blocks
end

---@param cursor integer 0-indexed row
---@param blocks mermaid.Block[]
local function block_at(cursor, blocks)
  for i, b in ipairs(blocks) do
    if cursor >= b.first and cursor <= b.last then
      return i
    end
  end
end

--- Cells the image may take: 30% of the text width for a two-line diagram, 5% more per
--- line, the whole width from 16 lines; at most 80% of the window's height.
---@param code string
---@param win integer
local function size(code, win)
  local _, lines = code:gsub('%S[^\n]*', '')
  local info = vim.fn.getwininfo(win)[1]
  local fraction = math.min(1, 0.3 + 0.05 * math.max(lines - 2, 0))
  return math.max(20, math.floor((info.width - info.textoff) * fraction)), math.floor(info.height * 0.8)
end

local refresh

---@param hash string
---@param code string
local function draw(hash, code)
  rendering[hash] = true
  local src = ('%s/%s.mmd'):format(cache, hash)
  vim.fn.writefile(vim.split(code, '\n'), src)
  local cmd = { 'mmdc', '-q', '-i', src, '-o', ('%s/%s.png'):format(cache, hash), '-c', config_file, '-b', 'transparent', '-s', tostring(scale) }
  local ok, err = pcall(vim.system, cmd, {}, function(out)
    vim.schedule(function()
      rendering[hash] = nil
      os.remove(src)
      if out.code ~= 0 then
        failed[hash] = true
        local msg = vim.trim((out.stderr or ''):gsub('\n%s+at .*', ''))
        vim.notify('Mermaid diagram not drawn:\n' .. msg, vim.log.levels.WARN, { title = 'mermaid' })
      end
      for buf in pairs(state) do
        refresh(buf)
      end
    end)
  end)
  if not ok then
    rendering[hash], failed[hash] = nil, true
    vim.notify('Mermaid needs mmdc (brew install mermaid-cli): ' .. err, vim.log.levels.WARN, { title = 'mermaid' })
  end
end

---@param buf integer
---@param item mermaid.Item
local function close(buf, item)
  item.placement:close()
  pcall(vim.api.nvim_buf_del_extmark, buf, ns, item.mark)
end

---@param buf integer
---@param b mermaid.Block
---@param file string
---@param width integer
---@param height integer
---@return mermaid.Item
local function place(buf, b, file, width, height)
  local mark = vim.api.nvim_buf_set_extmark(buf, ns, b.first, 0, { end_row = b.last, conceal_lines = '' })
  local fence = vim.api.nvim_buf_get_lines(buf, b.last, b.last + 1, false)[1]
  local placement = Snacks.image.placement.new(buf, file, {
    pos = { b.last + 1, 0 },
    range = { b.last + 1, 0, b.last + 1, #fence },
    inline = true,
    width = width,
    max_width = width,
    max_height = height,
    type = 'chart',
  })
  -- snacks lays the image's rows over the block's lines and below them, which shows
  -- through hidden lines. Take its rows (the cells in its SnacksImage<id> highlight)
  -- and give them all as virtual lines to the visible line next to the block.
  local line_count = vim.api.nvim_buf_line_count(buf)
  local row, above = b.last + 1, true
  if row >= line_count then
    row, above = math.max(b.first - 1, 0), b.first == 0
  end
  local render = placement._render
  placement._render = function(self, extmarks)
    local hl = 'SnacksImage' .. self.id
    local rows = {}
    for _, e in ipairs(extmarks) do
      for _, line in ipairs(vim.list_extend({ e.virt_text or {} }, e.virt_lines or {})) do
        for _, chunk in ipairs(line) do
          if chunk[2] == hl then
            rows[#rows + 1] = { chunk }
          end
        end
      end
    end
    if #rows == 0 then
      return render(self, extmarks) -- the mark snacks keeps while the image loads
    end
    return render(self, { { row = row, col = 0, virt_lines = rows, virt_lines_above = above } })
  end
  return { mark = mark, placement = placement }
end

---@param buf integer
function refresh(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    state[buf] = nil
    return
  end
  local s = state[buf]
  local wanted = {} ---@type table<string, {block: mermaid.Block, file: string, width: integer, height: integer}>
  local win = vim.fn.bufwinid(buf)
  local markview = require('markview.state').get_buffer_state(buf, false)
  s.blocks = {}
  if win ~= -1 and markview and markview.enable then
    s.blocks = find_blocks(buf)
    s.open = buf == vim.api.nvim_get_current_buf() and block_at(vim.fn.line '.' - 1, s.blocks) or nil
    for i, b in ipairs(s.blocks) do
      local hash = vim.fn.sha256(config .. b.code):sub(1, 16)
      local file = ('%s/%s.png'):format(cache, hash)
      if i ~= s.open and not failed[hash] and not rendering[hash] then
        if vim.uv.fs_stat(file) then
          local width, height = size(b.code, win)
          wanted[table.concat({ hash, b.first, b.last, width, height }, ':')] = { block = b, file = file, width = width, height = height }
        else
          draw(hash, b.code)
        end
      end
    end
  end
  for key, item in pairs(s.items) do
    if not wanted[key] then
      close(buf, item)
      s.items[key] = nil
    end
  end
  for key, w in pairs(wanted) do
    s.items[key] = s.items[key] or place(buf, w.block, w.file, w.width, w.height)
  end
end

local group = vim.api.nvim_create_augroup('mermaid', { clear = true })

---@param buf integer
local function attach(buf)
  if state[buf] then
    return refresh(buf)
  end
  local update = Snacks.util.debounce(function()
    if state[buf] then
      refresh(buf)
    end
  end, { ms = 300 })
  state[buf] = { items = {}, blocks = {}, update = update }
  vim.api.nvim_create_autocmd({ 'TextChanged', 'InsertLeave', 'BufWinEnter' }, { group = group, buffer = buf, callback = update })
  vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
    group = group,
    buffer = buf,
    callback = function()
      local s = state[buf]
      if s and block_at(vim.fn.line '.' - 1, s.blocks) ~= s.open then
        refresh(buf) -- the cursor went into a block or out of one
      end
    end,
  })
  vim.api.nvim_create_autocmd('BufWipeout', {
    group = group,
    buffer = buf,
    callback = function()
      for _, item in pairs(state[buf].items) do
        item.placement:close()
      end
      state[buf] = nil
    end,
  })
  refresh(buf)
end

vim.api.nvim_create_autocmd('User', {
  group = group,
  pattern = { 'MarkviewEnable', 'MarkviewDisable' },
  callback = function(event)
    vim.schedule(function()
      attach(event.data.buffer)
    end)
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = 'markdown',
  callback = function(event)
    vim.schedule(function()
      attach(event.buf)
    end)
  end,
})

vim.api.nvim_create_autocmd('WinResized', {
  group = group,
  callback = function()
    for _, s in pairs(state) do
      s.update() -- the size depends on the window's width and height
    end
  end,
})

-- markview draws nothing for a mermaid block (no box, no language label) while it
-- renders the buffer: the diagram stands alone, and the cursor on it shows plain code.
local markdown = require 'markview.renderers.markdown'
local code_block = markdown.code_block
markdown.code_block = function(buffer, item)
  if item.language ~= 'mermaid' then
    return code_block(buffer, item)
  end
end
