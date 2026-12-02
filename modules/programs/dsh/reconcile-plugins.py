import json
import os
import pathlib
import subprocess
import tempfile

names = json.loads(os.environ["DSH_PLUGIN_NAMES"])
root = pathlib.Path(os.environ.get("DSH_HOME") or pathlib.Path.home() / ".dsh")
profile = root / "profiles" / "web"
manifest_path = profile / "package.json"
deps = {}
if manifest_path.exists():
    deps = json.loads(manifest_path.read_text()).get("dependencies") or {}
wanted = set(names)
add, remove = [], []
for key, spec in deps.items():
    if not isinstance(spec, str):
        spec = ""
    if key not in wanted and spec not in wanted:
        remove.append(key)
for name in names:
    spec = deps.get(name, "")
    if not isinstance(spec, str):
        spec = ""
    # pnpm saves `github:owner/repo` under the package name, not the spec.
    if spec == "" and any(
        isinstance(value, str) and value == name for value in deps.values()
    ):
        continue
    if spec.startswith("link:") or spec.startswith("file:"):
        if name not in remove:
            remove.append(name)
        add.append(name)
    elif spec == "":
        add.append(name)
dsh = os.environ["DSH"]
if remove:
    subprocess.check_call([dsh, "plugin", "--profile", "web", "remove", *remove])
if add:
    # DSH creates a patch on the first plugin command.
    patch = profile / "cordis.patch.yml"
    if not os.path.lexists(manifest_path) and not os.path.lexists(patch):
        profile.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile(
            mode="w", dir=profile, encoding="utf-8"
        ) as pending:
            pending.write(
                "- id: agent-preset-registry\n"
                "  config:\n"
                "    default: standard\n"
                "    selectedDefault: cordis\n"
            )
            qq_plugin = "@sputnikzaychik/dsh-qq-bot"
            if qq_plugin in add:
                pending.write(
                    f"- id: dsh-qq-bot\n  name: '{qq_plugin}'\n  disabled: true\n"
                )
            pending.flush()
            try:
                os.link(pending.name, patch)
            except FileExistsError:
                pass
    subprocess.check_call([dsh, "plugin", "--profile", "web", "add", *add])
