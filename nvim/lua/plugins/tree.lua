-- Additionaly need to install language packs vis :TSInstall

-- No zsh parser exists; bash is close enough (also covers ctrl+x ctrl+e buffers)
vim.treesitter.language.register("bash", "zsh")
require("nvim-treesitter.configs").setup({
	modules = {},
	sync_install = false,
	ensure_installed = {},
	ignore_install = {},
	auto_install = false,

	indent = { enable = true },
	highlight = {
		enable = true,
		-- for obsidian plugin: improves md highlighting
		additional_vim_regex_highlighting = { "markdown" },
		-- disable when file > 100 KB
		disable = function(lang, buf)
			local max_filesize = 2000 * 1024 -- 2 MB
			local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(buf))
			if ok and stats and stats.size and stats.size > max_filesize then
				return true
			end
		end,
	},
	incremental_selection = {
		enable = false,
		keymaps = { init_selection = "grrrrr" },
	},
})
