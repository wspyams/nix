vim.treesitter.language.register("terraform", { "tf", "terraform-vars" })

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("YamilTreesitter", { clear = true }),
  callback = function(event)
    pcall(vim.treesitter.start, event.buf)
  end,
})

require("nvim-treesitter-textobjects").setup({
  select = { lookahead = true },
  move = { set_jumps = true },
})

local select = require("nvim-treesitter-textobjects.select")
local move = require("nvim-treesitter-textobjects.move")
local map = vim.keymap.set

-- Select
map({ "x", "o" }, "af", function()
  select.select_textobject("@function.outer", "textobjects")
end, { desc = "Select outer function" })

map({ "x", "o" }, "if", function()
  select.select_textobject("@function.inner", "textobjects")
end, { desc = "Select inner function" })

map({ "x", "o" }, "ac", function()
  select.select_textobject("@class.outer", "textobjects")
end, { desc = "Select outer class" })

map({ "x", "o" }, "ic", function()
  select.select_textobject("@class.inner", "textobjects")
end, { desc = "Select inner class" })

map({ "x", "o" }, "aa", function()
  select.select_textobject("@parameter.outer", "textobjects")
end, { desc = "Select outer parameter" })

map({ "x", "o" }, "ia", function()
  select.select_textobject("@parameter.inner", "textobjects")
end, { desc = "Select inner parameter" })

map({ "x", "o" }, "al", function()
  select.select_textobject("@loop.outer", "textobjects")
end, { desc = "Select outer loop" })

map({ "x", "o" }, "il", function()
  select.select_textobject("@loop.inner", "textobjects")
end, { desc = "Select inner loop" })

-- Move
map({ "n", "x", "o" }, "]f", function()
  move.goto_next_start("@function.outer", "textobjects")
end, { desc = "Next function" })

map({ "n", "x", "o" }, "]F", function()
  move.goto_next_end("@function.outer", "textobjects")
end, { desc = "Next function end" })

map({ "n", "x", "o" }, "[f", function()
  move.goto_previous_start("@function.outer", "textobjects")
end, { desc = "Previous function" })

map({ "n", "x", "o" }, "[F", function()
  move.goto_previous_end("@function.outer", "textobjects")
end, { desc = "Previous function end" })

map({ "n", "x", "o" }, "]t", function()
  move.goto_next_start("@class.outer", "textobjects")
end, { desc = "Next class" })

map({ "n", "x", "o" }, "[t", function()
  move.goto_previous_start("@class.outer", "textobjects")
end, { desc = "Previous class" })
