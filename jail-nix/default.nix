jail-nix:

final: prev:

let
  jail = import ./wrapper.nix jail-nix final;
in
import ./overlay jail final prev
// {
  inherit jail;
}
