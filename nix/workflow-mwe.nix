{
  lib,
  flake-parts-lib,
  ...
}: {
  options.perSystem = flake-parts-lib.mkPerSystemOption {
    options.tasks = lib.mkOption {
      default = {};
      description = "MWE nix task runner.";
      type = lib.types.attrsOf lib.types.package;
    };
    _file = ./workflow-mwe.nix;
  };

  config.perSystem = {
    config,
    pkgs,
    ...
  }: {
    # Builds are sandboxed to the store, so writing a task's output into the
    # working tree must happen outside Nix, in an app. The script also lives in
    # `legacyPackages` so a devShell can include it; devShells are opaque
    # packages and cannot be merged across modules.
    apps.materialize.program = config.legacyPackages.materialize;
    legacyPackages = {
      # The Nix CLI only resolves the current system for fixed outputs such as
      # `packages` and `legacyPackages`. `legacyPackages` also permits nesting,
      # so `nix build .#tasks.<name>` works without naming a system while
      # `packages` and `checks` stay free for ordinary use.
      inherit (config) tasks;
      materialize = pkgs.writeShellApplication {
        name = "materialize";
        text = ''
          if [ "$#" -ne 2 ]; then
            echo "usage: materialize TASK DIR" >&2
            exit 2
          fi

          # Evaluate the flake in the working directory at run time, rather than
          # baking in task derivations, so a devShell copy never goes stale and
          # only the requested task is evaluated.
          out=$(nix build --no-link --print-out-paths ".#tasks.$1")
          mkdir -p "$2"
          # Copy a directory output's contents, or a file output under the task
          # name. -L follows store symlinks; store copies are read-only.
          if [ -d "$out" ]; then
            cp -rL "$out"/. "$2"
          else
            cp -L "$out" "$2/$1"
          fi
          chmod -R u+w "$2"
        '';
      };
    };
  };
}
