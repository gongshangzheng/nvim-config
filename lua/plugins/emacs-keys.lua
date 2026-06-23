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
