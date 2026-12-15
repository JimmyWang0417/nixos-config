{ lib, pkgs, ... }:
let
  amo = slug: "https://addons.mozilla.org/firefox/addon/${slug}/";
  chromeStore = id: "https://chromewebstore.google.com/detail/${id}";
  edgeStore = id: "https://microsoftedge.microsoft.com/addons/detail/${id}";

  # Keep the store and browser separate. Two Edge extensions came from Chrome.
  page =
    browser: extensions:
    pkgs.writeText "browser-extensions.html" ''
      <!doctype html>
      <html lang="zh-CN">
      <meta charset="utf-8">
      <title>${browser} 扩展</title>
      <h1>${browser} 扩展</h1>
      <p>选择扩展，在官方商店核对权限并安装。</p>
      <ul>
      ${lib.concatStringsSep "\n" (
        lib.mapAttrsToList (
          name: url: ''<li><a href="${url}" rel="noreferrer">${name}</a></li>''
        ) extensions
      )}
      </ul>
      </html>
    '';

  firefox = page "Firefox" {
    "AdGuard AdBlocker" = amo "adguard-adblocker";
    "AI Chat Everywhere" = amo "chatgpt-everywhere";
    BewlyCat = amo "bewlycat";
    CF-Predictor = amo "cf-predictor";
    "CRX Installer" = amo "crxinstaller";
    easyScholar = amo "easyscholar";
    "Gemini Voyager" = amo "gemini-voyager";
    "History Export" = amo "sky-history-export";
    KeePassXC-Browser = amo "keepassxc-browser";
    "Plasma Integration" = amo "plasma-integration";
    SteamDB = amo "steam-database";
    Tampermonkey = amo "tampermonkey";
    WakaTime = amo "wakatimes";
  };
  chrome = page "Google Chrome" {
    ChatGPT = chromeStore "hehggadaopoacecdllhhajmbjkdcmajg";
    "Plasma Integration" = chromeStore "cimiefiiaegbelhefglklhhakcgmhkai";
  };
  edge = page "Microsoft Edge" {
    "AdGuard AdBlocker" = edgeStore "pdffkfellgipmhklpdmokmckkkfcopbh";
    "Auto Refresh Plus" = edgeStore "oiecibnnapjeijccpmhonpooadjpcmnk";
    CF-Predictor = chromeStore "ocfloejijfhhkkdmheodbaanephbnfhn";
    ChatGPT = edgeStore "odlomjlbamekndcpllcnffbgeohgkmjh";
    DeepL = edgeStore "fancfknaplihpclbhbpclnmmjcjanbaf";
    easyScholar = edgeStore "bpepicgagmdchlkjjeeiekpoafehpagm";
    KeePassXC-Browser = edgeStore "pdffhmdngciaglkoonimfcmckehcpafo";
    "Plasma Integration" = edgeStore "dnnckbejblnejeabhcmhklcaljjpdjeh";
    PYTools = chromeStore "hnjndehnpihbookgefodeoochoimkojd";
    SteamDB = edgeStore "hjknpdomhlodgaebegjopkmfafjpbblg";
    Tampermonkey = edgeStore "iikmkjmpaadaobahmlepeloendndfphd";
    "Time Tracker" = edgeStore "fepjgblalcnepokjblgbgmapmlkgfahc";
  };
in
{
  # Browser policies would also affect other users and existing profiles.
  home.packages = [
    (pkgs.writeShellScriptBin "orion-browser-extensions" ''
      case "''${1:-}" in
        firefox) exec firefox "file://${firefox}" ;;
        chrome) exec google-chrome-stable "file://${chrome}" ;;
        edge) exec microsoft-edge-stable "file://${edge}" ;;
        *) echo "Usage: orion-browser-extensions {firefox|chrome|edge}" >&2; exit 2 ;;
      esac
    '')
  ];
}
