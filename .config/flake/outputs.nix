{
  flake-utils,
  flaky,
  nixpkgs,
  self,
  shellcheck-nix-attributes,
  systems,
}: let
  pname = "bash-strict-mode";

  supportedSystems = import systems;

  localPkgsLib = pkgs:
    import ../../nix/pkgsLib {
      inherit pkgs shellcheck-nix-attributes;
      inherit (nixpkgs) lib;
    };

  localPackages = pkgs:
    import ../../nix/packages {inherit pkgs shellcheck-nix-attributes;};
in
  {
    schemas = {
      inherit
        (flaky.schemas)
        schemas
        overlays
        lib
        homeConfigurations
        apps
        packages
        devShells
        projectConfigurations
        checks
        formatter
        ;
    };

    overlays = {
      default =
        nixpkgs.lib.composeExtensions
        flaky.overlays.default
        self.overlays.local;

      local = final: prev: localPkgsLib final // localPackages final;
    };

    lib = {};

    homeConfigurations =
      builtins.listToAttrs
      (builtins.map
        (flaky.lib.homeConfigurations.example self [
          ({pkgs, ...}: {home.packages = [pkgs.${pname}];})
        ])
        supportedSystems);
  }
  // flake-utils.lib.eachSystem supportedSystems (system: let
    pkgs = nixpkgs.legacyPackages.${system}.appendOverlays [
      flaky.overlays.default
    ];
  in {
    apps = {
      default = self.apps.${system}.strict-bash;

      strict-bash = flake-utils.lib.mkApp {
        drv = self.packages.${system}.${pname};
      };
    };

    pkgsLib = localPkgsLib pkgs;

    packages =
      {default = self.packages.${system}.${pname};}
      // localPackages pkgs;

    projectConfigurations =
      flaky.lib.projectConfigurations.bash {inherit pkgs self;};

    devShells =
      self.projectConfigurations.${system}.devShells
      // {default = flaky.lib.devShells.default system self [] "";};
    checks =
      self.projectConfigurations.${system}.checks
      // {
        strict-shell-writers = import ../../test/strict-shell-writers.nix {
          inherit pkgs;
          writers = localPkgsLib pkgs;
        };
      };
    formatter = self.projectConfigurations.${system}.formatter;
  })
