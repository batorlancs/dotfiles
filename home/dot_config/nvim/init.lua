-- Neovim entry point. Everything lives under lua/; see AGENTS.md for the map.

-- Leader must be set before any plugin/keymap is loaded.
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '
vim.g.have_nerd_font = true

require 'config.options'
require 'config.keymaps'
require 'config.autocmds'
require 'config.commands'
require('config.pack').load()
require 'config.tabline' -- after the plugins: it uses mini.icons

-- vim: ts=2 sts=2 sw=2 et
