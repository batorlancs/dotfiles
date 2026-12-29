-- Rex configuration. Reload with `rex config reload` (Rex does not watch it).

-- ctrl+h/j/k/l and alt+cmd+arrows move between panes (see nav.lua).
require('nav')

local terminal = 'com.superlogical.terminal'

-- cmd+g shows lazygit in a floating pane over the window, on the repository
-- of the focused pane (the directory its shell last reported). Each session
-- keeps one lazygit per repository running: cmd+g (or ctrl+q) inside it hides
-- it, the pane taken out of the window but still running, and cmd+g on that
-- repository again brings it back as it was left, in whichever tab of the
-- session it is pressed. q hides it too, through lazygit.yml next to this
-- file; Q quits lazygit and closes it for good. Rex's own cmd+g (Find Next)
-- gives way to this binding.
--
-- A lazygit pane is found by its label, `lazygit <repository>`. Hiding it or
-- quitting it focuses the pane it was last opened from, which Rex would not:
-- that pane is written to a file named after the lazygit pane, where the
-- shell around lazygit also finds it after q.
local lazygit_bounds = { 0.05, 0.05, 0.9, 0.9 }
local lazygit_origins = os.getenv('HOME') .. '/.cache/rex/lazygit'
rex.exec({ 'mkdir', '-p', lazygit_origins })

local function lazygit_origin_file(block_id)
  return lazygit_origins .. '/' .. block_id:gsub('^block:', '')
end

local function lazygit_set_origin(block_id, origin)
  local f = io.open(lazygit_origin_file(block_id), 'w')
  if f then
    f:write(origin)
    f:close()
  end
end

local function lazygit_label(block_id, session_id)
  local info = rex.call('session.describe_block', { session_id = session_id, block_id = block_id })
  return info and info.block and info.block.label
end

local function lazygit_hide(ctx)
  rex.call('session.detach_block', { session_id = ctx.session_id, block_id = ctx.block_id })
  local f = io.open(lazygit_origin_file(ctx.block_id))
  if f then
    local origin = f:read('*a')
    f:close()
    rex.call('session.focus_block', { session_id = ctx.session_id, block_id = origin })
  end
end

local function lazygit_root(origin)
  local pwd = origin and rex.block.call(terminal, 'pwd', { block_id = origin })
  -- pwd is a file://host/path URL; nil when the shell reported none.
  local cwd = pwd and pwd.pwd and pwd.pwd
    :gsub('^file://[^/]*', '')
    :gsub('%%(%x%x)', function(hex) return string.char(tonumber(hex, 16)) end)
  if not cwd then
    return nil
  end
  local git = rex.exec({ 'git', 'rev-parse', '--show-toplevel' }, { cwd = cwd })
  return git and git.ok and git.stdout:gsub('%s+$', '') or cwd
end

rex.action {
  name = 'lazygit_hide',
  title = 'Hide lazygit',
  description = 'Hide the focused lazygit popup, which keeps running (q in lazygit.yml)',
  run = function(ctx)
    local label = ctx.block_id and lazygit_label(ctx.block_id, ctx.session_id)
    if label and label:find('^lazygit ') then
      lazygit_hide(ctx)
    end
  end,
}

rex.action {
  name = 'lazygit_popup',
  title = 'lazygit',
  description = "Show or hide lazygit on the focused pane's repository in a floating pane",
  run = function(ctx)
    local origin, session = ctx.block_id, ctx.session_id
    local origin_label = origin and lazygit_label(origin, session)
    if origin_label and origin_label:find('^lazygit ') then
      return lazygit_hide(ctx)
    end

    local root = lazygit_root(origin)
    local label = 'lazygit ' .. (root or '')

    local here, window
    for _, b in ipairs((rex.call('session.list_blocks', { session_id = session }) or {}).blocks or {}) do
      if b.label == label then
        here = b
      elseif b.block_id == origin then
        window = b.window_id
      end
    end

    if here and origin then
      if here.placement ~= 'placed' or here.window_id ~= window then
        -- Hidden, or shown in another tab: float it over this one.
        if here.placement == 'placed' then
          rex.call('session.detach_block', { session_id = session, block_id = here.block_id })
        end
        rex.call('session.move_block', { session_id = session, block_id = here.block_id, anchor_block_id = origin })
        rex.call('session.float_block', { session_id = session, block_id = here.block_id, bounds = lazygit_bounds })
      end
      lazygit_set_origin(here.block_id, origin)
      rex.call('session.focus_block', { session_id = session, block_id = here.block_id })
      return
    end

    local created = rex.call('session.new_layer', {
      session_id = session,
      bounds = lazygit_bounds,
      layout = {
        block = {
          flavor = 'com.superlogical.terminal.shell',
          label = label,
          options = {
            command = {
              'sh', '-c',
              'LG_CONFIG_FILE="$HOME/Library/Application Support/lazygit/config.yml,$HOME/.config/rex/lazygit.yml" lazygit; '
                .. 'f="$0/${REX_BLOCK#block:}"; o=$(cat "$f" 2>/dev/null); rm -f "$f"; '
                .. '[ -n "$o" ] && exec rex focus "$o"',
              lazygit_origins,
            },
            cwd = root,
          },
        },
      },
      focus = true,
    })
    local block = created and created.block_ids and created.block_ids[1]
    if block and origin then
      lazygit_set_origin(block, origin)
    end
  end,
}

rex.bind('cmd+g', 'lazygit_popup')

-- ctrl+q hides a lazygit pane too; anywhere else the key goes to the program in the pane.
rex.bind('ctrl+q', function(ctx)
  local label = ctx.block_id and lazygit_label(ctx.block_id, ctx.session_id)
  if not (label and label:find('^lazygit ')) then
    return false
  end
  lazygit_hide(ctx)
  return true
end)

-- cmd+p projects, cmd+o this project's worktrees, cmd+i other sessions (see sessions.lua).
require('sessions')
