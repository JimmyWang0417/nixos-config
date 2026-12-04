{
  lib,
  pkgs,
  inputs,
  ...
}:
let
  autostartDesktop = name: text: "${pkgs.writeTextDir name text}/${name}";
  dataDir = ".local/share/io.github.clash-verge-rev.clash-verge-rev";
  yamlPython = pkgs.python3.withPackages (pythonPackages: [ pythonPackages.ruamel-yaml ]);
  directRules = [ "DOMAIN-SUFFIX,qoj.ac" ];
in
{
  home.activation.clashVergeGlobalConfig =
    lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "privateAppConfigs" ]
      ''
        run ${yamlPython}/bin/python3 - "$HOME/${dataDir}" \
          ${lib.escapeShellArg (builtins.toJSON (lib.unique directRules))} <<'PY'
        import json
        import os
        import sys
        from pathlib import Path
        from stat import S_IMODE
        from tempfile import NamedTemporaryFile

        from ruamel.yaml import YAML

        root = Path(sys.argv[1])
        directory = root / "profiles"
        index = root / "profiles.yaml"
        # Leave the restore guards alone until Clash has initialized its profiles.
        if not directory.is_dir() or not index.is_file():
            sys.exit(0)

        yaml = YAML()
        yaml.preserve_quotes = True
        yaml.indent(mapping=2, sequence=4, offset=2)

        def read_config(path):
            try:
                with path.open(encoding="utf-8") as file:
                    config = yaml.load(file)
            except FileNotFoundError:
                return {}
            return {} if config is None else config

        def field(config, name):
            return next((key for key in config if isinstance(key, str) and key.lower() == name), name)

        items = {item["uid"]: item for item in read_config(index).get("items") or []}

        def profile_file(uid):
            filename = items.get(uid, {}).get("file")
            if filename and Path(filename).name == filename:
                return (directory / filename).resolve()
            return None

        merge_path = profile_file("Merge") or directory / "Merge.yaml"
        merge = read_config(merge_path)
        provider_name = "global-direct"
        providers = merge.setdefault(field(merge, "rule-providers"), {})
        provider = providers.setdefault(provider_name, {"type": "inline", "behavior": "classical"})
        if (provider.get("type"), provider.get("behavior")) != ("inline", "classical"):
            sys.exit("Clash Verge: global-direct must be an inline classical rule provider")
        payload = provider.setdefault("payload", [])
        missing = [rule for rule in json.loads(sys.argv[2]) if rule not in payload]
        for rule in reversed(missing):
            payload.insert(0, rule)
        updates = {merge_path: merge} if missing else {}

        reference = f"RULE-SET,{provider_name},DIRECT"

        def prepend_reference(path, config, key):
            entries = config[key]
            if entries[:1] == [reference]:
                return
            if reference in entries:
                entries.remove(reference)
            entries.insert(0, reference)
            updates[path] = config

        global_rules = field(merge, "rules")
        if global_rules in merge:
            prepend_reference(merge_path, merge, global_rules)

        for item in items.values():
            if item.get("type") not in ("local", "remote"):
                continue
            option = item.get("option") or {}
            local_path = profile_file(option.get("merge"))
            local_merge = read_config(local_path) if local_path else {}
            local_rules = field(local_merge, "rules")
            # A profile's Merge runs after its prepend rules and can replace them.
            if local_rules in local_merge:
                prepend_reference(local_path, local_merge, local_rules)
            elif global_rules not in merge:
                rules_path = profile_file(option.get("rules"))
                if rules_path:
                    sequence = read_config(rules_path)
                    for key in ("prepend", "append", "delete"):
                        sequence.setdefault(key, [])
                    prepend_reference(rules_path, sequence, "prepend")

        # Publish the provider before any files that reference it.
        for path, config in updates.items():
            mode = S_IMODE(path.stat().st_mode) if path.exists() else 0o600
            with NamedTemporaryFile(
                mode="w", encoding="utf-8", dir=path.parent, delete=False
            ) as file:
                temporary = Path(file.name)
                try:
                    yaml.dump(config, file)
                    file.flush()
                    os.fchmod(file.fileno(), mode)
                    os.replace(temporary, path)
                finally:
                    temporary.unlink(missing_ok=True)
        PY
      '';

  # Clash Verge Rev 2.5.10 (src-tauri/src/core/updater.rs) and 2.4.7
  # (src/hooks/use-update.ts) both read verge.yaml auto_check_update.
  # false skips the startup install dialog, the update splash, and the
  # silent updater. The NixOS module has no switch for this. Only this
  # key is rewritten; TUN, ports, and the rest of the file stay as they are.
  home.activation.clashVergeNoUpdateCheck =
    lib.hm.dag.entryAfter [ "writeBoundary" "privateAppConfigs" ]
      ''
        verge="$HOME/${dataDir}/verge.yaml"
        run ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "$verge")"
        run ${pkgs.python3}/bin/python3 - "$verge" <<'PY'
        import pathlib, sys
        path = pathlib.Path(sys.argv[1])
        text = path.read_text() if path.exists() else ""
        lines = text.splitlines()
        found = False
        out = []
        for line in lines:
            if line.startswith("auto_check_update:"):
                out.append("auto_check_update: false")
                found = True
            else:
                out.append(line)
        if not found:
            out.append("auto_check_update: false")
        new = "\n".join(out)
        if text.endswith("\n") or text == "":
            new += "\n"
        if not path.exists() or new != text:
            path.write_text(new)
        PY
      '';

  xdg.autostart.enable = true;
  xdg.autostart.entries = [
    (autostartDesktop "clash-verge.desktop" ''
      [Desktop Entry]
      Type=Application
      Version=1.0
      Name=Clash Verge
      Comment=Clash Verge Rev
      Exec=${lib.getExe pkgs.clash-verge-rev}
      StartupNotify=false
      Terminal=false
      X-GNOME-Autostart-enabled=true
    '')
  ];
}
