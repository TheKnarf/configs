# k3s agent joined to the serv1 control plane. Opt-in:
#  - the service does NOT start at boot (use `nixos-k8s on|off`)
#  - the node is tainted, so only workloads that tolerate it get scheduled here
{ config, lib, pkgs, ... }:
let
  nodeIp = "192.168.1.140";
  nixosK8s = pkgs.writeShellScriptBin "nixos-k8s" ''
    set -eu
    case "''${1:-status}" in
      on)
        sudo systemctl start k3s
        echo "k3s agent started; node joins the cluster (taint keeps untolerated workloads away)."
        ;;
      off)
        # Stop the agent and its containers. The control plane marks the node
        # NotReady and reschedules/evicts pods after the toleration grace period.
        sudo systemctl stop k3s
        sudo k3s-killall.sh 2>/dev/null || true
        echo "k3s agent stopped; CPU/RAM are yours again."
        ;;
      status)
        systemctl is-active k3s || true
        ;;
      *) echo "usage: nixos-k8s on|off|status" >&2; exit 1 ;;
    esac
  '';
in
{
  services.k3s = {
    enable = true;
    role = "agent";
    serverAddr = "https://192.168.1.104:6443";
    tokenFile = "/var/lib/k3s-join/token";
    extraFlags = [
      "--node-ip=${nodeIp}"
      "--node-label=theknarf.com/role=desktop"
      "--node-taint=nixos.theknarf.com/gaming-box=true:NoSchedule"
    ];
  };

  # Don't join at boot; `nixos-k8s on` starts it.
  systemd.services.k3s.wantedBy = lib.mkForce [ ];

  boot.kernelModules = [ "br_netfilter" "overlay" ];

  # Flannel VXLAN + kubelet (logs/exec from the control plane), LAN only.
  networking.firewall.interfaces.enp6s0.allowedUDPPorts = [ 8472 ];
  networking.firewall.interfaces.enp6s0.allowedTCPPorts = [ 10250 ];

  environment.systemPackages = [ nixosK8s ];
}
