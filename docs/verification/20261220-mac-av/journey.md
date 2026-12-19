# 全旅程独立复核 · Mac

协作起点 `397f3f68b7e1af32733846567a113772beabc741`。本项只增加测试和证据，以下问题由 Win 在所属文件处理。运行使用隔离验证目录、Godot 4.7.1 stable、Apple M2、Compatibility 渲染。

## 覆盖与对照

[逐项表](journey.csv) 有 60 个唯一任务键。每行的标题、动作框和验收框位置、搜不到的简称来自运行日志。末两列列出各任务下一步的操作复核重点和相关测试。[逐图记录](journey-screens.csv) 按相同顺序给出每一张首屏的复核方式和观察结果。

1. [地图往返测试](../../../tests/test_room_av_journey.gd) 在 Test 中依次用中文、英文选中节点，检查进入按钮可见、进入目标场景、任务卡的键与语言、提示字段、返回地图后选择与标题。每次进入和返回各等 6 帧。两种语言共用本次隔离档，第二遍可能恢复工作台。往返结束后各任务仍未完成，Game 硬件内容签名未变。最后用控制器另做一次接线教程并返回地图。
2. 首次无头和带渲染往返均通过 120/120。首次传入目标尺寸后，macOS 全屏切换令实际纹理为 2940×1846。尝试只等待窗口模式变化超时，未把这次记为通过。改为在测试内暂时解除最小尺寸限制、重试缩放，并检查根窗口和每张纹理尺寸。第二次有效渲染在 1280×720 通过 120/120，日志仍报告 `mode=3`，不据此认定系统窗口化切换成功。
3. 自动检查两批共 240 张原图的尺寸及相应日志中的任务身份。两批相同任务的标题、动作框状态、搜索漏项一致。2940×1846 批次只抽看部分画面。1280×720 批次由模型按章逐对看完中英 120 张首屏，其中 90 张只看了宽 600 的缩图，30 张另看原尺寸，不能据此排除所有细小字形问题。下列 J3 只在小尺寸损失一行。保留的十张首屏原图均直接复制，已对照源图逐字节核实。尺寸对照用于定位布局问题，未将其作为美术改动前后对照。
4. 表中 `inside`、`partial` 和 `hidden` 分别表示控件矩形位于有效裁切区内、部分超出和控件或祖先隐藏。专用引导、折叠、其他标签页也会导致隐藏。第八至十章动作取实际下一步标签。矩形可见不能排除遮挡、文字省略和后续状态变化。

测试向地图发选中与按钮信号，经 `TaskNavigation.return_to_tree()` 返回。这个入口绕过宿主离开时可能出现的保存对话框。没有逐项用实体键鼠通关 60 项，也未据此验证真人难度、Game 自然解锁链或所有旧档迁移。

### 全量复核

本机 `.godot/verification/20261219T221207Z-cb746d61/results.json` 中 320 项通过，含导入、用户目录和 318 个测试。逐项表引用的 21 个不同测试入口均有通过记录。下表按入口归类，重复引用只算一次，测试名均省略前缀 `test_`。

| 对应范围 | 本次通过的入口 | 数量 |
| --- | --- | ---: |
| 序章 | `first_lesson_input`、`hardware_foundations_ui`、`hardware_seal_navigation`、`hardware_prologue_ui`、`exploration` | 5 |
| 一至四章及跨章 | `system_lab_ui`、`core_chapter_operation_loop`、`system_applications`、`locality_chapter_ui`、`overlap_player_input`、`overlap_simulation`、`layout_simulation` | 7 |
| 五至七章及候选档 | `candidate_shelf_return_loop`、`candidate_supports`、`prediction_slice`、`prediction_player_input` | 4 |
| 八至十章及回访 | `creation_contract`、`creation_comparison_check_loop`、`creation_playable_loop`、`creation_choice_completion`、`creation_lab_return_input` | 5 |

复核各入口的同名 `.txt` 日志。无头 `locality_chapter_ui` 明示未运行结果画面、指针及空格键检查。`creation_playable_loop` 虽在日志中称 rendered，本次按无头信号测试计。另两项新增脚本均与全量副本一致。`test_room_av_journey` 再次通过 120/120，Ctrl 和 ⌘ 每次独立清空选择后仍复现 J10。`test_room_av_journey_revisit` 同名作品复现 J7、J9。测试通过表示满足现有断言，记录到的体验差异仍需处理。

## 首启、结局与作品回访

第二轮在 `20261219T214140Z-11a00bd1` 分开验证窗口与无头路径。

- `h:first_lesson_input-5a3b8e.log` 中普通 Game 66 项通过。注入视口事件，从空档实验室按 Enter 唤醒终端，进入接线教程，复核演示停止与重播、设置中断、错误接线、两次灯值、右键划线删除、重连和进入半加器。自动演示未代替真实接线。
- `h:full_journey_narrative-04eb1b.log` 通过 1138 项，导航 26 项、实验室旅程 52 项、版本分档 32 项通过。叙事结构测试没有捕获 J1 的术语时机冲突。
- `h:chapter5_cinematic-89e302.log` 13 项与 `h:ending_cinematic-1706cd.log` 26 项通过。结局测试替换影片呈现函数，覆盖同配方同输出但名称不同的保存选择、无效证据、未命名、保存失败与重开。自动启动跳过 CG，本项不评判实际影片或配乐。
- `journey_work_review-117d83.log` 带渲染执行 172 项，通过实际 Godot Window 测试 Tab、F8、Esc、焦点、销毁和反馈保存失败。无头同组 125 项明确跳过这些窗口项，不相加。`lab_saved_work_window-0bb0e0.log` 带渲染通过 26 项，观察到嵌入窗口首帧调整到 1280×720、关闭后焦点返回。这里使用模拟事件，没有断言系统原生键鼠操作。

第三轮 [双作品测试](../../../tests/test_room_av_journey_revisit.gd) 用真实 Session 学习 0/1 交替样例、传输、逐步承诺和揭晓、生成 24 格作品，分叉后把初始值从 0 改为 1 再生成并保留。没有写完成标志。检查两件作品的完整 ID、父子关系、不同输出、墙面展示数据、档案逐件只读快照、结局返回的作品与保存内容。通过实验室 `works_requested` 信号打开档案，未模拟摄像机行走或实体墙面点击。

在 `20261219T215205Z-cac77d5f`，第一版用两个不同名称，`h:room_av_journey_revisit-d3248d.log` 及同档重开的第二进程 `h:read-6a193a.log` 均通过。两次显式选择档案的原件与分叉均准确，分叉按钮禁用，档案浏览前后文件字节一致。G3 重开与结局查看器均识别分叉，前后两件持久作品完全一致。首启检查详见 J8。

## 给 Win 的复现与建议

### J1 · 2-2 首屏要求提交不存在的解释，提前揭示术语

[中文原图](journey/zh_CN-chapter_2-nearby_storage.png)。空 Test 档进 2-2，运行前比较工作台、任务卡、右侧装置。顶部要求“收集原始证据并提交一个解释”，任务卡要求“用缓存”，装置只有“近处存储”。该任务没有解释选项，实际要对照直接取数和近处存储，再回看。玩家可能转去寻找提交按钮，已有 2-1 观察记录时还会误以为必须重跑直接路径。

检查 `src/ui/main.gd:1258–1271,1347–1355`、`src/locality_chapter/locality_level_catalog.gd:111,277–278`、`src/ui/mission_narrative_catalog.gd:227–230`。建议按 `cache_exploration` 单独生成工作台、测试台与任务卡提示。回看前沿用装置名称，按已取得的记录只提示缺少的一步，回看后再介绍 Cache 和命中。给 `tests/test_locality_chapter_ui.gd:164–201` 补上任务卡和顶部目标检查。

### J2 · 地图能看到却搜不到的简称

地图缩放到 0.60，将完整显示的简称原样输入搜索，例如“两路选择”“存取指令”“2-2 Reuse”“1-2 Still Waiting”。预期目标节点未列入匹配。中文 55 个完整显示的简称中漏 5 个，英文 40 个中漏 19 个。中英全称均能命中。表中空白表示命中或因省略号跳过。

`src/campaign/task_tree_canvas.gd:186–204,371–379` 绘制时用本地化简称，匹配时仅查标题和键。建议复用当前语言的简称和带编号简称，同时保留全称与键。搜索结果只定位节点，继续沿用既有进入权限。

### J3 · 英文 2-4 首屏漏掉诊断句的末行

[英文原图](journey/en-chapter_2-access_order.png)。1280×720 进入 2-4，默认任务说明停在 “and”，下滚可见 “RAM requests.”。验收标签底部为 462.51，裁切区底部为 434.51，差 28 像素。2940×1846 同一项可读。另两项 2-2 和 2-7 仅超出 1 像素，字形仍完整，暂不列作缺陷。

`src/ui/mission_narrative_catalog.gd:235–238`、`src/ui/main.gd:676–734` 可缩短次要诊断句或收进详情，首屏保留正确性和 105 周期门槛。

### J4 · 第七章英文未揭晓卡拆出孤立字母

[英文原图](journey/en-prediction-regular.png)。7-1 至 7-3 在 Off、首次揭晓前，Unknown 末尾 n 单占一行。检查 `experiments/prediction/lab.gd:103,580–586,607–610`。卡宽最少 112，未知分支提前跳出，未执行后面的禁止换行。建议创建标签即关闭换行，允许最小宽度随字号扩展，复核横向跟随当前卡。

### J5 · 第九章中英章名过早省略

[英文原图](journey/en-creation-P1_commit.png)。1280×720 查看 9-1 至 9-3，顶部显示“第九章 · 内容…”和“Chapter 9 · Content pr…”。第八、十章标题完整。大尺寸英文也复现。检查 `experiments/creation/workbench.gd:244–253` 的中英最小宽度 150、240 和相邻阶段条。建议阶段条有余量时让标题取得自然宽度，窄屏保留完整章名提示，不挤掉保存和离开按钮。

### J6 · Test 教程达成后回图没有完成标记

空 Test 档连接 A→NOT→灯，切换 A，调试，断开并重连灯，然后通过宿主地图入口返回。两批渲染均记录 `TEST_TUTORIAL host=true map=false`，回到正确节点。宿主临时状态和地图读取的 Game 状态不同，容易误以为接线步骤未生效。此处不据以认定 Game 存档丢失。

检查 `src/hardware_foundations/hardware_foundations.gd:103,742–747,7495–7510,9262–9290`、`src/campaign/task_navigation.gd:35–40`。建议先明确 Test 教程成果的临时范围，在离开和地图上说明，避免把 Test 标记写入 Game。

### J7 · 作品墙进档案时首次选中最早作品

先保存一件作品，再分叉并改变初始值，生成另一图案，另取名称保存。回实验室看作品墙，第一次进入档案。两个进程均记录 `wall=1 journal=0`。作品墙和 G3 选最新分叉，档案默认第一件，直接查看可能让人误以为刚保存的图案变了。明确选中任一件后，快照与来源均正确。

墙面以 `src/lab/lab_room_3d.gd:564–585` 为准。入口在 `src/lab/lab_home.gd:433`、`src/ui/prototype_hub.gd:213,362`。建议在 `src/ui/journey_journal.gd:366–379` 仅对第一次从作品墙打开、且没有既选 ID 的有效列表选择最新一件。保留用户主动选择、完整 ID 复核、只读恢复及证据失效处理，避免刷新时跳转。

### J8 · 仅恢复创作档时的片头资格，待确认产品预期

在全新隔离目录仅写入上述两个有效作品，尚未进入实验室时 `new_player_before=true new_player_now=true`。经历实验室与 G3 后同档重启为 `false`。因此普通重开此次无异常。仅恢复创作档、未恢复影片历史与其他存档的情形可能再次获准播放片头。自动测试没有实际播放片头，不能据此断言发生了重播。

`src/ui/cinematic_player.gd:34–41` 只识别主档、工作台、实验室和导航文件及其备份。`src/ui/startup.gd:11–22` 另受观看历史控制。建议 Win 在确定仅有独立作品是否算旧玩家后，补一项选择性恢复测试。保持现有影片观看记录和作品来源合同。

### J9 · 同名分叉在第十章列表无法区分

初次保留作品时命名为“甲 · Dawn”。从这件作品分叉，仅将初始值改成 1，继续使用同一模型，生成并保存为同名作品。重开 10-3，看作品列表和档案下拉项。第三轮追加测试 `h:room_av_journey_revisit-9ca2a6.log` 与第二进程 `h:read-140d49.log` 都记录 `same_title=true same_journal_label=false same_workbench_label=true`。选第一项播放快照，显示原件，再按“查看作品与结尾”，按原支持证据显示分叉。两者实际输出不同，列表、结局引导却无法通过文字区分。

`experiments/creation/workbench.gd:1379–1384` 拼的是模型 ID 前十位，`:1303` 结局引导只用名称。建议仿照 `src/ui/journey_journal.gd:371–375`，用作品 ID 短前缀区分列表与引导，重复名称时优先保留可辨尾缀。底层仍按完整身份与现有 G3 证据匹配，绝不能因当前预览而改变结局依据。

### J10 · Mac 第六章按提示操作无法多选

在 6-3 单击第一组，再按提示按住 Ctrl 单击相邻第二组。两种语言均只剩第二组。重复操作，把 Ctrl 换成 ⌘，即可保留两组并看到合并提示。第三轮 `20261219T215205Z-cac77d5f/h:room_av_journey-bd529b.log` 的 120/120 往返通过。追加的视口按下与释放事件在中文版和英文版均得到 `Ctrl selected=[1]`、`Meta selected=[0, 1]`，刷新后的提示仍写 Ctrl。无头测试直接向 Godot 视口发送事件，不含系统对 Ctrl 单击的二次处理。

`experiments/service_plan/lab.gd:242,252,457` 采用 `ItemList.SELECT_MULTI`，初始和刷新文案却固定为 Ctrl。建议初建和刷新复用同一平台提示，按 `OS.get_name() == "macOS"` 在 Mac 显示 ⌘，其他平台沿用 Ctrl。保留原有多选和合并逻辑。

### J11 · 序章三项支线的目标只重复关名

[四路选择原图](journey/en-hardware_foundations-selector4.png)。从空 Test 档依次打开两路选择、四路选择、奇偶校验、延迟和报警支线。两路选择和延迟的目标交代了输入与输出的关系。四路选择、校验和报警两种语言的目标仅有标题，如“Goal · One of four”“目标 · 错了一位”。完整说明有规格，短引导却未说要实现什么行为。

`src/hardware_foundations/hardware_foundations.gd:935–943,987,1040–1043` 在找不到目标时退回关名，`src/hardware_foundations/tutorial_coach.gd:250–252` 将其作为目标和悬停提示。两份 `localization/game.*.po:5214–5219` 只有 `hardware.goal.selector` 和 `hardware.goal.delay`。建议补齐下面三条中英短目标，并让引导测试逐项排除键名和重复关名。

| `hardware.goal.` 后缀 | 短目标建议 |
| --- | --- |
| `selector4` | S1 为高位，按 S1 S0 让 OUT 跟随 D0 至 D3 中的一路。 |
| `parity` | D0 至 D3 加 CHECK，共有奇数个 1 时 ERROR 为 1，否则为 0。 |
| `alarm` | FAULT 触发后保持报警，CLEAR 优先清零。 |

### J12 · 英文 9-3 操作换行，排除状态行持续截字

[英文首屏](journey/en-creation-P3_check.png)。1280×720 默认工具状态，9-2 的底栏完整。进入 9-3 后左侧样例区与下方均有 Family practice 和 Family check，Run remainder 与 Until mismatch 另起一排。第六帧状态句只见上半截。无头检查英文状态框 y=696、高 24，中文 y=690、高 24，两者都未超出 720。场景切换有短暂遮罩，单帧不足以判断永久截字。

同尺寸进入 9-2 和 9-3，稳定后再额外等待 0.9 秒、确认没有 TerminalArrival 层。[默认工具](journey/footer-en-P3.png)与[更多工具](journey/footer-en-P3-more.png)下状态行均能完整阅读，中文也正常。对照 `experiments/creation/workbench.gd:432–449,483–489,763–775,962–966` 与 `src/ui/terminal_passage.gd:46–59,78–87`，本次不建议因此压缩或删除按钮。后续布局验收要区分转场中的画面和稳定后的画面。

### J13 · 10-3 空列表泄漏内部错误码，保存后回访键只露上半截

[空列表原图](journey/en-creation-G3_keep.png)。空档进实验室档案，选择和查看均禁用。进 10-3，没有作品时“保存这份作品”禁用，四个回访按钮却都能点。对中英两版分别向视口发送按下和释放，`selected_work() == -1`，每个按钮均触发一次，作品档内容未改变。

| 选择为空时的动作 | 实际反馈 |
| --- | --- |
| 播放快照 | `work_index` |
| 专注看作品 | 正确提示先选中已保存作品 |
| 配方再生核对 | 先提示核对失败，末尾再显示 `work_index` |
| 从此分叉 | `incompatible_recipe`，容易误认为配方损坏 |

定位 `experiments/creation/workbench.gd:729–744,1156–1158,1247–1280,2273–2279` 与 `experiments/creation/session.gd:350–371`。建议 UI 在没有有效选择时禁用四键，动作入口再兜底，复用 `workbench.gd:968–973` 的本地化选中提示。保留只读档的快照查看能力，分叉另检查写权限。不改配方校验。

在同一测试中调用工作台学习、传输、练习、逐格承诺与揭晓、继续余段、生成，实际点击保存。空名称被拒，命名后成功保存一件。两版档案入口随之启用。重开 10-3 时最近作品已载入，标签栏占用 30 像素，滚动区底线为 y=638，按钮高 38，英文从 y=622、中文从 y=621 开始。原脚本直接点中心 y=641 或 640，命中外层容器。由此引起八次未触发及后续六项断言失败，不能把这些连带失败当作作品损坏。

向滚动区发滚轮事件，首次下滚 11 像素后点中心能播放，再滚至累计 23 像素可完整看到四键。两种语言均成功播放、专注查看、按配方再生并分叉，快照与再生匹配，重读本地原件保持一致。另在真实渲染窗口确认[重开后的作品区](journey/footer-en-G3-saved.png)看不清按钮文字，[两次滚动后](journey/footer-en-G3-scrolled.png)又看不全所选作品名。这会放大 J9 的同名问题。检查 `workbench.gd:213–225,372–378,729–740,2494–2497`。建议让作品列表独立滚动，回访键留在列表下方，确保选中的作品身份和回访键能同时读清。

### J14 · 英文第一章翻页操作随正文滚出首屏

[1-3 原图](journey/en-chapter_1-ram_wait.png)。英文 1280×720 依次进入 1-2、1-3、1-4，任务栏翻页按钮从完整、只露上半截，到只见页码 1 / 2。初次阅读易漏掉下一页。整个面板能滚动，未认定翻页失效。

`src/system_lab/system_lab.gd:898–932,968–981,1192–1195` 将页码和翻页按钮包在同一滚动区内。建议像 `src/ui/main.gd:676–734` 那样让长正文滚动，页码和翻页键常驻，保留顶部结论入口，复核 Tab 聚焦与双语最小窗口。

### J15 · 第三章英文底栏省略命令手册位置

[3-2 原图](journey/en-chapter_3-buffers.png)。1280×720 依次进入 3-1 至 3-6，英文初始操作提示到“Command spec…”即省略，看不到完整手册指引。中文可见。检查 `src/overlap_chapter/overlap_chapter.gd:99–103,260,337` 与 `localization/game.en.po:5361–5362`。建议按平台只写实际快捷键，例如 Mac 用“Drag to connect. ⌘Z undoes. Commands in Handbook.”。若补悬停全文，运行结果替换状态时同步更新提示。

低优先级英文校对可一并处理。四路选择图中搜索框提示末尾被切，`localization/game.en.po:5182` 可缩成“Name, use or abbreviation…”。`game.en.po:1702`、`experiments/representation_region/region.gd:523,528`、`experiments/service_plan/lab.gd:408,510` 分别检查“1 ticks”“1 blocks”“1 slots”和“Continue Task2”。这些是文字问题，不涉及计数和判定。

### J16 · 首次引导暂时遮住约束，未发现永久拦截

[6-3 原图](journey/zh_CN-service-one_plan.png)。新进程先用中文进 6-3，第六帧中央引导盖住部分流量及质量约束。第五章图像首行和第七章规则名称也会被短暂覆盖。本次先中文再英文，不能由英文第二次进入没有引导推断这是中文专有问题。

`src/ui/yi_opening.gd:31–49,64–78,104–142` 按任务而非语言记录已展示状态，忽略鼠标输入。源码中悬停目标透明度为 0.15，出现 0.6 秒后点击或按键会触发提前淡出，否则在 5 秒且逐字显示结束后淡出。未实测这些秒数。建议初次放置时除导航栏外也避开预算、关键数据与质量约束，保留现有自动消失。另核对 `experiments/creation/workbench.gd:2089–2099`，8-2 进入时空白对照框在无记录时禁用，不能据图认定记录丢失。

### J17 · 作品页 A/B 对照标签显示为 A_B

从 9-3 点[更多工具](journey/footer-en-P3-more.png)，或在 10-3 [重开一件已保存作品](journey/footer-en-G3-saved.png)，查看证据区最后一个标签。中英文分别写成“A_B 对照”“A_B comparison”，与创作规则和说明中的 A/B 不一致。检查 `experiments/creation/workbench.gd:205–212,414–429`，该页使用含斜杠的本地化文本作为节点名称，未像其他页那样单独设置标题。建议在加入标签页后调用 `evidence_tabs.set_tab_title(creation_comparison_view.get_index(), text2("A/B 对照", "A/B comparison"))`，保留现有选择逻辑。

## 复跑

```sh
python3 scripts/verify-project.py --godot "$GODOT" --suite test_room_av_journey --suite test_room_av_journey_revisit
```

渲染另用已完成导入的验证项目副本，每轮配置全新 `VonNeumannBottleneckChecks/` 子目录，禁止指向玩家档。下列命令在副本的 `.godot/journey-audit/` 输出原图。

```sh
"$GODOT" --path "$ISOLATED_COPY" --windowed --resolution 1280x720 \
  --script res://tests/test_room_av_journey.gd -- --capture-size=1280x720 --journey-audit-capture
```

双作品测试默认使用同名分叉。要复测异名，在首次写入命令尾加 `-- --journey-distinct-names`。用另一个全新的验证档，在同一副本中连续执行两次，第二次用现有创作档进入回访流程。

```sh
"$GODOT" --headless --path "$ISOLATED_COPY" --script res://tests/test_room_av_journey_revisit.gd
"$GODOT" --headless --path "$ISOLATED_COPY" --script res://tests/test_room_av_journey_revisit.gd -- --journey-read
```

本机日志在 `.godot/verification/`。首轮 `20261219T212605Z-85e7e11a` 下为 `h:room_av_journey-ad2d14.log` 和 `room_av_journey-ebc690.log`，二轮 `20261219T213434Z-f610510c` 下为等待失败的 `room_av_journey-5043a5.log` 与重测的 `room_av_journey-44314c.log`。

J13 [独立探针](journey/work_buttons.gd) 运行前另备已导入、验证目录名为全新 `VonNeumannBottleneckChecks/` 子路径的副本。脚本只放到验证副本中，启动前检查用户目录与空创作档。此处通过表示已走通可达操作并保留原件。空选择的反馈文本须核对 `WORK_BUTTON` 输出，探针没有把英文错误码固化为期望值。

```sh
cp docs/verification/20261220-mac-av/journey/work_buttons.gd "$ISOLATED_COPY/scripts/work_buttons.gd"
"$GODOT" --headless --path "$ISOLATED_COPY" --script res://scripts/work_buttons.gd
```

第三轮副本 `20261219T215205Z-cac77d5f` 的 `h:scripts-work_buttons-d5394d.log` 首次出现 14 项失败。`3664e6` 那次未获创建验证目录的权限，未进入游戏。`9eff1d` 记录未滚动时的命中节点和裁切边界，`dce76f` 通过视口滚轮复测，失败数为零。

同一副本另用新档进行窗口复测，日志为 `journey_footer-8f74d9.log`。每种语言各检查 9-2、9-3 默认与展开工具、10-3 空列表、保存重开、滚到查看按钮并关闭查看器。每张等待转场结束后检查纹理为 1280×720，12 张均按原尺寸逐张复核。其中四张原件保留于 `journey/footer-*.png`。这批补拍不计入 120 张地图首屏。
