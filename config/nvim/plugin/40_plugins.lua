-- ┌─────────────────────────┐
-- │ Plugins outside of MINI │
-- └─────────────────────────┘
--
-- This file contains installation and configuration of plugins outside of MINI.
-- They significantly improve user experience in a way not yet possible with MINI.
-- These are mostly plugins that provide programming language specific behavior.
--
-- Use this file to install and configure other such plugins.

-- Make concise helpers for installing/adding plugins in two stages
local add = vim.pack.add
local now_if_args, later = Config.now_if_args, Config.later

local gh = function(repo) return 'https://github.com/' .. repo end

-- Tree-sitter ================================================================

-- Tree-sitter is a tool for fast incremental parsing. It converts text into
-- a hierarchical structure (called tree) that can be used to implement advanced
-- and/or more precise actions: syntax highlighting, textobjects, indent, etc.
--
-- Tree-sitter support is built into Neovim (see `:h treesitter`). However, it
-- requires two extra pieces that don't come with Neovim directly:
-- - Language parsers: programs that convert text into trees. Some are built-in
--   (like for Lua), 'nvim-treesitter' provides many others.
--   NOTE: It requires third party software to build and install parsers.
--   See the link for more info in "Requirements" section of the MiniMax README.
-- - Query files: definitions of how to extract information from trees in
--   a useful manner (see `:h treesitter-query`). 'nvim-treesitter' also provides
--   these, while 'nvim-treesitter-textobjects' provides the ones for Neovim
--   textobjects (see `:h text-objects`, `:h MiniAi.gen_spec.treesitter()`).
--
-- Add these plugins now if file (and not 'mini.starter') is shown after startup.
--
-- Troubleshooting:
-- - Run `:checkhealth vim.treesitter nvim-treesitter` to see potential issues.
-- - In case of errors related to queries for Neovim bundled parsers (like `lua`,
--   `vimdoc`, `markdown`, etc.), manually install them via 'nvim-treesitter'
--   with `:TSInstall <language>`. Be sure to have necessary system dependencies
--   (see MiniMax README section for software requirements).
now_if_args(function()
  -- Define hook to update tree-sitter parsers after plugin is updated
  local ts_update = function() vim.cmd('TSUpdate') end
  Config.on_packchanged('nvim-treesitter', { 'update' }, ts_update, ':TSUpdate')

  add({
    gh('nvim-treesitter/nvim-treesitter'),
    gh('nvim-treesitter/nvim-treesitter-textobjects'),
  })

  -- Define languages which will have parsers installed and auto enabled
  -- After changing this, restart Neovim once to install necessary parsers. Wait
  -- for the installation to finish before opening a file for added language(s).
  local languages = {
    'awk', 'bash', 'c', 'c3', 'caddy', 'cooklang', 'cpp', 'css', 'diff', 'dockerfile', 'go', 'git_config',
    'git_rebase', 'gitattributes', 'gitcommit', 'haskell',
    'html', 'java', 'javadoc', 'javascript', 'json', 'latex', 'lua', 'markdown', 'printf', 'ruby', 'rust',
    'python', 'ssh_config', 'starlark', 'sxhkdrc', 'vimdoc', 'xml', 'yaml', 'zig', 'zsh',
  }
  -- Add here more languages with which you want to use tree-sitter
  -- To see available languages:
  -- - Execute `:=require('nvim-treesitter').get_available()`
  -- - Visit 'SUPPORTED_LANGUAGES.md' file at
  --   https://github.com/nvim-treesitter/nvim-treesitter
  -- local isnt_installed = function(lang)
  --   return #vim.api.nvim_get_runtime_file('parser/' .. lang .. '.*', false) == 0
  -- end
  -- local to_install = vim.tbl_filter(isnt_installed, languages)
  -- if #to_install > 0 then require('nvim-treesitter').install(to_install) end
  require('nvim-treesitter').install(languages)

  -- Enable tree-sitter after opening a file for a target language
  local filetypes = {}
  for _, lang in ipairs(languages) do
    for _, ft in ipairs(vim.treesitter.language.get_filetypes(lang)) do
      table.insert(filetypes, ft)
    end
  end
  -- Warn once per language if its parser is missing instead of erroring on
  -- every opened buffer (parsers install asynchronously and can fail to build)
  local ts_warned = {}
  local ts_start = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then return end
    local ft = vim.bo[ev.buf].filetype
    if ts_warned[ft] then return end
    ts_warned[ft] = true
    local msg = 'No tree-sitter parser for ' .. ft .. '. Try `:TSInstall ' .. ft .. '` and `:checkhealth nvim-treesitter`.'
    vim.notify(msg, vim.log.levels.WARN)
  end
  Config.new_autocmd('FileType', filetypes, ts_start, 'Start tree-sitter')
end)

now_if_args(function()
  add({ gh('nvim-treesitter/nvim-treesitter-context') })
  require 'treesitter-context'.setup {
    enable = false,
  }
end)

-- Language servers ===========================================================

-- Language Server Protocol (LSP) is a set of conventions that power creation of
-- language specific tools. It requires two parts:
-- - Server - program that performs language specific computations.
-- - Client - program that asks server for computations and shows results.
--
-- Here Neovim itself is a client (see `:h vim.lsp`). Language servers need to
-- be installed separately based on your OS, CLI tools, and preferences.
-- See note about 'mason.nvim' at the bottom of the file.
--
-- Neovim's team collects commonly used configurations for most language servers
-- inside 'neovim/nvim-lspconfig' plugin.
--
-- Add it now if file (and not 'mini.starter') is shown after startup.
--
-- Troubleshooting:
-- - Run `:checkhealth vim.lsp` to see potential issues.
now_if_args(function()
  add({ gh('neovim/nvim-lspconfig') })
  -- Use `:h vim.lsp.enable()` to automatically enable language server based on
  -- the rules provided by 'nvim-lspconfig'.
  -- Use `:h vim.lsp.config()` or 'after/lsp/' directory to configure servers.
  -- Uncomment and tweak the following `vim.lsp.enable()` call to enable servers.
  -- vim.lsp.enable({
  --   -- For example, if `lua-language-server` is installed, use `'lua_ls'` entry
  -- })
  vim.filetype.add({
    extension = {
      -- Protoconf sources: Starlark, but formatted as Python by ruff
      mpconf = "starlark",
      pconf = "starlark",
      pinc = "starlark",
    },
    filename = {
      ["starlark"] = "starlark",
    },
  })
  vim.lsp.config('*', {
    capabilities = {
      workspace = {
        fileOperations = {
          didRename = true,
          willRename = true,
        },
      },
      -- inlay_hints = { enabled = true, enable = true }
    },
    -- keys = {
    --   { "<leader>ca", vim.lsp.buf.code_action, desc = "Code Action", mode = { "n", "x" }, has = "codeAction" },
    -- },
  })
  vim.lsp.config('helm_ls', {
    settings = {
      ['helm-ls'] = {
        yamlls = {
          path = 'yaml-language-server',
        }
      }
    }
  })
  if vim.lsp.inlay_hint then
    vim.lsp.inlay_hint.enable(false)
  end
  vim.lsp.enable({
    'bashls',
    'clangd',
    'hls',
    'lua_ls',
    'pyright',
    'ruff',
  })
end)

now_if_args(function()
  add({ gh('qvalentin/helm-ls.nvim') })
  require("helm-ls").setup()
end)


later(function()
  add({ gh('folke/lazydev.nvim') })
  -- TODO: only enabled for lua files and LazyDev cmd
  require('lazydev').setup({
    library = {
      -- vim.fn.stdpath('data') .. '/site/pack/deps/start',
      -- vim.fn.stdpath('data') .. '/site/pack/deps/opt',
      -- 'mini.ai',
      -- '~/.local/share/nvim-minimax/site/pack/deps/start/mini.nvim/lua/mini',
      { path = "${3rd}/luv/library", words = { "vim%.uv" } },
    },
  })
end)

-- Formatting =================================================================

-- Programs dedicated to text formatting (a.k.a. formatters) are very useful.
-- Neovim has built-in tools for text formatting (see `:h gq` and `:h 'formatprg'`).
-- They can be used to configure external programs, but it might become tedious.
--
-- The 'stevearc/conform.nvim' plugin is a good and maintained solution for easier
-- formatting setup.
later(function()
  add({ gh('stevearc/conform.nvim') })

  -- See also:
  -- - `:h Conform`
  -- - `:h conform-options`
  -- - `:h conform-formatters`
  require('conform').setup({
    default_format_opts = {
      -- Allow formatting from LSP server if no dedicated formatter is available
      lsp_format = 'fallback',
    },
    formatters_by_ft = {
      haskell = { "fourmolu", },
      python = { "ruff", "black", },
      starlark = { "ruff_format", },
      -- sql = { "sqlfmt", },
      kotlin = { "ktfmt", }
    },
    -- format_on_save = {
    --   timeout_ms = 500,
    --   lsp_format = 'fallback'
    -- },
    -- Map of filetype to formatters
    -- Make sure that necessary CLI tool is available
    -- formatters_by_ft = { lua = { 'stylua' } },
  })
end)

-- Snippets ===================================================================

-- Although 'mini.snippets' provides functionality to manage snippet files, it
-- deliberately doesn't come with those.
--
-- The 'rafamadriz/friendly-snippets' is currently the largest collection of
-- snippet files. They are organized in 'snippets/' directory (mostly) per language.
-- 'mini.snippets' is designed to work with it as seamlessly as possible.
-- See `:h MiniSnippets.gen_loader.from_lang()`.
later(function()
  add({ gh('rafamadriz/friendly-snippets') })
end)

-- TODO: grug far

-- later(function () add({ gh('folke/todo-comments.nvim')} ) end)

-- Honorable mentions =========================================================

-- 'mason-org/mason.nvim' (a.k.a. "Mason") is a great tool (package manager) for
-- installing external language servers, formatters, and linters. It provides
-- a unified interface for installing, updating, and deleting such programs.
--
-- The caveat is that these programs will be set up to be mostly used inside Neovim.
-- If you need them to work elsewhere, consider using other package managers.
--
-- You can use it like so:
now_if_args(function()
  add({ gh('mason-org/mason.nvim') })
  require('mason').setup()
end)

later(function()
  add({ gh('mason-org/mason-lspconfig.nvim') })
  require('mason-lspconfig').setup({
    automatic_enable = true,
  })
end)

later(function()
  add({ gh('EvanQuan/vim-executioner') })
  vim.g["executioner#extensions"] = { py = "python %", sh = "sh %" }
end)

later(function() add({ gh('mhinz/vim-rfc') }) end)
later(function()
  add({ gh('dracula/vim') })
  vim.g.dracula_colorterm = 0
end)

-- Beautiful, usable, well maintained color schemes outside of 'mini.nvim' and
-- have full support of its highlight groups. Use if you don't like 'miniwinter'
-- enabled in 'plugin/30_mini.lua' or other suggested 'mini.hues' based ones.
-- Config.now(function()
--  -- Install only those that you need
--  add({
--    gh('sainnhe/everforest'),
--    gh('Shatur/neovim-ayu'),
--    gh('ellisonleao/gruvbox.nvim'),
--  })
--
--   -- Enable only one
--   vim.cmd('color everforest')
-- end)

later(function()
  add({ gh('akinsho/toggleterm.nvim') })
  local tt = require('toggleterm')
  tt.setup({
    size = function(term)
      if term.direction == "horizontal" then
        return 0.35 * vim.o.lines
      elseif term.direction == "vertical" then
        return 0.23 * vim.o.columns
      end
      -- floats?
      return 20
    end,
    open_mapping = { [[<c-/>]], [[<c-_>]] },
    start_in_insert = true,
    persist_mode = false,
    shade_terminals = false,
    winbar = {
      enabled = false
    }
  })
  vim.keymap.set({ 'n', 't' }, [[<c-s-/>]], tt.toggle_all, { desc = 'Toggle all terminals' })
end)

later(function()
  add({ gh('yarospace/lua-console.nvim') })
  require("lua-console").setup()
end)

later(function()
  add({ gh('FabijanZulj/blame.nvim') })
  require("blame").setup()
end)

now_if_args(function()
  add({ gh('MeanderingProgrammer/render-markdown.nvim') })
  require("render-markdown").setup({})

  -- add({ gh('iamcco/markdown-preview.nvim') })
end)

now_if_args(function()
  add({ gh('grafana/vim-alloy') })
end)

later(function ()
  add({ gh('juacker/git-link.nvim') })
end)
