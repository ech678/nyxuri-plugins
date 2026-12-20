<div align="right">
<a href="README.md">English</a> | <strong>简体中文</strong>
</div>

# nyxuri-plugins

[Nyxuri](https://github.com/ech678/Nyxuri) 与 Nyxuri Shell 的官方社区插件合集与索引仓库。

- 配置插件放在 `plugins/<id>/`，Shell UI 插件放在 `shell/<id>/`。
- 独立仓库维护的插件（例如 [orbit-translate](https://github.com/WALKERKILLER/orbit-translate)）只在 [`registry.toml`](registry.toml) 中登记，不必迁入本仓。
- `nyxuri add` 默认不自动启用插件，也不会执行包内代码；加 `--enable` 或后续执行 `nyxuri on <id>` 才会真正部署或挂载。

## 插件目录

| ID | 类型 | 简介 | 安装命令 | 作者 / 来源 |
| --- | --- | --- | --- | --- |
| `nvim` | `config` (`~/.config/nvim`) | Neovim 配置（LazyVim + 中文化提示与快捷键说明） | `nyxuri add https://github.com/ech678/nyxuri-plugins#plugins/nvim --enable` | [ruijieking](https://github.com/ruijieking)（源自 [Nyxuri#211](https://github.com/ech678/Nyxuri/pull/211)） |
| `desktopwidgets` | `surface:desktop` | 模块化桌面小组件（时钟、天气、待办、便签、媒体、频谱、编辑器） | `nyxuri add https://github.com/ech678/nyxuri-plugins#shell/desktopwidgets --enable` | [ech678](https://github.com/ech678) |
| `browser-m3` | `service` | 将壁纸取色同步到 Chromium 系浏览器（MV3 主题扩展 + 二次确认后的 `pkexec` 策略色；Firefox 同步已内置于 Nyxuri） | `nyxuri add https://github.com/ech678/nyxuri-plugins#shell/browser-m3 --enable` | [StarWhiteIsBusy](https://github.com/StarWhiteIsBusy)（源自 [Nyxuri#209](https://github.com/ech678/Nyxuri/pull/209)） |
| `orbit-translate` | `config`（独立仓） | Niri / Wayland 轻量级一次性划词翻译浮窗 | `nyxuri add https://github.com/WALKERKILLER/orbit-translate --enable` | [WALKERKILLER](https://github.com/WALKERKILLER) |

> 本仓合集插件也支持 `--path` 参数：`nyxuri add https://github.com/ech678/nyxuri-plugins --path plugins/nvim --enable`。

## 常用命令

```bash
nyxuri add <git-url[#subpath]> [--enable]   # 安装（默认停用）
nyxuri on <id> / nyxuri off <id>            # 启用 / 停用
nyxuri update <id>                          # 预览 diff 并 fast-forward 更新
nyxuri remove <id>                          # 停用并精确撤回
```

## 插件文档（主库）

写插件或查契约请直接看主库文档：

- [插件模型与生命周期（plugin-model.md）](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/plugin-model.md) — 空间隔离、状态机、生命周期动词与第三方安装边界
- [Manifest Schema 规范（manifest-schema.md）](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/manifest-schema.md) — `manifest.toml` 字段、`target`（单文件/目录）、`payload` 白名单与 `#subpath` 规则
- [文件保留协议（file-preservation.md）](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/file-preservation.md) — `__custom__` 与 `preserve` 跨更新保留机制
- [形态轴规范（forms.md）](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/forms.md) — 整型形态与槽位切换（`nyxuri use`）
- [Shell 微内核与插槽契约（runtime-contracts.md）](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/shell/runtime-contracts.md) — 五大几何插槽、三方默认 off、通用意图派发与插件独立 `i18n/<lang>.toml`
- [Shell 装载与单例规则（loader-form.md）](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/shell/loader-form.md) — `file://` URL 装载形态与 `qmldir` 单例登记
- [独立仓库外迁范例（orbit-translate.md）](https://github.com/ech678/Nyxuri/blob/main/llms-wiki/shell/orbit-translate.md) — 外部工具如何与 Nyxuri 解耦接线
- [Nyxuri 用户 Wiki（Home-zh）](https://github.com/ech678/Nyxuri/wiki/Home-zh)

## 贡献与提交

1. **中小配置 / Shell 插件**：直接提 PR 放进 `plugins/<id>/` 或 `shell/<id>/`，并在 [`registry.toml`](registry.toml) 登记一条记录。
2. **大型或独立维护的工具**：保持独立 Git 仓库（根目录放 `manifest.toml`，建议声明 `payload` 白名单隔离文档与测试），只提 PR 在 [`registry.toml`](registry.toml) 添加一条 `external = true` 记录。
3. **提 PR 前本地校验**：

```bash
python3 scripts/validate.py
```

校验脚本使用纯 Python 3.11+ 标准库，会检查 `manifest.toml`、`registry.toml`、无符号链接、无保留前缀、无三方 hook、UI 入口与 `qmldir` 单例一致性、零越界相对路径 import 以及 `i18n/*.toml` 语法。

## 许可证

仓库骨架与主库迁出资产采用 [GPL-3.0](LICENSE)；各插件如有独立许可证声明（如 `plugins/nvim/LICENSE`），以其目录内说明为准。
