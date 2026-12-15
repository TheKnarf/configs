# Zen browser (not in nixpkgs; via github:0xc000022070/zen-browser-flake).
# Declarative equivalent of os/macos/zen-setup.sh: the same four extensions and
# the same Control+H/L workspace shortcuts. Keep the two lists in sync.
# Close Zen before switching: customKeys.json is read at startup.
{ ... }:
let
  amo = slug: {
    installation_mode = "normal_installed"; # installs automatically, can be disabled
    install_url = "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi";
  };
in
{
  programs.zen-browser = {
    enable = true;

    policies.ExtensionSettings = {
      "{d634138d-c276-4fc8-924b-40a0ea21d284}" = amo "1password-x-password-manager";
      "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = amo "vimium-ff";
      "@react-devtools" = amo "react-devtools";
      "jid0-adyhmvsP91nUO8pRv0Mn2VKeB84@jetpack" = amo "raindropio";
    };

    profiles.default.keyboardShortcuts = [
      { id = "zen-workspace-backward"; key = "H"; modifiers.control = true; }
      { id = "zen-workspace-forward";  key = "L"; modifiers.control = true; }
    ];
  };
}
