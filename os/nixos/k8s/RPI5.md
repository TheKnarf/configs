# rpi5 as a k3s agent (not NixOS; Debian 12 aarch64)

Joined to the serv1 control plane over the LAN. Always on (no on/off switch). Tainted so nothing
schedules there unless it opts in.

Setup done on 2026-12-14:
- /boot/firmware/cmdline.txt: appended `cgroup_enable=memory cgroup_memory=1`
  (Pi kernel disables the memory cgroup by default; k3s needs it). Backup: cmdline.txt.pre-k3s.
- /etc/rancher/k3s/config.yaml (token in /etc/rancher/k3s/agent-token, root-only, NOT in git):
    server: https://192.168.1.104:6443
    token-file: /etc/rancher/k3s/agent-token
    node-ip: 192.168.1.159
    node-label: [theknarf.com/role=rpi]
    node-taint: [theknarf.com/arm-pi=true:NoSchedule]
- Installed with: curl -sfL https://get.k3s.io | INSTALL_K3S_VERSION=v1.34.3+k3s1 INSTALL_K3S_EXEC=agent sh -
  Upgraded 2026-12-14 to v1.37.3 by swapping the binary (arm64, sha256-checked); previous binary kept as /usr/local/bin/k3s.1.34.3.bak
  (pin to the server's version; agents must not be newer than the control plane)
- Uninstall: sudo k3s-agent-uninstall.sh

To schedule on it (images must be arm64):
  nodeSelector: {theknarf.com/role: rpi}
  tolerations: [{key: theknarf.com/arm-pi, operator: Equal, value: "true", effect: NoSchedule}]
See rpi-test.yaml.
