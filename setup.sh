#!/usr/bin/env bash
# =============================================================
# Neovim Configuration Setup Script
# Generates a complete LazyVim-based config with Emacs-style
# insert-mode keybindings.
#
# Usage: bash setup.sh [--force]
#   --force  Overwrite existing config without backup
# =============================================================

set -euo pipefail

NVIM_CONFIG_DIR="${HOME}/.config/nvim"
BACKUP_DIR="${NVIM_CONFIG_DIR}.backup.$(date +%Y%m%d_%H%M%S)"
FORCE=false

for arg in "$@"; do
  case "$arg" in
    --force) FORCE=true ;;
    *) echo "Unknown option: $arg"; exit 1 ;;
  esac
done

# ---- Pre-flight checks ----
if ! command -v nvim &>/dev/null; then
  echo "Error: nvim is not installed. Install Neovim >= 0.10 first."
  exit 1
fi

NVIM_VERSION=$(nvim --version | head -1)
echo "Detected: $NVIM_VERSION"

# ---- Handle existing config ----
if [ -d "$NVIM_CONFIG_DIR" ]; then
  if [ "$FORCE" = true ]; then
    echo "Removing existing config (--force)..."
    rm -rf "$NVIM_CONFIG_DIR"
  else
    echo "Existing config found. Backing up to: $BACKUP_DIR"
    mv "$NVIM_CONFIG_DIR" "$BACKUP_DIR"
    echo "Backup complete. Use --force to skip backup next time."
  fi
fi

# ---- Create directory structure ----
echo "Creating directory structure..."
mkdir -p "$NVIM_CONFIG_DIR"/lua/config
mkdir -p "$NVIM_CONFIG_DIR"/lua/plugins

# ---- Write init.lua ----
cat > "$NVIM_CONFIG_DIR/init.lua" << 'EOF'
-- bootstrap lazy.nvim, LazyVim and your plugins
require("config.lazy")
EOF

# ---- Write lua/config/lazy.lua ----
cat > "$NVIM_CONFIG_DIR/lua/config/lazy.lua" << 'EOF'
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = {
    -- add LazyVim and import its plugins
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    -- import/override with your plugins
    { import = "plugins" },
  },
  defaults = {
    lazy = false,
    version = false,
  },
  install = { colorscheme = { "tokyonight", "habamax" } },
  checker = {
    enabled = true,
    notify = false,
  },
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip",
        "tarPlugin",
        "tohtml",
        "tutor",
        "zipPlugin",
      },
    },
  },
})
EOF

# ---- Write lua/config/options.lua ----
cat > "$NVIM_CONFIG_DIR/lua/config/options.lua" << 'EOF'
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
EOF

# ---- Write lua/config/keymaps.lua ----
cat > "$NVIM_CONFIG_DIR/lua/config/keymaps.lua" << 'KEYMAPS_EOF'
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
KEYMAPS_EOF

# ---- Write lua/config/autocmds.lua ----
cat > "$NVIM_CONFIG_DIR/lua/config/autocmds.lua" << 'EOF'
-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")
EOF

# ---- Write lua/plugins/emacs-keys.lua ----
cat > "$NVIM_CONFIG_DIR/lua/plugins/emacs-keys.lua" << 'EOF'
-- Disable LazyVim's LSP insert-mode C-k binding (signature help)
-- to free it up for Emacs-style kill-line.
-- Signature help remains available via gK in normal mode.

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ["*"] = {
          keys = {
            { "<c-k>", false, mode = "i" },
          },
        },
      },
    },
  },
}
EOF

# ---- Write lazyvim.json ----
cat > "$NVIM_CONFIG_DIR/lazyvim.json" << 'EOF'
{
  "extras": [

  ],
  "install_version": 8,
  "news": {
    "NEWS.md": "11866"
  },
  "version": 8
}
EOF

# ---- Write .gitignore ----
cat > "$NVIM_CONFIG_DIR/.gitignore" << 'EOF'
plugin/
lazy-lock.json
EOF

# ---- Write .neoconf.json ----
cat > "$NVIM_CONFIG_DIR/.neoconf.json" << 'EOF'
{
  "neodev": {
    "library": {
      "enabled": true,
      "plugins": true
    }
  },
  "neoconf": {
    "plugins": {
      "lua_ls": {
        "enabled": true
      }
    }
  }
}
EOF

# ---- Write stylua.toml ----
cat > "$NVIM_CONFIG_DIR/stylua.toml" << 'EOF'
indent_type = "Spaces"
indent_width = 2
column_width = 120
EOF

# ---- Done ----
echo ""
echo "========================================="
echo " Neovim config generated successfully!"
echo "========================================="
echo ""
echo "Files created:"
find "$NVIM_CONFIG_DIR" -type f | sort | sed "s|$NVIM_CONFIG_DIR/|  |"
echo ""
echo "Next steps:"
echo "  1. Start nvim — lazy.nvim will bootstrap automatically"
echo "  2. Wait for all plugins to install"
echo "  3. Restart nvim to load everything"
echo ""
if [ "${FORCE:-false}" = false ] && [ -d "${BACKUP_DIR:-}" ]; then
  echo "Previous config backed up to: $BACKUP_DIR"
  echo "  Restore with: mv $BACKUP_DIR $NVIM_CONFIG_DIR"
fi
