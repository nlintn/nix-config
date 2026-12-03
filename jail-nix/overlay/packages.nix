pkgs: combinators:

with combinators; {
  anki = [
    (base-xdg "net.ankiweb.Anki")
    gpu
    network
    shared-tmp
    gui-enhanced
    readwrite-runtime-args
  ];

  audacity = [
    (base-xdg "org.audacityteam.Audacity")
    gpu
    network
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "documents"))
    (readwrite (xdg-user-dir "music"))
    gui-enhanced
    readwrite-runtime-args
    # Audacity force-selects xcb unless AU_QT_QPA_PLATFORM is set.
    (set-env "AU_QT_QPA_PLATFORM" "wayland")
  ];

  ausweisapp = [
    (base-xdg "de.bund.ausweisapp.ausweisapp2")
    gpu
    network
    pcsc
    notifications
    sys-tray
    shared-tmp
    gui-enhanced
  ];

  blender = [
    (base-xdg "org.blender.Blender")
    gpu
    network
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "documents"))
    gui-enhanced
    readwrite-runtime-args
  ];

  desmume = [
    (base-xdg "org.desmume.DeSmuME")
    gpu
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "documents"))
    gui-enhanced
    readwrite-runtime-args
  ];

  diebahn = [
    (base-xdg "de.schmidhuberj.DieBahn")
    gpu
    network
    gui-enhanced
  ];

  element-desktop = [
    (base-xdg "im.riot.Riot")
    gpu
    network
    inhibit-idle
    notifications
    secret-service
    sys-tray
    shared-tmp
    gui-enhanced
  ];

  file-roller = [
    (base-xdg "org.gnome.FileRoller")
    (dbus { own = [ "org.gnome.ArchiveManager1" ]; })
    gpu
    shared-tmp
    gvfs
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    (readwrite (noescape "~"))
    gui-enhanced
  ];

  firefox = [
    (base-xdg "org.mozilla.firefox")
    (dbus {
      own = [ "org.mpris.MediaPlayer2.firefox.*" ];
      talk = [ "org.freedesktop.FileManager1" ];
    })
    gpu
    notifications
    network
    camera
    inhibit-idle
    shared-tmp
    gvfs
    cups
    yubikey
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    (readwrite (xdg-user-dir "download"))
    gui-enhanced
    readwrite-runtime-args
  ];

  font-manager = [
    (base-xdg "com.github.FontManager.FontManager")
    (dbus { own = [ "com.github.FontManager.FontViewer" ]; })
    no-base-dirs
    gpu
    sysfs
    network
    (add-pkg-deps [ pkgs.fontconfig ])
    dconf-write
    (readwrite (noescape "~"))
    gui-enhanced
    readwrite-runtime-args
  ];

  ghidra = [
    (base-xdg "org.ghidra_sre.Ghidra")
    gpu
    network
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "projects"))
    gui-enhanced
  ];

  gimp = [
    (base-xdg "org.gimp.GIMP")
    gpu
    network
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "pictures"))
    gui-enhanced
    readwrite-runtime-args
  ];

  gnome-characters = [
    (base-xdg "org.gnome.Characters")
    gpu
    gui-enhanced
  ];

  gnome-clocks = [
    (base-xdg "org.gnome.clocks")
    gpu
    network
    notifications
    gui-enhanced
  ];

  hieroglyphic = [
    (base-xdg "io.github.finefindus.Hieroglyphic")
    gpu
    network
    gui-enhanced
  ];

  inkscape = [
    (base-xdg "org.inkscape.Inkscape")
    gpu
    network
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "pictures"))
    gui-enhanced
    readwrite-runtime-args
  ];

  jellyfin-desktop = [
    (base-xdg "org.jellyfin.JellyfinDesktop")
    (dbus { own = [ "org.mpris.MediaPlayer2.JellyfinDesktop.*" ]; })
    gpu
    network
    inhibit-idle
    gui-enhanced
  ];

  jetbrains.idea = [
    (base-xdg "com.jetbrains.IntelliJ-IDEA-Ultimate")
    (dbus { talk = [ "org.freedesktop.FileManager1" ]; })
    fwd-path
    gpu
    network
    shared-tmp
    ssh-agent
    gpg-agent
    secret-service
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "projects"))
    (persist ".java")
    gui-enhanced
    readwrite-runtime-args
  ];

  karere = [
    (base-xdg "io.github.tobagin.karere")
    gpu
    sysfs
    network
    camera
    notifications
    sys-tray
    shared-tmp
    gui-enhanced
  ];

  libreoffice = [
    (base-xdg "org.libreoffice.LibreOffice")
    (dbus { own = [ "org.libreoffice.LibreOfficeIpc0" ]; })
    gpu
    network
    inhibit-idle
    shared-tmp
    gvfs
    cups
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "documents"))
    gui-enhanced
    readwrite-runtime-args
  ];

  mpv = [
    (base-xdg "io.mpv.Mpv")
    (dbus { own = [ "org.mpris.MediaPlayer2.mpv.*" ]; })
    gpu
    network
    inhibit-idle
    shared-tmp
    (readonly (xdg-user-dir "download"))
    (readonly (xdg-user-dir "videos"))
    (readwrite (xdg-user-dir "pictures"))
    (try-readonly "/media")
    (try-readonly "/run/media")
    gui-enhanced
    readonly-runtime-args
  ];

  obs-studio = [
    (base-xdg "com.obsproject.Studio")
    (dbus {
      talk = [
        "org.freedesktop.PowerManagement.Inhibit"
        "org.gnome.SessionManager"
        "org.mate.SessionManager"
      ];
    })
    gpu
    network
    camera
    notifications
    inhibit-idle
    sys-tray
    shared-tmp
    # The OBS wrapper in Home Manager passes the plugin stores through these
    # variables. They are lost when the jail clears the environment.
    (try-fwd-env "OBS_PLUGINS_PATH")
    (try-fwd-env "OBS_PLUGINS_DATA_PATH")
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    (readwrite (xdg-user-dir "videos"))
    gui-enhanced
    readwrite-runtime-args
  ];

  opencode = [
    (base-xdg "ai.opencode.opencode")
    fwd-path
    network
    nix-daemon
    no-new-session
    time-zone
    wayland
    (readonly "/etc/group")
    (readonly "/etc/passwd")
    mount-cwd
  ];

  papers = [
    (base-xdg "org.gnome.Papers")
    gpu
    gui-enhanced
    readwrite-runtime-args
  ];

  pdfarranger = [
    (base-xdg "com.github.jeromerobert.pdfarranger")
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "documents"))
    gvfs
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    gui-enhanced
    readwrite-runtime-args
  ];

  planify = [
    (base-xdg "io.github.alainm23.planify")
    (dbus {
      talk = [
        "org.gnome.evolution.dataserver.Calendar8"
        "org.gnome.evolution.dataserver.Sources5"
        "org.gnome.OnlineAccounts"
      ];
    })
    gpu
    network
    notifications
    secret-service
    gui-enhanced
  ];

  postman = [
    (base-xdg "com.getpostman.Postman")
    gpu
    network
    shared-tmp
    gui-enhanced
  ];

  prismlauncher = [
    (base-xdg "org.prismlauncher.PrismLauncher")
    gpu
    network
    notifications
    inhibit-idle
    shared-tmp
    (readonly (xdg-user-dir "download"))
    (try-readonly (noescape "~/.ftba"))
    (try-readonly "/sys/kernel/mm/hugepages")
    (try-readonly "/sys/kernel/mm/transparent_hugepage")
    gui-enhanced
    readwrite-runtime-args
  ];

  proton-vpn = [
    (base-xdg "com.protonvpn.www")
    (dbus { own = [ "proton.vpn.app.gtk" ]; })
    (dbus {
      bus = "system";
      talk = [
        "org.freedesktop.NetworkManager"
        "org.freedesktop.login1"
      ];
    })
    fido-token
    network
    notifications
    secret-service
    sys-tray
    shared-tmp
    (add-runtime "mkdir -p ~/.cert/nm-openvpn")
    (readwrite (noescape "~/.cert"))
    (try-readonly "/var/log/journal")
    gui-enhanced
  ];

  protonmail-bridge = [
    (base-xdg "ch.protonmail.protonmail-bridge")
    gpu
    network
    notifications
    secret-service
    sys-tray
    shared-tmp
    gui-enhanced
  ];

  protonmail-desktop = [
    (base-xdg "me.proton.Mail")
    gpu
    network
    camera
    notifications
    secret-service
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    gui-enhanced
  ];

  prusa-slicer = [
    (base-xdg "com.prusa3d.PrusaSlicer")
    (dbus { own = [ "com.prusa3d.prusaslicer.*" ]; })
    (dbus {
      bus = "system";
      talk = [ "org.freedesktop.UDisks2" ];
    })
    gpu
    network
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "documents"))
    gvfs
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    gui-enhanced
    readwrite-runtime-args
  ];

  pwvucontrol = [
    (base-xdg "com.saivert.pwvucontrol")
    gpu
    gui-enhanced
  ];

  showtime = [
    (base-xdg "org.gnome.Showtime")
    gpu
    inhibit-idle
    gui-enhanced
    readonly-runtime-args
  ];

  signal-desktop = [
    (base-xdg "org.signal.Signal")
    gpu
    network
    camera
    notifications
    sys-tray
    secret-service
    inhibit-idle
    (dbus {
      bus = "system";
      talk = [ "org.freedesktop.login1" ];
    })
    shared-tmp
    gui-enhanced
  ];

  spotify = [
    (base-xdg "com.spotify.Client")
    (dbus {
      own = [ "org.mpris.MediaPlayer2.spotify.*" ];
      talk = [ "org.gnome.SettingsDaemon.MediaKeys" ];
    })
    gpu
    network
    inhibit-idle
    sys-tray
    shared-tmp
    (readonly (xdg-user-dir "music"))
    (readonly (xdg-user-dir "pictures"))
    gui-enhanced
  ];

  steam = [
    (base-xdg "com.valvesoftware.Steam")
    (dbus {
      own = [ "com.steampowered.*" ];
      talk = [
        "org.freedesktop.FileManager1"
        "org.freedesktop.PowerManagement"
        "org.gnome.SessionManager"
      ];
    })
    (dbus {
      bus = "system";
      talk = [
        "org.bluez"
        "org.freedesktop.UDisks2"
        "org.freedesktop.UPower"
      ];
    })
    gpu
    dev-all
    network
    notifications
    inhibit-idle
    sys-tray
    shared-tmp
    gvfs
    # The nested Steam FHS environment mounts the jail's /bin over its own
    # /usr/bin symlink. Keep bash available for scripts with #!/bin/bash.
    (ro-bind "${pkgs.bash}/bin/bash" "/bin/bash")
    (host-run "speech-dispatcher" false)
    (try-readonly "/etc/zoneinfo")
    (try-readwrite "/mnt")
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    (persist ".")
    (readonly (xdg-user-dir "music"))
    (readonly (xdg-user-dir "pictures"))
    gui-enhanced
    (readwrite "/tmp/.X11-unix")
    readwrite-runtime-args
  ];

  swayimg = [
    (base-xdg "io.github.artemsen.swayimg")
    gpu
    shared-tmp
    (readonly (xdg-user-dir "pictures"))
    (readonly (xdg-user-dir "download"))
    gui-enhanced
    readonly-runtime-args
  ];

  telegram-desktop = [
    (base-xdg "org.telegram.desktop")
    gpu
    network
    notifications
    sys-tray
    (readwrite (xdg-user-dir "download"))
    gui-enhanced
  ];

  thunderbird-latest = [
    (base-xdg "org.mozilla.Thunderbird")
    (dbus {
      own = [
        "org.mozilla.thunderbird_default.*"
        "org.mozilla.thunderbird.*"
      ];
      talk = [
        "org.freedesktop.FileManager1"
        "org.gnome.keyring.SystemPrompter"
      ];
    })
    gpu
    notifications
    network
    shared-tmp
    gvfs
    cups
    pcsc
    gpg-agent
    secret-service
    (add-pkg-deps [ pkgs.pinentry-gnome3 ])
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    (persist ".thunderbird")
    # Thunderbird uses external GnuPG for OpenPGP.
    (add-runtime ''
      GNUPGHOME_DIR="''${GNUPGHOME:-$HOME/.gnupg}"
      RUNTIME_ARGS+=(--bind-try "$GNUPGHOME_DIR" "$GNUPGHOME_DIR")
    '')
    (readwrite (xdg-user-dir "download"))
    gui-enhanced
    readwrite-runtime-args
  ];

  ungoogled-chromium = [
    (base-xdg "io.github.ungoogled_software.ungoogled_chromium")
    (dbus {
      own = [ "org.mpris.MediaPlayer2.chromium.*" ];
      talk = [
        "org.freedesktop.FileManager1"
      ];
    })
    gpu
    network
    camera
    notifications
    inhibit-idle
    shared-tmp
    (
      compose [
        (state: rw-bind (rundir-subpath state "tmp") "/tmp" state)
        (set-env "TMPDIR" "/tmp")
      ]
      |> defer
    )
    sysfs
    gvfs
    cups
    pcsc
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    (readwrite (xdg-user-dir "download"))
    gui-enhanced
    readwrite-runtime-args
  ];

  vesktop = [
    (base-xdg "dev.vencord.Vesktop")
    (dbus { own = [ "org.mpris.MediaPlayer2.vesktop.*" ]; })
    gpu
    network
    camera
    notifications
    inhibit-idle
    sys-tray
    secret-service
    shared-tmp
    (readonly (xdg-user-dir "videos"))
    (readonly (xdg-user-dir "pictures"))
    (readwrite (xdg-user-dir "download"))
    (host-run "speech-dispatcher" true)
    gui-enhanced
    readwrite-runtime-args
  ];

  xournalpp = [
    (base-xdg "com.github.xournalpp.xournalpp")
    shared-tmp
    (readwrite (xdg-user-dir "download"))
    (readwrite (xdg-user-dir "documents"))
    gvfs
    (try-readwrite "/media")
    (try-readwrite "/run/media")
    gui-enhanced
    readwrite-runtime-args
  ];

  yubioath-flutter = [
    (base-xdg "com.yubico.yubioath")
    gpu
    yubikey
    secret-service
    sys-tray
    (persist ".ykman")
    gui-enhanced
  ];

  zathura = [
    (base-xdg "org.pwmt.zathura")
    (readonly (xdg-user-dir "documents"))
    (readonly (xdg-user-dir "download"))
    gui-enhanced
    readonly-runtime-args
  ];
}
