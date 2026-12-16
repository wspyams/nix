local capabilities = require("blink.cmp").get_lsp_capabilities()
vim.lsp.config("*", { capabilities = capabilities })

-- Nix / Lua -----------------------------------------------------------------
vim.lsp.config("lua_ls", {
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      workspace = {
        checkThirdParty = false,
        library = vim.api.nvim_get_runtime_file("", true),
      },
      diagnostics = { globals = { "vim" } },
      telemetry = { enable = false },
      hint = { enable = true },
    },
  },
})

-- Python --------------------------------------------------------------------
vim.lsp.config("basedpyright", {
  settings = {
    basedpyright = {
      analysis = {
        typeCheckingMode = "standard",
        autoSearchPaths = true,
        useLibraryCodeForTypes = true,
        diagnosticMode = "openFilesOnly",
      },
    },
  },
})

-- Rust / C / C++ / Go -------------------------------------------------------
vim.lsp.config("rust_analyzer", {
  settings = {
    ["rust-analyzer"] = {
      cargo = { allFeatures = true },
      inlayHints = {
        bindingModeHints = { enable = false },
        closureReturnTypeHints = { enable = "with_block" },
      },
    },
  },
})

vim.lsp.config("clangd", {
  cmd = {
    "clangd",
    "--background-index",
    "--clang-tidy",
    "--header-insertion=iwyu",
    "--completion-style=detailed",
  },
})

vim.lsp.config("gopls", {
  settings = {
    gopls = {
      usePlaceholders = true,
      completeUnimported = true,
      analyses = { unusedparams = true },
      gofumpt = true,
    },
  },
})

-- Web -----------------------------------------------------------------------
vim.lsp.config("ts_ls", {
  settings = {
    typescript = {
      updateImportsOnFileMove = { enabled = "always" },
      inlayHints = {
        enumMemberValues = { enabled = true },
        functionLikeReturnTypes = { enabled = true },
        parameterNames = { enabled = "literals" },
        variableTypes = { enabled = true },
      },
    },
    javascript = {
      updateImportsOnFileMove = { enabled = "always" },
    },
  },
})

vim.lsp.config("tailwindcss", {
  settings = {
    tailwindCSS = {
      includeLanguages = { elixir = "html-eex", heex = "html-eex" },
      experimental = { classRegex = { "tw`([^`]*)", 'class:?\\s*"([^"]*)"' } },
    },
  },
})

vim.lsp.config("emmet_language_server", {
  filetypes = {
    "css",
    "eruby",
    "html",
    "javascript",
    "javascriptreact",
    "less",
    "sass",
    "scss",
    "svelte",
    "typescriptreact",
    "vue",
  },
})

-- Config formats ------------------------------------------------------------
vim.lsp.config("yamlls", {
  settings = {
    yaml = { keyOrdering = false, format = { enable = false }, validate = true },
  },
})

vim.lsp.config("jsonls", {
  settings = { json = { validate = { enable = true } } },
})

vim.lsp.config("dockerls", {
  settings = {
    docker = {
      languageserver = { formatter = { ignoreMultilineInstructions = true } },
    },
  },
})

-- Neovim 0.12 detects `.tf` as `tf`, which terraform-ls does not claim.
vim.lsp.config("terraformls", {
  filetypes = { "terraform", "terraform-vars", "tf" },
})

-- PHP -----------------------------------------------------------------------
vim.lsp.config("intelephense", {
  settings = {
    intelephense = {
      files = { maxSize = 5000000 },
      environment = { phpVersion = "8.3" },
    },
  },
})

vim.lsp.enable({
  "lua_ls",
  "nil_ls",
  "basedpyright",
  "ruff",
  "rust_analyzer",
  "clangd",
  "gopls",
  "ts_ls",
  "html",
  "cssls",
  "jsonls",
  "tailwindcss",
  "emmet_language_server",
  "vue_ls",
  "svelte",
  "astro",
  "bashls",
  "yamlls",
  "taplo",
  "marksman",
  "dockerls",
  "zls",
  "jdtls",
  "kotlin_language_server",
  "ruby_lsp",
  "intelephense",
  "elixirls",
  "sqls",
  "terraformls",
  "helm_ls",
  "jsonnet_ls",
  "cmake",
  "vimls",
})

-- Buffer-local mappings. Neovim 0.11+ already provides `grn`, `gra`,
-- `grr`, `gri`, `grt`, `K`, and `[d`/`]d`; we only add the extras.
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("YamilLsp", { clear = true }),
  callback = function(event)
    local function map(keys, func, desc, mode)
      vim.keymap.set(mode or "n", keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
    end

    map("gd", vim.lsp.buf.definition, "Goto definition")
    map("gD", vim.lsp.buf.declaration, "Goto declaration")
    map("gI", vim.lsp.buf.implementation, "Goto implementation")
    map("gy", vim.lsp.buf.type_definition, "Goto type definition")
    map("K", vim.lsp.buf.hover, "Hover documentation")
    map("<C-k>", vim.lsp.buf.signature_help, "Signature help", "i")
    map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "v" })
    map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
    map("<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
    map("<leader>ci", function()
      local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf })
      vim.lsp.inlay_hint.enable(not enabled, { bufnr = event.buf })
    end, "Toggle inlay hints")

    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if client and client:supports_method("textDocument/documentHighlight", event.buf) then
      local highlight_group = vim.api.nvim_create_augroup("YamilLspHighlight" .. event.buf, { clear = true })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        buffer = event.buf,
        group = highlight_group,
        callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        buffer = event.buf,
        group = highlight_group,
        callback = vim.lsp.buf.clear_references,
      })
    end
  end,
})
