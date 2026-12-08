# To generate encrypted secrets (.age files)
# * cd to this directory
# * nix run github:ryantm/agenix -- -e <name>.age
# * type secret into editor that pops up and save
#
# To generate a new ed25519 key for your user:
#   ssh-keygen -t ed25519 -C "user@host"
#
# If you change any keys, you need to rekey with:
#   cd <this directory>
#   agenix --rekey
let
  # pub keys
  droplet2 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPwubH2oAl4HDs7r4EWwPtB0keXuNHm12loYX8nLsaP0 root@droplet2";
  justin-srvbox = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICqqJamlTBKWzwcbTBJMVEezhaEc0XlACLaPcB7mWG/4 justin@srvbox";
  justin-framework = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIO4tJlxrvlz/mhLa6AZ8N0y8cezN1vQrkuA8Dpv7kr+6 justin@framework";
  root-srvbox = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIK6yzd3pyDOXQSkn8oeQCfpZG11vYkw1skzeBBhLJvEW root@srvbox";
  root-framework = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIK/0270WbIpuqQu1zozBzNBQr/BWCk/c/aRcYiexNtP/ root@framework";
in
{
  "buchanan-smarthome-gmail-token.age".publicKeys = [
    droplet2
    justin-srvbox
    justin-framework
    root-srvbox
    root-framework
  ];
  "grafana-admin-password.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  "grafana-secret-key.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  "backblaze-b2-credentials.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  "homepage-home-assistant-key.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  "homepage-jellyfin-key.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  "homepage-nextcloud-key.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  "factorio-server-settings.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  # Mosquitto per-client passwords (hosts/srvbox/mqtt.nix). The frigate one is
  # duplicated as FRIGATE_MQTT_PASSWORD in frigate-env.age.
  "mqtt-homeassistant-password.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  "mqtt-frigate-password.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  # Frigate camera RTSP passwords + go2rtc restream password, consumed via
  # Frigate's {FRIGATE_*} env-var substitution (see hosts/srvbox/frigate.nix).
  "frigate-env.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  # Cloudflare API token with Zone:Read and DNS:Edit on justbuchanan.com, for
  # ACME DNS challenges on srvbox. Just the token, no KEY= prefix.
  "cloudflare-dns-token.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
  # SITE_PASSWORD for the mexico2026 trip site container (hosts/droplet2/webserver.nix)
  "mexico2026-env.age".publicKeys = [
    droplet2
    justin-srvbox
    justin-framework
  ];
  # SITE_PASSWORD for the yard-reno site container (hosts/droplet2/webserver.nix)
  "yard-reno-env.age".publicKeys = [
    droplet2
    justin-srvbox
    justin-framework
  ];
  # SITE_PASSWORD for the sarai-house site container (hosts/droplet2/webserver.nix)
  "sarai-house-env.age".publicKeys = [
    droplet2
    justin-srvbox
    justin-framework
  ];
  # SITE_PASSWORD for the mf-bach-party site container (hosts/droplet2/webserver.nix)
  "mf-bach-party-env.age".publicKeys = [
    droplet2
    justin-srvbox
    justin-framework
  ];
  # Classic GitHub token with only read:packages, so droplet2 can pull private
  # images from ghcr.io (e.g. ghcr.io/justbuchanan/mexico2026).
  "ghcr-pull-token.age".publicKeys = [
    droplet2
    justin-srvbox
    justin-framework
  ];
  # Query key that Caddy requires on home.justbuchanan.com/local/floorplan/home.svg.
  # Also set in the HA dashboard's floorplan card, so rotate them together.
  "ha-floorplan-key.age".publicKeys = [
    droplet2
    justin-srvbox
    justin-framework
  ];
  # Not a credential, but a floor plan of the house with sensor placement, and
  # this repo is public. Deployed to /var/lib/hass/www/floorplan/home.svg.
  "ha-floorplan.svg.age".publicKeys = [
    justin-srvbox
    justin-framework
    root-srvbox
  ];
}
