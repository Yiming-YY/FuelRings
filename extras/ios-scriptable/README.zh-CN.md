[English](README.md) | [简体中文](README.zh-CN.md) | [日本語](README.ja.md)

# 在 iPhone 上查看 FuelRings 额度

[Mac 端 FuelRings](../../README.zh-CN.md) 负责获取额度，[Scriptable](https://scriptable.app) 在 iPhone 上读取 iCloud Drive 里的快照。手机无需登录任何 AI 账号。小组件同步和 Bark 推送可分别开启，默认都关闭。

## 已经在用？先更新脚本

升级 Mac 应用不会自动更新手机脚本。先备份原脚本，再打开 Scriptable 中原来的 `FuelRings`，用新版 [FuelRings.js](./FuelRings.js) 替换正文。保留脚本名称、顶部的 Scriptable 图标注释和桌面组件参数。保存后运行一次中号预览。手机主题单独保存，无需重新设置。

## 首次设置

1. Mac 和 iPhone 用同一个 Apple 账号开启 iCloud Drive。在 iPhone 上安装并打开一次 Scriptable，让它创建文件夹。
2. 在 Mac 打开 **FuelRings → 设置 → 数据源与本地配置**，开启 **iCloud 同步（iOS 小组件）**。关闭演示模式，手动刷新一次。
3. 在 Scriptable 新建名为 `FuelRings` 的脚本，粘贴 [FuelRings.js](./FuelRings.js) 的内容并保存。也可以在 Mac 上把这个文件复制到 `iCloud Drive/Scriptable/`。
4. 在 iPhone「文件」里查看 iCloud Drive。如果看到 `Scriptable/fuelrings_snapshot.json`，脚本可以直接读取。如果看到的是 `FuelRings/snapshot.json`，到 **Scriptable → Settings → File Bookmarks** 选择这个文件或它所在的文件夹，将书签命名为 `FuelRings`。
5. 在 Scriptable 运行 `FuelRings`，选中号预览，核对额度和 Mac 是否一致。
6. 在主屏幕添加小号或中号 Scriptable 小组件。长按组件，选择「编辑小组件」，将脚本设为 `FuelRings`。

## 选择厂商和背景

小号组件的 **Parameter** 留空时显示第一家已启用的厂商。填 `claude`、`gemini` 或 `codex` 可以指定一家。想滑动切换，可以分别设置多个小号组件，再拖到一起叠放。中号最多展示三家，忽略厂商参数。

直接在 Scriptable 里运行脚本，可以设置手机专用背景。单个组件的颜色参数优先级更高，例如 `gemini, slate` 或 `codex, #2B4560`。两种尺寸都支持 `mac` 跟随 Mac、`auto` 自动切换深浅色、`light` 和 `dark` 固定背景，以及 `slate`、`plum`、`violet`、`teal`、`amber`、`gray` 和十六进制颜色。

## 怎么读这些提示

| 显示 | 含义 |
| --- | --- |
| 橙色「截至」、昨天或日期 | 正在显示缓存或较早的读数。超过 30 分钟后，顶部会用橙色提示。某一家的数据更旧时，会单独标明时间。 |
| 待同步 | 该窗口暂时没有可靠读数。旧值保留到记录的重置时间，重置时间未知时最多保留 24 小时。到期后下次显示时等待 Mac 的新读数。 |
| 周限已尽 | 即使 5 小时额度显示还有 100%，本周也用不了。到了重置时间，组件不会自行推算成满额。 |

## 手机没数据或一直显示旧额度

「未找到 FuelRings 数据」或 **FuelRings Snapshot Missing** 表示脚本没读到可用的快照或本地缓存。按下面的顺序排查。

1. **先看 Mac。** 保持联网、唤醒并运行 FuelRings。关闭演示模式，手动刷新。在 iPhone「文件」检查快照的修改时间。如果找不到文件，检查第 4 步的路径与书签。如果文件较旧，点开它请求下载。
2. **再看 Scriptable。** 运行脚本并点击预览，脚本会重新读取文件，按 Mac 记录的时间选最新的有效快照。文件缺失或过旧时会重试一次。
3. **预览已更新，桌面还没变。** 这时手机已拿到数据。脚本通常请求 5 分钟后刷新，临近重置或读数即将变旧时会提前请求。[实际刷新时间由 iOS 决定](https://developer.apple.com/documentation/widgetkit/keeping-a-widget-up-to-date/)，点预览不能保证桌面立即刷新。

## 隐私与清理

[Mac 导出的快照](../../Sources/FuelRingsCore/ICloudMirrorStore.swift) 包含已启用的厂商、额度窗口、百分比、时间、状态文案、语言和外观，不含登录凭证、账号标识或 Bark 地址。关闭同步后，Mac 停止写入。Scriptable 会在手机本地的 `fuelrings_last_readings.json` 中保存上次读数，避免一家获取失败或 iCloud 暂时不可用时整张卡片变空。

手机无法区分同一家厂商的不同账号。切换账号前建议先关同步，删除 iCloud Drive 中的额度快照和手机上 Scriptable 本地文档里的 `fuelrings_last_readings.json`。只有想重置手机主题时，才需要删除 `fuelrings_ios_theme.json`。

## 可选的 Bark 提醒

在 Mac 打开 **设置 → 额度提醒 → 手机推送 (Bark)**，填写 HTTPS 地址，发送测试后按需开启低额度或恢复提醒。[推送模块](../../Sources/FuelRingsCore/BarkPushNotifier.swift) 会把提醒标题、正文和分组发送到指定地址。地址保存在 Mac 钥匙串中，请勿贴到截图或 GitHub Issues。若要删除地址，请在卸载前到设置里清空。
