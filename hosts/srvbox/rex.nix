{ inputs, ... }:

# Rex (https://superlogical.com/rex), Superlogical's terminal multiplexer. The
# server runs in login-server mode: one root process asks the host's tailscaled
# who each caller is, maps that tailnet identity to an OS account, and runs a
# Rex server as that account, so terminals run as justin rather than a shared
# `rex` user. Tailnet only: Tailscale Serve forwards https://srvbox.<tailnet>.ts.net:7297
# to the login server's socket (a `rex-tailscale-serve` unit manages the
# mapping). Serve uses 7297, not 443, because nginx serves the tailnet on 443
# (tailnet-https.nix). Nothing listens on the LAN.
#
# Connect from another tailnet machine with:
#   rex -S https://srvbox.wampus-newton.ts.net ls
# (the client tries 443, then 7297) or save it with `rex hosts add srvbox ...`.

{
  imports = [ inputs.rex.nixosModules.default ];

  services.rex.loginServer = {
    enable = true;
    accounts.justin.principals = [ "tailscale:justbuchanan@gmail.com" ];
    # Pick justin when the client doesn't name an account.
    defaults."tailscale:justbuchanan@gmail.com" = "justin";
    tailscaleServe.enable = true;
  };
}
