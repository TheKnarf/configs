{
  description = "NixOS and Home-manager config";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ags.url = "github:Aylur/ags";
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs = { nixpkgs, home-manager, ... } @ inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        system = "${system}";
        config = {
          allowUnfree = true;
        };
      };
      user = "knarf";
    in {
      # Machines
      nixosConfigurations."nixos" = nixpkgs.lib.nixosSystem {
        inherit pkgs;
        inherit system;

        modules = [
          ./host/nixos.config.nix
          home-manager.nixosModules.home-manager
          {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.sharedModules = [ inputs.zen-browser.homeModules.beta ];
              home-manager.users.${user} = import ./home-manager/home.nix;
          }
        ];

        specialArgs = {inherit user;};
      };

      nixosConfigurations."chuwi" = nixpkgs.lib.nixosSystem {
        inherit pkgs;
        inherit system;

        modules = [
          ./host/chuwi.config.nix
          home-manager.nixosModules.home-manager
          {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.sharedModules = [ inputs.zen-browser.homeModules.beta ];
              home-manager.users.${user} = import ./home-manager/home.nix;
          }
        ];

        specialArgs = {inherit user;};
      };

      # Home manager
      homeConfigurations."${user}" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;

        modules = [
          inputs.zen-browser.homeModules.beta
          ./home-manager/home.nix
        ];

        extraSpecialArgs = {inherit user;};
      };
    };
}
