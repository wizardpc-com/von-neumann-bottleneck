# Mac 输入复查 · 终端与旅程地图

Godot 4.7.1 stable，Apple M2。原生渲染窗口，事件来自 [input.gd](input.gd) 的固定测试数据。窗口处于后台，未接入系统键盘、剪贴板或输入法，未修改系统设置。每次使用新的隔离目录，语言通过项目本地化接口切换。开启减少动效以消除转场时间差异。

## 可重复结果

以下记录在 `.godot/verification/20261219T215205Z-cac77d5f/`。逻辑画布均为 1600×900。

| 窗口与缩放 | 探针范围 | 结果 |
| --- | --- | --- |
| 2560×1440，1.6 倍 | 中英文键鼠、逐字输入、地图手势 | `scripts-av_input-c54f10.log`，32/32 |
| 1280×720，0.8 倍 | 加入根视口整段提交 | `scripts-av_input-fa5e2d.log`，34/36 |

1. 点击实际终端屏幕投影中心，Esc 回房，Enter 再唤醒，Tab 让焦点在终端内继续移动。点击「手册」，搜索框获取焦点，逐字符发送 `a缓存`，退格仅删除「存」。Esc 关闭手册并保留终端。
2. 在终端点击旅程地图。发送捏合手势，验证倍率改变且指针下的世界坐标偏移小于 0.1。双轴平移 `(1.25, -0.75)` 按每单位 18 个逻辑像素产生位移，滚轮改变缩放。点击地图搜索，重复逐字符与退格检查。
3. 初版追加整段文本时以为 `push_text_input` 会在现有文本后追加，导致两种语言各两处失败，详见 `scripts-av_input-5018aa.log`。复测发现根地图搜索收到的是整段替换，现分别记录是否到达和是否替换。仍有下述两个失败。

## Win 复核项 · 手册的整段文本路由

在 `src/ui/terminology_handbook.gd` 的 `open_handbook()` 给 `search_edit` 聚焦后，`src/ui/prototype_hub.gd` 挂载的手册位于 `src/lab/lab_terminal_pages.gd` 的 `TerminalViewport`。在中文及英文界面均可复现。

- 对已有 `a缓` 的手册输入框，执行 `root.push_text_input("总线")` 后焦点仍在，内容没有收到「总线」。直接由 `field.get_viewport().push_text_input("总线")` 提交，则更新为「总线」。同样的根提交能替换地图搜索框，后者在根视口。
- 影响限于已复现的整段文本路由。物理键盘、中文输入法预编辑、候选窗定位、候选确认、触控板灵敏度和惯性均待验。逐字事件全部通过。
- 请在未锁屏的 Mac 与 Windows 上，用系统输入法在两处相同地输入并确认词组，再对照 Esc 取消组词与关闭页面的先后。若原生提交确实走根视口路径，检查终端子视口焦点移交和整段文本转发，限定到当前可见页面内已聚焦的输入控件。避免把整段替换当作插入，也勿在系统已交付字符时重复转发。

## 复现

使用 `scripts/verify-project.py` 创建且已核实 `VonNeumannBottleneckChecks/` 路径的隔离副本。每次给副本分配独立的 QA 数据目录。以下命令运行 1280×720 检查，有两处已知失败时会返回 1。去掉窗口与捕获尺寸参数可复查本机默认缩放。

```sh
cp docs/verification/20261220-mac-av/platform/input.gd "$QA/scripts/av_input.gd"
"$GODOT" --path "$QA" --windowed --resolution 1280x720 \
  --script res://scripts/av_input.gd -- --capture-size=1280x720
```
