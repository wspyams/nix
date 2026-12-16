require("nvim-autopairs").setup({ check_ts = true })
require("nvim-surround").setup()
require("nvim-ts-autotag").setup()

require("flash").setup()

local map = vim.keymap.set

map({ "n", "x", "o" }, "s", function()
  require("flash").jump()
end, { desc = "Flash" })

map({ "n", "x", "o" }, "S", function()
  require("flash").treesitter()
end, { desc = "Flash Treesitter" })

require("render-markdown").setup()

require("grug-far").setup()

map("n", "<leader>sr", function()
  require("grug-far").open({ prefills = { search = vim.fn.expand("<cword>") } })
end, { desc = "Search and replace" })
