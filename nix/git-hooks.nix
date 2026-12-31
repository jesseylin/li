# Commit hooks for the current worktree only. A project lists its hooks under
# `pre-commit.settings.hooks` and takes `config.devShells.git-hooks` into its
# own devShell with `inputsFrom`.
{inputs, ...}: {
  imports = [inputs.git-hooks.flakeModule];

  perSystem = {
    config,
    lib,
    pkgs,
    ...
  }: let
    inherit (config.pre-commit) settings;
    # The pre-commit hook itself, which core.hooksPath points at. Same call as the
    # hook pre-commit's own `install` writes, plus --skip-on-missing-config.
    hooks = pkgs.writeTextFile {
      name = "flake-git-hooks";
      destination = "/pre-commit";
      executable = true;
      text = ''
        #!${pkgs.runtimeShell}
        exec ${lib.getExe settings.package} hook-impl \
          --config=.pre-commit-config.yaml --hook-type=pre-commit \
          --skip-on-missing-config \
          --hook-dir "$(cd "$(dirname "$0")" && pwd)" -- "$@"
      '';
    };
    # git-hooks.nix's own install runs `pre-commit install`, which writes the
    # hooks dir that *every* worktree shares; any worktree without this flake's
    # .pre-commit-config.yaml (an older branch, a fresh agent worktree) then fails
    # every commit. So the hook goes in a per-worktree core.hooksPath
    # (extensions.worktreeConfig, repo-local), and both it and the config are
    # indirect GC roots, so a GC can't silently remove them. Re-entering the shell
    # after a flake change re-points both.
    install = pkgs.writeShellScript "install-git-hooks" ''
      set -e
      root=$(git rev-parse --show-toplevel)
      hooks=$(git rev-parse --absolute-git-dir)/flake-hooks
      nix-store --add-root "$root/.pre-commit-config.yaml" --indirect \
        --realise ${settings.configFile} >/dev/null
      nix-store --add-root "$hooks" --indirect --realise ${hooks} >/dev/null
      git config extensions.worktreeConfig true
      git config --worktree core.hooksPath "$hooks"
    '';
  in {
    # Installed per worktree by the devShell below instead.
    pre-commit.settings.install.enable = false;

    devShells.git-hooks = pkgs.mkShell {
      packages = [settings.package];
      shellHook = "${install}";
    };
  };
}
