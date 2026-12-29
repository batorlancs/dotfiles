-- tiny-cmdline: floating, centered `:` cmdline on top of ui2 (needs cmdheight=0, see config/options.lua).
vim.pack.add { 'https://github.com/rachartier/tiny-cmdline.nvim' }

require('tiny-cmdline').setup {
  position = { y = '20%' },
}

-- Use the popup (NormalFloat) background instead of the transparent MsgArea default.
local function apply_highlights()
  vim.api.nvim_set_hl(0, 'TinyCmdlineNormal', { link = 'NormalFloat' })
  vim.api.nvim_set_hl(0, 'TinyCmdlineBorder', { link = 'FloatBorder' })
end
vim.api.nvim_create_autocmd('ColorScheme', { callback = apply_highlights })
apply_highlights()
