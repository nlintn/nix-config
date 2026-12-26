{
  ...
}:

{
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.graphics.enable = true;
  hardware.nvidia = {
    branch = "legacy_580";
    open = false;
    nvidiaPersistenced = true;
    powerManagement.enable = true;
  };
}
