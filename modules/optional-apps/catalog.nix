# The host selects names here. Unselected packages and home modules stay inactive.
{ inputs, system }:
let
  nur = inputs.nur-packages.packages.${system};
in
{
  token-monitor = {
    package = nur.token-monitor;
    home = ./token-monitor/home.nix;
    archives = [
      {
        secret = "token-monitor-credentials";
        xdgDir = "Token Monitor";
        flat = true;
        files = [ "credentials.json" ];
      }
    ];
  };
  botmux = {
    package = nur.botmux;
    home = ./botmux.nix;
  };
}
