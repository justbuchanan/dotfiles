{
  config,
  pkgs,
  inputs,
  ...
}:
let
  homeserver = "srvbox.wampus-newton.ts.net";
in
{
  # SITE_PASSWORD=… for the mexico2026 container
  age.secrets.mexico2026-env.file = ../../secrets/mexico2026-env.age;
  # SITE_PASSWORD=… for the yard-reno container
  age.secrets.yard-reno-env.file = ../../secrets/yard-reno-env.age;
  # SITE_PASSWORD=… for the sarai-house container
  age.secrets.sarai-house-env.file = ../../secrets/sarai-house-env.age;
  # SITE_PASSWORD=… for the mf-bach-party container
  age.secrets.mf-bach-party-env.file = ../../secrets/mf-bach-party-env.age;
  # read:packages token for pulling private images from ghcr.io
  age.secrets.ghcr-pull-token.file = ../../secrets/ghcr-pull-token.age;
  # HA_FLOORPLAN_KEY=… for the home.justbuchanan.com floorplan URL
  age.secrets.ha-floorplan-key = {
    file = ../../secrets/ha-floorplan-key.age;
    owner = "caddy";
  };

  services.caddy = {
    enable = true;
    environmentFile = config.age.secrets.ha-floorplan-key.path;

    # Enable admin API on all interfaces so it's accessible via Tailscale
    globalConfig = ''
      admin :2019

      servers {
        metrics
      }
    '';

    virtualHosts = {
      # Home Assistant. /local has no auth and the card fetches the floorplan
      # without a token, so its URL in the dashboard carries a key instead.
      "home.justbuchanan.com".extraConfig = ''
        @floorplan {
          path_regexp home\.svg
          not expression `{query.k} != "" && {query.k} == {env.HA_FLOORPLAN_KEY}`
        }
        respond @floorplan 404
        reverse_proxy ${homeserver}:8123
      '';

      # Jellyfin
      "media.justbuchanan.com".extraConfig = ''
        reverse_proxy ${homeserver}:8096
      '';

      # NextCloud
      "nextcloud.justbuchanan.com".extraConfig = ''
        reverse_proxy ${homeserver}:8989
      '';

      "justbuchanan.com".extraConfig = ''
        reverse_proxy localhost:3000
      '';

      "oasis-terrarium.com".extraConfig = ''
        reverse_proxy localhost:3001
      '';

      "thegrove.us".extraConfig = ''
        reverse_proxy localhost:3002
      '';

      # Trip site; has its own password page.
      "mexico2026.justbuchanan.com".extraConfig = ''
        reverse_proxy localhost:3003
      '';

      # Yard renovation model viewer; has its own password page.
      "patio.justbuchanan.com".extraConfig = ''
        reverse_proxy localhost:3004
      '';

      # House remodel model viewer; has its own password page.
      "sarai-house.justbuchanan.com".extraConfig = ''
        reverse_proxy localhost:3005
      '';

      # Bach party site (a friend's repo); has its own password page.
      "mf-bach-party.justbuchanan.com".extraConfig = ''
        reverse_proxy localhost:3006
      '';

      # Sensors only write. The UI and the rest of the API stay on the tailnet.
      "influxdb.justbuchanan.com".extraConfig = ''
        @write {
          method POST
          path /api/v2/write
        }
        handle @write {
          reverse_proxy ${homeserver}:8086
        }
        handle {
          respond 404
        }
      '';
    };
  };

  networking.firewall.allowedTCPPorts = [
    80
    443
  ];

  # Keep the containers off the tailnet and the cloud metadata service. raw runs
  # ahead of ts-forward, which accepts everything going out tailscale0.
  networking.firewall.extraCommands = ''
    for dst in 100.64.0.0/10 169.254.169.254; do
      iptables -w -t raw -D PREROUTING -i podman+ -d "$dst" -j DROP 2>/dev/null || true
      iptables -w -t raw -A PREROUTING -i podman+ -d "$dst" -j DROP
    done
  '';

  # Docker containers for websites we're serving
  # Note: the 127.0.0.1 makes the container port accessible to the local machine
  # only. External access goes through caddy, which proxies to the container.
  # All containers run as nobody. The images expect root, so the dirs they
  # write at runtime are replaced with world-writable tmpfs.
  virtualisation.oci-containers.containers = {
    # GitHub Actions rebuilds this on every push to master, and the autoupdate
    # label deploys it the same way as mexico2026 below.
    justbuchanan_com = {
      image = "ghcr.io/justbuchanan/justbuchanan.com:latest";
      ports = [ "127.0.0.1:3000:3000" ];
      user = "nobody";
      labels."io.containers.autoupdate" = "registry";
      extraOptions = [ "--read-only" ];
    };

    oasis_terrarium_com = {
      image = "ghcr.io/justbuchanan/oasis-terrarium.com";
      ports = [ "127.0.0.1:3001:80" ];
      user = "nobody";
      extraOptions = [
        "--tmpfs=/var/cache/nginx:mode=1777"
        "--tmpfs=/run:mode=1777"
        "--sysctl=net.ipv4.ip_unprivileged_port_start=0"
      ];
    };

    # GitHub Actions rebuilds this on every push to main, and the autoupdate
    # label deploys it the same way as mexico2026 below. The image is public, so
    # it needs no login.
    thegrove_us = {
      image = "ghcr.io/justbuchanan/thegrove.us:latest";
      ports = [ "127.0.0.1:3002:3000" ];
      user = "nobody";
      labels."io.containers.autoupdate" = "registry";
      extraOptions = [
        "--tmpfs=/site/_site:mode=1777"
        "--tmpfs=/site/.jekyll-cache:mode=1777"
      ];
    };

    # Private image that GitHub Actions rebuilds on every push to main. The
    # autoupdate label opts it into podman-auto-update (below), which deploys
    # new versions without touching this file.
    mexico2026 = {
      image = "ghcr.io/justbuchanan/mexico2026:latest";
      login = {
        registry = "ghcr.io";
        username = "justbuchanan";
        passwordFile = config.age.secrets.ghcr-pull-token.path;
      };
      ports = [ "127.0.0.1:3003:8080" ];
      user = "nobody";
      environmentFiles = [ config.age.secrets.mexico2026-env.path ];
      labels."io.containers.autoupdate" = "registry";
      extraOptions = [ "--read-only" ];
    };

    # Served at patio.justbuchanan.com. Same setup as mexico2026 above.
    yard_reno = {
      image = "ghcr.io/justbuchanan/yard-reno:latest";
      login = {
        registry = "ghcr.io";
        username = "justbuchanan";
        passwordFile = config.age.secrets.ghcr-pull-token.path;
      };
      ports = [ "127.0.0.1:3004:8080" ];
      user = "nobody";
      environmentFiles = [ config.age.secrets.yard-reno-env.path ];
      labels."io.containers.autoupdate" = "registry";
      extraOptions = [ "--read-only" ];
    };

    # Served at sarai-house.justbuchanan.com. Same setup as mexico2026 above.
    sarai_house = {
      image = "ghcr.io/justbuchanan/sarai-house:latest";
      login = {
        registry = "ghcr.io";
        username = "justbuchanan";
        passwordFile = config.age.secrets.ghcr-pull-token.path;
      };
      ports = [ "127.0.0.1:3005:8080" ];
      user = "nobody";
      environmentFiles = [ config.age.secrets.sarai-house-env.path ];
      labels."io.containers.autoupdate" = "registry";
      extraOptions = [ "--read-only" ];
    };

    # Served at mf-bach-party.justbuchanan.com. Same setup as mexico2026 above,
    # but the repo and image belong to areddy35 (justbuchanan is a collaborator,
    # which is what lets the ghcr pull token read the private image).
    mf_bach_party = {
      image = "ghcr.io/areddy35/mf-bach-party:latest";
      login = {
        registry = "ghcr.io";
        username = "justbuchanan";
        passwordFile = config.age.secrets.ghcr-pull-token.path;
      };
      ports = [ "127.0.0.1:3006:8080" ];
      user = "nobody";
      environmentFiles = [ config.age.secrets.mf-bach-party-env.path ];
      labels."io.containers.autoupdate" = "registry";
      extraOptions = [ "--read-only" ];
    };
  };

  # Pull newer images for containers labelled io.containers.autoupdate and
  # restart them (podman rolls back if the new one fails to start). Podman's
  # stock timer runs daily with up to 15 min of jitter; check every 2 minutes.
  systemd.timers.podman-auto-update = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = [
        ""
        "*:0/2"
      ];
      RandomizedDelaySec = 0;
    };
  };

  # expose caddy admin api over tailnet
  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [ 2019 ];
}
