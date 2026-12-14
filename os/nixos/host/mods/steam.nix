{ config, pkgs, ... }:

let
  # Fix for Steam GPU topology race condition where ThreadGetProcessExitCode
  # fails with ECHILD because steamsysinfo exits before Steam checks it.
  # This library intercepts wait4() to cache exit statuses and return them
  # when the original call fails with ECHILD.
  #
  # Built for both 32-bit and 64-bit so ld.so's $LIB substitution picks
  # the matching one for each Steam subprocess; otherwise 64-bit children
  # log "wrong ELF class" warnings for the 32-bit lib.
  mkWait4Fix = { stdenv, libDir }: stdenv.mkDerivation {
    name = "steam-wait4-fix-${libDir}";
    src = ./steam-wait4fix/wait4fix.c;
    nativeBuildInputs = [ pkgs.patchelf ];
    unpackPhase = "cp $src wait4fix.c";
    buildPhase = ''
      gcc -shared -fPIC -o libsteamwait4fix.so wait4fix.c -ldl -lpthread
    '';
    # Strip RPATH/RUNPATH so library uses FHS container's glibc
    installPhase = ''
      mkdir -p $out/${libDir}
      patchelf --remove-rpath libsteamwait4fix.so
      cp libsteamwait4fix.so $out/${libDir}/
    '';
    dontPatchELF = true;
  };

  steam-wait4-fix = pkgs.symlinkJoin {
    name = "steam-wait4-fix";
    # ld.so's $LIB expands to "lib" for 32-bit x86 and "lib64" for x86_64.
    paths = [
      (mkWait4Fix { stdenv = pkgs.pkgsi686Linux.stdenv; libDir = "lib";   })
      (mkWait4Fix { stdenv = pkgs.stdenv;               libDir = "lib64"; })
    ];
  };

  # Wrapped Steam package with GPU acceleration and wait4 fix.
  # Pass both libs colon-separated so pressure-vessel (Steam Runtime
  # container) can detect each one's arch and route to ${PLATFORM}
  # automatically. Using $LIB doesn't survive pressure-vessel's
  # LD_PRELOAD rewrite.
  steam-with-fixes = pkgs.steam.override {
    extraEnv = {
      LD_PRELOAD = "${steam-wait4-fix}/lib/libsteamwait4fix.so:${steam-wait4-fix}/lib64/libsteamwait4fix.so";
    };
    extraArgs = "-cef-force-gpu -cef-ignore-gpu-blocklist";
  };

  # Custom gamescope session wrapper with stdout/stderr captured to a log
  # file. The upstream programs.steam.gamescopeSession wrapper discards
  # output, leaving us blind to mode-set failures on the Samsung Frame
  # TV. Replace it with our own that pipes through tee.
  #
  # No -W/-H/-r overrides: the Frame's One Connect Box rejects modes
  # other than its EDID-preferred (4K60), sending HPD pulses back that
  # restart gamescope's connector enumeration loop. Letting gamescope
  # use the preferred mode matches what the framebuffer / tuigreet does
  # successfully on the TV.
  gamescopeArgs = "--prefer-output HDMI-A-2,HDMI-A-1,DP-1 -W 1920 -H 1080 -r 30 --immediate-flips --disable-color-management";
  steamGamescopeLogged = pkgs.writeShellScriptBin "steam-gamescope" ''
    LOG="$HOME/.cache/gamescope.log"
    mkdir -p "$(dirname "$LOG")"
    echo "==== $(date -Is) starting gamescope session ====" >> "$LOG"
    echo "args: ${gamescopeArgs}" >> "$LOG"
    exec > >(tee -a "$LOG") 2>&1
    exec gamescope --steam ${gamescopeArgs} -- ${steam-with-fixes}/bin/steam -tenfoot -pipewire-dmabuf
  '';
  steamSessionPkg = (pkgs.writeTextDir "share/wayland-sessions/steam.desktop" ''
    [Desktop Entry]
    Name=Steam
    Comment=Steam Big Picture via gamescope (logs to ~/.cache/gamescope.log)
    Exec=${steamGamescopeLogged}/bin/steam-gamescope
    Type=Application
  '').overrideAttrs (_: { passthru.providedSessions = [ "steam" ]; });
in
{
  environment.systemPackages = with pkgs; [
    mangohud # overlay showing cpu / gpu load, etc
    gamescope
    protonup-ng
    lutris
  ];

  programs.gamemode.enable = true;
  programs.gamescope.enable = true;

  hardware.steam-hardware.enable = true;

  programs.steam = {
    enable = true;

    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers

    # Disabled: we provide our own wrapper above (steamGamescopeLogged) to
    # capture gamescope output for debugging the Samsung Frame handshake.
    gamescopeSession.enable = false;

    # Use wrapped Steam with wait4 fix and GPU acceleration flags
    package = steam-with-fixes;
  };

  # Surface our custom Steam wayland-session to the display manager (and
  # therefore to greetd's --sessions path) in place of the upstream one.
  services.displayManager.sessionPackages = [ steamSessionPkg ];
}
