local group = vim.api.nvim_create_augroup("Yamil", { clear = true })

-- Flash the yanked region.
vim.api.nvim_create_autocmd("TextYankPost", {
  group = group,
  callback = function()
    vim.hl.on_yank({ higroup = "IncSearch", timeout = 150 })
  end,
})

-- Reopen files where we left off.
vim.api.nvim_create_autocmd("BufReadPost", {
  group = group,
  callback = function(event)
    local mark = vim.api.nvim_buf_get_mark(event.buf, '"')
    local lines = vim.api.nvim_buf_line_count(event.buf)
    if mark[1] > 0 and mark[1] <= lines then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Two-space languages.
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = {
    "lua",
    "nix",
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact",
    "json",
    "jsonc",
    "json5",
    "yaml",
    "html",
    "css",
    "scss",
    "vue",
    "svelte",
    "astro",
    "toml",
    "markdown",
    "cmake",
    "helm",
    "terraform",
    "hcl",
    "jsonnet",
  },
  callback = function()
    vim.opt_local.expandtab = true
    vim.opt_local.shiftwidth = 2
    vim.opt_local.tabstop = 2
    vim.opt_local.softtabstop = 2
  end,
})

-- Four-space languages.
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = {
    "python",
    "rust",
    "c",
    "cpp",
    "java",
    "kotlin",
    "ruby",
    "php",
    "elixir",
    "zig",
    "proto",
  },
  callback = function()
    vim.opt_local.expandtab = true
    vim.opt_local.shiftwidth = 4
    vim.opt_local.tabstop = 4
    vim.opt_local.softtabstop = 4
  end,
})

-- Tabs for Go and Make.
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = { "go", "make", "gomod", "gowork" },
  callback = function()
    vim.opt_local.expandtab = false
    vim.opt_local.shiftwidth = 4
    vim.opt_local.tabstop = 4
    vim.opt_local.softtabstop = 4
  end,
})

-- Prose.
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  pattern = { "markdown", "gitcommit", "text" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
  end,
})
