{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.postgresql;
in
{
  services.postgresql = {
    enable = true;
    settings = {
      shared_buffers = "512MB";
    };
  };

  services.restic.backups.postgresql = {
    initialize = true;
    command = [
      (lib.getExe' pkgs.util-linux "runuser")
      "-u"
      cfg.superUser
      "--"
      (lib.getExe' cfg.package "pg_dumpall")
      "--clean"
      "--if-exists"
    ];
    extraBackupArgs = [
      "--stdin-filename"
      "pg_dumpall"
    ];
    repository = "rclone:proton:/backup/${config.networking.hostName}/postgresql";
    rcloneOptions.protondrive-replace-existing-draft = true;
    passwordFile = config.age.secrets."restic-postgresql".path;
    timerConfig = {
      OnCalendar = "03:00";
      Persistent = true;
    };
    inherit (config.vars.restic) pruneOpts;
  };
}
