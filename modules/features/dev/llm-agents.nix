{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.dev.imports = [self.nixosModules.llm-agents];

  flake.nixosModules.llm-agents = {pkgs, ...}: {
    home-manager.sharedModules = [self.homeModules.llm-agents];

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

  flake.homeModules.llm-agents = {pkgs, ...}: let
    socraticTutorSkill = pkgs.fetchurl {
      url = "https://raw.githubusercontent.com/janestreet/agent_skills/45a7e47ad18b692e0df94df5619bc38b482f3d51/socratic-tutor/SKILL.md";
      hash = "sha256-kZC2hECtmb5NhlxjuHk58jo2LvrAd2xaZ8k9FJi7Xjc=";
    };
  in {
    home.file = {
      ".gemini/config/skills/socratic-tutor/SKILL.md".source = socraticTutorSkill;
      ".claude/skills/socratic-tutor/SKILL.md".source = socraticTutorSkill;
      ".agents/skills/socratic-tutor/SKILL.md".source = socraticTutorSkill;
    };
  };
}
