# GPU for the k3s agent (see k3s.nix). The toolkit generates a CDI spec
# (/run/cdi/nvidia-container-toolkit.json) and provides nvidia-container-runtime,
# which k3s auto-detects on its PATH and registers as the "nvidia" runtime.
# Cluster side (RuntimeClass + device plugin): ~/configs/os/nixos/k8s/nvidia-device-plugin.yaml
{ config, lib, pkgs, ... }:
{
  hardware.nvidia-container-toolkit.enable = true;

  systemd.services.k3s.path = [ pkgs.nvidia-container-toolkit pkgs.nvidia-container-toolkit.tools ];
}
