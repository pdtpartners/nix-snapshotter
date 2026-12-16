# k3s minors the overlay patches and exports as k3s_<minor>: the ones k3s
# still supports (not end-of-life). Drop a minor when it reaches EoL, add
# one when nixpkgs gains it. Each ships nix-snapshotter support (the
# snapshotter plugin and the containerd config templates) itself, so their
# sources are unpatched; only the containerd they vendor is. A minor missing
# from nixpkgs is skipped.
[ "1_35" "1_36" "1_37" ]
