{
  ...
}:

{
  imports = [
    ./dns.nix
    ./tailscale.nix
  ];

  networking = {
    usePredictableInterfaceNames = true;

    networkmanager = {
      enable = true;
      wifi.powersave = true;
    };

    firewall.enable = true;
    nftables.enable = true;
  };

  systemd.services.NetworkManager-wait-online.enable = false;
}
