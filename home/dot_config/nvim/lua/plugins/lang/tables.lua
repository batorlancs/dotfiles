-- tables (no plugin): while markview renders a markdown buffer whose lines wrap, a table
-- too wide for the window is drawn as well, its cells wrapped to the window's width.
-- markview draws a table only when every row fits on one screen line, and leaves a wider
-- one as raw text: Neovim wraps a line by its raw text, concealed or not, so a longer row
-- keeps its screen lines however little of it is shown. Here that is what the table is
-- drawn on: each row's text is concealed and the row is painted over the screen lines it
-- already has (virtual text at a fixed window column, one per screen line); lines its
-- cells need beyond those are virtual lines below it. So the rows stay real lines:
-- scrolling and the cursor go through the table as through any text.
-- The look is markview's own for a table in a wrapped buffer: `|` and `-` in the
-- punctuation colour, a rounded border above and below.

local md = require 'markview.renderers.markdown'
local renderer = require 'markview.renderer'
local spec = require 'markview.spec'
local utils = require 'markview.utils'
local inline_ns = require('markview.renderers.markdown_inline').ns

local line_hl = '@punctuation.special.markdown'
local header_hl = '@markup.heading.markdown'
local styles = {
  emphasis = '@markup.italic.markdown_inline',
  strong_emphasis = '@markup.strong.markdown_inline',
  strikethrough = '@markup.strikethrough.markdown_inline',
}
local links = { inline_link = 'hyperlinks', full_reference_link = 'hyperlinks', collapsed_reference_link = 'hyperlinks', image = 'images' }
local nbsp = '\194\160' -- the padding of an inline code chip: not a place to break the line
local width = vim.api.nvim_strwidth

---@alias tables.Chunk { [1]: string, [2]: string|string[]|nil } virtual text and its highlight
---@alias tables.Token { parts?: tables.Chunk[], space?: string, hl?: string|string[], br?: true, width: integer } a word, the blank before one, or a <br>
---@alias tables.Line { chunks: tables.Chunk[], width: integer }
---@alias tables.Cell { tokens: tables.Token[], natural: integer, longest: integer } natural: its width on one line; longest: its widest word

---@param hls string[]
---@param hl string?
local function add(hls, hl)
  if not hl then
    return hls
  end
  local out = vim.list_slice(hls)
  out[#out + 1] = hl
  return out
end

--- A cell's markdown as the text markview shows for it: no markers, code on its chip,
--- a link as its icon and label.
---@param buf integer
---@param text string
---@param base string? highlight of the plain text
---@return tables.Chunk[] pieces "\n" is a <br>
local function inline(buf, text, base)
  local pieces = {}
  local function emit(s, hls)
    if s ~= '' then
      pieces[#pieces + 1] = { s, #hls > 1 and hls or hls[1] }
    end
  end
  local function walk(node, hls)
    local _, pos, _, stop = node:range()
    for child in node:iter_children() do
      local kind = child:type()
      local _, s, _, e = child:range()
      emit(text:sub(pos + 1, s), hls)
      pos = e
      local source = text:sub(s + 1, e)
      if kind == 'backslash_escape' then
        emit(source:sub(2), hls)
      elseif kind == 'code_span' then
        local fence = #source:match '^`+'
        local code = source:sub(fence + 1, -fence - 1):gsub('\\|', '|') -- a table unescapes \| in code too
        local inner = code:match '^ (.*) $'
        code = inner and inner:find '%S' and inner or code
        emit(nbsp .. code .. nbsp, add(hls, 'MarkviewInlineCode'))
      elseif styles[kind] then
        walk(child, add(hls, styles[kind]))
      elseif links[kind] then
        local label, target
        for part in child:iter_children() do
          local name = part:type()
          if name == 'link_text' or name == 'image_description' then
            label = part
          elseif name == 'link_destination' then
            target = part
          end
        end
        local url = target and vim.treesitter.get_node_text(target, text) or ''
        local config = utils.match(spec.get({ 'markdown_inline', links[kind] }, { fallback = {} }), url, { eval_args = { buf, {} } })
        local with = add(hls, config.hl)
        emit(config.icon or '', with)
        if label then
          walk(label, with)
        end
      elseif kind == 'uri_autolink' or kind == 'email_autolink' then
        emit(source:sub(2, -2), add(hls, 'MarkviewHyperlink'))
      elseif kind == 'html_tag' and source:lower():match '^<br%s*/?>$' then
        emit('\n', hls)
      elseif kind ~= 'emphasis_delimiter' then
        emit(source, hls)
      end
    end
    emit(text:sub(pos + 1, stop), hls)
  end
  walk(vim.treesitter.get_string_parser(text, 'markdown_inline'):parse()[1]:root(), { base })
  return pieces
end

local cells, cached = {}, 0 ---@type table<string, tables.Cell>, integer

--- A cell's text as words and the blanks between them, with what a layout needs to know.
---@param buf integer
---@param text string
---@param base string?
---@return tables.Cell
local function cell(buf, text, base)
  local key = (base or '') .. '\0' .. text
  if cells[key] then
    return cells[key]
  end
  local tokens, word = {}, nil ---@type tables.Token[], tables.Token?
  local natural, longest, line = 0, 0, 0
  for _, piece in ipairs(inline(buf, text, base)) do
    if piece[1] == '\n' then
      tokens[#tokens + 1], word, line = { br = true, width = 0 }, nil, 0
    else
      local pos = 1
      while pos <= #piece[1] do
        local s, e = piece[1]:find('^%s+', pos)
        if s then
          tokens[#tokens + 1], word = { space = piece[1]:sub(s, e), hl = piece[2], width = e - s + 1 }, nil
          line = line > 0 and line + e - s + 1 or 0
        else
          s, e = piece[1]:find('^%S+', pos)
          if not word then
            word = { parts = {}, width = 0 }
            tokens[#tokens + 1] = word
          end
          local part = piece[1]:sub(s, e)
          word.parts[#word.parts + 1] = { part, piece[2] }
          word.width = word.width + width(part)
          line = line + width(part)
          natural, longest = math.max(natural, line), math.max(longest, word.width)
        end
        pos = e + 1
      end
    end
  end
  if cached > 4000 then
    cells, cached = {}, 0
  end
  cells[key], cached = { tokens = tokens, natural = natural, longest = longest }, cached + 1
  return cells[key]
end

--- Break a cell into lines of at most `max` cells, at blanks; a word wider than that is cut.
--- A word is cut only when it starts its line, so no line is left empty by a cut.
---@param tokens tables.Token[]
---@param max integer
---@return tables.Line[]
local function wrap(tokens, max)
  local lines, chunks, used, gap = {}, {}, 0, nil ---@type tables.Line[], tables.Chunk[], integer, tables.Token?
  local function push(text, hl)
    local last = chunks[#chunks]
    if last and last[2] == hl then
      last[1] = last[1] .. text
    else
      chunks[#chunks + 1] = { text, hl }
    end
    used = used + width(text)
  end
  local function flush()
    lines[#lines + 1] = { chunks = chunks, width = used }
    chunks, used, gap = {}, 0, nil
  end
  for _, token in ipairs(tokens) do
    if token.br then
      flush()
    elseif token.space then
      gap = used > 0 and token or nil
    else
      if used > 0 and used + (gap and gap.width or 0) + token.width > max then
        flush()
      end
      if gap then
        push(gap.space, gap.hl)
        gap = nil
      end
      for _, part in ipairs(token.parts) do
        if token.width <= max then
          push(part[1], part[2])
        else
          local piece = ''
          for _, char in ipairs(vim.fn.split(part[1], [[\zs]])) do
            if used + width(piece) + width(char) > max and used + #piece > 0 then
              local head = piece:match '^.*[/%-_.,:=]' or piece -- after the last separator of a path or a name, if it has one
              push(head, part[2])
              flush()
              piece = piece:sub(#head + 1)
            end
            piece = piece .. char
          end
          push(piece, part[2])
        end
      end
    end
  end
  if #chunks > 0 or #lines == 0 then
    flush()
  end
  return lines
end

--- The columns' widths. Every column that fits keeps its text on one line. When they
--- don't all fit, each gets room for its widest word (at most an equal share of the
--- window) and the rest goes to the columns by how much more they would take.
---@param natural integer[]
---@param longest integer[]
---@param space integer cells for the text of all columns
---@return integer[]
local function column_widths(natural, longest, space)
  local fair = math.floor(space / #natural)
  local low, high, sum_low, sum_high = {}, {}, 0, 0
  for i = 1, #natural do
    high[i] = math.max(natural[i], 3)
    low[i] = math.min(high[i], math.max(3, math.min(longest[i], fair)))
    sum_low, sum_high = sum_low + low[i], sum_high + high[i]
  end
  if sum_high <= space then
    return high
  end
  local widths, left = {}, space
  for i = 1, #natural do
    widths[i] = low[i] + math.floor((high[i] - low[i]) * (space - sum_low) / (sum_high - sum_low))
    left = left - widths[i]
  end
  for i = 1, #natural do
    if left > 0 and widths[i] < high[i] then
      widths[i], left = widths[i] + 1, left - 1
    end
  end
  return widths
end

--- The byte column of some character on each screen line a buffer line takes in a
--- window: where virtual text for that screen line is anchored.
---@param win integer
---@param row integer
---@param text string
---@param first integer byte column the row's text starts at
---@return integer[]
local function screen_lines(win, row, text, first)
  local function height(vcol)
    local h = vim.api.nvim_win_text_height(win, { start_row = row, end_row = row, start_vcol = vcol and 0, end_vcol = vcol })
    return h.all - h.fill
  end
  local total, cols = height(), vim.fn.strdisplaywidth(text)
  if total == 1 then
    return { first }
  end
  local starts = { 0 }
  for line = 1, total - 1 do
    local low, high = starts[line] + 1, cols
    while low < high do -- the first virtual column that needs one more screen line
      local mid = math.floor((low + high) / 2)
      if height(mid) > line then
        high = mid
      else
        low = mid + 1
      end
    end
    starts[line + 1] = low - 1
  end
  local anchors = {}
  for line, start in ipairs(starts) do
    local middle = math.floor((start + (starts[line + 1] or cols)) / 2)
    anchors[line] = math.min(math.max(vim.fn.virtcol2col(win, row + 1, middle + 1) - 1, first), #text - 1)
  end
  return anchors
end

--- A table line's cells. markview's own parser gives none for a line without the outer pipes.
---@param text string
---@return string[]
local function split(text)
  text = vim.trim(text):gsub('\\|', '\0'):gsub('^|', ''):gsub('|$', '')
  local out = vim.split(text, '|', { plain = true })
  for i, part in ipairs(out) do
    out[i] = vim.trim(part:gsub('%z', '\\|'))
  end
  return out
end

---@param buf integer
---@param item markview.parsed.markdown.tables
local function draw(buf, item)
  local config = spec.get({ 'markdown', 'tables' }, { fallback = nil, eval_args = { buf, item } })
  local win = utils.buf_getwin(buf)
  if not config or not win or not vim.wo[win].wrap then
    return
  end
  local top = item.range.row_start
  local texts = vim.api.nvim_buf_get_lines(buf, top, top + 2 + #item.rows, false)
  local first = {} ---@type integer[] byte column each line's text starts at
  for i, text in ipairs(texts) do
    if text:sub(1, item.range.col_start):find '%S' then
      return -- in a block quote: its lines start with the quote's marker
    end
    first[i] = #text:match '^%s*'
  end

  local head = split(texts[1])
  local count = #head
  local aligns = {} ---@type table<integer, 'left'|'right'|'center'>
  for c, dashes in ipairs(split(texts[2])) do
    local left, right = dashes:sub(1, 1) == ':', dashes:sub(-1) == ':'
    aligns[c] = left and right and 'center' or left and 'left' or right and 'right' or nil
  end
  local indent = vim.fn.strdisplaywidth(texts[1]:sub(1, first[1]))
  local info = vim.fn.getwininfo(win)[1]
  local space = info.width - info.textoff - indent - (count + 1) - 2 * count
  if count == 0 or space < 3 * count then
    return
  end

  local rows = { {} } ---@type tables.Cell[][] the header, then the body's rows
  local natural, longest = {}, {}
  for c = 1, count do
    rows[1][c] = cell(buf, head[c], header_hl)
  end
  for r = 1, #item.rows do
    local body = split(texts[r + 2])
    rows[r + 1] = {}
    for c = 1, count do
      rows[r + 1][c] = cell(buf, body[c] or '')
    end
  end
  for c = 1, count do
    natural[c], longest[c] = 0, 0
    for _, row in ipairs(rows) do
      natural[c], longest[c] = math.max(natural[c], row[c].natural), math.max(longest[c], row[c].longest)
    end
  end
  local widths = column_widths(natural, longest, space)

  ---@param left string
  ---@param fill string
  ---@param right string
  ---@param cross string
  ---@return tables.Chunk[]
  local function rule(left, fill, right, cross)
    local out = {}
    for c = 1, count do
      local align, cells_wide = aligns[c], widths[c] + 2
      local dashes = fill:rep(cells_wide)
      if fill == '-' and align == 'left' then
        dashes = ':' .. fill:rep(cells_wide - 1)
      elseif fill == '-' and align == 'right' then
        dashes = fill:rep(cells_wide - 1) .. ':'
      elseif fill == '-' and align == 'center' then
        dashes = ':' .. fill:rep(cells_wide - 2) .. ':'
      end
      out[c] = dashes
    end
    return { { left .. table.concat(out, cross) .. right, line_hl } }
  end

  --- One screen line of a row: the given line of each cell, or blank cells.
  ---@param lines? tables.Line[][] the cells' lines
  ---@param n? integer
  ---@return tables.Chunk[]
  local function row_line(lines, n)
    local out = {}
    for c = 1, count do
      local line = lines and lines[c][n]
      local pad = widths[c] - (line and line.width or 0)
      local before = aligns[c] == 'right' and pad or aligns[c] == 'center' and math.floor(pad / 2) or 0
      out[#out + 1] = { '|', line_hl }
      out[#out + 1] = { (' '):rep(before + 1) }
      vim.list_extend(out, line and line.chunks or {})
      out[#out + 1] = { (' '):rep(pad - before + 1) }
    end
    out[#out + 1] = { '|', line_hl }
    return out
  end

  -- what each buffer line of the table shows, a list of screen lines, and how many of them its cells fill
  local drawn, heights = { [2] = { rule('|', '-', '|', '|') } }, { [2] = 1 } ---@type tables.Chunk[][][], integer[]
  for r, row in ipairs(rows) do
    local at, lines = r == 1 and 1 or r + 1, {}
    heights[at] = 1
    for c = 1, count do
      lines[c] = wrap(row[c].tokens, widths[c])
      heights[at] = math.max(heights[at], #lines[c])
    end
    drawn[at] = {}
    for n = 1, heights[at] do
      drawn[at][n] = row_line(lines, n)
    end
  end

  vim.api.nvim_buf_clear_namespace(buf, inline_ns, top, top + #texts) -- markview's code padding and link icons would widen the rows
  local margin = indent > 0 and { (' '):rep(indent) } or nil
  ---@param line tables.Chunk[]
  local function virtual(line)
    return margin and vim.list_extend({ margin }, line) or line
  end
  ---@param row integer
  local function free(row)
    local text = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
    return text and not text:find '%S' and #vim.api.nvim_buf_get_extmarks(buf, md.ns, { row, 0 }, { row, -1 }, { limit = 1 }) == 0
  end
  local parts = config.parts
  local border_top = rule(parts.top[1], parts.top[2], parts.top[3], parts.top[4])
  local border_bottom = rule(parts.bottom[1], parts.bottom[2], parts.bottom[3], parts.bottom[4])
  ---@param row integer
  ---@param col integer
  ---@param opts vim.api.keyset.set_extmark
  local function mark(row, col, opts)
    opts.undo_restore, opts.invalidate = false, true
    vim.api.nvim_buf_set_extmark(buf, md.ns, row, col, opts)
  end

  -- the borders go on the blank line above and below, as markview's do; without one, on a line of their own
  if top > 0 and free(top - 1) then
    mark(top - 1, 0, { virt_text = border_top, virt_text_win_col = indent })
  else
    mark(top, 0, { virt_lines = { virtual(border_top) }, virt_lines_above = true })
  end
  local below = free(top + #texts)
  if below then
    mark(top + #texts, 0, { virt_text = border_bottom, virt_text_win_col = indent })
  end

  for i, text in ipairs(texts) do
    local row = top + i - 1
    mark(row, first[i], { end_col = #text, conceal = '' })
    local anchors = screen_lines(win, row, text, first[i])
    local lines = drawn[i]
    -- a row of several lines stands apart from the next one, unless its screen lines already leave a blank one
    local tall = i > 2 and i < #texts and (heights[i] > 1 or heights[i + 1] > 1)
    for _ = #lines + 1, math.max(#anchors, tall and #lines + 1 or 0) do
      lines[#lines + 1] = row_line()
    end
    for n, col in ipairs(anchors) do
      mark(row, col, { virt_text = lines[n], virt_text_win_col = indent })
    end
    local more = {}
    for n = #anchors + 1, #lines do
      more[#more + 1] = virtual(lines[n])
    end
    if i == #texts and not below then
      more[#more + 1] = virtual(border_bottom)
    end
    if #more > 0 then
      mark(row, 0, { virt_lines = more })
    end
  end
end

-- markview's table renderer says nothing when it leaves a table alone, so a table it set
-- no marks for is one to draw here, once markview is done with the whole buffer.
local pending = {} ---@type table<integer, table[]>

local table_renderer = md.table
md.table = function(buf, item)
  local range = item.range
  local function marks()
    return #vim.api.nvim_buf_get_extmarks(buf, md.ns, { range.row_start, 0 }, { range.row_start + 1 + #item.rows, -1 }, {})
  end
  local before = marks()
  table_renderer(buf, item)
  if pending[buf] and marks() == before then
    table.insert(pending[buf], item)
  end
end

--- What a table's layout depends on in a window: the width of its text, and wrapping.
---@param win integer
local function layout(win)
  local info = vim.fn.getwininfo(win)[1]
  return ('%d %s'):format(info.width - info.textoff, vim.wo[win].wrap)
end

local drawn_for = {} ---@type table<integer, string> the layout each buffer was last rendered for

local render = renderer.render
renderer.render = function(buf, content)
  pending[buf] = {}
  render(buf, content)
  local items = pending[buf]
  pending[buf] = nil
  for _, item in ipairs(items) do
    draw(buf, item)
  end
  local win = utils.buf_getwin(buf)
  drawn_for[buf] = win and layout(win) or nil
end

-- markview renders again only when the text or the mode changes. A table is laid out for
-- its window, so render again too when that window's width or wrapping changes (a resize,
-- <leader>mw, the line numbers going away) or the buffer is looked at in another window.
local check = Snacks.util.debounce(function()
  local actions = require 'markview.actions'
  for buf, was in pairs(drawn_for) do
    local state = vim.api.nvim_buf_is_valid(buf) and require('markview.state').get_buffer_state(buf, false)
    local win = state and utils.buf_getwin(buf)
    if not state then
      drawn_for[buf] = nil
    elseif win and state.enable and layout(win) ~= was and actions.in_preview_mode() then
      actions.render(buf)
    end
  end
end, { ms = 50 })

local group = vim.api.nvim_create_augroup('tables', { clear = true })
vim.api.nvim_create_autocmd({ 'WinResized', 'WinEnter', 'BufWinEnter' }, {
  group = group,
  callback = function()
    check()
  end,
})
vim.api.nvim_create_autocmd('OptionSet', {
  group = group,
  pattern = { 'wrap', 'number', 'relativenumber' },
  callback = function()
    check()
  end,
})
