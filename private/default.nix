pkgs:

let
  lib = pkgs.lib;
in
let
  self =
    lib.genAttrs' (lib.filesystem.listFilesRecursive ./.) (
      path:
      lib.nameValuePair (lib.removePrefix "${toString ./.}/" (toString path)) rec {
        status = self.status;
        mapOr =
          f: altVal:
          if self.status.unlocked then
            f path
          else
            lib.warn "GitCrypt not unlocked, using alternative value" altVal;
        callPackageOr = args: mapOr (path: pkgs.callPackage path args);
        importArgsOr = args: mapOr (path: import path args);
        importOr = mapOr import;
        pathOr = mapOr lib.id;
        readFileOr = mapOr lib.readFile;
      }
    )
    // {
      status = {
        unlocked =
          lib.readFile (
            pkgs.runCommandLocal "status" { }
              "test \"$(cat ${./status})\" = UNLOCKED && echo -n UNLOCKED > $out || echo -n LOCKED > $out"
          ) == "UNLOCKED";
        locked = !self.status.unlocked;
      };
    };
in
self
