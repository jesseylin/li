# 利

Some utilities I find useful: a Julia package, and
[flake-parts](https://flake.parts) modules for project flakes.

## Install the Julia package

```julia
using Pkg
Pkg.add(url = "https://github.com/jesseylin/Li")
```

## Top-level exports

- `display_mp4(filename)` — render a video file inline as HTML in a notebook
  or REPL that supports rich display.
- `call_ensemble(inner_func, mother_seed, num_seeds)` — run `inner_func` in
  series over `num_seeds` unique seeds derived from `mother_seed`.
- `parse_param_from_filename(fieldname, filename; sep = "__")` — parse a
  `key1=val1__key2=val2.ext`-style filename and return the value for `fieldname`.
- `@comment` — a no-op macro for annotating code without deleting it.

## Plotting

`Li.Plotting` provides reusable CairoMakie publication-plot helpers without
domain-specific dependencies. Save figures to an explicit artifact directory:

```julia
import Li

fig = Li.Plotting.Figure(size = (Li.Plotting.inch(4), Li.Plotting.inch(3)))
Li.Plotting.save_figure(fig, "example"; output_dir = "plots")
```

This writes unversioned `example.png`, `example.svg`, and `example.eps` files.
The SVG's physical dimensions are written in inches for layout-tool compatibility.

`Li.Plotting.set_publication_theme!()` hard-requires **Arial** (Regular,
Italic, Bold, and Bold Italic) and **Fira Math** to be installed and
discoverable by Makie/fontconfig; it `error()`s naming the missing family
rather than falling back to a substitute font, since a silent substitution
would be wrong for publication figures.

## Flake modules

`flakeModules` holds the parts my project flakes share:

- `formatter` — `nix fmt` with one formatter per file type (Nix, Julia, Python,
  R, SQL, shell, Clojure, Typst, Markdown).
- `git-hooks` — [git-hooks.nix](https://github.com/cachix/git-hooks.nix) commit
  hooks, installed for the current worktree only, and run by `nix flake check`.
- `publication-fonts` — a devShell package,
  `config.legacyPackages.publicationFonts`, with the fonts `Li.Plotting` needs.
- `workflow-mwe` — a `tasks` option for Nix artifact pipelines, and a
  `materialize` command that copies a task's output into the working tree.

```nix
{
  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-26.05/nixexprs.tar.zst";
    flake-parts.url = "github:hercules-ci/flake-parts";
    li = {
      url = "github:jesseylin/Li";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
    };
  };

  outputs = inputs @ {flake-parts, ...}:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
      imports = [
        inputs.li.flakeModules.formatter
        inputs.li.flakeModules.git-hooks
      ];
      perSystem = {
        config,
        pkgs,
        ...
      }: {
        # The `formatter` module's formatters, as a commit hook.
        pre-commit.settings.hooks.treefmt.enable = true;

        devShells.default = pkgs.mkShell {
          # Installs the hooks on entry.
          inputsFrom = [config.devShells.git-hooks];
        };
      };
    };
}
```

Add `.pre-commit-config.yaml`, which the devShell generates, to `.gitignore`.
