{
  description = "Xar's NixOS configuration (Acer Nitro, Intel+NVIDIA PRIME, KDE Plasma)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";

    # Only used for packages that are broken on stable (see packages/system.nix)
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia shell for the niri session (panel, launcher, lock screen)
    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Claude Desktop and other AI clients
    ai-clients = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # Declarative KDE Plasma config (wallpaper, theme, panels, ...) via home-manager
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};

      # One line per machine. `hostname` must match a folder in hosts/,
      # which holds only what is specific to that machine (hardware scan,
      # GPU, mounts, stateVersion). Everything else comes from hosts/shared.
      mkHost =
        { hostname, username }:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs hostname username; };
          modules = [
            ./hosts/${hostname}
            ./hosts/shared
          ];
        };
    in
    {
      # `sudo nixos-rebuild switch --flake .#nixos`
      nixosConfigurations.nixos = mkHost {
        hostname = "nixos";
        username = "xar11to";
      };

      formatter.${system} = pkgs.nixfmt-tree;

      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          self.formatter.${system}
          nixd # Nix language server
          statix # linter
          deadnix # finds unused code
        ];
      };
    };
}
