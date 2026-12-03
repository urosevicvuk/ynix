{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.dev.imports = [self.nixosModules.llm-agents];

  flake.nixosModules.llm-agents = {pkgs, ...}: {
    environment.systemPackages = with inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}; [
      claude-code
      claude-desktop
      opencode2
      opencode2-desktop
      cursor-agent
      antigravity-cli
      pi
    ];
  };
}
