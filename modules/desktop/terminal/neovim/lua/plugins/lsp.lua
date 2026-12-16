require("conform").setup({
  formatters_by_ft = {
    lua = { "stylua" },
    nix = { "nixfmt" },
    python = { "ruff_organize_imports", "ruff_format" },
    rust = { "rustfmt" },
    go = { "goimports", "gofumpt" },
    javascript = { "prettier" },
    javascriptreact = { "prettier" },
    typescript = { "prettier" },
    typescriptreact = { "prettier" },
    json = { "prettier" },
    yaml = { "prettier" },
    markdown = { "prettier" },
    css = { "prettier" },
    scss = { "prettier" },
    html = { "prettier" },
    sh = { "shfmt" },
    bash = { "shfmt" },
    c = { "clang-format" },
    cpp = { "clang-format" },
    toml = { "taplo" },
  },
  format_on_save = function(bufnr)
    local formatted = {
      lua = true,
      nix = true,
      python = true,
      rust = true,
      go = true,
      javascript = true,
      javascriptreact = true,
      typescript = true,
      typescriptreact = true,
      json = true,
      yaml = true,
      markdown = true,
      css = true,
      scss = true,
      html = true,
      sh = true,
      bash = true,
      c = true,
      cpp = true,
      toml = true,
    }
    if formatted[vim.bo[bufnr].filetype] then
      return { timeout_ms = 1000, lsp_format = "fallback" }
    end
  end,
})

vim.keymap.set({ "n", "v" }, "<leader>cf", function()
  require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "Format buffer" })

require("trouble").setup({})

local function trouble(command)
  return function()
    vim.cmd("Trouble " .. command)
  end
end

vim.keymap.set("n", "<leader>xx", trouble("diagnostics toggle"), { desc = "Toggle diagnostics" })
vim.keymap.set("n", "<leader>xX", trouble("diagnostics toggle filter.buf=0"), { desc = "Buffer diagnostics" })
vim.keymap.set("n", "<leader>xs", trouble("symbols toggle focus=false"), { desc = "Symbols" })
vim.keymap.set(
  "n",
  "<leader>xl",
  trouble("lsp toggle focus=false win.position=right"),
  { desc = "LSP references" }
)
vim.keymap.set("n", "<leader>xq", trouble("qflist toggle"), { desc = "Quickfix list" })
