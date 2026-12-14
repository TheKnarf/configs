{ pkgs, ... }:

{
  wayland.windowManager.sway = {
    enable = true;

    config = {
      # kitty is already installed via host/mods/gnome.nix
      terminal = "kitty";
      modifier = "Mod4";  # Super

      # Leave keybindings, focus, workspaces at the module defaults for now
      # — we're just proving the session comes up. We can layer polish
      # (bar, wallpaper, keybinds) once autologin + swaylock + sunshine work.
    };
  };
}
