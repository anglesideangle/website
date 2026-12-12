{
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      website =
        {
          lib,
          buildNpmPackage,
          nodejs_24,
        }:
        buildNpmPackage {
          pname = "website";
          version = "0.0.1";

          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./astro.config.mjs
              ./package.json
              ./package-lock.json
              ./tsconfig.json
              ./public
              ./src
            ];
          };

          nodejs = nodejs_24;
          npmDepsHash = "sha256-7DhLvSqbEwJHMno2qlwKcptm/ff7onico5sL1oUvK+Q=";

          env.ASTRO_TELEMETRY_DISABLED = "1";

          installPhase = ''
            runHook preInstall
            mkdir -p $out
            cp -a dist/. $out/
            runHook postInstall
          '';
        };
    in
    {
      packages = builtins.mapAttrs (system: pkgs: {
        website = pkgs.callPackage website { };
        default = self.packages.${system}.website;
      }) nixpkgs.legacyPackages;

      devShells = builtins.mapAttrs (system: pkgs: {
        default = pkgs.mkShellNoCC {
          packages = [
            pkgs.nodejs_24
            pkgs.nixfmt
            pkgs.prettier
            pkgs.nil
          ];
        };
      }) nixpkgs.legacyPackages;

      formatter = builtins.mapAttrs (
        system: pkgs:
        pkgs.treefmt.withConfig {
          runtimeInputs = [
            pkgs.nixfmt
            pkgs.prettier
          ];
          settings = {
            global = {
              excludes = [
                "flake.lock"
                "package-lock.json"
              ];
            };
            formatter = {
              nix = {
                command = "nixfmt";
                includes = [ "*.nix" ];
              };
              web = {
                command = "prettier";
                options = [ "--write" ];
                includes = [
                  "*.md"
                  "*.mdx"
                  "*.html"
                  "*.css"
                  "*.js"
                  "*.mjs"
                  "*.json"
                  "*.ts"
                  "*.yml"
                  "*.yaml"
                ];
              };
            };
          };
        }
      ) nixpkgs.legacyPackages;
    };
}
