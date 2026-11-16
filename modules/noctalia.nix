{ inputs, ... }:
{
  imports = [ inputs.noctalia.homeModules.default ];

  programs.noctalia = {
    enable = true;

    settings = {
      theme = {
        mode = "dark";
      };

      # niri has no password prompt of its own (Plasma brings polkit-kde),
      # so let Noctalia handle "authentication required" dialogs there.
      shell.polkit_agent = true;
    };
  };
}
