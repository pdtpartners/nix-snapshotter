{ lib, ... }:
let
  k3sMinors = import ./k3s-minors.nix;

in {
  perSystem = { pkgs, ... }: let
    # The patched k3s_<minor> packages this nixpkgs has.
    k3sVersioned = lib.filterAttrs (n: _: pkgs ? ${n})
      (lib.genAttrs (map (m: "k3s_" + m) k3sMinors) (n: pkgs.${n}));

  in {
    packages = k3sVersioned // rec {
      inherit (pkgs)
        containerd
        containerd-1_7
        k3s
        nix-snapshotter
      ;

      default = nix-snapshotter;
    };

    # services.k3s.pauseImage defaults to k3s' own --pause-image default
    # (without nix-snapshotter); fail when any k3s package's default moves.
    checks.k3s-pause-image =
      let
        expected = import ../common/k3s-pause-image.nix;
        check = name: pkg: ''
          agent=${pkg.src}/pkg/cli/cmds/agent.go
          grep -A4 'Name: *"pause-image"' $agent | grep -q 'Value: *"${expected}"' || {
            echo "${name} (${pkg.version}): k3s' --pause-image default is no longer ${expected}:"
            grep -A4 'Name: *"pause-image"' $agent
            exit 1
          }
        '';
      in pkgs.runCommand "k3s-pause-image" { } ''
        ${lib.concatStrings (lib.mapAttrsToList check k3sVersioned)}
        touch $out
      '';

    devShells.default = pkgs.mkShell {
      packages = with pkgs; [
        containerd
        cri-tools
        delve
        gdb
        golangci-lint
        gopls
        gotools
        kind
        kubectl
        redis
        rootlesskit
        runc
        slirp4netns
        nerdctl
      ] ++ nix-snapshotter.nativeBuildInputs;
    };
  };
}
