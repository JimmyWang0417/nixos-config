{ lib, pkgs, ... }:
let
  seed = import ../../lib/seed-config.nix { inherit lib pkgs; };
  plugins = lib.importJSON ./plugins.json;
  profile =
    product: package: ".config/JetBrains/${product}${lib.versions.majorMinor package.version}";
  idea = profile "IntelliJIdea" pkgs.intellij-idea;
  pycharm = profile "PyCharm" pkgs.pycharm;
  xml = body: pkgs.writeText "jetbrains-preferences.xml" "<application>\n${body}</application>\n";
  common = dir: {
    "${dir}/options/ide.general.xml" = xml ''
      <component name="GeneralSettings">
        <option name="confirmOpenNewProject2" value="-1" />
      </component>
      <component name="LocalizationStateService">
        <option name="selectedLocale" value="zh-CN" />
      </component>
    '';
    "${dir}/options/laf.xml" = xml ''
      <component name="LafManager"><laf themeId="ExperimentalLight" /></component>
    '';
    "${dir}/options/linux/keymap.xml" = xml ''
      <component name="KeymapManager"><active_keymap name="VSCode" /></component>
    '';
  };
  scheme =
    name:
    xml ''
      <component name="EditorColorsManagerImpl"><global_color_scheme name="${name}" /></component>
    '';
in
{
  home.activation.jetbrainsPreferences = seed (
    common idea
    // common pycharm
    // {
      "${idea}/options/colors.scheme.xml" = scheme "_@user_Light";
      "${idea}/colors/_@user_Light.icls" = pkgs.writeText "idea-light.icls" ''
        <scheme name="_@user_Light" version="142" parent_scheme="Default">
          <option name="FONT_SCALE" value="1.0" />
          <option name="LINE_SPACING" value="1.2" />
          <option name="EDITOR_FONT_SIZE" value="15" />
          <option name="EDITOR_FONT_NAME" value="JetBrains Mono" />
        </scheme>
      '';
      "${idea}/options/editor-font.xml" = xml ''
        <component name="DefaultFont">
          <option name="VERSION" value="1" />
          <option name="FONT_SIZE" value="15" />
          <option name="FONT_SIZE_2D" value="15.333333" />
        </component>
      '';
      "${idea}/codestyles/Default.xml" = pkgs.writeText "idea-codestyle.xml" ''
        <code_scheme name="Default" version="173">
          <Shell_Script>
            <option name="BINARY_OPS_START_LINE" value="true" />
            <option name="REDIRECT_FOLLOWED_BY_SPACE" value="true" />
            <option name="KEEP_COLUMN_ALIGNMENT_PADDING" value="true" />
          </Shell_Script>
        </code_scheme>
      '';
      "${pycharm}/options/colors.scheme.xml" = scheme "Light";
      "${pycharm}/options/editor.xml" = xml ''
        <component name="CodeInsightSettings">
          <option name="REFORMAT_ON_PASTE" value="1" />
          <option name="INDENT_TO_CARET_ON_PASTE" value="true" />
        </component>
      '';
      "${pycharm}/options/terminal-font.xml" = xml ''
        <component name="TerminalFontOptions">
          <option name="VERSION" value="1" />
          <option name="FONT_SIZE" value="20" />
          <option name="FONT_SIZE_2D" value="19.5" />
          <option name="FONT_SCALE" value="1.5" />
          <option name="SECONDARY_FONT_FAMILY" />
        </component>
      '';
      "${pycharm}/disabled_plugins.txt" = pkgs.writeText "pycharm-disabled-plugins.txt" (
        lib.concatLines plugins.pycharm.disabled
      );
    }
  );
}
