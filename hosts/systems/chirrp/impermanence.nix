{
  config,
  inputs,
  lib,
  ...
}:

{
  imports = [
    inputs.impermanence.nixosModules.impermanence
  ];

  fileSystems."/nix".neededForBoot = true;
  environment.persistence."/nix/persist/system" = {
    hideMounts = true;
    directories =
      [
        "/var/log"
        "/var/lib"
        config.boot.lanzaboote.pkiBundle
        "/root"
      ]
      |> lib.unique;
    files =
      [
        "/etc/machine-id"
      ]
      ++ (lib.map (v: v.path) config.services.openssh.hostKeys)
      ++ config.boot.initrd.network.ssh.hostKeys
      # ++ config.age.identityPaths
      |> lib.unique;
  };
  age.identityPaths = [ "/nix/persist/system/etc/ssh/ssh_host_ed25519_key" ];
}
