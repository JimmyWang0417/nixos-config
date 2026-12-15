{ ... }:
{
  imports = [
    ./modules/editors/ranger.nix
    ./modules/editors/neovim.nix
    ./modules/editors/vscode.nix
    ./modules/editors/jetbrains.nix
    ./modules/editors/plugins.nix
  ];
}
