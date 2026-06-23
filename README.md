# Neovim Configuration

基于 [LazyVim](https://github.com/LazyVim/LazyVim) 的 Neovim 配置，集成了 Emacs 风格的 Insert Mode 快捷键。

## 特性

- **LazyVim v8** — 开箱即用的现代 Neovim 发行版
- **Emacs 风格 Insert Mode 快捷键** — 在 Insert Mode 下使用 Emacs 习惯的编辑操作
- **blink.cmp 集成** — 补全菜单与 Emacs 快捷键协同工作
- **中英文拼写检查** — CJK 语言支持，中文内容不会被标记为拼写错误
- **Kill Ring** — 独立的 kill 寄存器，不污染默认寄存器

## 快速开始

### 1. 安装 Neovim

**macOS (Homebrew):**
```bash
brew install neovim
```

**Linux (Ubuntu/Debian):**
```bash
sudo apt install neovim
```

**Linux (Arch):**
```bash
sudo pacman -S neovim
```

**验证版本** (需要 >= 0.10):
```bash
nvim --version
```

### 2. 安装依赖

推荐安装以下工具以获得最佳体验：

```bash
# 字体 (Nerd Font，用于图标显示)
brew install --cask font-jetbrains-mono-nerd-font

# ripgrep (用于文件搜索)
brew install ripgrep

# fd (用于文件查找)
brew install fd

# Node.js (用于部分 LSP 服务器)
brew install node
```

### 3. 运行初始化脚本

```bash
# 克隆本仓库
git clone https://github.com/gongshangzheng/nvim-config.git ~/.config/nvim

# 或者如果已有配置，先备份再覆盖
bash ~/.config/nvim/setup.sh

# 强制覆盖（不备份）
bash ~/.config/nvim/setup.sh --force
```

### 4. 启动 Neovim

```bash
nvim
```

首次启动时，lazy.nvim 会自动：
- 安装所有插件
- 下载 LSP 服务器（通过 Mason）
- 安装 Treesitter 解析器

等待安装完成后重启 Neovim 即可。

## Emacs 风格快捷键

### Insert Mode 基础导航

| 快捷键 | 功能 | 说明 |
|--------|------|------|
| `C-a` | 行首 | 跳到当前行开头 |
| `C-e` | 行尾 | 跳到当前行末尾 |
| `C-b` | 后退一格 | 向左移动一个字符 |
| `C-f` | 前进一格 | 向右移动一个字符 |
| `C-d` | 删除字符 | 删除光标处的字符 |

### 行级导航

| 快捷键 | 功能 | 说明 |
|--------|------|------|
| `C-n` | 下一行 | 向下移动一行（补全菜单中：选择下一项） |
| `C-p` | 上一行 | 向上移动一行（补全菜单中：选择上一项） |

### Kill / Yank 操作

| 快捷键 | 功能 | 说明 |
|--------|------|------|
| `C-k` | Kill 到行尾 | 删除从光标到行尾的内容，存入 kill ring |
| `C-y` | Yank | 从 kill ring 粘贴（补全菜单中：接受补全） |

**Kill Ring 特性：**
- 使用专用寄存器 `k`，不影响默认寄存器和剪贴板
- `C-k` 在行尾时会合并下一行（模拟 Emacs 行为）
- 支持多行 kill 和 yank

### 词级操作

| 快捷键 | 功能 | 说明 |
|--------|------|------|
| `M-b` | 后退一词 | 向左移动到词首 |
| `M-f` | 前进一词 | 向右移动到词尾 |
| `M-d` | Kill 后一词 | 删除后一个词，存入 kill ring |
| `M-BS` | Kill 前一词 | 删除前一个词，存入 kill ring |

> **注意：** `M-` 表示 Alt/Meta 键。在 macOS 终端中，确保终端配置为发送 ESC 前缀（如 iTerm2: Preferences → Profiles → Keys → Option Key → Esc+）。

## 文件结构

```
~/.config/nvim/
├── init.lua                    # 入口文件
├── setup.sh                    # 初始化脚本
├── lazyvim.json                # LazyVim 配置
├── .neoconf.json               # Neodev/Neoconf 配置
├── stylua.toml                 # Lua 格式化配置
└── lua/
    ├── config/
    │   ├── lazy.lua            # 插件管理器配置
    │   ├── options.lua         # 编辑器选项
    │   ├── keymaps.lua         # 快捷键映射（含 Emacs 风格）
    │   └── autocmds.lua        # 自动命令
    └── plugins/
        └── emacs-keys.lua      # 禁用 LSP C-k 绑定
```

## 自定义配置

### 添加新插件

在 `lua/plugins/` 目录下创建新的 `.lua` 文件：

```lua
-- lua/plugins/my-plugin.lua
return {
  {
    "author/plugin-name",
    config = function()
      require("plugin-name").setup({})
    end,
  },
}
```

### 修改快捷键

编辑 `lua/config/keymaps.lua`，添加或修改映射：

```lua
local map = vim.keymap.set

-- 示例：添加 Normal Mode 快捷键
map("n", "<leader>w", ":w<CR>", { desc = "Save file" })

-- 示例：添加 Insert Mode 快捷键
map("i", "<C-s>", function() vim.cmd("w") end, { desc = "Save file" })
```

### 修改编辑器选项

编辑 `lua/config/options.lua`：

```lua
vim.opt.number = true           -- 显示行号
vim.opt.cursorline = true       -- 高亮当前行
vim.opt.scrolloff = 8           -- 光标上下保留行数
```

## 常见问题

### Q: 中文内容显示红色下划线？

A: 已在 `options.lua` 中配置 `vim.opt.spelllang = { "en", "cjk" }`，中文不会被标记。如果仍有问题，按 `<Space>us` 切换拼写检查。

### Q: Alt 键不工作？

A: 在 macOS 终端中，需要配置 Option 键发送 ESC 前缀：
- **iTerm2**: Preferences → Profiles → Keys → Left/Right Option Key → `Esc+`
- **Terminal.app**: Preferences → Profiles → Keyboard → 勾选 "Use Option as Meta key"

### Q: 补全菜单与 C-n/C-p/C-y 冲突？

A: 已集成 blink.cmp 感知逻辑：
- 补全菜单可见时：C-n/C-p 选择补全项，C-y 接受补全
- 补全菜单不可见时：C-n/C-p 移动行，C-y 从 kill ring 粘贴

### Q: 如何查看当前所有快捷键？

A: 按 `<Space>sk` 打开 which-key 的快捷键列表，或按 `<Space>?` 查看当前 buffer 的快捷键。

## 更新配置

```bash
cd ~/.config/nvim
git pull
nvim  # 重启以加载更新
```

## 许可证

MIT
