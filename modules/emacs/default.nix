{
  pkgs,
  lib,
  config,
  ...
}:
let
  cfg = config.myModules.emacs;
  # Use a editor wrapper script, instead of a simple line of command "emacs
  # -nw", so some old programs like crontab(1) can find the editor program.
  editorWrapper = pkgs.writeShellScript "editor-wrapper" ''
    emacsclient "$@" || emacs -nw "$@"
  '';
in
with lib;
{
  imports = [
    ./emacs-deps.nix
    ./emacs-libvterm.nix
  ];

  options.myModules.emacs = {
    enable = mkEnableOption "emacs";
  };

  config = mkIf cfg.enable {
    home.sessionVariables = rec {
      EDITOR = "\${EDITOR:-${editorWrapper}}";
      # See "(web2c) Editor invocation".
      TEXEDIT = "${EDITOR} +%d %s";
    };
  };

}
