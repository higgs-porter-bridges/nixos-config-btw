{
  flake.modules.nixos.ssh =
    { config, pkgs, ... }:
    {
      programs.ssh = {
        startAgent = true;
        agentTimeout = "8h";
      };

      services.gnome.gcr-ssh-agent.enable = false;

      hjem.users.${config.local.user.name}.files = {
        ".ssh" = {
          type = "directory";
          permissions = "0700";
        };
        ".ssh/config" = {
          type = "copy";
          permissions = "0600";
          source = pkgs.writeText "ssh-config" ''
            Host *
              AddKeysToAgent yes
              IdentityFile ~/.ssh/nixoskey
          '';
        };
      };
    };
}
