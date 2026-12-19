#!/usr/bin/env python3
"""Validate nyxuri-plugins collection structure, manifests, and registry."""

from __future__ import annotations

import re
import sys
import tomllib
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESERVED_PREFIXES = ("shell.", "nyxuri.")
VALID_KINDS = frozenset({
    "config",
    "edge",
    "overlay",
    "drawer",
    "surface:desktop",
    "popup:notification",
    "service",
})
ID_RE = re.compile(r"^[a-zA-Z0-9][a-zA-Z0-9.:-]*$")
SINGLETON_RE = re.compile(r"^\s*pragma\s+Singleton\b", re.MULTILINE)
IMPORT_RE = re.compile(r'^\s*import\s+["\']([^"\']+)["\']', re.MULTILINE)


def _check_no_symlinks(plugin_dir: Path, errors: list[str]) -> None:
    for path in sorted(plugin_dir.rglob("*")):
        if path.is_symlink():
            errors.append(f"{path.relative_to(ROOT)}: symlink is forbidden in third-party plugins")


def _check_rel_path(rel: str, plugin_dir: Path, label: str, errors: list[str]) -> Path | None:
    if not isinstance(rel, str) or not rel or rel.startswith("/"):
        errors.append(f"{plugin_dir.relative_to(ROOT)}: unsafe {label} path {rel!r}")
        return None
    parts = rel.replace("\\", "/").split("/")
    if any(not p or p in (".", "..") for p in parts):
        errors.append(f"{plugin_dir.relative_to(ROOT)}: unsafe {label} path {rel!r}")
        return None
    target = plugin_dir.joinpath(*parts)
    if not target.is_file():
        errors.append(f"{plugin_dir.relative_to(ROOT)}: missing {label} file '{rel}'")
        return None
    return target


def _check_qmldir_singletons(plugin_dir: Path, errors: list[str]) -> None:
    singleton_files: set[str] = set()
    for qml in sorted(plugin_dir.glob("*.qml")):
        text = qml.read_text(encoding="utf-8", errors="ignore")
        if SINGLETON_RE.search(text):
            singleton_files.add(qml.name)
    qmldir = plugin_dir / "qmldir"
    registered: set[str] = set()
    if qmldir.is_file():
        for line in qmldir.read_text(encoding="utf-8").splitlines():
            s = line.strip()
            if not s or s.startswith("#"):
                continue
            parts = s.split()
            if len(parts) == 4 and parts[0] == "singleton":
                registered.add(parts[3])
            else:
                errors.append(f"{qmldir.relative_to(ROOT)}: only singleton lines allowed, got {s!r}")
    for name in sorted(singleton_files - registered):
        errors.append(f"{plugin_dir.relative_to(ROOT)}: singleton '{name}' missing from qmldir")
    for name in sorted(registered - singleton_files):
        errors.append(f"{plugin_dir.relative_to(ROOT)}: qmldir entry '{name}' is not a pragma Singleton")


def _check_no_escaping_imports(plugin_dir: Path, errors: list[str]) -> None:
    resolved_root = plugin_dir.resolve()
    for qml in sorted(plugin_dir.rglob("*.qml")):
        text = qml.read_text(encoding="utf-8", errors="ignore")
        for match in IMPORT_RE.finditer(text):
            imp = match.group(1)
            target = (qml.parent / imp).resolve()
            try:
                target.relative_to(resolved_root)
            except ValueError:
                errors.append(f"{qml.relative_to(ROOT)}: relative import escapes plugin dir: {imp!r}")


def _check_i18n(plugin_dir: Path, errors: list[str]) -> None:
    i18n_dir = plugin_dir / "i18n"
    if not i18n_dir.is_dir():
        return
    for toml_path in sorted(i18n_dir.glob("*.toml")):
        try:
            with open(toml_path, "rb") as f:
                tomllib.load(f)
        except tomllib.TOMLDecodeError as exc:
            errors.append(f"{toml_path.relative_to(ROOT)}: invalid TOML: {exc}")


def _validate_plugin_dir(plugin_dir: Path, errors: list[str]) -> dict | None:
    rel = plugin_dir.relative_to(ROOT)
    mpath = plugin_dir / "manifest.toml"
    if not mpath.is_file():
        errors.append(f"{rel}: missing manifest.toml")
        return None
    try:
        with open(mpath, "rb") as f:
            data = tomllib.load(f)
    except tomllib.TOMLDecodeError as exc:
        errors.append(f"{rel}: invalid manifest.toml: {exc}")
        return None

    if data.get("schemaVersion") != 1:
        errors.append(f"{rel}: schemaVersion must be 1")
    pid = data.get("id")
    if not isinstance(pid, str) or not ID_RE.fullmatch(pid):
        errors.append(f"{rel}: invalid id {pid!r}")
    elif pid != plugin_dir.name:
        errors.append(f"{rel}: manifest id '{pid}' must match directory name '{plugin_dir.name}'")
    elif pid.startswith(RESERVED_PREFIXES):
        errors.append(f"{rel}: id '{pid}' uses reserved prefix")

    kinds = data.get("kinds")
    if not isinstance(kinds, list) or not kinds or not all(k in VALID_KINDS for k in kinds):
        errors.append(f"{rel}: invalid kinds {kinds!r}")
        kinds = []

    if data.get("post_install") or data.get("post_remove"):
        errors.append(f"{rel}: third-party plugins must not declare post_install / post_remove hooks")

    _check_no_symlinks(plugin_dir, errors)

    ui_kinds = [k for k in kinds if k != "config"]
    entry_points = data.get("entryPoints") or {}
    if ui_kinds:
        if not isinstance(entry_points, dict) or set(entry_points) != set(ui_kinds):
            errors.append(f"{rel}: entryPoints must exactly match ui kinds {sorted(ui_kinds)}")
        else:
            for k, v in entry_points.items():
                _check_rel_path(v, plugin_dir, f"entryPoints.{k}", errors)
        _check_qmldir_singletons(plugin_dir, errors)
        _check_no_escaping_imports(plugin_dir, errors)
        _check_i18n(plugin_dir, errors)

    for entry in data.get("settings") or []:
        if isinstance(entry, dict) and "source" in entry:
            _check_rel_path(entry["source"], plugin_dir, f"settings[{entry.get('id', '?')}].source", errors)

    return data


def _validate_registry(seen_local: set[str], errors: list[str]) -> None:
    rpath = ROOT / "registry.toml"
    if not rpath.is_file():
        errors.append("registry.toml: missing")
        return
    try:
        with open(rpath, "rb") as f:
            data = tomllib.load(f)
    except tomllib.TOMLDecodeError as exc:
        errors.append(f"registry.toml: invalid TOML: {exc}")
        return
    if data.get("schemaVersion") != 1:
        errors.append("registry.toml: schemaVersion must be 1")
    plugins = data.get("plugins")
    if not isinstance(plugins, list) or not plugins:
        errors.append("registry.toml: plugins must be a non-empty array of tables")
        return
    seen_ids: set[str] = set()
    for entry in plugins:
        if not isinstance(entry, dict):
            errors.append("registry.toml: each [[plugins]] entry must be a table")
            continue
        pid = entry.get("id")
        if not isinstance(pid, str) or not ID_RE.fullmatch(pid):
            errors.append(f"registry.toml: invalid id {pid!r}")
            continue
        if pid in seen_ids:
            errors.append(f"registry.toml: duplicate id '{pid}'")
        seen_ids.add(pid)
        source = entry.get("source", "")
        if not isinstance(source, str) or not source.startswith("https://"):
            errors.append(f"registry.toml: '{pid}' source must be an https:// URL")
            continue
        if not entry.get("external"):
            if "#" not in source:
                errors.append(f"registry.toml: in-repo plugin '{pid}' must use '#<subpath>'")
            else:
                sub = source.rsplit("#", 1)[1].strip("/")
                if not (ROOT / sub).is_dir():
                    errors.append(f"registry.toml: '{pid}' subpath '{sub}' does not exist")
                elif not ((ROOT / sub) / "manifest.toml").is_file():
                    errors.append(f"registry.toml: '{pid}' subpath '{sub}' lacks manifest.toml")
        elif pid in seen_local:
            errors.append(f"registry.toml: '{pid}' marked external but exists locally")


def main() -> int:
    errors: list[str] = []
    seen_local: set[str] = set()
    count = 0
    for bucket in ("plugins", "shell"):
        base = ROOT / bucket
        if not base.is_dir():
            continue
        for child in sorted(base.iterdir()):
            if child.name.startswith(".") or child.name == "__pycache__":
                continue
            if not child.is_dir():
                errors.append(f"{child.relative_to(ROOT)}: unexpected file in {bucket}/")
                continue
            count += 1
            seen_local.add(child.name)
            _validate_plugin_dir(child, errors)

    _validate_registry(seen_local, errors)
    if errors:
        for err in errors:
            print(f"ERROR: {err}", file=sys.stderr)
        return 1
    print(f"OK: validated {count} local plugin(s) and registry.toml")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
