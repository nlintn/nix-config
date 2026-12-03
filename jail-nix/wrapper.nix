jail-nix: pkgs:

let
  jail-nix-patched = import (pkgs.applyPatches {
    name = "source";
    src = jail-nix;
    patches = [ ./dbus-portal-id.patch ];
  }) { };

  lib = pkgs.lib;
  jail-unwrapped = jail-nix-patched.extend {
    inherit pkgs;
    additionalCombinators = import ./combinators.nix pkgs;
    basePermissions = combinators: [ combinators.base-min ];
  };

  jail-wrapped = jail-unwrapped // {
    unwrapped = jail-unwrapped;
    wrapped = jail-wrapped;
    expand = pkg: permissions: jail-wrapped pkg (pkg.permissions ++ permissions);
    __functor =
      self: pkg: permissions:
      let
        # Don't jail recursively
        unjailed = pkg.unjailed or pkg;

        outputs = unjailed.outputs;

        # Wrap every file in bin/ and libexec/, preserving the directory it
        # originally lived in (e.g. bin/foo and libexec/foo/bar).
        jailDirs = [
          "bin"
          "libexec"
        ];

        exeEntries = lib.concatMap (
          o:
          lib.concatMap (
            dir:
            let
              dirPath = "${unjailed.${o}}/${dir}";
            in
            lib.optionals (lib.pathExists dirPath) (
              lib.map (exe: {
                inherit o exe;
                rel = lib.removePrefix "${unjailed.${o}}/" exe;
                name = lib.baseNameOf exe;
              }) (lib.filesystem.listFilesRecursive dirPath)
            )
          ) jailDirs
        ) outputs;

        jailedEntries = lib.map (
          entry:
          entry
          // {
            # Pass the specific file so each wrapper runs its own executable
            # rather than the package's meta.mainProgram.
            jailed = self.unwrapped entry.name entry.exe permissions;
          }
        ) exeEntries;

        # Shell variable for the output corresponding to `o`, e.g. $out or $dev.
        outputVar = o: "$" + o;

        substitutions = lib.map (o: {
          from = toString unjailed.${o};
          to = outputVar o;
        }) outputs;

        outputDirs = lib.concatMapStringsSep " " (o: ''"${outputVar o}"'') outputs;
        grepPatterns = lib.concatMapStringsSep " " (s: "-e ${lib.escapeShellArg s.from}") substitutions;
        sedArgs = lib.concatMapStringsSep " " (
          s: ''-e "s|${lib.escapeRegex s.from}|${s.to}|g"''
        ) substitutions;

        rewriteDesktopItem =
          item:
          if !(lib.isAttrs item) || !(item ? outPath) then
            item
          else
            let
              pathReplacements = lib.map (o: {
                from = toString unjailed.${o};
                to = toString jailed.${o};
              }) outputs;

              replacePaths =
                text:
                lib.replaceStrings (lib.map (r: r.from) pathReplacements) (lib.map (r: r.to) pathReplacements) text;

              rewrittenText = if item ? text && builtins.isString item.text then replacePaths item.text else null;

              copyAndRewrite = pkgs.runCommandLocal (item.name or "desktop-item") { } ''
                mkdir -p "$out"
                cp -r ${item}/. "$out"/
                chmod -R u+w "$out"
                ${lib.concatMapStrings (o: ''
                  ${lib.getExe' pkgs.findutils "find"} "$out" -type f -print0 |
                    ${lib.getExe' pkgs.findutils "xargs"} -0 -r ${lib.getExe pkgs.gnused} -i \
                      -e "s|${lib.escapeRegex (toString unjailed.${o})}|${toString jailed.${o}}|g" --
                '') outputs}
              '';
            in
            if rewrittenText != null then
              if rewrittenText == item.text then
                item
              else if item ? destination then
                pkgs.writeTextFile {
                  inherit (item) name destination;
                  text = rewrittenText;
                }
              else
                copyAndRewrite
            else
              copyAndRewrite;

        jailed = (
          pkgs.runCommandLocal "${unjailed.name}-jailed"
            {
              inherit (unjailed)
                meta
                outputs
                ;
              passthru = lib.mergeAttrsList [
                (unjailed.passthru or { })
                {
                  inherit jailed unjailed permissions;
                  expandJail =
                    additionalPermissions:
                    self unjailed (
                      if lib.isList permissions && lib.isList additionalPermissions then
                        permissions ++ additionalPermissions
                      else if lib.isList permissions then
                        (combinators: permissions ++ additionalPermissions combinators)
                      else if lib.isList additionalPermissions then
                        (combinators: permissions combinators ++ additionalPermissions)
                      else
                        (combinators: permissions combinators ++ additionalPermissions combinators)
                    );
                }

                (lib.optionalAttrs (unjailed ? withPackages) {
                  withPackages = args: self (unjailed.passthru.withPackages args) permissions;
                })
                (lib.optionalAttrs (unjailed ? withPlugins) {
                  withPlugins = args: self (unjailed.passthru.withPlugins args) permissions;
                })
                (lib.optionalAttrs (unjailed ? withAddons) {
                  withAddons = args: self (unjailed.passthru.withAddons args) permissions;
                })

                # (lib.optionalAttrs (unjailed ? name) { inherit (unjailed) name; })
                (lib.optionalAttrs (unjailed ? pname) { inherit (unjailed) pname; })
                (lib.optionalAttrs (unjailed ? version) { inherit (unjailed) version; })
                (lib.optionalAttrs (unjailed ? src) { inherit (unjailed) src; })

                (lib.optionalAttrs (unjailed ? desktopItem) {
                  desktopItem = rewriteDesktopItem unjailed.desktopItem;
                })
                (lib.optionalAttrs (unjailed ? desktopItems) {
                  desktopItems =
                    if lib.isList unjailed.desktopItems then
                      lib.map rewriteDesktopItem unjailed.desktopItems
                    else
                      rewriteDesktopItem unjailed.desktopItems;
                })

                # Preserve package-level `override` while re-jailing the result.
                (lib.optionalAttrs (unjailed ? override) {
                  override = {
                    __functionArgs = lib.functionArgs unjailed.override;
                    __functor = _: args: self (unjailed.override args) permissions;
                  };
                })
                (lib.optionalAttrs (unjailed ? overrideAttrs) {
                  overrideAttrs = args: self (unjailed.overrideAttrs args) permissions;
                })
              ];
              # The result is only a tree of symlinks, so there is nothing to patch or strip.
              dontFixup = true;
            }
            ''
              ${lib.concatLines (
                lib.map (o: ''
                  mkdir -p "${outputVar o}"
                  ${lib.getExe pkgs.lndir} -silent ${unjailed.${o}} "${outputVar o}"
                '') outputs
              )}

              # Route each wrapped executable through its jail at the path it
              # originally occupied. This also handles libexec/ without exposing
              # those helpers in bin/.
              ${lib.concatLines (
                lib.map (e: ''
                  dst=${outputVar e.o}
                  mkdir -p "$dst"/${lib.escapeShellArg (lib.dirOf e.rel)}
                  ln -sfn ${lib.escapeShellArg "${e.jailed}/bin/${e.name}"} "$dst"/${lib.escapeShellArg e.rel}
                '') jailedEntries
              )}

              # Rewrite references to any output of the unjailed package in
              # launcher metadata to the matching output of this jail.
              while IFS= read -r -d "" file; do
                ${lib.getExe pkgs.gnused} -i \
                  ${sedArgs} \
                  "$file"
              done < <(
                for dir in ${outputDirs}; do
                  [ -d "$dir" ] || continue
                  ${lib.getExe pkgs.findutils} "$dir" \
                    \( -path "$dir/bin" -o -path "$dir/nix-support" \) -prune -o \
                    -xtype f \
                    \( -name '*.desktop' \
                       -o -path '*/dbus-1/services/*' \
                       -o -path '*/systemd/*' \) \
                    -print0
                done |
                ${lib.getExe' pkgs.findutils "xargs"} -0 -r \
                  ${lib.getExe pkgs.gnugrep} -FIlZ ${grepPatterns} -- \
                  || true
              )
            ''
        );
      in
      jailed;
  };
in
jail-wrapped
