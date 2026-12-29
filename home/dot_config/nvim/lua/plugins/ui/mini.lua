-- mini.nvim: ai (textobjects), surround, statusline, cmdline, diff (git gutter).
vim.pack.add({ "https://github.com/echasnovski/mini.nvim" })

require("mini.ai").setup({ n_lines = 500 })
require("mini.surround").setup()

-- [[ mini.statusline ]]
local statusline = require("mini.statusline")
local function truncate_start(text, max_width)
	if max_width <= 0 then
		return ""
	end

	if vim.fn.strdisplaywidth(text) <= max_width then
		return text
	end

	local prefix = "..."
	if max_width <= #prefix then
		return string.sub(prefix, 1, max_width)
	end

	local truncated = text
	while vim.fn.strdisplaywidth(prefix .. truncated) > max_width and truncated ~= "" do
		truncated = vim.fn.strcharpart(truncated, 1)
	end

	return prefix .. truncated
end

-- Width of a list of { highlight, text } parts.
local function parts_width(parts)
	local width = 0
	for _, part in ipairs(parts) do
		width = width + vim.fn.strdisplaywidth(part[2])
	end
	return width
end

local function render(parts)
	local out = {}
	for _, part in ipairs(parts) do
		-- % starts a statusline item, so double it in text (a path may hold one).
		table.insert(out, "%#" .. part[1] .. "#" .. part[2]:gsub("%%", "%%%%"))
	end
	return table.concat(out)
end

-- The "/" edge between two blocks: a triangle in the left block's background on the right
-- block's. Its group is made on first use from the two groups, dropped on ColorScheme.
local slant_groups = {}
local function slant(left_hl, right_hl)
	local name = "MiniStatuslineSlant_" .. left_hl .. "_" .. right_hl
	if not slant_groups[name] then
		vim.api.nvim_set_hl(0, name, {
			fg = vim.api.nvim_get_hl(0, { name = left_hl, link = false }).bg,
			bg = vim.api.nvim_get_hl(0, { name = right_hl, link = false }).bg,
		})
		slant_groups[name] = true
	end
	return { name, "\u{e0bc}" }
end

statusline.setup({
	content = {
		-- Global statusline (laststatus = 3): blocks with slanted edges on a bg_popup row.
		-- Left: mode on its colour (its name, or the letter when the path would not fit),
		-- git branch on bg3, path. Right, each only when
		-- there is something to show, with a thin slash between them: macro being recorded,
		-- search match, diagnostics, git changes; then line:col on bg3.
		-- The file name and modified flag live in incline (plugins/ui/incline.lua).
		active = function()
			local columns = vim.o.columns
			local mode, mode_hl = statusline.section_mode({})
			mode = mode:upper()

			-- Each item is a list of parts.
			local items = {}

			-- Macro being recorded, e.g. "@q".
			local register = vim.fn.reg_recording()
			if register ~= "" then
				table.insert(items, { { "MiniStatuslineRecording", "@" .. register } })
			end

			-- Search match "3/17" while matches are highlighted (cmdheight = 0 hides the message).
			if vim.v.hlsearch == 1 then
				local ok, count = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 50 })
				if ok and count.total and count.total > 0 then
					table.insert(items, { { "MiniStatuslineDim", count.current .. "/" .. count.total } })
				end
			end

			local severity = vim.diagnostic.severity
			local diagnostics = {}
			for _, item in ipairs({
				{ severity.ERROR, "MiniStatuslineError" },
				{ severity.WARN, "MiniStatuslineWarn" },
			}) do
				local n = #vim.diagnostic.get(0, { severity = item[1] })
				if n > 0 then
					local gap = #diagnostics > 0 and " " or ""
					table.insert(diagnostics, { item[2], gap .. "● " .. n })
				end
			end
			if #diagnostics > 0 then
				table.insert(items, diagnostics)
			end

			-- Lines added, changed and removed against git (mini.diff).
			local diff = vim.b.minidiff_summary
			if diff and columns >= 60 then
				local changes = {}
				for _, item in ipairs({
					{ diff.add, "+", "MiniStatuslineAdd" },
					{ diff.change, "~", "MiniStatuslineChange" },
					{ diff.delete, "-", "MiniStatuslineDelete" },
				}) do
					if (item[1] or 0) > 0 then
						local gap = #changes > 0 and " " or ""
						table.insert(changes, { item[3], gap .. item[2] .. item[1] })
					end
				end
				if #changes > 0 then
					table.insert(items, changes)
				end
			end

			local right = {}
			for index, item in ipairs(items) do
				if index > 1 then
					table.insert(right, { "MiniStatuslineSlash", " ╱ " })
				end
				vim.list_extend(right, item)
			end
			table.insert(right, { "MiniStatuslinePath", " " })
			table.insert(right, slant("MiniStatuslinePath", "MiniStatuslinePosition"))
			table.insert(right, { "MiniStatuslinePosition", " " .. vim.fn.line(".") .. ":" .. vim.fn.virtcol(".") .. " " })

			local left = { { mode_hl, " " .. mode .. " " } }
			local branch = vim.b.gitsigns_head
			if branch and branch ~= "" and columns >= 80 then
				table.insert(left, slant(mode_hl, "MiniStatuslineBranch"))
				table.insert(left, { "MiniStatuslineBranchIcon", " \u{f418} " })
				table.insert(left, { "MiniStatuslineBranch", branch .. " " })
				table.insert(left, slant("MiniStatuslineBranch", "MiniStatuslinePath"))
			else
				table.insert(left, slant(mode_hl, "MiniStatuslinePath"))
			end
			table.insert(left, { "MiniStatuslinePath", " " })

			local path = vim.fn.expand("%:~:.")
			if path == "" then
				path = "[No Name]"
			end
			local space = columns - parts_width(left) - parts_width(right) - 2
			if vim.fn.strdisplaywidth(path) > space then
				local letter = statusline.section_mode({ trunc_width = math.huge })
				left[1][2] = " " .. letter .. " "
				space = space + #mode - #letter
			end
			path = truncate_start(path, space)
			local dir, name = path:match("^(.*/)([^/]*)$")
			if dir then
				table.insert(left, { "MiniStatuslinePath", dir })
			end
			table.insert(left, { "MiniStatuslineFilename", name or path })

			return render(left) .. "%#MiniStatuslinePath#%=" .. render(right)
		end,
		inactive = function()
			local filename = vim.fn.expand("%:t")
			local modified = vim.bo.modified and "[+]" or ""

			if filename == "" then
				filename = "[No Name]"
			end

			return table.concat({
				"%#MiniStatuslineInactive#  " .. filename,
				modified ~= "" and "%#MiniStatuslineInactiveModified# " .. modified or "",
				"%#MiniStatuslineInactive#%=",
			})
		end,
	},
})
-- StatusLine, MiniStatuslinePath (the faint directory), MiniStatuslineFilename and the mode
-- blocks are defined with the other UI groups in plugins/ui/themes.lua; the rest of the
-- row's groups live here. The row is bg_popup, the branch and position blocks bg3.
local function apply_statusline_highlights()
	local c = require("config.colors")
	slant_groups = {}
	vim.api.nvim_set_hl(0, "MiniStatuslineBranch", { fg = c.text, bg = c.bg3, bold = true })
	vim.api.nvim_set_hl(0, "MiniStatuslineBranchIcon", { fg = c.text, bg = c.bg3 })
	vim.api.nvim_set_hl(0, "MiniStatuslinePosition", { fg = c.subtext, bg = c.bg3 })
	vim.api.nvim_set_hl(0, "MiniStatuslineSlash", { fg = c.bg4, bg = c.bg_popup })
	vim.api.nvim_set_hl(0, "MiniStatuslineDim", { fg = c.muted, bg = c.bg_popup })
	vim.api.nvim_set_hl(0, "MiniStatuslineError", { fg = c.red, bg = c.bg_popup })
	vim.api.nvim_set_hl(0, "MiniStatuslineWarn", { fg = c.yellow, bg = c.bg_popup })
	vim.api.nvim_set_hl(0, "MiniStatuslineRecording", { fg = c.red, bg = c.bg_popup })
	vim.api.nvim_set_hl(0, "MiniStatuslineAdd", { fg = c.green, bg = c.bg_popup })
	vim.api.nvim_set_hl(0, "MiniStatuslineChange", { fg = c.yellow, bg = c.bg_popup })
	vim.api.nvim_set_hl(0, "MiniStatuslineDelete", { fg = c.red, bg = c.bg_popup })
end
vim.api.nvim_create_autocmd("ColorScheme", {
	callback = apply_statusline_highlights,
})
apply_statusline_highlights()

-- Redraw when a macro starts or stops. reg_recording() still returns the
-- register during RecordingLeave, so that redraw waits a tick.
vim.api.nvim_create_autocmd("RecordingEnter", {
	callback = function()
		vim.cmd.redrawstatus()
	end,
})
vim.api.nvim_create_autocmd("RecordingLeave", {
	callback = function()
		vim.schedule(function()
			vim.cmd.redrawstatus()
		end)
	end,
})

-- [[ mini.cmdline ]]
vim.o.pumheight = 10
local cmdline = require("mini.cmdline")
cmdline.setup({
	autcorrect = {
		enable = true,
	},
	autocomplete = {
		enabled = true,
		delay = 400,
	},
	autopeek = {
		enabled = true,
	},
})

local function apply_cmdline_highlights()
	local normal_float = vim.api.nvim_get_hl(0, { name = "NormalFloat", link = false })
	local float_border = vim.api.nvim_get_hl(0, { name = "FloatBorder", link = false })
	local line_nr = vim.api.nvim_get_hl(0, { name = "LineNr", link = false })

	vim.api.nvim_set_hl(0, "MiniCmdlinePeekNormal", normal_float)
	vim.api.nvim_set_hl(0, "MiniCmdlinePeekBorder", float_border)
	vim.api.nvim_set_hl(0, "MiniCmdlinePeekTitle", float_border)
	vim.api.nvim_set_hl(0, "MiniCmdlinePeekLineNr", vim.tbl_extend("force", line_nr, { bg = normal_float.bg }))
	vim.api.nvim_set_hl(0, "MiniCmdlinePeekSep", { fg = float_border.fg, bg = normal_float.bg })
	vim.api.nvim_set_hl(0, "MiniCmdlinePeekSign", { fg = float_border.fg, bg = normal_float.bg })
end
vim.api.nvim_create_autocmd("ColorScheme", {
	callback = apply_cmdline_highlights,
})
apply_cmdline_highlights()

-- [[ mini.diff ]]  git changes colour the line number (gitsigns.lua handles hunk actions).
-- Priority below the diagnostics' (10), so an error's colour wins on the same line.
require("mini.diff").setup({
	view = {
		style = "number",
		priority = 9,
	},
})
vim.keymap.set("n", "<leader>go", function()
	require("mini.diff").toggle_overlay(0)
end, { desc = "Toggle mini.diff overlay" })
