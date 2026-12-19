{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;

        config = {
          allowUnfree = true;
        };
      };

    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          nixd
          statix
          deadnix
          nixfmt
        ];
      };

      lib = {
        hardware = {
          gpu = {
            nvidia = import ./hardware/gpu/nvidia/default.nix { };
          };
        };

        server = {
          llama = import ./server/llama/server/default.nix { };
        };
      };
    };
}
