{ pkgs, ... }:
let
  # A selected Chinese-capable toolchain, rather than scheme-full. ctex's
  # Linux default uses Fandol; keep that font with the XeLaTeX packages.
  latex = pkgs.texliveSmall.withPackages (
    ps: with ps; [
      latexmk
      xetex
      ctex
      xecjk
      biblatex
      biber
      fandol
    ]
  );
  latexmkTool = name: engine: {
    inherit name;
    command = "${latex}/bin/latexmk";
    args = [
      "-synctex=1"
      "-interaction=nonstopmode"
      "-file-line-error"
      engine
      "-outdir=%OUTDIR%"
      "-auxdir=%AUXDIR%"
      "%DOC%"
    ];
  };
in
{
  # Extensions need executable toolchains, not just their language servers.
  # Java comes from the system JDK; Python and npm dependencies remain project
  # choices. Rust comes from the independent rustup module; the remaining
  # compilers and selected TeX stack live with VS Code.
  home.packages = with pkgs; [
    gcc
    iverilog
    verible
    latex
  ];

  programs.vscode = {
    enable = true;
    package = pkgs.vscode;
    # Only the display-language preference is migrated from ~/.vscode/argv.json.
    # Machine-specific crash-report identifiers and authentication are excluded.
    argvSettings.locale = "zh-cn";
    profiles.default = {
      userSettings = (builtins.fromJSON (builtins.readFile ../../vscode/settings.json)) // {
        "jdk.jdkhome" = pkgs.jdk.home;
        "latex-workshop.latex.recipe.default" = "latexmk (XeLaTeX)";
        "latex-workshop.latex.recipes" = [
          {
            name = "latexmk (XeLaTeX)";
            tools = [ "xelatexmk" ];
          }
          {
            name = "latexmk (pdfLaTeX)";
            tools = [ "pdflatexmk" ];
          }
        ];
        "latex-workshop.latex.tools" = [
          (latexmkTool "xelatexmk" "-xelatex")
          (latexmkTool "pdflatexmk" "-pdf")
        ];
      };
      keybindings = ../../vscode/keybindings.json;
      # plugins.nix resolves enabled IDs against this same nixpkgs.
    };
  };
}
