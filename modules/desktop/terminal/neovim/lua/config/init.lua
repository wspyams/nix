require("config.options")
require("config.keymaps")
require("config.autocmds")

for _, plugin in ipairs({
  "colorscheme",
  "ui",
  "telescope",
  "treesitter",
  "completion",
  "lsp",
  "git",
  "editing",
  "terminal",
  "whichkey",
}) do
  require("plugins." .. plugin)
end

-- Loaded last so blink's capabilities attach to every server.
require("config.lsp")
