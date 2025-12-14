{ pkgs, lib, config, ... }:

{
  languages.javascript = {
    enable = lib.mkDefault true;
    package = lib.mkDefault pkgs.nodejs_24;
  };

  languages.php = {
    enable = lib.mkDefault true;
    version = lib.mkDefault "8.4";

    extensions = [ "xdebug" "apcu" "redis" ];

    ini = ''
      memory_limit = 2G
      upload_max_filesize = 64M
      post_max_size = 64M
      realpath_cache_ttl = 3600
      session.gc_probability = 0
      display_errors = On
      error_reporting = E_ALL
      assert.active = 0
      opcache.memory_consumption = 256M
      opcache.interned_strings_buffer = 20
      zend.assertions = 0
      short_open_tag = 0
      zend.detect_unicode = 0
      realpath_cache_ttl = 3600
      xdebug.mode = debug
      xdebug.discover_client_host = 1
      xdebug.client_host = 127.0.0.1
    '';

    fpm.pools.web = lib.mkDefault {
      settings = {
        "clear_env" = "no";
        "pm" = "dynamic";
        "pm.max_children" = 10;
        "pm.start_servers" = 2;
        "pm.min_spare_servers" = 1;
        "pm.max_spare_servers" = 10;
      };
    };
  };

  services.caddy = {
    enable = lib.mkDefault true;

    virtualHosts.":8000" = lib.mkDefault {
      extraConfig = ''
        root * public
        php_fastcgi unix/${config.languages.php.fpm.pools.web.socket}
        encode zstd gzip
        file_server
        log {
          output stderr
          format console
          level ERROR
        }
      '';
    };
  };

  services.mysql = {
    enable = true;
    package = pkgs.mysql80;
    initialDatabases = lib.mkDefault [{ name = "sulu"; }];
    ensureUsers = lib.mkDefault [
      {
        name = "sulu";
        password = "sulu";
        ensurePermissions = {
          "sulu.*" = "ALL PRIVILEGES";
        };
      }
    ];
    settings = {
      mysqld = {
        log_bin_trust_function_creators = 1;
      };
    };
  };

  services.redis.enable = lib.mkDefault true;
  services.mailhog.enable = lib.mkDefault true;

  dotenv.enable = true;
  dotenv.filename = ".env.local";

  env.DATABASE_URL = lib.mkDefault "mysql://sulu:sulu@127.0.0.1:3306/sulu";
  env.DATABASE_READ_URL = lib.mkDefault "mysql://sulu:sulu@127.0.0.1:3306/sulu";
  env.REDIS_HOST = "localhost";
  env.REDIS_PORT = "6379";
  env.MAILER_DSN = lib.mkDefault "smtp://localhost:1025";
}
