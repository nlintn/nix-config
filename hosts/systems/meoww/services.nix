{
  pkgs,
  ...
}:

{
  services = {
    accounts-daemon.enable = true;
    blueman.enable = true; # bluetooth manager
    earlyoom = {
      enable = true;
      enableNotifications = true;
    };
    libinput = {
      enable = true;
      mouse.accelProfile = "flat";
      touchpad.accelProfile = "adaptive";
    };
    pcscd.enable = true; # smart cards

    usbguard = {
      enable = true;
      dbus.enable = true;
      IPCAllowedGroups = [ "wheel" ];
    };

    # fs stuff
    gvfs.enable = true; # for trash etc
    udisks2.enable = true; # for hot plugging usb storage etc

    # printing
    printing = {
      enable = true;
      browsing = true;
      defaultShared = true;
      drivers = [ pkgs.canon-cups-ufr2 ];
    };
    ipp-usb.enable = true;
    avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
  };

  hardware.sane = {
    enable = true;
  };
  hardware.sane.extraBackends = [ pkgs.sane-airscan ];
  services.udev.packages = [ pkgs.sane-airscan ];
}
