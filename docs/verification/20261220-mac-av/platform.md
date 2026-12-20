# macOS 运行与集成检查

Apple M2，macOS 26.6.2 (25G83)，Godot 4.7.1.stable.official.a13da4feb。窗口日志为 OpenGL 4.1 Metal Compatibility，CoreAudio 48 kHz。复测使用验证器生成的项目或导出包的受保护副本。未指向玩家存档。以下 QA 目录名均相对于本机 `.godot/verification/`。

## 窗口与像素

| 项目 | 观测 | 给 Win 的建议 |
| --- | --- | --- |
| 默认全屏退出 | 在 `20261219T212605Z-85e7e11a` 的独立新档中用原生显示器执行 `--script res://scripts/verify-native-window-geometry.gd`，第 42 行失败。退出全屏时预期客户区原点 (30,116)，实际 (30,130) | 保留标题栏可见。给 macOS 的断言加上实测装饰边距，分开验证客户区和整个外框 |
| 复现定位 | 仅在 QA 派生脚本中打印几何量。缩放 2，工作区 (0,66) 2940×1846。客户区 2560×1440，外框 (30,66) 2560×1504。标题栏为 64，测试只留 50。即时、稳定后、全屏往返三次根窗口和系统读数相同 | 原生位置和根窗口一致。此机上 14 像素差值来自系统约束，不能据此认定玩家窗口越界。证据为 `scripts-verify-native-window-geometry-2a07f1.log` 和 `scripts-av_geometry-851e79.log` |
| 首帧切换 | `test_lab_terminal_pages.gd:55–56` 无头通过，原生失败 2/58。首组申请 1280×720 时仍处于 2940×1846，实验室逻辑高 803、页面高 803.0001。在 R1 副本窗口化后额外等一秒，原断言 58/58 通过 | 优先在测试驱动中等待实际尺寸，核对原图纹理尺寸。浮点矩形比较可使用近似判等。未修改共用测试或窗口策略 |

几何日志在 QA 副本的临时脚本中采集。第一次误用带参数的 `AudioServer.get_driver_name`，修正为无参后复跑。页面对照见 `20261219T213434Z-f610510c/av_pages-89bf4e.log` 与 `av_settle-450e73.log`。

## 操作与声音

[键鼠、手势和整段输入](platform/input.md) 使用两种逻辑缩放。逐字符输入通过。整段提交在嵌入手册中失败两项，根地图和直接交给手册子视口两种对照均成功。第六章多选键提示另见 [J10](journey.md)。未把模拟事件记为实体触控板或输入法候选窗操作。

[混音和影片交接](audio.md) 区分了实际前台节点、失焦复测与 Dummy 驱动电平。人工设备听感、锁屏后的前台恢复、整机睡眠唤醒、Intel Mac、另一台电脑首次下载与 Gatekeeper 提示仍待验证。没有为测试更改系统音量、输入法或电源设置。

## 分档、导出和首次运行

以协作起点 `397f3f68`、第七轮 `83cfebc4` 和第八轮 `53c6a49d` 对照。三次各导出本地 Game 和 Test，均为离线、非发布、无反馈地址，工具标签为 `v0.6.1-macqa`。打包为 arm64 与 x86_64 通用二进制，只在 M2 运行。每包均完成导入、许可、导出、归档哈希和身份检查。六份实际二进制探针各 25 项通过，包含版本、60 项旅程、重复自动保存、排除开发文件与隔离路径。两版任务列表完全相同，保存目录集合无交集。另跑的品牌、候选打包、包结构和验证子进程自测均通过。打包自测构造恶意重复文件名时 Python 发出预期的 ZIP 警告。

[机器记录](platform/packages.json) 包含每包 SHA-256、检查项、首启和重开结果。[观察器](platform/boot.py) 从 `verify-mac-candidate.py` 的成功回执中另复制一份 app。只在副本的 `override.cfg` 设置独立用户目录、外部观察器，使用 sandbox-exec 禁止访问日常玩家及候选目录。运行前后核对原二进制和 PCK 哈希。使用 Startup 正常入口，向视口发按键，按实验室退出流程结束进程。保留原始诊断，按进程退出码、到达实验室和无错误退出三项分别判断。

- Game 新档进入已暂停树中的 opening，视频进度超过 0.8 秒后截图并发 Esc，放行进入未暂停实验室。19/60 项可访问，完成数 0。重开不重播，已看标记为真，音效从 0.70 调为 0.37 并保持。
- Test 新档与重开都没有片头，已看标记为假，60/60 可访问，完成数 0。音效从 0.70 调为 0.23 并保持。两版均用 Enter 唤醒终端并检查首个主要操作可见。
- 起点与第七轮的进程退出码都是 0，八次均有一条 ParticlesShaderGLES3 未释放和一条 Shader RID 残留。严格观察器均以非零结束。最初执行遇到首启退出诊断就停止，改为仅在完整首启正常、且报错行与[历史记录](../20261116-final-product/native-mac.md)两条完全一致时继续重开，末尾仍判失败。缺一条、多一条、换成两个 RID、缺少有效结果均不能放行。第一轮错误日志保留在本机 `.godot/journey-mac/journey/boot-3eed*` 和 `boot-d870*`。
- 另以第七轮 Test 包做三次退出对照。保持场景、先卸载场景、仅移除四颗尘粒三种方案都等待一帧逻辑和两帧绘制再直接退出。分别确认房间与尘粒的存活状态，三次仍报相同错误。不能把延后退出作为修复。日志在 `.godot/journey-mac/art/exit-{idle,unload,dust}-*/first.log`。

**第八轮两版均通过严格退出检查。** 将四颗尘粒改为 CPU 计算后，按同一命令导出 Game 和 Test，首次和再次启动共四次。四次退出码为 0，观察器捕获的错误列表全部为空。两版的片头、任务数、音量初值与恢复值均与前文一致。Game 回执 `febb35423981`，Test 回执 `d3a76a62b6fe`，本地压缩包分别为 234,455,157 与 234,455,196 字节。最后一次导出后只有验收目录改动。

| 版别与提交 | 重开至实验室 ms | 重开帧间隔中位 / P95 ms | 重开 CPU 秒 | 重开峰值 RSS MiB |
| --- | ---: | ---: | ---: | ---: |
| Game 397f3f68 | 2623 | 16.79 / 23.78 | 4.07 | 561.27 |
| Game 83cfebc4 | 2594 | 16.70 / 22.26 | 3.94 | 543.59 |
| Game 53c6a49d | 2604 | 16.90 / 22.34 | 3.97 | 542.08 |
| Test 397f3f68 | 2612 | 16.47 / 22.70 | 4.07 | 560.77 |
| Test 83cfebc4 | 2584 | 16.74 / 22.98 | 3.99 | 542.58 |
| Test 53c6a49d | 2586 | 16.59 / 21.29 | 3.85 | 540.58 |

只比较重开，同为 2560×1440 像素、1600×900 逻辑、缩放 2，后台无焦点。首启纹理为 1600×900 或 2560×1440，未混入表内。实验室时刻取引擎启动后的 ticks，稳定后采样 60 个绘制帧间隔。CPU 时间和峰值 RSS 取整个子进程的 wait4，包含加载、截图和唤醒。每项仅一次，不能据此承诺帧率、前台表现或内存长期稳定。

### 本地复现

从仓库根执行。传入完整提交，在新输出目录构建。已有同名产物时先复用其身份检查，保留原件。下面示例以 Game 为例，换成 `test` 可复核 Test。共用的检查会核对每包自身的来源和哈希，跨平台的四包交付检查留给整合阶段。

```sh
REV=53c6a49d04327266bdb9e09937a6fae92e7ac5c1
EDITION=game
BATCH="MacAV1220-$EDITION"
LABEL="vnb-$EDITION-v0.6.1-macqa-$BATCH-$(git rev-parse --short=12 "$REV")"
python3 scripts/build-free-candidate.py --godot "$GODOT" --commit "$REV" \
  --edition "$EDITION" --platform macOS --creation-journey \
  --mac-template "$HOME/Library/Application Support/Godot/export_templates/4.7.1.stable/macos.zip" \
  --release-version v0.6.1-macqa --test-batch "$BATCH"
python3 scripts/check-candidate-identity.py "build/$LABEL"
python3 scripts/verify-mac-candidate.py --app "build/$LABEL"/macOS/*.app
# 把上一步打印的独立回执目录赋给 QA_RECEIPT。
python3 -B docs/verification/20261220-mac-av/platform/boot.py --self-test
python3 -B docs/verification/20261220-mac-av/platform/boot.py "$QA_RECEIPT"
```

## 跨进程保存与恢复

第七轮 `20261219T230454Z-2e7166b8` 同一导入工程，脚本串行运行。三个检查各用三个真实进程，全部通过。旧档写入、迁移读取、再次读取保留摘要。生成、分叉、重读验证作品身份。未完成草稿、已应用来源和空接线跨进程保持，未授予完成标志。日志分别为 `project/.godot/save-restart-3ca50ee5/`、`creation-restart-9c32fbe30fa4/` 和 `workspace-process/`。这是受控夹具，未打开玩家历史目录。

```sh
python3 scripts/verify-save-restart.py --godot "$GODOT" --project "$QA_PROJECT"
python3 scripts/verify-creation-restart.py --godot "$GODOT" --project "$QA_PROJECT"
python3 scripts/verify-chapter-workspace-restart.py --godot "$GODOT" --project "$QA_PROJECT"
```

## 输入回放和渲染专项

- 正式 `--gui --locale zh_CN` 与起点均在 CPU 简报处中断。实际点击摘要后复测中英各 776 项，详见[派生回放记录](platform/recovery.md)。未改共用测试或 CPU 初始布局。
- 第七轮 [11 组渲染补测](platform/renderer.md) 通过 8 组，含原生终端页面 58 项。第二章 UI、效率片段、CPG 回顾失败。对照起点重跑这三组，14、23、14 条断言各自的文本和顺序相同。重点检查 2-6「分而复用」在 1280×720 下看不全「查看取数」的问题。[独立运行 Windows 分支后已确认修复](platform/windows.md)。旅程 J3 的英文 2-4 诊断句仍需分别处理。
- [离线比较页](compare.html) 在独立本地无头浏览器中检查 1260 像素桌面与固定 390 像素窄屏布局。直接使用 390 宽截图遇到浏览器自身最小窗宽，改为内嵌固定宽度的文档复核。十组 A/B 原图加载、成对尺寸、原图链接、单图及分屏模式和滑杆更新均通过，五个播放器初始均未播放。首版检查误把脚本源码里的成功标记当成执行结果，复查改为等待图片载入并检查脚本替换后的正文。这里只核对交互状态，音频内容校验见[声音记录](audio.md)。

## 第八轮原生回验

在 `20261219T233937Z-db619f60` 的各个独立档运行。房间和页面详见[画面记录](visual.md)。`lab_navigation_soak-8ccb48.log` 162 项通过。中英交替、两档尺寸、减弱动态与普通模式下，反复进入档案、手册、设置和作品再按 Esc 退出，每轮最后节点数 2197，孤立节点数 0，共八轮。这里只检查节点持有，不代表所有图形与音频内存均恒定。`lab_saved_work_window-0e2a9e.log` 26 项通过。`room_av_journey-7d9e72.log` 实际纹理和逻辑根窗口均为 1280×720，中英文各 60 项往返全部通过，生成 120 张截图。逐项看图范围仍按[旅程报告](journey.md)记录，未再次人工逐图审读。补测方法为在同一固定版引擎中使用隔离副本执行相应的 `res://tests/test_*.gd`，原生参数为 `--windowed --resolution 1280x720`，脚本参数为 `--capture-size=1280x720`，最后一项另加 `--journey-audit-capture`。
