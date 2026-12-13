{
  description = "flake setup for nixtop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    determinate = {
      url = "https://flakehub.com/f/DeterminateSystems/determinate/*";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mediaplayer = {
      url = "github:nomisreual/mediaplayer";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    niri = {
      url = "github:sodiboo/niri-flake";
    };
    waybar-niri-workspaces-enhanced.url = "github:justbuchanan/waybar-niri-workspaces-enhanced";

    cadquery.url = "github:vinszent/cq-flake?rev=e0c9db750f3ff0f25ba327a8e847a2f0d61fb063";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim.url = "github:nix-community/nixvim";

    nixos-hardware.url = "github:NixOS/nixos-hardware";

    stylix = {
      url = "github:nix-community/stylix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    oasis = {
      url = "github:justbuchanan/oasis";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-desktop = {
      url = "github:nmcbride/claude-desktop-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Superlogical's terminal multiplexer (prebuilt binary, stable channel).
    # Follow our nixpkgs: the flake patchelfs the binary against its nixpkgs'
    # glibc, and the login server dlopens the system's PAM modules, which need
    # the system glibc (with rex's own pin, pam_unix.so failed to load).
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      determinate,
      disko,
      agenix,
      mediaplayer,
      cadquery,
      niri,
      waybar-niri-workspaces-enhanced,
      home-manager,
      stylix,
      nixvim,
      nixos-hardware,
      oasis,
      claude-desktop,
      rex,
    }@inputs:
    {
      nixosConfigurations = {
        # framework 13 laptop
        framework = nixpkgs.lib.nixosSystem {
          specialArgs.inputs = inputs;
          system = "x86_64-linux";
          modules = [
            ./nixos/cachix.nix
            ./hosts/framework/configuration.nix
            determinate.nixosModules.default
            agenix.nixosModules.default
            # https://github.com/NixOS/nixos-hardware/tree/master/framework/13-inch/13th-gen-intel
            nixos-hardware.nixosModules.framework-13th-gen-intel
            inputs.niri.nixosModules.niri
            # niri-flake HEAD (2026-08-04) asserts libdisplay-info 0.2.0, which
            # nixpkgs has since removed -- and its extraPortals mkIf *condition*
            # reads cfg.package, so the default is forced even when unused. Set
            # the package explicitly to nixpkgs' niri. Don't use the flake's own
            # niri-unstable: it's built against its pinned nixpkgs, and a glibc
            # mismatch with the system mesa leaves niri with no GPU (black screen).
            ({ pkgs, ... }: { programs.niri.package = pkgs.niri; })
          ];
        };

        # srvbox - desktop computer / home server
        srvbox = nixpkgs.lib.nixosSystem {
          specialArgs.inputs = inputs;
          system = "x86_64-linux";
          modules = [
            ./nixos/cachix.nix
            disko.nixosModules.disko
            ./hosts/srvbox/configuration.nix
            determinate.nixosModules.default
            agenix.nixosModules.default
            inputs.niri.nixosModules.niri
            ({ pkgs, ... }: { programs.niri.package = pkgs.niri; })
          ];
        };

        # DigitalOcean Droplet
        droplet2 = nixpkgs.lib.nixosSystem {
          specialArgs.inputs = inputs;
          system = "x86_64-linux";
          modules = [
            ./nixos/cachix.nix
            ./hosts/droplet2/digitalocean.nix
            disko.nixosModules.disko
            { disko.devices.disk.disk1.device = "/dev/vda"; }
            determinate.nixosModules.default
            agenix.nixosModules.default
            ./hosts/droplet2/configuration.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useUserPackages = true;
              home-manager.users.justin = import ./hosts/droplet2/justin.nix;
              home-manager.users.root = import ./hosts/droplet2/justin.nix;
              home-manager.extraSpecialArgs = { inherit inputs; };
              home-manager.sharedModules = [
                nixvim.homeModules.nixvim
              ];
            }
          ];
        };
      };

      # Standalone home-manager config, shared by the framework laptop and srvbox
      homeConfigurations = rec {
        justin = home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.x86_64-linux;

          extraSpecialArgs = { inherit inputs; };

          modules = [
            ./home.nix
            nixvim.homeModules.nixvim
            niri.homeModules.niri
            waybar-niri-workspaces-enhanced.homeModules.default
            stylix.homeModules.stylix
            {
              home = {
                username = "justin";
                homeDirectory = "/home/justin";
                stateVersion = "24.05";
              };
            }
          ];
        };

        "justin@srvbox" = justin;
      };

      # devshell provides code formatting tools
      devShells.x86_64-linux.default =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        in
        pkgs.mkShell {
          packages = with pkgs; [
            nixfmt
            prettier
            shellcheck
            shfmt
            treefmt
          ];
        };
    };
}
