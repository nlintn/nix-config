{
  config,
  lib,
  osConfig ? null,
  pkgs,
  userSettings,
  ...
}@args:

{
  imports = [
    ../common/wayland.nix

    ../common/avizo.nix
    ../common/gtk-theme.nix
    ../common/vicinae.nix
    ../common/swaync

    ./hypridle.nix
    ./hyprmon.nix
    ./swaylock
    ./waybar
  ];

  programs = {
    satty = {
      enable = true;
      settings.general = {
        fullscreen = false;
        resize.mode = "smart";
        floating-hack = true;
        copy-command = lib.getExe' pkgs.wl-clipboard "wl-copy";
        output-filename = "${config.xdg.userDirs.pictures}/Screenshots/screen-%Y%m%d-%H%M%S.png";
      };
    };
    swaybg = {
      enable = true;
      image.path = userSettings.wallpaper;
    };
  };

  services = {
    blueman-applet.enable = true;
    network-manager-applet.enable = true;
    polkit-gnome.enable = true;
    wayland-pipewire-idle-inhibit.enable = true;
  };

  wayland.windowManager.hyprland = {
    enable = true;

    xwayland.enable = true;
    systemd = {
      enable = !(osConfig.programs.hyprland.withUWSM or false);
      variables = [ "--all" ];
    };

    extraLuaFiles = {
      functions = {
        content = ./functions.lua;
        autoLoad = false;
      };
      bindings = ''
        functions = require("functions");
      '';
    };
    settings = import ./hypr-settings.nix args;

    xdph.settings = {
      screencopy = {
        custom_picker_binary = lib.getExe pkgs.hyprland-preview-share-picker;
      };
    };
  };

  xdg.portal = {
    enable = lib.mkDefault true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
    ]; # hyprland already auto added
    config."hyprland" = {
      default = [
        "hyprland"
        "gtk"
      ];
    };
    xdgOpenUsePortal = true;
  };

  xdg.configFile."hypr/hyprtoolkit.conf".text = lib.generators.toKeyValue { } (
    with config.colorScheme.palette;
    {
      background = "0xff${base00}";
      base = "0xff${base01}";
      text = "0xff${base05}";
      alternate_base = "0xff${base02}";
      bright_text = "0xff${base06}";
      accent = "0xff${base0E}";
      accent_secondary = "0xff${base0F}";
    }
  );

  home.sessionVariables.GTK_IM_MODULE = "simple";
}
