-- Helper functions used by keymaps (lua/config/keymaps.lua).
local M = {}

--- Delete the current file from disk and wipe its buffer (asks first).
function M.delete_file()
  local file = vim.fn.expand '%:p'
  if file == '' then
    vim.notify('No file to delete', vim.log.levels.ERROR)
    return
  end

  local confirm = vim.fn.confirm('Delete "' .. file .. '"?', '&Yes\n&No', 2)
  if confirm ~= 1 then
    return
  end

  local ok, err = pcall(os.remove, file)
  if not ok then
    vim.notify('Failed to delete: ' .. err, vim.log.levels.ERROR)
    return
  end

  vim.cmd 'bd!'
  vim.notify('Deleted ' .. vim.fn.fnamemodify(file, ':t'), vim.log.levels.INFO)
end

--- Rename the current file (prompts for the new path).
function M.rename_file()
  local old_path = vim.fn.expand '%:p'

  vim.ui.input({
    prompt = 'Rename to: ',
    default = old_path,
    completion = 'file',
  }, function(new_path)
    if not new_path or new_path == '' or new_path == old_path then
      return
    end

    if vim.uv.fs_stat(new_path) then
      vim.notify('File already exists!', vim.log.levels.ERROR)
      return
    end

    local ok, err = os.rename(old_path, new_path)
    if not ok then
      vim.notify('Rename failed: ' .. err, vim.log.levels.ERROR)
      return
    end

    vim.api.nvim_buf_set_name(0, new_path)
    vim.cmd 'edit'

    vim.notify('Renamed → ' .. vim.fn.fnamemodify(new_path, ':t'), vim.log.levels.INFO)
  end)
end

local function with_lines(path, first_line, last_line)
  if first_line and last_line then
    first_line, last_line = math.min(first_line, last_line), math.max(first_line, last_line)
    path = string.format('%s:%d-%d', path, first_line, last_line)
  end
  return path
end

local function copy(text, label)
  vim.fn.setreg('+', text)
  vim.fn.setreg('"', text)
  vim.notify('Copied ' .. label .. ': ' .. text, vim.log.levels.INFO)
end

--- Copy `@<path relative to git root>[:start-end]` (for AI prompts).
function M.copy_git_path(first_line, last_line)
  local file = vim.api.nvim_buf_get_name(0)
  if file == '' then
    vim.notify('No file path to copy', vim.log.levels.ERROR)
    return
  end

  local file_dir = vim.fn.fnamemodify(file, ':p:h')
  local prefix = vim.fn.systemlist { 'git', '-C', file_dir, 'rev-parse', '--show-prefix' }
  if vim.v.shell_error ~= 0 then
    vim.notify('Current file is not in a git repository', vim.log.levels.ERROR)
    return
  end

  local git_path = '@' .. (prefix[1] or '') .. vim.fn.fnamemodify(file, ':t')
  copy(with_lines(git_path, first_line, last_line), 'git path')
end

--- Copy `@<path relative to cwd>[:start-end]` (for AI prompts).
function M.copy_path(first_line, last_line)
  local file = vim.api.nvim_buf_get_name(0)
  if file == '' then
    vim.notify('No file path to copy', vim.log.levels.ERROR)
    return
  end

  copy(with_lines('@' .. vim.fn.fnamemodify(file, ':.'), first_line, last_line), 'path')
end

--- Toggle maximizing the current window (restores the previous layout).
function M.toggle_zoom()
  if vim.t.window_zoom_restore then
    pcall(vim.cmd, vim.t.window_zoom_restore)
    vim.t.window_zoom_restore = nil
  else
    vim.t.window_zoom_restore = vim.fn.winrestcmd()
    vim.cmd 'wincmd |'
    vim.cmd 'wincmd _'
  end
end

--- Returns a function that feeds `keys` with lazyredraw on (no flicker).
function M.lazy_feed(keys)
  keys = vim.api.nvim_replace_termcodes(keys, true, false, true)
  return function()
    local old = vim.o.lazyredraw
    vim.o.lazyredraw = true
    vim.api.nvim_feedkeys(keys, 'nx', false)
    vim.o.lazyredraw = old
  end
end

--- Open the markdown code block under the cursor in a float without wrap, so its long
--- lines scroll sideways (zl/zh, the trackpad) while the buffer keeps wrapping its prose.
--- The float has the block's filetype; edits go back into the block when it closes
--- (q, :q, or moving to another window).
function M.code_block_float()
  local node = vim.treesitter.get_node { ignore_injections = true }
  while node and node:type() ~= 'fenced_code_block' do
    node = node:parent()
  end
  if not node then
    vim.notify('No code block under the cursor', vim.log.levels.WARN)
    return
  end

  local src = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local row, col, end_row, end_col = node:range()
  local last = end_col == 0 and end_row - 1 or end_row
  -- the code is between the fences; a block left open runs to the end of the node
  local stop = (last > row and vim.fn.getline(last + 1):match '^%s*>?%s*[`~][`~][`~]') and last or last + 1
  -- a block in a list or a quote has that indent or "> " before each line
  local prefix = vim.fn.getline(row + 1):sub(1, col)
  local original = vim.api.nvim_buf_get_lines(src, row + 1, stop, false)
  local lines = vim.tbl_map(function(line)
    return line:sub(col + 1)
  end, original)

  local lang = ''
  for child in node:iter_children() do
    if child:type() == 'info_string' then
      lang = vim.treesitter.get_node_text(child, src):match '^%S*'
    end
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].modifiable = vim.bo[src].modifiable
  vim.bo[buf].filetype = lang ~= '' and (vim.filetype.match { filename = 'block.' .. lang } or lang) or ''

  local width = 40
  for _, line in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(line) + 1)
  end
  width = math.min(width, vim.o.columns - 8)
  local height = math.min(math.max(#lines, 1), vim.o.lines - 6)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    row = math.floor((vim.o.lines - height) / 2) - 1,
    col = math.floor((vim.o.columns - width) / 2),
    width = width,
    height = height,
    border = 'rounded',
    title = lang ~= '' and (' ' .. lang .. ' ') or nil,
    title_pos = lang ~= '' and 'center' or nil,
    style = 'minimal',
  })
  vim.wo[win].wrap = false
  local cursor_row = math.min(math.max(cursor[1] - (row + 1), 1), math.max(#lines, 1))
  pcall(vim.api.nvim_win_set_cursor, win, { cursor_row, math.max(cursor[2] - col, 0) })

  vim.keymap.set('n', 'q', '<cmd>close<cr>', { buffer = buf, desc = 'Close the code block float' })
  vim.api.nvim_create_autocmd('WinLeave', {
    buffer = buf,
    once = true,
    callback = function()
      vim.schedule(function()
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_close(win, false)
        end
      end)
    end,
  })
  vim.api.nvim_create_autocmd('WinClosed', {
    pattern = tostring(win),
    once = true,
    callback = function()
      local edited = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
      if vim.deep_equal(edited, lines) or not vim.api.nvim_buf_is_valid(src) then
        return
      end
      if not vim.deep_equal(vim.api.nvim_buf_get_lines(src, row + 1, stop, false), original) then
        vim.notify('The code block changed meanwhile, the float edits were not put back', vim.log.levels.WARN)
        return
      end
      local quote = prefix:gsub('%s+$', '')
      vim.api.nvim_buf_set_lines(
        src,
        row + 1,
        stop,
        false,
        vim.tbl_map(function(line)
          return line == '' and quote or prefix .. line
        end, edited)
      )
    end,
  })
end

--- The buffer's lines with each paragraph on one line. glow keeps the line breaks of a
--- paragraph and wraps on top of them, so text wrapped by hand comes out ragged.
local function unwrapped_paragraphs(buf)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local parser = vim.treesitter.get_parser(buf, 'markdown', { error = false })
  if not parser then
    return lines
  end
  -- row (0-based) of a paragraph's second and later lines -> the column its text starts at
  local starts = {}
  local query = vim.treesitter.query.parse('markdown', '(paragraph (inline) @inline)')
  for _, node in query:iter_captures(parser:parse()[1]:root(), buf) do
    local first, _, last = node:range()
    for row = first + 1, last do
      starts[row] = 0
    end
    -- in a list or a quote the line begins with the indent or "> "
    for child in node:iter_children() do
      if child:type() == 'block_continuation' then
        local row, _, _, col = child:range()
        starts[row] = col
      end
    end
  end

  local out = {}
  for i, line in ipairs(lines) do
    local start = starts[i - 1]
    -- two spaces or a backslash at the end of a line is a line break that is meant
    if start and not (out[#out]:match '  $' or out[#out]:match '\\$') then
      out[#out] = out[#out]:gsub('%s+$', '') .. ' ' .. line:sub(start + 1):gsub('^%s+', '')
    else
      out[#out + 1] = line
    end
  end
  return out
end

--- Show the current markdown buffer drawn by glow, in this window in place of the
--- buffer. The buffer's text goes to glow (unsaved changes included), wrapped to the
--- window's width, and its output is put in a terminal buffer, which draws the colours.
--- q or <leader>mg there goes back to the file.
function M.glow_view()
  if vim.fn.executable 'glow' == 0 then
    vim.notify('glow is not installed', vim.log.levels.ERROR)
    return
  end

  local src = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()
  local style = vim.fn.stdpath 'config' .. '/glow/style.json'
  local drawn = vim
    .system({
      'glow',
      '-s',
      vim.uv.fs_stat(style) and style or 'dark',
      '-w',
      tostring(math.min(vim.api.nvim_win_get_width(win), 100)),
      '-',
    }, { stdin = unwrapped_paragraphs(src), text = true })
    :wait()
  if drawn.code ~= 0 then
    vim.notify('glow: ' .. vim.trim(drawn.stderr), vim.log.levels.ERROR)
    return
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = 'wipe'
  -- in the window first: the terminal takes its size from the window that shows it
  vim.api.nvim_win_set_buf(win, buf)
  for option, value in pairs { number = false, relativenumber = false, signcolumn = 'no', wrap = false } do
    vim.wo[win][0][option] = value
  end
  local term = vim.api.nvim_open_term(buf, {})
  vim.bo[buf].scrollback = 100000
  -- without the empty lines glow puts around the document
  vim.api.nvim_chan_send(term, (drawn.stdout:gsub('^%s*\n', ''):gsub('%s+$', ''):gsub('\n', '\r\n')))
  -- a name for the statusline; taken already when another window shows the same file
  pcall(vim.api.nvim_buf_set_name, buf, 'glow://' .. vim.fn.fnamemodify(vim.api.nvim_buf_get_name(src), ':~:.'))
  -- the terminal follows its output to the last line: back to the first once it is drawn
  vim.defer_fn(function()
    if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_buf(win) == buf then
      vim.api.nvim_win_set_cursor(win, { 1, 0 })
    end
  end, 50)

  local function back()
    if vim.api.nvim_buf_is_valid(src) then
      vim.api.nvim_win_set_buf(0, src)
    else
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end
  vim.keymap.set('n', 'q', back, { buffer = buf, desc = 'Back to the markdown file' })
  vim.keymap.set('n', '<leader>mg', back, { buffer = buf, desc = '[M]arkdown [G]low: back to the file' })
end

return M
