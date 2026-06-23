-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.g.mapleader = " "          -- 空格作为 leader
vim.opt.tabstop = 4            -- Tab 宽度
vim.opt.shiftwidth = 4         -- 缩进宽度
vim.opt.expandtab = true       -- 用空格替代 Tab
vim.opt.relativenumber = true  -- 相对行号
vim.opt.wrap = false           -- 不自动换行
vim.opt.spelllang = { "en", "cjk" } -- 拼写检查支持中英文，cjk 跳过中日韩文字
