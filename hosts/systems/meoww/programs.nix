{
  pkgs,
  lib,
  ...
}:

{
  environment.systemPackages = with pkgs; [
    arp-scan
    powertop
    psmisc
    tcpdump
  ];

  programs = {
    gdk-pixbuf.modulePackages = [ pkgs.librsvg ]; # else no svgs in gtk apps
    ausweisapp = {
      enable = true;
      openFirewall = true;
    };
    nix-ld.enable = true;
    wireshark.enable = true;
    xfconf.enable = true;
    zsh.enable = true;
  };
}
