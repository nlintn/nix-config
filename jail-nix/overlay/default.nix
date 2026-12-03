jail: final: prev:

let
  lib = prev.lib;
  f =
    pkgs:
    lib.mapAttrs (
      n: v:
      (
        if lib.isList v then
          jail pkgs.${n} v
        else
          (lib.makeExtensible (_: pkgs.${n})).extend (_: prev: f prev v)
      )
    );
in
f prev (import ./packages.nix final jail.combinators)
