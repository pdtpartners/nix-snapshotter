/*
  k3s configures k3s to use its embedded containerd with nix-snapshotter
  support.

  This is the simplest configuration as it's a single systemd unit. However
  less flexible than the setup in tests/k3s-external.nix.

*/
{ pkgs, ... }:
{
  nodes.machine = { config, ... }: let nodeConfig = config; in {
    imports = [
      ../redis-spec.nix
    ];

    # Runs out of space on default 1024.
    virtualisation.diskSize = 2048;

    services.k3s = {
      enable = true;
      setKubeConfig = true;
      snapshotter = "nix";
      # The VM's IPv4 address (the default would be IPv6). Not
      # 127.0.0.1: from k3s 1.37 the apiserver refuses a loopback advertise
      # address ("cannot use public IP 127.0.0.1 with endpoint reconciler").
      extraFlags = [
        "--node-ip=${nodeConfig.networking.primaryIPAddress}"
      ];
    };

    environment.systemPackages = with pkgs; [
      redis
    ];
  };

  testScript = { nodes, ... }: ''
    start_all()

    machine.wait_until_succeeds("kubectl get node $(hostname) | grep -w Ready")
    machine.wait_until_succeeds("kubectl apply -f /etc/kubernetes/redis/")
    machine.wait_until_succeeds("kubectl get pod redis | grep Running")
    out = machine.wait_until_succeeds("redis-cli -h ${nodes.machine.networking.primaryIPAddress} -p 30000 ping")
    assert "PONG" in out
  '';
}
