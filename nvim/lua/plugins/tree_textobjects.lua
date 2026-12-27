-- nvim-treesitter-textobjects is on its `main` branch (rewrite): it no longer plugs into
-- `require("nvim-treesitter.configs")`, keymaps are plain vim.keymap.set calls.
require("nvim-treesitter-textobjects").setup({
	select = {
		-- Automatically jump forward to textobj, similar to targets.vim
		lookahead = true,
		selection_modes = {
			["@parameter.outer"] = "v", -- charwise
			["@function.outer"] = "V", -- linewise
			["@class.outer"] = "<c-v>", -- blockwise
		},
		include_surrounding_whitespace = false,
	},
	move = {
		set_jumps = true, -- whether to set jumps in the jumplist
	},
})

local select = require("nvim-treesitter-textobjects.select")
local move = require("nvim-treesitter-textobjects.move")

-- You can use the capture groups defined in textobjects.scm
local select_maps = {
	["ak"] = "@conditional.outer",
	["ik"] = "@conditional.inner",
	["af"] = "@function.outer",
	["if"] = "@function.inner",
	["ac"] = "@class.outer",
	["ic"] = "@class.inner",
	["al"] = "@loop.outer",
	["il"] = "@loop.inner",
}
for lhs, capture in pairs(select_maps) do
	vim.keymap.set({ "x", "o" }, lhs, function()
		select.select_textobject(capture, "textobjects")
	end, { desc = "TS select " .. capture })
end
-- `@scope` lives in locals.scm and is called `@local.scope` now
vim.keymap.set({ "x", "o" }, "as", function()
	select.select_textobject("@local.scope", "locals")
end, { desc = "TS select @local.scope" })

local move_maps = {
	goto_next_start = { k = "@conditional.outer", f = "@function.outer", ["]"] = "@class.outer", l = "@loop.outer" },
	goto_next_end = { K = "@conditional.outer", F = "@function.outer", ["["] = "@class.outer", L = "@loop.outer" },
	goto_previous_start = { k = "@conditional.outer", f = "@function.outer", ["["] = "@class.outer", l = "@loop.outer" },
	goto_previous_end = { K = "@conditional.outer", F = "@function.outer", ["]"] = "@class.outer", L = "@loop.outer" },
}
local move_prefix = { goto_next_start = "]", goto_next_end = "]", goto_previous_start = "[", goto_previous_end = "[" }
for fn, keys in pairs(move_maps) do
	for key, capture in pairs(keys) do
		vim.keymap.set({ "n", "x", "o" }, move_prefix[fn] .. key, function()
			move[fn](capture, "textobjects")
		end, { desc = "TS " .. fn .. " " .. capture })
	end
end
-- scope (locals.scm) and fold (folds.scm) jumps: ]s ]S ]z ]Z [s [S [z [Z
for _, spec in ipairs({
	{ "]s", "goto_next_start", "@local.scope", "locals" },
	{ "]S", "goto_next_end", "@local.scope", "locals" },
	{ "[s", "goto_previous_start", "@local.scope", "locals" },
	{ "[S", "goto_previous_end", "@local.scope", "locals" },
	{ "]z", "goto_next_start", "@fold", "folds" },
	{ "]Z", "goto_next_end", "@fold", "folds" },
	{ "[z", "goto_previous_start", "@fold", "folds" },
	{ "[Z", "goto_previous_end", "@fold", "folds" },
}) do
	vim.keymap.set({ "n", "x", "o" }, spec[1], function()
		move[spec[2]](spec[3], spec[4])
	end, { desc = "TS " .. spec[2] .. " " .. spec[3] })
end

-- local ts_repeat_move = require "nvim-treesitter-textobjects.repeatable_move"

-- Repeat movement with ; and ,
-- vim way: ; goes to the direction you were moving.
-- These mess with native vim reapeats!!!
-- vim.keymap.set({"n", "x", "o"}, ";", ts_repeat_move.repeat_last_move)
-- vim.keymap.set({"n", "x", "o"}, ",", ts_repeat_move.repeat_last_move_opposite)
--
-- vim.keymap.set({"n", "x", "o"}, "f", ts_repeat_move.builtin_f_expr, { expr = true })
-- vim.keymap.set({"n", "x", "o"}, "F", ts_repeat_move.builtin_F_expr, { expr = true })
-- vim.keymap.set({"n", "x", "o"}, "t", ts_repeat_move.builtin_t_expr, { expr = true })
-- vim.keymap.set({"n", "x", "o"}, "T", ts_repeat_move.builtin_T_expr, { expr = true })

-- -- INFO: for gitsigns plugin
-- local gs = require("gitsigns")
-- -- make sure forward function comes first
-- local next_hunk_repeat, prev_hunk_repeat = ts_repeat_move.make_repeatable_move_pair(gs.next_hunk, gs.prev_hunk)
-- -- Or, use `make_repeatable_move` or `set_last_move` functions for more control. See the code for instructions.
-- -- `;` and `,` conflict with the above
-- vim.keymap.set({ "n", "x", "o" }, ";", next_hunk_repeat)
-- vim.keymap.set({ "n", "x", "o" }, ",", prev_hunk_repeat)
