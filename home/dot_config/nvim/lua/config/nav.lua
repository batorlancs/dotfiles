-- Pane focus for Rex, the multiplexer nvim runs in, without touching nvim's
-- own windows. Used by plugins/editor/pane-nav.lua at a split edge and by the
-- oil float, which hands the keys straight over so the popup survives a pane
-- switch.
local M = {}

-- Rex sets REX_BLOCK in every pane.
M.in_rex = vim.env.REX_BLOCK ~= nil

---@param direction 'left'|'down'|'up'|'right'
---@return boolean handled false when nvim is not in a Rex pane
function M.focus_pane(direction)
  if not M.in_rex then
    return false
  end
  vim.system { 'rex', 'focus', direction }
  return true
end

return M
