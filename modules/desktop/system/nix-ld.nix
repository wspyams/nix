{ pkgs, ... }:
{
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc
      zlib
      zstd
      openssl
      curl
      glib
      icu
      libxml2
      libxcrypt
      fuse3
      libGL
      freetype
      fontconfig
      vulkan-loader
      alsa-lib
      libpulseaudio
      xz
      expat
      nss
      nspr
      dbus
      libx11
      libxcursor
      libxrandr
      libxi
      libxext
      libxfixes
      libxcomposite
      libxdamage
      libxtst
      libxscrnsaver
      libxrender
      libxcb
      libxkbcommon
      wayland
    ];
  };
}
