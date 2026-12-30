{
  description = "a";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
      git-hooks,
    }:
    let
      system = "x86_64-linux";

      localPackages =
        pkgs:
        nixpkgs.lib.packagesFromDirectoryRecursive {
          inherit (pkgs) callPackage;
          directory = ./pkgs;
        };

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      treefmtEval = treefmt-nix.lib.evalModule pkgs ./treefmt.nix;
      pre-commit = git-hooks.lib.${system}.run {
        src = ./.;
        hooks.treefmt = {
          enable = true;
          package = treefmtEval.config.build.wrapper;
        };
      };
    in
    {
      overlays.default = final: _prev: localPackages final;

      packages.${system} = localPackages pkgs;

      formatter.${system} = treefmtEval.config.build.wrapper;
      checks.${system}.formatting = treefmtEval.config.build.check self;

      devShells.${system}.default = pkgs.mkShell {
        inherit (pre-commit) shellHook;
        packages = [
          treefmtEval.config.build.wrapper
          pkgs.statix
          pkgs.deadnix
          pkgs.nixfmt
          pkgs.nix-update
          pkgs.nurl
          pkgs.jq
          pkgs.curl
          pkgs.cachix
        ];
      };
    };
}
