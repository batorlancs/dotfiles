-- Pane navigation, required from init.lua. It is also the whole config of the
-- Rex server on turul: a session there is run by that server, which reads only
-- its own ~/.config/rex/init.lua, so without this file there the keys reach
-- the shell (alt+cmd+left shows up as 1D). Copy it after a change (see docs/rex.md):
--   scp ~/.config/rex/nav.lua <turul>:.config/rex/init.lua

-- ctrl+h/j/k/l and alt+cmd+arrows move between panes, shared with nvim's
-- splits. If the focused pane runs a program that takes the key, it is handed
-- on to it, and nvim moves between its own splits, asking Rex to move focus
-- only at an edge (see nvim/lua/config/nav.lua). Otherwise Rex moves the pane
-- focus itself. Tabs are left alone.
local terminal = 'com.superlogical.terminal'

-- Programs that get ctrl+h/j/k/l.
local ctrl_passthrough = {
  nvim = true,
  vim = true,
  view = true,
  vimdiff = true,
  nvimdiff = true,
  lvim = true,
  fzf = true,
}

-- Only nvim maps alt+cmd+arrows (<M-D-Left> and so on, in pane-nav.lua). The
-- others would read them as alt+arrow, so there Rex moves the focus.
local arrow_passthrough = { nvim = true, nvimdiff = true }

local function bind_focus(key, direction, passthrough)
  rex.bind(key, function(ctx)
    local process = rex.block.call(terminal, 'process', { block_id = ctx.block_id })
    if process and process.foreground and passthrough[process.foreground.name] then
      return false
    end
    rex.call('session.focus_direction', { session_id = ctx.session_id, direction = direction })
    return true
  end)
end

for key, direction in pairs { h = 'left', j = 'down', k = 'up', l = 'right' } do
  bind_focus('ctrl+' .. key, direction, ctrl_passthrough)
end
for _, direction in ipairs { 'left', 'down', 'up', 'right' } do
  bind_focus('alt+cmd+' .. direction, direction, arrow_passthrough)
end
