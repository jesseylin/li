# The formatters, one per file type, for `nix fmt`.
{inputs, ...}: {
  imports = [inputs.treefmt-nix.flakeModule];

  perSystem = {pkgs, ...}: {
    treefmt = {
      # A project gates formatting with the treefmt commit hook, which the
      # pre-commit check runs, if at all.
      flakeCheck = false;
      programs = {
        alejandra.enable = true;
        cljfmt = {
          enable = true;
          includes = ["*.bb" "*.clj" "*.cljc" "*.cljs" "*.cljx"];
        };
        prettier = {
          enable = true;
          includes = ["*.md"];
        };
        ruff-format.enable = true;
        shfmt = {
          enable = true;
          includes = ["*.bash" "*.bats" "*.envrc" "*.sh"];
        };
        typstyle.enable = true;
      };
      settings.formatter = {
        air = {
          command = "${pkgs.air-formatter}/bin/air";
          options = ["format"];
          includes = ["*.R"];
        };
        runic = {
          command = let
            # nixpkgs' Julia registry snapshot has an older Runic, so run the
            # pinned release from source against nixpkgs' copies of its two deps,
            # precompiled here so the hook needs no writable depot.
            src = pkgs.fetchFromGitHub {
              owner = "fredrikekre";
              repo = "Runic.jl";
              rev = "v1.13.0";
              hash = "sha256-KQhSLuUm9Uy4FiXgLRkR+fpBKf42AxfP76MjNACA9g4=";
            };
            deps = pkgs.julia.withPackages ["JuliaSyntax" "Preferences"];
            env = pkgs.runCommand "runic-env" {} ''
              mkdir -p $out/env
              ln -s ${src} $out/env/Runic
              for p in JuliaSyntax Preferences; do
                ln -s ${deps.projectAndDepot}/depot/packages/$p/* $out/env/$p
              done
              export HOME=$TMPDIR JULIA_DEPOT_PATH=$out/depot JULIA_LOAD_PATH=$out/env:@stdlib
              ${pkgs.julia}/bin/julia --startup-file=no -e 'using Runic'
              rm -rf $out/depot/logs
            '';
          in
            pkgs.writeShellScriptBin "runic" ''
              export JULIA_LOAD_PATH=${env}/env:@stdlib JULIA_DEPOT_PATH=${env}/depot: JULIA_PROJECT=
              exec ${pkgs.julia}/bin/julia --startup-file=no -e 'using Runic; exit(Runic.main(ARGS))' -- "$@"
            '';
          options = ["--inplace"];
          includes = ["*.jl"];
        };
        # treefmt-nix's sql-formatter has no DuckDB dialect. Its --fix would
        # rewrite every file, which `nix fmt -- --ci` reads as a change.
        sql-formatter = {
          command = pkgs.writeShellScriptBin "sql-formatter-duckdb" ''
            for file in "$@"; do
              formatted=$(${pkgs.sql-formatter}/bin/sql-formatter -l duckdb "$file")
              if [[ "$formatted" != "$(cat "$file")" ]]; then
                printf '%s\n' "$formatted" >"$file"
              fi
            done
          '';
          includes = ["*.sql"];
        };
      };
    };
  };
}
