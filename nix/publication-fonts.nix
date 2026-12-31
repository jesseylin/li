{
  config.perSystem = {pkgs, ...}: {
    # A devShell package that puts `fc-list` on PATH and points FONTCONFIG_FILE
    # at a fonts.conf with Li.Plotting's publication fonts (Arial and Fira
    # Math), for a devShell container with no system fontconfig.
    legacyPackages.publicationFonts = let
      # Its own nixpkgs instantiation: corefonts is unfree, and a container
      # Nix evaluating the devShell may not allow it.
      fonts = import pkgs.path {
        inherit (pkgs) system;
        config.allowUnfree = true;
      };
      fontsConf = fonts.makeFontsConf {
        fontDirectories = [
          fonts.corefonts
          fonts.fira-math
        ];
      };
    in
      pkgs.makeSetupHook {
        name = "publication-fonts";
        propagatedBuildInputs = [pkgs.fontconfig.bin];
      } (pkgs.writeText "publication-fonts-hook.sh" ''
        export FONTCONFIG_FILE=${fontsConf}
      '');
  };
}
