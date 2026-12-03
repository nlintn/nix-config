{
  config,
  inputs,
  ...
}:

{
  common.setNixRegistry = true;

  system.autoUpgrade = {
    enable = true;
    dates = "daily";
    flags = [
      "--update-input nixpkgs"
      "--update-input nixpkgs-stable"
      "--update-input nixpkgs-overlay"
      "-L"
      "--no-write-lock-file"
      "--option max-jobs 1"
      "--option cores 1"
    ];
    flake = inputs.self.outPath;
  };

  nix = {
    settings = {
      secret-key-files = [
        config.age.secrets."nix-key-meoww".path
      ];
    };

    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };
}
