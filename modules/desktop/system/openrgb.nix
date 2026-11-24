{
  services.hardware.openrgb = {
    enable = true;
  };
  boot.kernelModules = [ "i2c-dev" ];
}
