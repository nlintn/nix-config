{
  genSpecialArgs,
  home-manager,
  lib,
}:

(lib.readDir ./users)
|> lib.mapAttrs (
  n: _:
  let
    extraSpecialArgs = genSpecialArgs {
      hmUsername = n;
      pkgs-default = extraSpecialArgs.pkgs-unstable;
    };
    pkgs = extraSpecialArgs.pkgs-default;
  in
  home-manager.lib.homeManagerConfiguration {
    inherit extraSpecialArgs pkgs;
    modules = [
      ./users/${n}
      ./common.nix
    ];
  }
)
