{
  config,
  lib,
  pkgs,
  ...
}:

let
  keepassxc_fdo =
    config.programs.keepassxc.enable && config.programs.keepassxc.settings.FdoSecrets.Enabled or false;
in
{
  programs.element-desktop = {
    enable = true;
    package = pkgs.element-desktop.expandJail (
      combinators:
      with combinators;
      lib.optional keepassxc_fdo (set-argv [
        "--password-store=gnome-libsecret"
        (noescape "\"$@\"")
      ])
    );
  };
}
