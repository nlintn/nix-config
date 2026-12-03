pkgs:

combinators:
with combinators;
let
  lib = pkgs.lib;

  appDir = noescape "~/.app";
  runDir = noescape "\"\${XDG_RUNTIME_DIR:-/run/user/$UID}/.jail-nix\"";

  xdgBaseDirs = lib.mapAttrs (_: v: v // { path = "\"\${${v.var}:-~/${v.dir}}\""; }) {
    config = {
      var = "XDG_CONFIG_HOME";
      dir = ".config";
    };
    data = {
      var = "XDG_DATA_HOME";
      dir = ".local/share";
    };
    state = {
      var = "XDG_STATE_HOME";
      dir = ".local/state";
    };
    cache = {
      var = "XDG_CACHE_HOME";
      dir = ".cache";
    };
  };

in
rec {
  # Returns a subpath of the app's private app directory (`~/.app/<appId>/`)
  appdir-subpath =
    state: subPath: noescape "${escape appDir}/${escape state.appId}/${escape subPath}";

  # Returns a subpath of the app's private runtime directory (`/run/user/$UID/.jail-nix`)
  rundir-subpath =
    state: subPath: noescape "${escape runDir}/${escape state.appId}/${escape subPath}";

  # Sets up the app's private directories
  init-dirs =
    let
      f =
        hostPath: var:
        compose [
          (add-runtime "mkdir -p ${escape hostPath}")
          (readwrite hostPath)
          (set-env var hostPath)
        ];
      bind =
        write: create: src: dest:
        compose (
          (lib.optional create) (add-runtime "mkdir -p ${escape src}")
          ++ [
            ((if write then rw-bind else ro-bind) src dest)
          ]
        );
    in
    defer (
      state:
      compose (
        [
          (tmpfs appDir)
          (tmpfs runDir)
        ]
        ++ (lib.optional (state.privateBaseDirs or false)) (
          lib.mapAttrsToList (n: v: f (appdir-subpath state n) v.var) xdgBaseDirs |> compose
        )
        ++ (lib.map (
          {
            src,
            name,
            subpath,
            write,
            create,
          }:
          let
            dest =
              if (state.privateBaseDirs or false) then
                appdir-subpath state (noescape "${escape name}/${escape subpath}")
              else
                noescape "~/${xdgBaseDirs.${name}.dir}/${escape subpath}";
          in
          bind write create src dest
        ) state.baseDirBinds or [ ])
        ++ (lib.optional state.sharedRun or false) (f (rundir-subpath state "run") "XDG_RUNTIME_DIR")
        ++ (lib.map (
          {
            src,
            subpath,
            write,
            create,
          }:
          let
            dest =
              if state.sharedRun or false then
                rundir-subpath subpath
              else
                noescape "\"\${XDG_RUNTIME_DIR:-/run/user/$UID}/${escape subpath}\"";
          in
          bind write create src dest
        ) state.runDirBinds or [ ])
        ++ (lib.optional state.sharedTmp or false) (f (rundir-subpath state "tmp") "TMPDIR")
        ++ [
          (add-runtime "RUNTIME_ARGS+=(--remount-ro ${escape appDir} --remount-ro ${escape runDir})")
        ]
      ) state
    );

  # mounts the nix-store readonly and records that the full store is mounted, so
  # the runtime-closure combinator can skip its work.
  full-nix-store = compose [
    (state: state // { fullNixStore = true; })
    (readonly "/nix/store")
  ];

  # Minimal base with clear environment, see upstream `combinators.base`
  base-min = compose [
    reset
    bind-nix-store-runtime-closure
    init-dirs
    base
    fake-passwd
  ];

  # Minimal sandbox base for a Flatpak-style app id: tmpfs /tmp and home,
  # /proc, /dev, store, fake passwd, portal access and a sanitized environment.
  base-xdg =
    appId:
    compose (
      [
        reset
        (set-app-id appId)
        bind-nix-store-runtime-closure
        init-dirs
        (unsafe-add-raw-args "--proc /proc")
        (unsafe-add-raw-args "--dev /dev")
        (unsafe-add-raw-args "--tmpfs /tmp")
        (unsafe-add-raw-args "--tmpfs ~")
        (ro-bind "${pkgs.bash}/bin/sh" "/bin/sh")
        (add-path "/bin")
        (state: state // { additionalRuntimeClosures = state.additionalRuntimeClosures ++ [ pkgs.bash ]; })
        (add-pkg-deps [ pkgs.coreutils ])
        (add-pkg-deps (with pkgs; [ xdg-utils ]))
        fake-passwd
        (try-ro-bind "/etc/os-release" "/run/host/os-release")
        desktop-portal
      ]
      # Environment variables automatically unset by flatpak
      ++ (lib.map (var: unsafe-add-raw-args "--unsetenv ${var}") (
        [
          "PATH"
          "LD_LIBRARY_PATH"
          "LD_PRELOAD"
          "LD_AUDIT"
          "XDG_CONFIG_DIRS"
          "XDG_DATA_DIRS"
          "SHELL"
          "TEMP"
          "TEMPDIR"
          "TMP"
          "TMPDIR"
          "XDG_RUNTIME_DIR"
          "container"
          "TZDIR"
          "PYTHONPATH"
          "PYTHONPYCACHEPREFIX"
          "PERLLIB"
          "PERL5LIB"
          "XCURSOR_PATH"
          "GST_PLUGIN_PATH_1_0"
          "GST_REGISTRY"
          "GST_REGISTRY_1_0"
          "GST_PLUGIN_PATH"
          "GST_PLUGIN_SYSTEM_PATH"
          "GST_PLUGIN_SCANNER"
          "GST_PLUGIN_SCANNER_1_0"
          "GST_PLUGIN_SYSTEM_PATH_1_0"
          "GST_PRESET_PATH"
          "GST_PTP_HELPER"
          "GST_PTP_HELPER_1_0"
          "GST_INSTALL_PLUGINS_HELPER"
          "KRB5CCNAME"
          "XKB_CONFIG_ROOT"
          "GIO_EXTRA_MODULES"
          "GDK_BACKEND"
          "VK_ADD_DRIVER_FILES"
          "VK_ADD_LAYER_PATH"
          "VK_DRIVER_FILES"
          "VK_ICD_FILENAMES"
          "VK_LAYER_PATH"
          "__EGL_EXTERNAL_PLATFORM_CONFIG_DIRS"
          "__EGL_EXTERNAL_PLATFORM_CONFIG_FILENAMES"
          "__EGL_VENDOR_LIBRARY_DIRS"
          "__EGL_VENDOR_LIBRARY_FILENAMES"
        ]
        ++ (lib.mapAttrsToList (_: v: v.var) xdgBaseDirs)
      ))
      ++ (lib.mapAttrsToList (_: v: set-env "HOST_${v.var}" (noescape "\"\$${v.var}\""))) xdgBaseDirs
    );

  # Clears the environment before starting the jail.
  clearenv = unsafe-add-raw-args "--clearenv";

  # Grant read/write access to dconf
  dconf-write = compose [
    (dbus {
      talk = [
        "ca.desrt.dconf"
      ];
    })
    (host-xdg.config "dconf" false)
    (host-run "dconf" true)
  ];

  # Grants DBus access to the desktop portal.
  desktop-portal = state: dbus { talk = [ "org.freedesktop.portal.*" ]; } state;

  # Forwards `$PATH` with symlinks resolved, binding each entry read-only.
  fwd-path = compose [
    full-nix-store
    (add-path "\"$(printf '%s\\n' \"$PATH\" | tr ':' '\\n' | while IFS= read -r dir; do realpath -m \"$dir\"; done | paste -sd: -)\"")
    (readonly-paths-from-var "PATH" ":")
  ];

  # Same as the builtin gui combinator, but replaces
  # readonly-paths-from-var with resolved-paths-from-var. Profile
  # symlinks such as /etc/profiles/per-user/$USER/share are resolved
  # before entering the jail, so themes/icons/cursors can be found and
  # paths are not bind-mounted twice.
  gui-enhanced = compose [
    pulse
    pipewire
    wayland
    (runtime-deep-ro-bind (noescape "/etc/fonts"))
    (host-xdg.config "fontconfig" false)
    (host-xdg.data "fonts" false)
    (try-readonly (noescape "~/.fonts"))
    (host-xdg.config "dconf" false)
    (resolved-paths-from-var "XDG_CONFIG_DIRS" ":")
    (resolved-paths-from-var "XDG_DATA_DIRS" ":")
    # Without the dconf GSettings module, GSettings falls back to the
    # memory backend and ignores ~/.config/dconf.
    (resolved-paths-from-var "GIO_EXTRA_MODULES" ":")
    (try-fwd-env "GDK_BACKEND")
    (try-fwd-env "QT_QPA_PLATFORM")

    # Cursor
    (try-fwd-env "XCURSOR_THEME")
    (try-fwd-env "XCURSOR_SIZE")
    (resolved-paths-from-var "XCURSOR_PATH" " ")

    # Theme
    (try-fwd-env "GTK_THEME")
    (resolved-paths-from-var "GTK_PATH" ":")
    (host-xdg.config "gtk-2.0" false)
    (host-xdg.config "gtk-3.0" false)
    (host-xdg.config "gtk-4.0" false)
    (try-readonly (noescape "~/.icons"))
    (try-fwd-env "QT_QPA_PLATFORMTHEME")

    (try-fwd-env "GTK_A11Y")
  ];

  # Read-write gvfs access
  gvfs = compose [
    (host-run "gvfs" true)
    (host-run "gvfsd" true)
    (dbus { talk = [ "org.gtk.vfs.*" ]; })
  ];

  # Mounts a `0000`-permission tmpfs so the path cannot be accessed.
  inaccessible-path =
    path:
    compose [
      (unsafe-add-raw-args "--perms 0000")
      (tmpfs path)
    ];

  # Lets the app inhibit idle/screensaver over DBus.
  inhibit-idle = dbus {
    talk = [
      "org.freedesktop.ScreenSaver"
    ];
  };

  # Forwards locale-related environment variables.
  locale = compose (
    lib.map try-fwd-env [
      "LOCALE_ARCHIVE"
      "LOCALE_ARCHIVE_2_11"
      "LOCALE_ARCHIVE_2_27"
      "LC_CTYPE"
      "LC_NUMERIC"
      "LC_TIME"
      "LC_COLLATE"
      "LC_MONETARY"
      "LC_MESSAGES"
      "LC_PAPER"
      "LC_NAME"
      "LC_ADDRESS"
      "LC_TELEPHONE"
      "LC_MEASUREMENT"
      "LC_IDENTIFICATION"
      "LC_ALL"
      "LANG"
    ]
  );

  # Wires up the host Nix daemon and forwards Nix config files.
  nix-daemon = compose [
    full-nix-store
    (add-pkg-deps [ pkgs.nix ])
    (readwrite "/nix/var/nix/daemon-socket")
    (set-env "NIX_REMOTE" "daemon")
    (try-fwd-env "NIX_PATH")
    ("/etc/nix/nix.conf" |> try-readonly |> defer)
    ("/etc/nix/registry.json" |> try-readonly |> defer)
    (host-xdg.config "nix" false)
  ];

  # Persists a directory in `$HOME` under `~/.app/<appId>/persist` read-write.
  persist =
    dir: state:
    let
      hostPath = appdir-subpath state (noescape "persist/${escape dir}");
    in
    compose [
      (add-runtime "mkdir -p ${escape hostPath}")
      (rw-bind hostPath (noescape "~/${escape dir}"))
    ] state;

  # Don't persist and redirect the XDG base dirs to per-app directories.
  no-base-dirs = state: state // { privateBaseDirs = false; };

  # Like readonly-paths-from-var, but also rewrites the variable to the
  # resolved paths. This matters for variables such as XDG_DATA_DIRS
  # whose entries may be symlinks (profiles) that do not exist inside
  # the jail.
  resolved-paths-from-var =
    var: separator:
    compose [
      full-nix-store
      (add-runtime ''
        IFS=${lib.escapeShellArg separator} read -ra RESOLVED_DIRS <<< "''${${var}-}"
        if ((''${#RESOLVED_DIRS[@]})); then
          RESOLVED=()
          while IFS= read -r -d "" dir; do
            already_seen=0
            for existing in "''${RESOLVED[@]}"; do
              if [ "$existing" = "$dir" ]; then
                already_seen=1
                break
              fi
            done
            if [ "$already_seen" = 0 ]; then
              RUNTIME_ARGS+=(--ro-bind "$dir" "$dir")
              RESOLVED+=("$dir")
            fi
          done < <(realpath -ezq -- "''${RESOLVED_DIRS[@]}")
          if ((''${#RESOLVED[@]})); then
            RUNTIME_ARGS+=(--setenv ${var} "$(IFS=${lib.escapeShellArg separator}; printf '%s' "''${RESOLVED[*]}")")
          fi
        fi
      '')
    ];

  # Grants DBus access to the Secret Service (keyring).
  secret-service = dbus { talk = [ "org.freedesktop.secrets" ]; };

  # Sets the jail's app id (and `$FLATPAK_ID`) and grants ownership to the app's own bus name; may only be used once.
  set-app-id =
    appId:
    compose [
      (
        state:
        lib.throwIf (state ? appId) "Cannot use `set-app-id` more than once" (state // { inherit appId; })
      )
      (state: state // { privateBaseDirs = true; })
      (state: set-env "FLATPAK_ID" state.appId state)
      (state: dbus { own = [ "${state.appId}.*" ]; } state)
    ];

  # Mounts a shared temp dir at `/run/user/$UID/.jail-nix/<appId>/tmp` and sets `TMPDIR`
  shared-tmp = state: state // { sharedTmp = true; };

  # Mounts a shared run dir at `/run/user/$UID/.jail-nix/<appId>/run` and sets `XDG_RUNTIME_DIR`
  # WARNING: Breaks some stuff rn
  # shared-run = state: state // { sharedRun = true; };

  # Forwards `$SSH_AUTH_SOCK` and binds the agent socket read-write.
  ssh-agent = compose [
    (add-pkg-deps [ pkgs.openssh ])
    (fwd-env "SSH_AUTH_SOCK")
    (add-runtime ''
      if [ -e "$SSH_AUTH_SOCK" ]; then
        RUNTIME_ARGS+=(
          --ro-bind "$SSH_AUTH_SOCK" "$SSH_AUTH_SOCK"
        )
      fi
    '')
  ];

  # Binds the gpg-agent socket directory read-write.
  gpg-agent = compose [
    (add-pkg-deps [ pkgs.gnupg ])
    (add-runtime ''
      GPG_SOCKET_DIR="$(${lib.getExe' pkgs.gnupg "gpgconf"} --list-dirs socketdir 2>/dev/null || true)"
      if [ -d "$GPG_SOCKET_DIR" ]; then
        RUNTIME_ARGS+=(--bind "$GPG_SOCKET_DIR" "$GPG_SOCKET_DIR")
      fi
    '')
  ];

  # Exposes the host CUPS Unix socket for printing.
  cups = compose [
    (add-runtime ''
      cups_socket="''${CUPS_SERVER:-/var/run/cups/cups.sock}"
      if [ -e "$cups_socket" ]; then
        RUNTIME_ARGS+=(
          --ro-bind "$cups_socket" /var/run/cups/cups.sock
          --setenv CUPS_SERVER /var/run/cups/cups.sock
        )
      fi
    '')
  ];

  # Exposes the host PC/SC smart-card socket for pcscd.
  pcsc = compose [
    (add-runtime ''
      pcsc_socket="''${PCSCLITE_CSOCK_NAME:-/run/pcscd/pcscd.comm}"
      if [ -e "$pcsc_socket" ]; then
        RUNTIME_ARGS+=(
          --ro-bind "$pcsc_socket" /run/pcscd/pcscd.comm
          --setenv PCSCLITE_CSOCK_NAME /run/pcscd/pcscd.comm
        )
      fi
    '')
  ];

  # Lets the app register a system tray icon over DBus.
  sys-tray = dbus {
    own =
      [
        1
        2
        3
        4
      ]
      |> lib.map (i: [
        # PID is always 2 in sandbox
        "org.kde.StatusNotifierItem-2-${toString i}"
        "org.freedesktop.StatusNotifierItem-2-${toString i}"
      ])
      |> lib.flatten;
    talk = [
      "com.canonical.indicator.application"
      "org.ayatana.indicator.application"
      "org.kde.StatusNotifierWatcher"
    ];
  };

  # Exposes the sysfs device topology that Flatpak also makes available to
  # sandboxes. libudev, hidapi and graphical stacks expect these subtrees.
  sysfs = compose [
    (try-readonly "/sys/block")
    (try-readonly "/sys/bus")
    (try-readonly "/sys/class")
    (try-readonly "/sys/dev")
    (try-readonly "/sys/devices")
  ];

  # Exposes all devices to the sandbox
  dev-all = compose [
    sysfs
    (try-readonly "/run/udev")
    (unsafe-add-raw-args "--dev-bind /dev /dev")
  ];

  # Exposes a YubiKey: PC/SC for OATH/PIV/OpenPGP and the USB HID interfaces
  # (FIDO/OTP) used for passkeys. hidapi/libudev need the sysfs topology and
  # udev data, not just the /dev/hidraw nodes.
  yubikey = compose [
    pcsc
    dev-all
  ];

  # Binds a source path to a subpath of one of the XDG base dirs
  # (`config`, `data`, `state`, `cache`) in the sandbox.
  bind-xdg = lib.mapAttrs (
    name: _:
    {
      src,
      subpath,
      write ? false,
      create ? true,
    }:
    state:
    state
    // {
      baseDirBinds = state.baseDirBinds or [ ] ++ [
        {
          inherit
            name
            subpath
            src
            write
            create
            ;
        }
      ];
    }
  ) xdgBaseDirs;

  # Binds a subpath of one of the hosts XDG base dirs (`config`, `data`, `state`, `cache`) to the
  # respective location in the sandbox.
  host-xdg = lib.mapAttrs (
    n: v: subpath: write:
    bind-xdg.${n} {
      src = noescape "${v.path}/${escape subpath}";
      inherit subpath write;
    }
  ) xdgBaseDirs;

  # Binds a nixos file entry to the respective subpath of one of the XDG base dirs
  # (`config`, `data`, `state`, `cache`) in the sandbox.
  bind-xdg-entry = lib.mapAttrs (
    _: bind: entries: subpath:
    bind {
      src = entries.${subpath}.source;
      inherit subpath;
      create = false;
    }
  ) bind-xdg;

  # Binds multiple nixos file entries with the specified prefix to the respective subpath
  # of one of the XDG base dirs (`config`, `data`, `state`, `cache`) in the sandbox.
  bind-xdg-entries = lib.mapAttrs (
    _: bind: entries: prefix:
    lib.filterAttrs (n: _: lib.hasPrefix "${lib.removeSuffix "/" prefix}/" n) entries
    |> lib.mapAttrsToList (n: v: bind entries n)
    |> compose
  ) bind-xdg-entry;

  # Binds a source path to a subpath of the XDG runtime dir (/run/user/$UID).
  bind-run =
    {
      src,
      subpath,
      write ? false,
      create ? true,
    }:
    state:
    state
    // {
      runDirBinds = state.runDirBinds or [ ] ++ [
        {
          inherit
            src
            subpath
            write
            create
            ;
        }
      ];
    };

  # Binds a subpath of the hosts XDG runtime dir (/run/user/$UID) to the respective location in the sandbox.
  host-run =
    subpath: write:
    bind-run {
      src = noescape "\"\${XDG_RUNTIME_DIR:-/run/user/$UID}/${escape subpath}\"";
      inherit subpath write;
    };

  # Resolves an XDG user directory such as `download` at runtime.
  xdg-user-dir =
    name:
    noescape "\"$(${lib.getExe' pkgs.xdg-user-dirs "xdg-user-dir"} ${
      lib.toUpper name |> lib.escapeShellArg
    })\"";
}
