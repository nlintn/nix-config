{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.privatebin;
in
{
  services.privatebin = {
    enable = true;

    enableNginx = false;
  };

  systemd.services.nginx.serviceConfig.SupplementaryGroups = [ cfg.group ];
  web.sites.privatebin = {
    name = "paste";
    aliases = [ "privatebin" ];
    restrictAccess = {
      auth.enable = true;
      origin.enable = true;
    };
    nginxConfig.root = cfg.package;
    locations =
      let
        fastcgiConf = pkgs.writeText "fastcgi_privatebin" ''
          include ${config.services.nginx.package}/conf/fastcgi_params;
          fastcgi_param SCRIPT_FILENAME $preserved_filename;
          fastcgi_param modHeadersAvailable true; #Avoid sending the security headers twice
          fastcgi_pass unix:${config.services.phpfpm.pools.privatebin.socket};
        '';
      in
      lib.mapAttrs
        (
          _: v:
          {
            authExclude = lib.mkDefault true;
            originExclude = lib.mkDefault true;
          }
          // v
        )
        {
          "/".nginxConfig = {
            tryFiles = "$uri $uri/ /index.php?$query_string";
            index = "index.php";
            extraConfig = ''
              sendfile off;
            '';
          };
          "= /index.php".nginxConfig.extraConfig = ''
            set $preserved_filename $request_filename;
            if ($request_method !~ ^(?:GET|HEAD)$) {
              rewrite ^ /__privatebin-auth last;
            }
            if ($args = "") {
              rewrite ^ /__privatebin-auth last;
            }

            include ${fastcgiConf};
          '';
          "= /__privatebin-auth" = {
            authExclude = false;
            originExclude = false;
            nginxConfig.extraConfig = ''
              internal;
              include ${fastcgiConf};
            '';
          };
        };
    robotsTxt.content = ''
      User-agent: *
      Disallow: /
      User-agent: PrivateBinDirectoryBot
      Disallow: /
    '';
  };
}
