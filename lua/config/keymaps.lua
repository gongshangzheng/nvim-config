-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- ============================================================
-- Emacs-style insert-mode keybindings
-- (ported from ~/.emacs.d Evil insert state config)
-- ============================================================

local map = vim.keymap.set

-- Kill ring: use register "k" to avoid polluting unnamed register / clipboard
local KILL_REG = "k"

-- Helper: get cursor position as (0-indexed row, 0-indexed col)
local function cursor()
  local pos = vim.api.nvim_win_get_cursor(0)
  return pos[1] - 1, pos[2]
end

-- Helper: check if blink.cmp completion menu is visible
local function blink_menu_visible()
  local ok, blink = pcall(require, "blink.cmp")
  if ok then return blink.is_menu_visible() end
  return false
end

------------------------------------------------------------
-- Basic navigation (override Neovim's non-Emacs defaults)
------------------------------------------------------------

-- C-a: Move to beginning of line (Neovim default: insert previously inserted text)
map("i", "<C-a>", "<Home>", { desc = "Emacs: Beginning of line" })

-- C-e: Move to end of line (Neovim default: insert char from below cursor)
map("i", "<C-e>", "<End>", { desc = "Emacs: End of line" })

-- C-b: Backward one character
map("i", "<C-b>", "<Left>", { desc = "Emacs: Backward char" })

-- C-f: Forward one character
map("i", "<C-f>", "<Right>", { desc = "Emacs: Forward char" })

-- C-d: Delete character under cursor
map("i", "<C-d>", "<Del>", { desc = "Emacs: Delete char" })

------------------------------------------------------------
-- Line navigation (with completion awareness)
------------------------------------------------------------

-- C-n: Next line / completion next item
map("i", "<C-n>", function()
  if blink_menu_visible() then
    require("blink.cmp").select_next()
  else
    vim.cmd("normal! j")
  end
end, { desc = "Emacs: Next line / completion next" })

-- C-p: Previous line / completion prev item
map("i", "<C-p>", function()
  if blink_menu_visible() then
    require("blink.cmp").select_prev()
  else
    vim.cmd("normal! k")
  end
end, { desc = "Emacs: Previous line / completion prev" })

------------------------------------------------------------
-- Kill / Yank (kill ring via register "k")
------------------------------------------------------------

-- C-k: Kill line (cursor to end of line, store in kill register)
map("i", "<C-k>", function()
  local row, col = cursor()
  local line = vim.api.nvim_buf_get_lines(0, row, row + 1, false)[1]
  local rest = line:sub(col + 1)
  if #rest > 0 then
    -- Kill from cursor to end of line
    vim.fn.setreg(KILL_REG, rest)
    vim.api.nvim_buf_set_text(0, row, col, row, #line, {})
  else
    -- At end of line: kill the newline (join with next line)
    local next_row = row + 1
    local line_count = vim.api.nvim_buf_line_count(0)
    if next_row < line_count then
      vim.fn.setreg(KILL_REG, "\n")
      local next_line = vim.api.nvim_buf_get_lines(0, next_row, next_row + 1, false)[1]
      vim.api.nvim_buf_set_text(0, row, col, next_row, #next_line, { next_line })
    end
  end
end, { desc = "Emacs: Kill to end of line" })

-- C-y: Yank from kill register (or accept completion if menu visible)
map("i", "<C-y>", function()
  if blink_menu_visible() then
    require("blink.cmp").accept()
    return
  end
  local text = vim.fn.getreg(KILL_REG)
  if text and #text > 0 then
    local lines = vim.split(text, "\n", { plain = true })
    vim.api.nvim_put(lines, "c", true, true)
  end
end, { desc = "Emacs: Yank from kill ring" })

------------------------------------------------------------
-- Word-level operations
------------------------------------------------------------

-- M-b: Backward word
map("i", "<A-b>", "<C-o>b", { desc = "Emacs: Backward word" })

-- M-f: Forward word
map("i", "<A-f>", "<C-o>w", { desc = "Emacs: Forward word" })

-- M-d: Kill word forward (store in kill register)
map("i", "<A-d>", function()
  local start_row, start_col = cursor()
  local start_line = vim.api.nvim_buf_get_lines(0, start_row, start_row + 1, false)[1]

  -- Use normal mode 'e' motion to find end of word
  vim.cmd("normal! m'e")
  local end_row, end_col = cursor()

  -- Restore cursor to start (mark '' = position before jump)
  vim.cmd("normal! ``")

  -- Compute killed text and delete
  local killed
  if end_row == start_row then
    killed = start_line:sub(start_col + 1, end_col + 1)
    vim.api.nvim_buf_set_text(0, start_row, start_col, end_row, end_col + 1, {})
  else
    -- Word spans multiple lines
    local end_line = vim.api.nvim_buf_get_lines(0, end_row, end_row + 1, false)[1]
    killed = start_line:sub(start_col + 1) .. "\n" .. end_line:sub(1, end_col + 1)
    vim.api.nvim_buf_set_text(0, start_row, start_col, end_row, end_col + 1, {})
  end
  vim.fn.setreg(KILL_REG, killed)
end, { desc = "Emacs: Kill word forward" })

-- M-Backspace: Backward kill word (store in kill register)
map("i", "<A-BS>", function()
  local end_row, end_col = cursor()
  if end_col == 0 then return end
  local end_line = vim.api.nvim_buf_get_lines(0, end_row, end_row + 1, false)[1]

  -- Use normal mode 'b' motion to find start of previous word
  vim.cmd("normal! m'b")
  local start_row, start_col = cursor()

  -- Restore cursor to end position
  vim.cmd("normal! ``")

  -- Compute killed text and delete
  local killed
  if start_row == end_row then
    killed = end_line:sub(start_col + 1, end_col)
    vim.api.nvim_buf_set_text(0, start_row, start_col, end_row, end_col, {})
  else
    -- Spans multiple lines
    local start_line = vim.api.nvim_buf_get_lines(0, start_row, start_row + 1, false)[1]
    killed = start_line:sub(start_col + 1) .. "\n" .. end_line:sub(1, end_col)
    vim.api.nvim_buf_set_text(0, start_row, start_col, end_row, end_col, {})
  end
  vim.fn.setreg(KILL_REG, killed)
end, { desc = "Emacs: Backward kill word" })
