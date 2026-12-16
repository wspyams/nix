{ myvars, pkgs, ... }:
let
  inherit (myvars.identity) user;

  treesitter = pkgs.vimPlugins.nvim-treesitter.withPlugins (
    p: with p; [
      astro
      bash
      c
      caddy
      cmake
      comment
      cpp
      css
      diff
      dockerfile
      elixir
      git_config
      git_rebase
      gitattributes
      gitcommit
      gitignore
      go
      gomod
      gosum
      gowork
      gotmpl
      hcl
      helm
      html
      http
      java
      javascript
      json
      json5
      jsonnet
      just
      kitty
      kotlin
      lua
      luadoc
      make
      markdown
      markdown_inline
      ninja
      nix
      php
      prisma
      proto
      python
      query
      rasi
      regex
      ruby
      rust
      scss
      sql
      svelte
      terraform
      toml
      tsx
      typescript
      vim
      vimdoc
      vue
      xml
      yaml
      zig
      zsh
    ]
  );

  plugins = with pkgs.vimPlugins; [
    # colours + chrome
    catppuccin-nvim
    nvim-web-devicons
    lualine-nvim
    bufferline-nvim
    alpha-nvim
    nvim-notify
    indent-blankline-nvim
    nvim-colorizer-lua
    nvim-navic

    # editing
    plenary-nvim
    telescope-nvim
    telescope-fzf-native-nvim
    telescope-ui-select-nvim
    which-key-nvim
    gitsigns-nvim
    nvim-surround
    nvim-autopairs
    flash-nvim
    nvim-ts-autotag
    render-markdown-nvim
    grug-far-nvim
    oil-nvim
    toggleterm-nvim
    trouble-nvim
    conform-nvim

    # language support
    nvim-lspconfig
    blink-cmp
    friendly-snippets
    nvim-treesitter-textobjects
    treesitter
  ];
in
{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withNodeJs = true;
    withPython3 = true;
    configure = {
      customLuaRC = ''
        vim.opt.rtp:prepend("${./neovim}")
        require("config")
      '';
      packages.myVimPackage.start = plugins;
    };
  };

  hjem.users.${user}.packages = with pkgs; [
    # Language servers
    nil
    lua-language-server
    basedpyright
    ruff
    rust-analyzer
    clang-tools
    gopls
    go
    typescript-language-server
    vscode-langservers-extracted
    tailwindcss-language-server
    emmet-language-server
    vue-language-server
    svelte-language-server
    astro-language-server
    bash-language-server
    yaml-language-server
    taplo
    marksman
    dockerfile-language-server
    zls
    jdt-language-server
    kotlin-language-server
    ruby-lsp
    intelephense
    elixir-ls
    sqls
    terraform-ls
    helm-ls
    jsonnet-language-server
    cmake-language-server
    vim-language-server

    # Formatters
    stylua
    nixfmt
    ruff
    rustfmt
    gotools
    gofumpt
    prettier
    shfmt

    # Telescope's search backends and the git UI
    ripgrep
    fd
    lazygit
  ];
}
