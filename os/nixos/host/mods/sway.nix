{ pkgs, ... }:

{
  # Enables sway system-wide: PAM/dbus wiring, session-wrapper script, and
  # ships sway.desktop into share/wayland-sessions so tuigreet lists it
  # alongside GNOME.
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
  };
}
