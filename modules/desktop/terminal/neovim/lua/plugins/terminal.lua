require("toggleterm").setup({
  size = 20,
  open_mapping = [[<C-\>]],
  direction = "float",
  shade_terminals = true,
  start_in_insert = true,
  persist_size = true,
  close_on_exit = true,
})

vim.keymap.set("n", "<leader>tt", "<cmd>ToggleTerm<cr>", { desc = "Toggle terminal" })

if vim.fn.executable("lazygit") == 1 then
  local Terminal = require("toggleterm.terminal").Terminal
  local lazygit = Terminal:new({
    cmd = "lazygit",
    direction = "float",
    hidden = true,
    float_opts = { border = "rounded" },
  })

  vim.keymap.set("n", "<leader>gg", function()
    lazygit:toggle()
  end, { desc = "Lazygit" })
end

require("oil").setup({
  default_file_explorer = true,
  columns = { "icon" },
  view_options = { show_hidden = true },
  float = { padding = 2, border = "rounded" },
  keymaps = { ["q"] = "actions.close" },
})

vim.keymap.set("n", "-", "<cmd>Oil<cr>", { desc = "Open parent directory" })
vim.keymap.set("n", "<leader>e", function()
  require("oil").open_float()
end, { desc = "File explorer" })
