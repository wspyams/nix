{ pkgs, ... }:
{
  environment.systemPackages = [
    (pkgs.nixpaks.obs-studio.override {
      plugins = with pkgs.obs-studio-plugins; [
        obs-pipewire-audio-capture
        obs-vaapi
      ];
    })
  ];
}
