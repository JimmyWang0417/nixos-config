"""Run only in a private test HOME supplied by the flake check."""

import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

activate, package = sys.argv[1:]
temporary = tempfile.TemporaryDirectory()
home = Path(temporary.name)
os.environ["HOME"] = str(home)
os.environ["XDG_CONFIG_HOME"] = str(home / ".config")
os.environ["XDG_CACHE_HOME"] = str(home / ".cache")
cc = home / ".cc-switch/settings.json"
paseo = home / ".paseo/config.json"
desktop = home / ".config/Paseo/desktop-settings.json"
monitor = home / ".config/Token Monitor/settings.json"
flags = home / ".config/chatgpt-flags.conf"
expected = {
    cc: {
        "lightweightMode": True,
        "showInTray": True,
        "minimizeToTrayOnClose": True,
        "nativeTrayMenu": False,
        "launchOnStartup": True,
        "silentStartup": True,
        "checkToolUpdatesOnStartup": False,
        "autoUpdateEnabled": False,
    },
    monitor: {
        "startAtLogin": False,
        "collectionMode": "smart",
        "collectionIntervalMs": 300000,
        "refreshMs": 60000,
        "tokenNumberAnimation": "count",
    },
}


def apply():
    subprocess.run([activate], check=True)


def backups(path):
    return list(path.parent.glob(f".{path.name}.orion-*.bak"))


apply()
for path, prefs in expected.items():
    assert json.loads(path.read_bytes()).items() >= prefs.items()
switch = json.loads(cc.read_bytes())
assert switch["preferredTerminal"] == "konsole"
assert switch["visibleApps"]["qoder"] is True
assert switch["visibleApps"]["codebuddy"] is False
assert switch["visibleApps"]["zcode"] is False
assert json.loads(monitor.read_bytes())["historyEnabled"] is True
assert json.loads(monitor.read_bytes())["hiddenHomeModules"] == "tool,device"
daemon = json.loads(paseo.read_bytes())
assert daemon["daemon"]["listen"] == "127.0.0.1:6767"
assert daemon["agents"]["providers"]["cursor"]["command"] == ["cursor-agent", "acp"]
assert "plugins" not in daemon
assert json.loads(desktop.read_bytes())["settings"]["daemon"] == {
    "manageBuiltInDaemon": True,
    "keepRunningAfterQuit": False,
}
assert flags.read_text().splitlines() == [
    "--ozone-platform=wayland",
    "--force-prefers-reduced-motion",
]
assert not any(backups(p) for p in (cc, monitor, flags))

# No public seed keys should leak into an existing partial configuration.
paseo.write_bytes(b'{"plugins":{"local":{"path":"custom"}}}')
desktop.write_bytes(b'{"settings":{"notifications":{"playSound":false}}}')
other = {
    cc: {"sync": {"sessions": [1, 2]}, "language": "en", "providers": ["本地"]},
    monitor: {"historyEnabled": False, "limitsEnabled": False, "archive": [1, 2]},
}
cc.write_text(json.dumps(dict(other[cc], lightweightMode=1, showInTray=False)))
monitor.write_text(json.dumps(dict(other[monitor], collectionMode="live")))
flags.write_bytes(
    b"# keep\r\n--ozone-platform=x11\n--ozone-platform=wayland\n--test=a b"
)
originals = {p: p.read_bytes() for p in (cc, monitor, flags)}
apply()
assert paseo.read_bytes() == b'{"plugins":{"local":{"path":"custom"}}}'
assert desktop.read_bytes() == b'{"settings":{"notifications":{"playSound":false}}}'
for path, prefs in expected.items():
    actual = json.loads(path.read_bytes())
    assert actual == other[path] | prefs
    assert all(type(actual[k]) is type(v) for k, v in prefs.items())
assert flags.read_text().splitlines() == [
    "# keep",
    "--ozone-platform=wayland",
    "--test=a b",
    "--force-prefers-reduced-motion",
]
inodes = {p: p.stat().st_ino for p in originals}
apply()
for path, previous in originals.items():
    (backup,) = backups(path)
    assert backup.read_bytes() == previous
    assert backup.stat().st_mode & 0o777 == 0o600
    assert path.stat().st_ino == inodes[path]
    assert path.is_file() and not path.is_symlink() and os.access(path, os.W_OK)

binary = Path(package) / "bin/chatgpt"
assert (
    f"Exec={binary} %U"
    in (Path(package) / "share/applications/chatgpt.desktop").read_text()
)
for wayland in ("wayland-0", ""):
    url = "codex://open/a%20b"
    argv = subprocess.check_output(
        [binary, url],
        env=dict(os.environ, WAYLAND_DISPLAY=wayland, NIXOS_OZONE_WL="1"),
        text=True,
    ).splitlines()
    assert argv[-1] == url and "--test=a b" in argv
    assert argv.count("--force-prefers-reduced-motion") == 1
    assert argv.count("--ozone-platform=wayland") == bool(wayland)
    assert ("--enable-wayland-ime=true" in argv) == bool(wayland)
    assert "--disable-gpu" not in argv

cc.write_bytes(b'{"unfinished":')
monitor.write_bytes(b"[]")
flags.unlink()
flags.symlink_to(home / "missing")
apply()
assert cc.read_bytes() == b'{"unfinished":' and monitor.read_bytes() == b"[]"
assert flags.is_symlink() and not flags.exists()
assert all(len(backups(p)) == 1 for p in originals)
