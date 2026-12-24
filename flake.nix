{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, git-hooks, ... }:
    let
      forEachSystem =
        function:
        nixpkgs.lib.genAttrs [ "aarch64-darwin" "x86_64-linux" ] (
          system: function system nixpkgs.legacyPackages.${system}
        );

      formatting =
        system:
        git-hooks.lib.${system}.run {
          src = ./.;
          hooks.rustfmt.enable = true;
        };

      useBlameIgnoreFile = ''
        if [ -f .git-blame-ignore-revs ]; then
          git config --local blame.ignoreRevsFile .git-blame-ignore-revs
        fi
      '';
    in
    {
      checks = forEachSystem (system: pkgs: { formatting = formatting system; });

      devShells = forEachSystem (
        system: pkgs: {
          default = pkgs.mkShell {
            packages = [
              pkgs.cargo
              pkgs.clippy
              pkgs.rust-analyzer
              pkgs.rustc
              pkgs.rustfmt
            ];
            env.RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
            shellHook = (formatting system).shellHook + useBlameIgnoreFile;
          };
        }
      );
    };
}
