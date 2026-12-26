-- kaDEX Neovim Options (QoL)
local opt = vim.opt

opt.relativenumber = false -- absolute line numbers only
opt.clipboard = "unnamedplus" -- system clipboard integration
opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true -- 2-space indent (matches stylua.toml)
opt.undofile = true -- persistent undo history
opt.scrolloff = 8 -- keep 8 lines visible above/below cursor
opt.wrap = false -- disabled globally; enabled for markdown/text in autocmds.lua
