require("catppuccin").setup({
  flavour = "mocha",
  transparent_background = false,
  styles = {
    comments = { "italic" },
    conditionals = { "italic" },
    loops = {},
  },
  integrations = {
    alpha = true,
    blink_cmp = true,
    flash = true,
    fzf = true,
    gitsigns = true,
    grug_far = true,
    indent_blankline = true,
    navic = true,
    notify = true,
    nvim_surround = true,
    render_markdown = true,
    telescope = true,
    which_key = true,
  },
})

vim.cmd.colorscheme("catppuccin-nvim")
