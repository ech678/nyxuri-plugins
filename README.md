<div align="right">
<strong>English</strong> | <a href="README.zh-CN.md">简体中文</a>
</div>

# nyxuri-plugins

Official community plugin collection and registry for [Nyxuri](https://github.com/ech678/Nyxuri) and Nyxuri Shell.

- Config plugins live in `plugins/<id>/`; Shell UI plugins live in `shell/<id>/`.
- Independently maintained plugins (such as [orbit-translate](https://github.com/WALKERKILLER/orbit-translate)) stay in their own repositories and are indexed in [`registry.toml`](registry.toml).
- `nyxuri add` leaves plugins disabled by default and never executes plugin code during install. Pass `--enable` or run `nyxuri on <id>` when you are ready to deploy or mount.

## Plugin Catalog

| ID | Kind | Summary | Install | Author / Origin |
| --- | --- | --- | --- | --- |
| `nvim` | `config` (`~/.config/nvim`) | Neovim config (LazyVim distribution with Chinese UI hints) | `nyxuri add https://github.com/ech678/nyxuri-plugins#plugins/nvim --enable` | [ruijieking](https://github.com/ruijieking) (from [Nyxuri#211](https://github.com/ech678/Nyxuri/pull/211)) |
| `desktopwidgets` | `surface:desktop` | Modular desktop widgets (clock, weather, todo, notes, media, visualizer, editor) | `nyxuri add https://github.com/ech678/nyxuri-plugins#shell/desktopwidgets --enable` | [ech678](https://github.com/ech678) |
| `browser-m3` | `service` | Sync Material You palette to Chromium browsers (MV3 theme extension + opt-in `pkexec` policy color after confirmation; Firefox is built into Nyxuri) | `nyxuri add https://github.com/ech678/nyxuri-plugins#shell/browser-m3 --enable` | [StarWhiteIsBusy](https://github.com/StarWhiteIsBusy) (from [Nyxuri#209](https://github.com/ech678/Nyxuri/pull/209)) |
| `orbit-translate` | `config` (external repo) | One-shot selection translator for Niri / Wayland | `nyxuri add https://github.com/WALKERKILLER/orbit-translate --enable` | [WALKERKILLER](https://github.com/WALKERKILLER) |

> In-repo plugins also accept `--path`: `nyxuri add https://github.com/ech678/nyxuri-plugins --path plugins/nvim --enable`.

## Common Commands

```bash
nyxuri add <git-url[#subpath]> [--enable]   # Install (disabled by default)
nyxuri on <id> / nyxuri off <id>            # Enable / disable
nyxuri update <id>                          # Preview diff and fast-forward update
nyxuri remove <id>                          # Disable and withdraw cleanly
```

## Plugin Documentation

Authoring specs and architecture contracts live in the main Nyxuri repository:

- [Plugin Model & Lifecycle (`plugin-model.md`)](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/plugin-model.md) — physical isolation, state machine, verbs, and third-party boundaries
- [Manifest Schema (`manifest-schema.md`)](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/manifest-schema.md) — `manifest.toml` keys, single-file/directory `target`, `payload` whitelist, and `#subpath`
- [File Preservation (`file-preservation.md`)](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/file-preservation.md) — `__custom__` and `preserve` rules across updates
- [Forms Axis (`forms.md`)](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/forms.md) — whole-config and slot switching via `nyxuri use`
- [Shell Microkernel Contracts (`runtime-contracts.md`)](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/shell/runtime-contracts.md) — slots, third-party default-off projection, generic intent dispatch, and per-plugin `i18n/<lang>.toml`
- [Shell Loader & Singletons (`loader-form.md`)](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/shell/loader-form.md) — `file://` URL loading and `qmldir` singleton registration
- [External Tool Example (`orbit-translate.md`)](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/shell/orbit-translate.md) — how an external repo integrates with Nyxuri
- [Nyxuri User Wiki (`Home`)](https://github.com/ech678/Nyxuri/wiki/Home)

## Contributing

1. **Small/medium config or Shell plugins**: open a PR adding `plugins/<id>/` or `shell/<id>/` and an entry in [`registry.toml`](registry.toml).
2. **Standalone tools**: keep your own repo with a root `manifest.toml` (add `payload` to exclude docs/tests from deployment) and open a PR adding an `external = true` entry to [`registry.toml`](registry.toml).
3. **Validate locally before opening a PR**:

```bash
python3 scripts/validate.py
```

The validator uses Python 3.11+ stdlib only and checks `manifest.toml`, `registry.toml`, symlink bans, reserved prefixes, hook bans, UI entry points, `qmldir` singleton parity, escaping relative imports, and `i18n/*.toml` syntax.

## License

The collection skeleton and assets extracted from Nyxuri are licensed under [GPL-3.0](LICENSE). Individual plugins with their own license file (e.g. `plugins/nvim/LICENSE`) remain governed by that license.
