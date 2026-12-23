{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    llm-agents.url = "github:numtide/llm-agents.nix";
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

      pkgs-darwin = import nixpkgs {
        system = "aarch64-darwin";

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

      # TODO: iterate system or use devenv
      packages = {
        ${system} = {
          opencode = pkgs.writeShellScriptBin "opencode" ''
            exec ${inputs.llm-agents.packages.${system}.opencode2}/bin/opencode2 "$@"
          '';
          aven = inputs.llm-agents.packages.${system}.aven;
        };
        aarch64-darwin = {
          opencode = pkgs-darwin.writeShellScriptBin "opencode" ''
            exec ${inputs.llm-agents.packages.aarch64-darwin.opencode2}/bin/opencode2 "$@"
          '';
          aven = inputs.llm-agents.packages.aarch64-darwin.aven;
        };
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

        opencode = import ./opencode/default.nix {
          lib = nixpkgs.lib;
        };
      };
    };
}
