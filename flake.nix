{
  description = "Utilities I find useful: the Li Julia package, and flake-parts modules for project flakes";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.05/nixexprs.tar.zst";
    flake-parts.url = "github:hercules-ci/flake-parts";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {flake-parts, ...}:
    flake-parts.lib.mkFlake {inherit inputs;} ({flake-parts-lib, ...}: {
      systems = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];

      flake.flakeModules = {
        # These two use this flake's own treefmt-nix and git-hooks inputs, so a
        # project needs neither.
        formatter = flake-parts-lib.importApply ./nix/formatter.nix {inherit inputs;};
        git-hooks = flake-parts-lib.importApply ./nix/git-hooks.nix {inherit inputs;};
        publication-fonts = ./nix/publication-fonts.nix;
        workflow-mwe = ./nix/workflow-mwe.nix;
      };
    });
}
