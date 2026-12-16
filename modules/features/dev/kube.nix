{self, ...}: {
  flake.nixosModules.dev.imports = [self.nixosModules.kube];

  flake.nixosModules.kube = { config, ...}: {
    home-manager.sharedModules = [self.homeModules.kube];
  };

  flake.homeModules.kube = {
    config,
    pkgs,
    ...
  }: {
    programs = {
      kubeswitch = {
        enable = true;
      };
      kubecolor = {
        enable = true;
        enableAlias = true;
      };
      k9s = {
        enable = true;

        plugins = [
          #we can add plugins to k9s here
        ];
      };
    };

    home.packages = with pkgs; [
      kubectl
      kubectx
      kubevirt # virtctl: VM consoles, disk uploads, live migrations (ykube bonfire)
    ];

    # One specific bonfire copy (bonfire-0, bonfire-1, ...), through the
    # Kubernetes API rather than the tailnet name that spreads over all of
    # them: for `nh os switch --target-host vyke@bonfire-N`. Every copy has
    # the pool's one host key, so they share one known_hosts entry.
    programs.ssh.settings."bonfire-*" = {
      ProxyCommand = "${pkgs.kubevirt}/bin/virtctl port-forward --stdio=true vmi/%h.bonfire 22";
      HostKeyAlias = "bonfire";
      User = "vyke";
    };

  };
}
