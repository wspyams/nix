{
  programs.starship = {
    enable = true;
    enableBashIntegration = false;

    settings = {
      add_newline = false;
      format = "$username$hostname$directory$git_branch$git_state$git_status$nix_shell$jobs$cmd_duration$line_break$character";

      directory = {
        style = "bold mauve";
        truncation_length = 4;
        read_only = " ";
        read_only_style = "red";
      };
      username.format = "[$user]($style)@";
      hostname.format = "[$hostname]($style) ";
      git_branch = {
        symbol = " ";
        style = "pink";
        format = "[$symbol$branch]($style) ";
      };
      git_state.style = "yellow";
      git_status.style = "peach";
      nix_shell = {
        symbol = " ";
        style = "sapphire";
        format = "[$symbol$state]($style) ";
      };
      jobs.style = "blue";
      cmd_duration = {
        style = "overlay1";
        format = "[$duration]($style)";
      };
      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
        vimcmd_symbol = "[❮](bold mauve)";
      };

      palette = "catppuccin_mocha";
      palettes.catppuccin_mocha = {
        rosewater = "#f5e0dc";
        flamingo = "#f2cdcd";
        pink = "#f5c2e7";
        mauve = "#cba6f7";
        red = "#f38ba8";
        maroon = "#eba0ac";
        peach = "#fab387";
        yellow = "#f9e2af";
        green = "#a6e3a1";
        teal = "#94e2d5";
        sky = "#89dceb";
        sapphire = "#74c7ec";
        blue = "#89b4fa";
        lavender = "#b4befe";
        text = "#cdd6f4";
        overlay1 = "#7f849c";
        base = "#1e1e2e";
        mantle = "#181825";
        crust = "#11111b";
      };
    };
  };
}
