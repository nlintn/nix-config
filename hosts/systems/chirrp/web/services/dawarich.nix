{
  config,
  lib,
  ...
}:

let
  cfg = config.services.dawarich;

  dir = "/var/lib/dawarich";
in
{
  fileSystems.${dir} = {
    device = "zp1-chirrp/data/dawarich";
    fsType = "zfs";
    options = [ "noauto" ];
  };

  systemd.services = {
    dawarich-init-db.unitConfig.RequiresMountsFor = [ dir ];
    dawarich-sidekiq-all.unitConfig.RequiresMountsFor = [ dir ];
    dawarich-web.unitConfig.RequiresMountsFor = [ dir ];
    restic-backups-dawarich.unitConfig.RequiresMountsFor = [ dir ];
  };

  web.uds.dawarich = {
    serviceName = "dawarich-web";
  };
  systemd.sockets.dawarich-web.socketConfig.SocketGroup = config.web.uds.dawarich.group;
  web.ports = {
    metrics_dawarich = null;
    metrics_dawarich_sidekiq = null;
  };

  services.dawarich = {
    enable = true;
    configureNginx = false;
    unixSocket = config.web.uds.dawarich.path;
    localDomain = config.web.sites.dawarich.domain;
    secretKeyBaseFile = config.age.secrets."dawarich-secret_key".path;
    archiveEncryptionKeyFile = config.age.secrets."dawarich-archive_key".path;
    environment = {
      APPLICATION_HOSTS = lib.concatStringsSep "," config.web.sites.dawarich.allDomains;

      DISTANCE_UNIT = "km";

      PHOTON_API_HOST = "app.chibigeo.com/v1/photon";
      # PHOTON_API_HOST = "photon.komoot.io";
      PHOTON_API_USE_HTTPS = "true";
      STORE_GEODATA = "true";
      REVERSE_GEOCODING_RPS = "0.2";

      OIDC_CLIENT_ID = "dawarich";
      OIDC_ISSUER = config.web.sites.auth.url;
      OIDC_REDIRECT_URI = "${config.web.sites.dawarich.url}/users/auth/openid_connect/callback";
      OIDC_PROVIDER_NAME = "Pocket ID";
      OIDC_AUTO_REGISTER = "true";
      OIDC_PKCE_ENABLED = "true";
      ALLOW_EMAIL_PASSWORD_REGISTRATION = "false";
      ALLOW_EMAIL_PASSWORD_LOGIN = "false";

      PROMETHEUS_EXPORTER_ENABLED = "true";
      METRICS_USERNAME = "";
      METRICS_PASSWORD = "";
      PROMETHEUS_EXPORTER_PORT = toString config.web.ports.metrics_dawarich_sidekiq;
      SIDEKIQ_METRICS_URL = "http://127.0.0.1:${toString config.web.ports.metrics_dawarich_sidekiq}/metrics";
    };
    extraEnvFiles = [
      config.age.secrets."dawarich-oidc-env".path
      config.age.secrets."dawarich-revgeo-env".path
    ];
    database.createLocally = true;
    redis.createLocally = true;
  };

  web.sites.dawarich = {
    name = "timeline";
    aliases = [ "dawarich" ];
    nginxConfig.root = "${cfg.package}/public/";
    locations = {
      "/".nginxConfig.tryFiles = "$uri @proxy";
      "= /metrics" = {
        localhostOnly = true;
        nginxConfig.tryFiles = "$uri @proxy";
      };
      "@proxy" = {
        reverseProxy = config.web.uds.dawarich.path;
        nginxConfig.proxyWebsockets = true;
      };
    };
  };

  services.prometheus.scrapeConfigs = [
    {
      job_name = "dawarich";
      static_configs = [
        {
          targets = [
            config.web.sites.dawarich.domain
          ];
        }
      ];
      basic_auth = {
        username = "";
        password = "";
      };
    }
  ];

  services.restic.backups.dawarich = {
    initialize = true;
    paths = [ dir ];
    repository = "rclone:proton:/backup/${config.networking.hostName}/dawarich";
    rcloneOptions.protondrive-replace-existing-draft = true;
    passwordFile = config.age.secrets."restic-dawarich".path;
    timerConfig = {
      OnCalendar = "03:15";
      Persistent = true;
    };
    inherit (config.vars.restic) pruneOpts;
  };
}
