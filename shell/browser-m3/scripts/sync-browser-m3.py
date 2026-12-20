#!/usr/bin/env python3
"""Sync Nyxuri Material You palette to Chromium-based browsers.

Generates an unpacked MV3 theme extension under
$XDG_DATA_HOME/nyxuri/chrome-m3-theme/manifest.json and updates any existing
user-writable managed BrowserThemeColor policy files (nyxuri-theme.json).
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import sys
import tempfile
import tomllib

DEFAULT_PALETTE: dict[str, str] = {
    "primary": "#b8c6ed",
    "on_primary": "#21304f",
    "primary_container": "#445273",
    "on_primary_container": "#f2f3ff",
    "secondary": "#c2c6d7",
    "on_secondary": "#2b303d",
    "secondary_container": "#424755",
    "on_secondary_container": "#dbdff1",
    "background": "#131316",
    "on_background": "#e4e2e5",
    "surface": "#131316",
    "on_surface": "#e4e2e5",
    "surface_dim": "#131316",
    "surface_container": "#1f1f22",
    "surface_container_high": "#292a2c",
    "surface_container_highest": "#343437",
    "on_surface_variant": "#c5c6ce",
    "outline": "#8f9098",
    "outline_variant": "#45464e",
}

POLICY_DIRS: tuple[pathlib.Path, ...] = (
    pathlib.Path("/etc/opt/chrome/policies/managed"),
    pathlib.Path("/etc/opt/edge/policies/managed"),
    pathlib.Path("/etc/brave/policies/managed"),
    pathlib.Path("/etc/chromium/policies/managed"),
)


def _xdg_cache_home() -> pathlib.Path:
    orig = os.environ.get("NYXURI_ORIGINAL_CACHE_HOME", "").strip()
    if orig.startswith("/"):
        return pathlib.Path(orig)
    raw = os.environ.get("XDG_CACHE_HOME", "").strip()
    if raw.endswith("/nyxuri-shell"):
        raw = raw[: -len("/nyxuri-shell")]
    if raw.startswith("/"):
        return pathlib.Path(raw)
    return pathlib.Path.home() / ".cache"


def _xdg_data_home() -> pathlib.Path:
    raw = os.environ.get("XDG_DATA_HOME", "").strip()
    return pathlib.Path(raw) if raw.startswith("/") else (pathlib.Path.home() / ".local/share")


def _xdg_state_home() -> pathlib.Path:
    raw = os.environ.get("XDG_STATE_HOME", "").strip()
    return pathlib.Path(raw) if raw.startswith("/") else (pathlib.Path.home() / ".local/state")


def _load_palette() -> dict[str, str]:
    merged = dict(DEFAULT_PALETTE)
    palette_toml = _xdg_cache_home() / "nyxuri/palette.toml"
    if palette_toml.is_file():
        try:
            with palette_toml.open("rb") as f:
                data = tomllib.load(f)
            merged.update({str(k): str(v) for k, v in data.items() if isinstance(v, str)})
            return merged
        except (OSError, tomllib.TOMLDecodeError):
            pass

    gen_home = os.environ.get("NYXURI_SHELL_GENERATED_HOME", "").strip()
    candidates: list[pathlib.Path] = []
    if gen_home.startswith("/"):
        candidates.append(pathlib.Path(gen_home) / "nyxuri/colors.json")
    candidates.extend([
        _xdg_data_home() / "nyxuri/profiles/default/generated/nyxuri/colors.json",
        _xdg_state_home() / "quickshell/user/generated/nyxuri/colors.json",
    ])
    for cand in candidates:
        if cand.is_file():
            try:
                data = json.loads(cand.read_text(encoding="utf-8"))
                if isinstance(data, dict):
                    merged.update({str(k): str(v) for k, v in data.items() if isinstance(v, str)})
                    return merged
            except (OSError, json.JSONDecodeError):
                pass
    return merged


def _hex_to_rgb(hex_str: str, fallback: tuple[int, int, int] = (24, 18, 14)) -> list[int]:
    s = str(hex_str or "").strip().lstrip("#")
    if len(s) == 6:
        try:
            return [int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16)]
        except ValueError:
            pass
    return list(fallback)


def _atomic_write_text(path: pathlib.Path, content: str) -> None:
    if path.is_symlink():
        raise OSError(f"Refusing to overwrite symlink: {path}")
    fd, tmp_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    tmp_path = pathlib.Path(tmp_name)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(content)
        os.chmod(tmp_path, 0o644)
        os.replace(tmp_path, path)
    except BaseException:
        tmp_path.unlink(missing_ok=True)
        raise


def _write_policy_file(policy_file: pathlib.Path, content: str) -> bool:
    if policy_file.is_symlink():
        return False
    pdir = policy_file.parent
    if not pdir.is_dir():
        return False
    if os.access(pdir, os.W_OK):
        try:
            _atomic_write_text(policy_file, content)
            return True
        except OSError:
            return False
    if policy_file.is_file() and os.access(policy_file, os.W_OK):
        try:
            flags = os.O_WRONLY | os.O_TRUNC | getattr(os, "O_NOFOLLOW", 0)
            fd = os.open(str(policy_file), flags)
            with os.fdopen(fd, "w", encoding="utf-8") as f:
                f.write(content)
            return True
        except OSError:
            return False
    return False


def sync_chrome(
    theme_dir: pathlib.Path | None = None,
    policy_dirs: tuple[pathlib.Path, ...] = POLICY_DIRS,
) -> dict[str, object]:
    palette = _load_palette()
    target_dir = theme_dir or (_xdg_data_home() / "nyxuri/chrome-m3-theme")

    bg = _hex_to_rgb(palette.get("background", "#131316"))
    on_bg = _hex_to_rgb(palette.get("on_background", "#e4e2e5"), (228, 226, 229))
    surface = _hex_to_rgb(palette.get("surface", "#131316"))
    on_surface = _hex_to_rgb(palette.get("on_surface", "#e4e2e5"), (228, 226, 229))
    on_surface_var = _hex_to_rgb(palette.get("on_surface_variant", "#c5c6ce"), (197, 198, 206))
    surface_container = _hex_to_rgb(palette.get("surface_container", "#1f1f22"), (31, 31, 34))
    surface_high = _hex_to_rgb(palette.get("surface_container_high", "#292a2c"), (41, 42, 44))
    surface_highest = _hex_to_rgb(palette.get("surface_container_highest", "#343437"), (52, 52, 55))
    surface_dim = _hex_to_rgb(palette.get("surface_dim", "#131316"))
    primary = _hex_to_rgb(palette.get("primary", "#b8c6ed"), (184, 198, 237))

    manifest = {
        "manifest_version": 3,
        "name": "Nyxuri Material You",
        "version": "1.0",
        "description": "Auto-generated Material 3 theme synced from Nyxuri wallpaper palette.",
        "theme": {
            "colors": {
                "frame": surface_container,
                "frame_inactive": surface_dim,
                "frame_incognito": surface_dim,
                "toolbar": surface,
                "tab_text": on_surface,
                "tab_background_text": on_surface_var,
                "bookmark_text": on_surface,
                "ntp_background": bg,
                "ntp_text": on_bg,
                "ntp_link": primary,
                "omnibox_background": surface_high,
                "omnibox_text": on_surface,
                "button_background": surface_highest,
                "toolbar_button_icon": primary,
            }
        },
    }

    target_dir.mkdir(parents=True, exist_ok=True)
    manifest_path = target_dir / "manifest.json"
    _atomic_write_text(
        manifest_path,
        json.dumps(manifest, indent=2, ensure_ascii=False) + "\n",
    )

    primary_hex = palette.get("primary", "#b8c6ed")
    payload = json.dumps({"BrowserThemeColor": primary_hex}, indent=2) + "\n"
    updated_policies: list[str] = []
    for pdir in policy_dirs:
        policy_file = pdir / "nyxuri-theme.json"
        if _write_policy_file(policy_file, payload):
            updated_policies.append(str(policy_file))

    return {
        "manifest": str(manifest_path),
        "updatedPolicies": updated_policies,
    }


def status(policy_dirs: tuple[pathlib.Path, ...] = POLICY_DIRS) -> dict[str, object]:
    authorized = any(
        (d / "nyxuri-theme.json").is_file()
        and not (d / "nyxuri-theme.json").is_symlink()
        and os.access(d / "nyxuri-theme.json", os.W_OK)
        for d in policy_dirs
    )
    return {
        "policyAuthorized": authorized,
        "chromeExtDir": str(_xdg_data_home() / "nyxuri/chrome-m3-theme"),
    }


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Sync Nyxuri Material You palette to Chromium browsers"
    )
    parser.add_argument("action", choices=("sync-chrome", "status"))
    args = parser.parse_args(argv)

    res = sync_chrome() if args.action == "sync-chrome" else status()
    print(json.dumps(res, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
