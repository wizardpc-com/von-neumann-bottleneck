# 序章 GUI 回放中断复核

**正式中文验收失败，基线可复现。** Godot 4.7.1 stable，Apple M2，Compatibility，隔离 Game 新档。测试以键鼠事件从实验室进入统一地图，随后在 `tests/test_recovery_game_input.gd:807–809` 切到经典教程模式。这里覆盖真实视口派发和封装解锁，不能代替真人操作、新引导全程或导出包验证。

## 原始复现

在仓库根目录执行下列命令，使用新验证副本，不要加 `--interaction-only`，否则在进入半加器前就结束。

```sh
python3 scripts/verify-project.py --godot "$GODOT" --suite test_recovery_game_input --gui --locale zh_CN
```

原记录 `.godot/verification/20261219T230454Z-2e7166b8/game_gui_zh_CN.txt` 在第 646 行向空值调用 `find_child`。验证器检测到脚本错误，停止子进程并记为 −2。另从基线副本 `20261219T212605Z-85e7e11a` 单独复制、分配新档、使用原测试和相同 GUI 参数，`.godot/journey-mac/gui-base-zh_CN-orig-5e6b09c/run.txt` 出现相同调用栈。两次最后一张都是 RAM 封装，各有同名的 45 张截图，其中 39 张逐字节相同。两版测试脚本和硬件工作台脚本均未变。

## 触发原因与 Win 侧建议

1. 从地图完成半加器、全加器、ALU、锁存器、寄存器和 RAM，返回地图进 CPU。`tests/test_recovery_game_input.gd:638–648` 假定每个关卡都会自动创建任务说明，并立即查找第一页的 `SignalGuide`。
2. `src/hardware_foundations/hardware_foundations.gd:7789–7806` 对 CPU 特别处理，先展示电路并收起工具，不自动创建说明。该行为在 `tests/test_hardware_workspace_entry.gd:22–27,47–48` 有明确断言。全量 `20261219T221207Z-cb746d61/test_hardware_workspace_entry.txt` 的 69 项通过。
3. 点击顶部任务摘要，经 `hardware_foundations.gd:1328,2062–2064,2191–2192` 调用 `_begin_mission_briefing`，在第 1797、1859–1860 行创建面板和第一页信号图。原回放直到 `build_cpu()` 第 700 行才点击，已经晚于第 646 行。

建议 Win 只调整验收驱动，在第 646 行前补 CPU 专用入口，继续核对其余关卡自动展示、信号图和后续再次打开任务窗。不要通过默认展开 CPU 任务窗改变产品布局。下面是隔离探针的核心动作，省略日志和截图。

```gdscript
if id == &"cpu":
    check(not ui.desktop_windows[&"task"].visible and ui.mission_briefing_panel == null,
        "CPU starts in the focused circuit view.")
    await press(ui.mission_summary_button)
check(ui.mission_briefing_panel != null and ui.mission_briefing_active,
    "Mission briefing opened before checking its signal guide: " + String(id))
if ui.mission_briefing_panel == null:
    await finish()
    return
```

## 派生副本对照

仅在候选验证副本的独立复制件中加入上述检查、点击和观测。保留原第 646 行及其后所有断言。中文与英文各使用全新 `VonNeumannBottleneckChecks/` 子目录。日志和截图分列于本机 `.godot/journey-mac/` 下的各次运行目录。正式验证结果保持原状。

| 日志 | 检查 | 到达位置 |
| --- | ---: | --- |
| `gui-current-zh_CN-diag1-da8080f/run.txt` | 776/776 | 第一章组装任务 |
| `gui-current-en-diag1-2737946/run.txt` | 776/776 | 第一章组装任务 |

两份 `project/.godot/game-input/*-ui-observations.json` 的检查顺序和结果相同。全加器、ALU、锁存器、寄存器、RAM 和 LOAD/STORE 均直接进入说明，只有 CPU 初始为 `visible=false mission=<null> active=false summary_visible=true`。点击后出现 `MissionBriefing`，可见且已激活。对照两种语言的 `*-cpu-before-summary.png` 和 `*-cpu-signal-guide.png` 四张原图，确认从收起工具的电路进入任务说明第 1/5 页，可见 1、2、4 位信号图。

原回放后续故意接错 CPU 来源，正式测试失败且未解锁。右击删去错误线，改接后通过并封装，再完成 LOAD/STORE。九个必需前置均由本次操作获得。检查总数含控件存在性与存图结果。原版英文没有另跑。建议 Win 整合后用上述命令分别传入 `zh_CN` 和 `en` 正式复测。

## 另两项观察

- **CPU 说明展开时，左侧测试台出现空白大面板。** 对照中文 2560×1440 原图，[点击任务摘要前](zh_CN-cpu-before-summary.png)只显示测试台标题条，[点击后](zh_CN-cpu-signal-guide.png)标题仍是还原图标，下方却扩出空白底板，遮住左侧 OP、ARG、ADDR 三路输入。`src/ui/floating_instrument_panel.gd:302–326` 折叠会隐藏内容，`hardware_foundations.gd:2027–2042` 排说明窗时又无条件恢复了测试台高度。建议对已折叠的测试台保留标题条高度。核对展开、关闭说明、恢复测试台和调整窗口后的位置。后续操作均能继续，未据此认定输入失效。
- **Retina 尺寸标签容易误读。** 两次各 62 张原图，前三张 1600×900，此后 59 张均为 2560×1440，包括 `mission-1280` 和 `tutorial-mission-minimum`。本机屏幕缩放 2，`src/ui/window_mode.gd:210–217` 将最小窗口按屏幕缩放折算为像素。`tests/test_recovery_game_input.gd:575–581,822–827` 设置尺寸后只检查控件边界。建议同时记录实际纹理尺寸、逻辑视口和屏幕缩放。不能把该组计为 1280×720 像素验证。

## 第八轮补验实际 1280×720

在 `20261219T233937Z-db619f60` 的两个独立副本保留 CPU 点击步骤，仅在 QA 脚本中解除最小窗口限制，同时设定窗口与内容尺寸。中英文分别记录于 `.godot/journey-mac/gui-current-zh_CN-diag2-03e6ab8/run.txt`、`.godot/journey-mac/gui-current-en-diag2-2a147c0/run.txt`，**各 786/786，到达第一章**。两份检查 JSON 一致，扣除两项尺寸及四次完整可见、四次中心悬停检查，逐条与前一版 776 项相同。正式脚本第 646 行的失败仍保留。

每种语言 62 张图全部核过尺寸并看过缩略图。仅教程说明第 1/4 页 `tutorial-mission-minimum` 与第 4/4 页 `mission-1280` 的窗口、纹理、逻辑视口均为 1280×720，这四张另看原图。第一页的开始搭建和下一页、末页的顶部摘要和开始搭建都完整可见，指针可命中。点击和后续操作恢复到 1600×900，其余每组 60 张均为此尺寸，CPU 的空白底板仍可见。没有在 1280 全程游玩，也未验证系统最小窗口政策。

**元件引脚穿过前景任务窗。** 经典接线教程首次打开，保留右侧元件窗，将 1600×900 缩到 1280×720，停在任务与规则第一页。看[中文原图](zh_CN-tutorial-mission-minimum.png)与[英文原图](en-tutorial-mission-minimum.png)中任务窗右缘 x≈1040，NOT 和 AND 的引脚伸到 x≈1010，横穿滚动条。英文工具栏折成两行，达标说明需向下滚动，末页底部提示也只露出上半行。另看英文 1600 的 `ram-signal-guide` 原图，解码器引脚贴近正文行末。未证实引脚拦截点击。

Win 可检查 `src/hardware_foundations/hardware_foundations.gd:2224–2236,3758,3848–3864,4021`。浮窗层级逐个加 1，元件卡预览复用相对层级加 2 的电路节点。建议仅将卡片内预览节点的相对层级归零，复核两个窗口轮流置顶、滚动和拖放，保留画布元件层级。
