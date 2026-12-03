{
  config,
  lib,
  pkgs,
  ...
}@args:

let
  cfg = config.programs.firefox;
in
{
  programs.firefox = {
    enable = true;
    package = pkgs.firefox.expandJail (
      combinators:
      with combinators;
      [
        full-nix-store
        (readonly (noescape "~/.mozilla/native-messaging-hosts"))
        (readwrite cfg.configPath)
        (
          lib.filterAttrs (_: v: v.settings ? "browser.backup.location") cfg.profiles
          |> lib.mapAttrsToList (_: v: readwrite v.settings."browser.backup.location")
          |> compose
        )
      ]
      ++ (lib.optional (
        config.programs.keepassxc.enable && config.programs.keepassxc.settings.Browser.Enabled or false
      ) (host-run "app/org.keepassxc.KeePassXC" false))
      ++ (lib.optional (
        config.programs.vicinae.enable && config.programs.vicinae.enableFirefoxIntegration
      ) (host-run "vicinae" false))
    );
    configPath = "${config.xdg.configHome}/mozilla/firefox";
    policies = {
      "3rdparty".Extensions = import ./extensionSettings.nix args;
    };
    profiles =
      let
        profiles = {
          test = { };
          default = import ./profiles/default args;
        };
      in
      (profiles |> lib.filterAttrs (_: v: v.isDefault or false) |> lib.mapAttrs (_: v: v // { id = 0; }))
      // (
        profiles
        |> lib.filterAttrs (_: v: !v.isDefault or false)
        |> lib.attrsToList
        |> lib.imap1 (
          i:
          {
            name,
            value,
          }:
          {
            inherit name;
            value = value // {
              id = i;
            };
          }
        )
        |> lib.listToAttrs
      );
  };

  home.sessionVariables.BROWSER = lib.getExe cfg.package |> lib.baseNameOf;
}
