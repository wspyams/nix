require("nvim-web-devicons").setup({ default = true })

local navic = require("nvim-navic")
navic.setup({
  separator = "  ",
  highlight = true,
  depth_limit = 5,
})

local notify = require("notify")
notify.setup({ stages = "fade_in_slide_out", timeout = 2500 })
vim.notify = notify

require("ibl").setup({
  indent = { char = "│" },
  scope = { enabled = true, show_start = false, show_end = false },
  exclude = {
    filetypes = {
      "alpha",
      "help",
      "oil",
      "toggleterm",
      "Trouble",
      "trouble",
      "lazy",
      "mason",
    },
  },
})

require("colorizer").setup()

require("lualine").setup({
  options = {
    theme = "auto",
    globalstatus = true,
    section_separators = "",
    component_separators = "|",
    disabled_filetypes = {
      statusline = { "alpha" },
      winbar = { "alpha" },
    },
  },
  sections = {
    lualine_a = { "mode" },
    lualine_b = {
      { "branch", icon = "" },
      { "diff" },
      { "diagnostics" },
    },
    lualine_c = {
      {
        "filename",
        path = 1,
        symbols = { modified = " ●", readonly = " ", unnamed = "[No Name]" },
      },
    },
    lualine_x = { "encoding", "fileformat", "filetype" },
    lualine_y = { "progress" },
    lualine_z = { "location" },
  },
  winbar = {
    lualine_c = {
      { navic.get_location, cond = navic.is_available },
    },
  },
  inactive_winbar = {
    lualine_c = { { "filename", path = 1 } },
  },
})

require("bufferline").setup({
  options = {
    mode = "buffers",
    diagnostics = "nvim_lsp",
    show_buffer_close_icons = true,
    show_close_icon = false,
    separator_style = "thin",
    always_show_bufferline = true,
    offsets = {
      { filetype = "oil", text = "Explorer", text_align = "left", separator = true },
    },
    custom_filter = function(bufnr)
      return vim.bo[bufnr].filetype ~= "alpha"
    end,
  },
  highlights = require("catppuccin.special.bufferline").get_theme(),
})

vim.keymap.set("n", "<leader>bn", "<cmd>BufferLineCycleNext<CR>", { desc = "Next buffer" })
vim.keymap.set("n", "<leader>bp", "<cmd>BufferLineCyclePrev<CR>", { desc = "Previous buffer" })
vim.keymap.set("n", "<leader>bP", "<cmd>BufferLinePick<CR>", { desc = "Pick buffer" })

-- Dashboard
local alpha = require("alpha")
local dashboard = require("alpha.themes.dashboard")

dashboard.section.header.val = {
  [[███╗   ██╗██╗   ██╗██╗███╗   ███╗]],
  [[████╗  ██║██║   ██║██║████╗ ████║]],
  [[██╔██╗ ██║██║   ██║██║██╔████╔██║]],
  [[██║╚██╗██║╚██╗ ██╔╝██║██║╚██╔╝██║]],
  [[██║ ╚████║ ╚████╔╝ ██║██║ ╚═╝ ██║]],
  [[╚═╝  ╚═══╝  ╚═══╝  ╚═╝╚═╝     ╚═╝]],
}

dashboard.section.buttons.val = {
  dashboard.button("f", "  Find file", "<cmd>Telescope find_files<cr>"),
  dashboard.button("g", "  Live grep", "<cmd>Telescope live_grep<cr>"),
  dashboard.button("r", "  Recent files", "<cmd>Telescope oldfiles<cr>"),
  dashboard.button("n", "  New file", "<cmd>enew<cr>"),
  dashboard.button("q", "  Quit", "<cmd>qa<cr>"),
}

dashboard.section.footer.opts.hl = "Comment"

alpha.setup(dashboard.opts)
