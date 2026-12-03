{
  lib,
  pkgs,
  ...
}:

{
  home.packages = [
    (pkgs.steam.override (prev: {
      extraEnv = prev.extraEnv or { } // {
        STEAM_EXTRA_COMPAT_TOOLS_PATHS = lib.makeSearchPathOutput "steamcompattool" "" [
          pkgs.proton-ge-bin
        ];
      };
    }))
  ];
}
