# Mac 原生窗口专项复核

**候选版 11 组通过 8 组，3 组失败。** 失败组用共同起点 `397f3f68` 另建隔离档重跑，三个脚本各自的 `ERROR:` 文本和顺序均与候选版一致。合计 51 条失败断言，包含同一问题跨语言、尺寸和后续步骤的重复报错。最明确的玩家风险是第二章 1280×720 默认看不到完整的取数入口。

Godot 4.7.1.stable.official.a13da4feb，Apple M2，Compatibility，OpenGL 4.1 Metal。**本批在 Mac 锁屏期间运行。** 测试有真实渲染和视口输入派发，关卡状态由测试夹具建立。锁屏时无法承诺前台焦点，尤其不能从 Esc 失败推断解锁后真实键盘也会失败。两个片段测试均明确将原生系统失焦标为 `NOT_RUN`，内嵌 AcceptDialog 的焦点诊断仅适用于弹窗存在的那一帧。

## 原始记录

本地 `.godot/verification/` 下，候选目录为 `20261219T230454Z-2e7166b8`，起点为 `20261219T212605Z-85e7e11a`。候选汇总 `render-285cc01c.txt` 只截取各日志头尾和部分报错，下表按单项日志核对。分母取测试输出或截图目录的 `receipt.json`。

| 候选日志 | 失败数 / 检查数 | 起点重跑日志 | 起点失败数 |
|---|---:|---|---:|
| `first_light-631694.log` | 0 / 197 | — | — |
| `locality_chapter_ui-614011.log` | 14 / 518 | `locality_chapter_ui-a2e0a6.log` | 14 |
| `latch_rule_example-b7cde5.log` | 0 / 336 | — | — |
| `efficiency_fragment-ee3663.log` | 23 / 245 | `efficiency_fragment-cc2706.log` | 23 |
| `cpg_connection_fragment-74983b.log` | 14 / 660 | `cpg_connection_fragment-f7e78a.log` | 14 |
| `journey_work_review-cde366.log` | 0 / 172 | — | — |
| `journey_journal-700b53.log` | 0 / 256 | — | — |
| `target_evidence_guidance-7ca1eb.log` | 0 / 169 | — | — |
| `observatory_apparatus-0720a2.log` | 0 / 1357 | — | — |
| `workbench_palette_comparison-ce811f.log` | 0 / 135 | — | — |
| `lab_terminal_pages-e91f7c.log` | 0 / 58 | — | — |

三组失败脚本及下文涉及的七个界面、反馈脚本在两份副本中逐字节一致。每组截图保存在本机 `~/Library/Application Support/VonNeumannBottleneckChecks/<目录编号>/<日志去掉 .log>/<专项名>-captures/`。两版同名 PNG 逐字节相同的数量依次为 2/12、22/24、38/40，不能把错误列表一致理解成画面全部相同。

候选逐张核过 PNG 尺寸。第二章有 1280×720、1440×900、1920×1080 各 4 张，效率有 1280×720、1600×1000、1920×1080 各 12、6、6 张，CPG 同三档各 16、12、12 张。实际看过的范围如下。

- 第二章候选 12 张均看过缩略对照，另放大复核英文 1280 的 result、trace 和中文 1280 的 result。起点也对照了中英 1280 的 4 张缩略图。
- 效率候选抽看 14 张缩略图，每种语言看 1280 的 collapsed、三档 expanded 和 ordinary、tester、ordinary-return 的反馈。
- CPG 候选抽看 8 张缩略图，每种语言看 1280 的 collapsed、step1 和 ordinary、tester 的反馈。其余图片只做文件核对。通过组本次仅审读日志。

## 复跑方法

每条命令使用已导入的独立 QA 工程，确认副本的 `config/use_custom_user_dir=true`，`config/custom_user_dir_name` 为各自全新的 `VonNeumannBottleneckChecks/<批次>/<专项>`。环境变量分别指向这些副本，不能指向玩家工程。原批次串行启动，测试内部切换语言及尺寸。日记组起始 1280×800，其余为 1280×720。

```sh
"$GODOT" --path "$QA_LOCALITY" --windowed --resolution 1280x720 --script res://tests/test_locality_chapter_ui.gd -- --capture-size=1280x720 --locality-outcome-capture
"$GODOT" --path "$QA_HISTORY" --windowed --resolution 1280x720 --script res://tests/test_efficiency_fragment.gd -- --capture-size=1280x720 --efficiency-fragment-capture
"$GODOT" --path "$QA_CREATION" --windowed --resolution 1280x720 --script res://tests/test_cpg_connection_fragment.gd -- --capture-size=1280x720 --cpg-connection-capture
```

## 第二章，优先修复小窗口取数入口

对照 2-6 正式运行后的右侧测试台底部。[中文 1280×720 原图](blocking-zh_CN-1280x720-result.png)中只能看到取数按钮上缘和半行字，[英文同尺寸原图](blocking-en-1280x720-result.png)中只能看到预算图。另见 [2-4 英文任务页](../journey/en-chapter_2-access_order.png)，该图展示的是左侧任务说明需要下滚，尚未运行测试。

1. 在 2-6 `blocking` 选择两行分块，正式运行，打开测试台并保持初始滚动位置。中英 1280 均能看到实际值与预期值 88、210 周期和目标 145。预算图下方的 `CurrentRunTraceButton` 中文只露出一部分，英文已在可视区下方。基线也一样。
2. `tests/test_locality_chapter_ui.gd:530–581` 向按钮几何中心派发移动和点击。两种语言各有完整可见、悬停命中、点击选择原事件三条断言失败，共 6 条。英文 trace 图中画布横向滚到了空白区。该坐标已在裁剪区外，不能据此断定玩家点击可见按钮也会清空画布。1440×900、1920×1080 的指针路径通过。六种组合直接给按钮焦点再按空格均能打开分析器，Tab 顺序仍待实测。
3. 同一矩阵另有 6 条字号断言失败。`src/ui/main.gd:950` 设定 18，测试第 554 行要求 20。应由 Windows 端确认现行设计并统一断言与实现，字号不一致本身无法证明文字裁切。
4. 另 2 条在 2-7 `capstone`，见测试第 291–322 行。默认程序窗口未能同时完整容纳编辑器与应用按钮，正式运行后结果标签未完全落在证据滚动区内。642 周期、目标 145、超出 497 的文本断言通过。这里仅有矩形断言，未留该步骤独立截图，尚不能判定编辑器和按钮具体哪一项越界。

建议复查 `src/ui/main.gd:848–895,910–975`，在短窗口将取数入口放到预算图前或与固定运行按钮相邻，给程序应用和结果保留首屏空间。测试保留默认可发现性检查，裁剪区外不再直接派发点击，另验手动滚动后能否操作。无需改变正式判定或周期计算。

## 第一章效率片段，先分开验证焦点与角色

在 Test 的 1-2 `cpu_speed` 中依次正式运行 Eco 与 Fast，得到 316、268 两条实测记录。切回旧配置再运行一次，检查未应用草稿提示，然后还原程序并选回 Fast，回到历史区顶部，以空格展开片段。见 `tests/test_efficiency_fragment.gd:266–311`。

- **展开定位 7 条。** 第 228–241 行的来源与步骤、指标几何检查在 1280 中英各失败两条，1600×1000 中文另失败一条。第 170–185 行的无弹窗对照中，两语言的滚动位置均保持 0。中文视区纵向为 409–601，来源起点 639、指标起点 767。英文为 404.82–600.82，来源 659.82、指标 831.82。英文来源到指标底部正好占满 196 像素，几乎没有余量。展开后可能只看见历史区上部。`src/ui/efficiency_fragment.gd:112–121,188–195` 会检查窗口、开关焦点及反馈状态，再将指标滚入视区。解锁后应先确认前台焦点，再检查是否能同时展示来源和指标。
- **Esc 12 条。** 第 114–168 行按普通、测试员、返回普通各走一次反馈，两种语言共六次。首次 Esc 关闭反馈并恢复焦点通过，第二次收起片段并保留开关焦点、第三次回地图均失败。后者可能由上一步引起。`src/system_lab/system_lab.gd:262–278` 先检查窗口焦点，建议逐次记录窗口焦点、当前控件、片段和地图可见状态再判断。
- **测试员工具栏 4 条。** 两种语言仅测试员在进入及退出反馈时未满足隐藏底部工具栏的断言。第 273、277 行先按普通模式创建宿主，第 115–121 行在同一实例上切角色并显示工具栏。`src/system_lab/system_lab.gd:562` 创建的本地反馈按钮由 `src/playtest/playtest_moments.gd:399–402` 在创建时按角色或端点决定可见性。`src/playtest/offline_feedback.gd:133–159` 找不到可见入口会保留备用工具栏。建议每个角色单独启动宿主，先断言本地入口可用，再检查备用栏隐藏。当前证据不足以认定实际 Test 包存在双入口。

## 第十章 CPG，分别验证反馈恢复与宿主 Esc

进入 10-1，依次训练、预测传输、练习预测并揭晓、生成和保存作品。展开信号证据与 CPG 片段，聚焦第二个观察步骤并按空格，F8 打开反馈。第一次 Esc 应将焦点还给原步骤，第二次应只收起片段。再展开，将焦点移到训练按钮后按 Esc，宿主应接收输入。见 `tests/test_cpg_connection_fragment.gd` 中的 `prepare` 及第 283–318、376–390 行。

中英与两种角色的四次检查均在第二次 Esc 和焦点移出后 Esc 失败，共 8 条。除中文普通模式外，其余三次还在反馈面板可见性、视口及焦点联合断言和首次 Esc 恢复断言各失败一次，共 6 条。英文普通反馈缩略图仍见工作台，未见预期反馈层。中文普通与两张测试员图可见反馈层，无法从画面确认焦点。反馈前后权威状态比较未报错。

`experiments/creation/cpg_connection_fragment.gd:141–160` 同时检查展开状态、反馈、窗口焦点和当前步骤。宿主路径见 `experiments/creation/workbench.gd:169–175`。第二次 Esc 失败后测试仍无条件切换开关，可能反而把未收起的片段关闭。建议单独建立已展开场景测宿主 Esc，并在每次输入前后记录 `root.has_focus()`、焦点控件路径、面板所属视口、展开状态和暂停状态。解锁前台复跑后再决定是否修改输入处理，保留失焦和模态保护。
