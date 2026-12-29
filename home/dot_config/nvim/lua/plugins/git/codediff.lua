-- codediff.nvim: VSCode-style live diff review workspace (explorer + side-by-side diff) with
-- staging, history, PR review and conflict resolution. Native diff library is downloaded on
-- first use (`:CodeDiff install` to force).
-- Keymaps: <leader>gd review working tree, <leader>gm changes since branching from main,
-- <leader>gs staged changes, <leader>gf current file vs HEAD, <leader>gl history.
-- Inside a view: ]c/[c hunks, ]f/[f files, - stage file, <leader>hs/hu/hr stage/unstage/discard
-- hunk, gc compact (fold unchanged), t toggle inline layout, q close, g? help.

vim.pack.add({ "https://github.com/esmuellert/codediff.nvim" })

require("codediff").setup({
	diff = {
		hide_merge_artifacts = true,
		compute_moves = true,
	},
	explorer = {
		line_stats = { enabled = true, count_untracked = true },
	},
})

local map = vim.keymap.set
map("n", "<leader>gd", "<cmd>CodeDiff<cr>", { desc = "git [d]iff working tree (codediff)" })
map("n", "<leader>gm", "<cmd>CodeDiff main...<cr>", { desc = "git diff since [m]ain merge-base" })
map("n", "<leader>gs", "<cmd>CodeDiff --staged<cr>", { desc = "git diff [s]taged" })
map("n", "<leader>gf", "<cmd>CodeDiff file HEAD<cr>", { desc = "git diff current [f]ile vs HEAD" })
map("n", "<leader>gl", "<cmd>CodeDiff history<cr>", { desc = "git [l]og history" })
