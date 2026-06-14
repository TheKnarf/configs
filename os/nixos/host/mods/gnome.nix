{ config, pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    kitty  # Terminal emulator
  ];

  services.xserver.enable = true;
  services.desktopManager.gnome.enable = true;

  # Lightweight TUI greeter. Works on the framebuffer console so it
  # boots even when GDM/Wayland can't (TV setups, etc.). NixOS routes
  # wayland-sessions into the system path when a DM is enabled, so
  # tuigreet's --sessions picks up gnome.desktop automatically.
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = ''
        ${pkgs.tuigreet}/bin/tuigreet \
          --time \
          --remember \
          --remember-user-session \
          --asterisks \
          --sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions
      '';
      user = "greeter";
    };
  };

  services.autosuspend.enable = false;

  # Disable GNOME idle suspend via dconf (applied system-wide)
  services.desktopManager.gnome.extraGSettingsOverrides = ''
    [org.gnome.settings-daemon.plugins.power]
    sleep-inactive-ac-type='nothing'
    sleep-inactive-battery-type='nothing'
    sleep-inactive-ac-timeout=0
    sleep-inactive-battery-timeout=0
  '';

  # ref https://github.com/NixOS/nixpkgs/issues/100390#issuecomment-867830400
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
        if (action.id == "org.freedesktop.login1.suspend" ||
            action.id == "org.freedesktop.login1.suspend-multiple-sessions" ||
            action.id == "org.freedesktop.login1.hibernate" ||
            action.id == "org.freedesktop.login1.hibernate-multiple-sessions")
        {
            return polkit.Result.NO;
        }
    });
  '';
}
