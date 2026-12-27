-- nvim-treesitter has two incompatible versions:
--   * `master` (frozen): works on Neovim <= 0.11 only, configured via require("nvim-treesitter.configs")
--   * `main` (full rewrite): needs Neovim >= 0.12 and `tree-sitter-cli` >= 0.26.1 from the distro (not npm)
-- plugins.lua picks the branch by Neovim version; this file configures whichever one is installed.
-- Additionaly need to install language packs vis :TSInstall

-- No zsh parser exists; bash is close enough (also covers ctrl+x ctrl+e buffers)
vim.treesitter.language.register("bash", "zsh")

local max_filesize = 2000 * 1024 -- 2 MB; disable highlighting for bigger files
local function too_big(buf)
	local ok, stats = pcall(vim.uv.fs_stat, vim.api.nvim_buf_get_name(buf))
	return ok and stats and stats.size and stats.size > max_filesize
end

if vim.fn.has("nvim-0.12") == 1 then
	-- `main` branch: parsers are installed explicitly (async, skips the ones already installed),
	-- highlighting and indent are enabled per buffer instead of through a `modules` table.
	require("nvim-treesitter").setup({})
	require("nvim-treesitter").install({
		"bash", "c", "cpp", "css", "diff", "dockerfile", "elixir", "eex", "heex", "gitcommit", "git_config",
		"git_rebase", "gitignore", "go", "gomod", "gosum", "gowork", "hcl", "helm", "html", "hyprlang", "ini",
		"java", "javascript", "jq", "json", "kotlin", "lua", "luadoc", "make", "markdown",
		"markdown_inline", "mermaid", "nix", "proto", "python", "query", "regex", "rst", "rust", "scala",
		"scss", "sql", "ssh_config", "terraform", "toml", "tsx", "typescript", "vim", "vimdoc", "xml",
		"yaml", "zig",
	})

	vim.api.nvim_create_autocmd("FileType", {
		group = vim.api.nvim_create_augroup("user_treesitter_start", { clear = true }),
		callback = function(args)
			if too_big(args.buf) then
				return
			end
			-- pcall: filetypes without a parser just keep the regular syntax highlighting
			if pcall(vim.treesitter.start, args.buf) then
				vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				-- for obsidian plugin: improves md highlighting
				if args.match == "markdown" then
					vim.bo[args.buf].syntax = "ON"
				end
			end
		end,
	})
else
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
			disable = function(_, buf)
				if too_big(buf) then
					return true
				end
			end,
		},
		incremental_selection = {
			enable = false,
			keymaps = { init_selection = "grrrrr" },
		},
	})
end
