{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      perSystem =
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        rec {
          devShell = pkgs.mkShell {
            packages = [ pkgs.nodejs_24 ];
          };

          npmDeps = pkgs.fetchNpmDeps {
            pname = "website";
            version = "0.0.1";
            src = self;
            hash = "sha256-BmWWjMKbO8j33J6IpmG8XNKRNLVFgC3m42gCmZrVyI8=";
          };

          nodeModules = pkgs.buildNpmPackage {
            pname = "website-node-modules";
            version = "0.0.1";
            src = self;
            nodejs = pkgs.nodejs_24;
            inherit npmDeps;
            dontNpmBuild = true;
            installPhase = ''
              runHook preInstall
              mkdir -p $out
              cp -a node_modules $out/node_modules
              runHook postInstall
            '';
          };

          website = pkgs.buildNpmPackage {
            pname = "website";
            version = "0.0.1";
            src = self;
            nodejs = pkgs.nodejs_24;
            inherit npmDeps;
            ASTRO_TELEMETRY_DISABLED = "1";
            installPhase = ''
              runHook preInstall
              mkdir -p $out
              cp -a dist/. $out/
              runHook postInstall
            '';
          };

          devApp = {
            type = "app";
            program = toString (
              pkgs.writeShellScript "website-dev" ''
                set -euo pipefail

                if [ ! -f package.json ]; then
                  echo "error: run this from the website project root (cd into the repo, then nix run .)" >&2
                  exit 1
                fi

                stamp=node_modules/.nix-store-path
                if [ ! -d node_modules ] || { [ -f "$stamp" ] && [ "$(cat "$stamp")" != "${nodeModules}" ]; }; then
                  rm -rf node_modules
                  cp -a ${nodeModules}/node_modules ./node_modules
                  printf %s "${nodeModules}" > "$stamp"
                fi

                export PATH="${pkgs.coreutils}/bin:${pkgs.nodejs_24}/bin:$PATH"
                exec ./node_modules/.bin/astro dev "$@"
              ''
            );
          };
        };
    in
    {
      devShells = forAllSystems (system: (perSystem system).devShell);
      packages = forAllSystems (system: {
        default = (perSystem system).website;
      });
      apps = forAllSystems (system: {
        default = (perSystem system).devApp;
      });
    };
}
