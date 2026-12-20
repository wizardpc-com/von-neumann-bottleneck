# 游戏内声音与接线 · Mac

以 `397f3f68` 为起点。区间和静音优化见 `bbb38a51`，提示音见 `174264b1`，D–A–E 运行氛围见 `3df1e7c5`，房间独立候选见 `4669640f`。七种操作音已走原有调用。运行氛围仍只跟随第一章「快慢之间」和第三章「双缓冲」的真实回放。独立房间配乐候选待 Win 接入。Effects 保持默认开、0.7，Ambience 保持默认关、0.3。所有声音只响应展示状态。

## 一 · 运行氛围与性能

在 Apple M2、Godot 4.7.1 stable、原生窗口各取一次，单位为微秒。首次脚本加载、设备负载和缓存会影响时间。这里测的是具体代码段，不能外推整机帧率。

| 测点 | 起点 | 第一轮 | D–A–E 候选 |
| --- | ---: | ---: | ---: |
| 关闭氛围时挂载节点 | 42448 | 44 | 52 |
| 合并 128 对区间并逆序取 64 个窗口 | 89465 | 419 | 434 |
| 第一次开启并挂载节点 | 41842 | 42377 | 13202 |

原实现总会生成三段四秒音色，并在每帧计算所有区间对。现在默认关时跳过合成，打开后同一脚本复用波形。先求两组有序区间的交集，再二分定位回看窗口。压力样例采样和均为 `(32, 32, 16)`。调度、时间、指标、存档和判定均沿用原代码。测试补了回退、端点、重新配置和暂停拖动。

[双缓冲对照音](audio/buffers-before.wav) 用参考解运行得到 28 周期、12 周期重叠。每周期 150 ms，60 Hz 取包络，末尾留 2 秒释放。首轮前后文件 SHA-256 均为 `1cc05dc28bdb183392b8eadeabdbb38d221e4c9bbec1805bc132f37ffb35cc41`。此离线对照将声部相位对齐，设备实际启动声部的时刻可能不同。

[第二轮 D–A–E 候选](audio/buffers-after.wav) 保留运行中的 1 秒平滑。计算声部用五度，传输的 E 音稍亮，降低其增益。二次泛音每秒偏半个周期，随 2 秒调幅缓慢变化。暂停或结果过期后的释放时间常数从 1 秒缩到 0.45 秒。试听中交叠更容易分辨，尾音更快退去。最终文件峰值从 0.018525 降至 0.015625，整段 RMS 从 −44.99 降至 −47.69 dBFS，最后 1 秒从 −55.50 降至 −70.66 dBFS。保留候选。试过将传输声部再降一个八度，低音与背景过近，未采用。

波形通过一秒采样的反对称延拓生成两秒周期，再重复成现有预览所用的四秒 PCM。检查了循环端点的值和斜率、两半相等、重复访问缓存及退场。见 `20261219T214140Z-11a00bd1` 的 `room_av_audio_capture-073ba3.log`、`h:trace_ambience-4a635d.log` 和 `trace_ambience-a1ae11.log`。三轮测试均在隔离档，运行氛围测试覆盖真实双缓冲和系统回放的 Trace、收据签名及重叠指标。

## 二 · 机械反馈

同顺序试听 [原版](audio/cues-before.wav) 和 [候选](audio/cues-after.wav)。每半秒依次为接线、拒绝、运行、失败、达标、改进、保存。使用实际 AudioStreamPlayer 的单声道 PCM、-19 dB 节点增益及 0.7 总线，不额外归一化。

- 原版全部是 120 ms 的单音，失败与拒绝都低，达标与改进都高。新版用两个短促的触点音表现接线，拒绝是两次低敲，失败下行且尾音更长，达标上行两音，改进再添一个高音，保存是回落的轻响。离线试听中三音改进最容易辨出，频繁接线的短音较轻。
- 3.5 秒整组峰值从 0.017273 到 0.018372，RMS 从 −48.72 到 −51.03 dBFS。新音色冷启动每种约 0.66–2.84 ms，旧版约 0.30–0.33 ms。用首次成本换取后续采样复用。缓存限七种，未知事件保持静音。
- 同帧的运行和结果在单宿主最多占两声部，45 ms 内重复同音合并。最响单样本峰值为 0.23411，两声部同相按 Effects 满量程、节点 −19 dB 计，峰值上界为 0.0526。按样本首帧对齐，0.7 音量时运行叠加失败、达标、改进的峰值分别为 0.023957、0.023988、0.022858。此界只涵盖本宿主的操作音。检查了首尾零值、40 次密集请求、失去焦点的停止路径、静音、影片暂停与恢复、尾音释放。
- 在 `src/` 和 `experiments/` 查到 40 处调用。首次完成另有 `level_completion_overlay.gd` 的四音分解和弦，请 Win 复听与操作音的叠加。作品回访的 `experiments/creation/symbol_voice.gd` 按已保存符号发声，本次未改变映射。

### 复审修正 · 第四章重跑时的双结果音

在第四章已通关的任务中先完整运行一次，再用同一订单集跑出周期或 RAM 流量更低且仍达标的方案。`src/layout_chapter/layout_chapter.gd:477,556,562–564` 在同一帧依次请求运行、再次达标、改进。原始单声部最终只留改进，双声部初版会抢掉较早的运行音，留下两条结果音。现在同一宿主在同一帧收到 `met` 和 `improve` 时复用同一结果声部，按调用顺序保留最后一条。运行声部及达标横幅独立保留。未修改章节判断、失败提示或合成素材。若周期改善但有订单未达标，当前调用方仍会发出 `improve`，请 Win 确定其提示优先级。

`test_room_av_audio_relay` 分别检查有、无运行声部时的连续结果事件，将起播时间戳回拨至 45 ms 去重窗口之外，核对最终播放的波形及数量。原生窗口调用公开的 `Cue.met` 并检查横幅。无头测试在静音总线上调用内部声部分配函数，不代表实际设备试听。

在 `20261219T215205Z-cac77d5f` 中，旧算法对照 `h:room_av_audio_relay-019b73.log` 复现两项失败，分别为多出达标音、丢失运行音。初次修正的 `h:room_av_audio_relay-23e21e.log` 已通过这两项，但退出时有 8 个 ObjectDB 实例尚未释放。同期原生复测 `room_av_audio_relay-c362b4.log` 五秒内未取得系统前台焦点，未执行新增的原生横幅和播放断言。

用 `--headless --verbose --script res://tests/test_room_av_audio_relay.gd` 复跑两次。首次 `h:relay-before-8af0e4.log` 没有警告，第二次 `h:relay-before-f28239.log` 确认退出时剩下 5 个 AudioStreamPlaybackWAV 和 3 个 AudioStreamWAV。仅修改测试的清理过程，停止剩余声音，使用弱引用确认混音器释放全部 5 条回放，其中包含先前被替换的两条达标音。共用两秒超时，超时仍有引用则测试失败。游戏内不增加等待。随后同参数、每次新隔离目录连续五次通过，无错误、警告或泄漏，见 `h:relay-after-*.log`（`ed868f`、`45dc57`、`67a125`、`f06923`、`e9966e`）。

## 三 · 独立房间配乐

[《日班》开头 16 秒](audio/day-shift.wav) 将 D–A–E 留在第一句和回归段，中间移到 G 与 E。24 音、86.4 秒，末音完全衰减后留出约 8 秒空白。四秒 D4 采样使用轻微失谐的基音、衰减较快的泛音和短敲击。场景按谱变调，最多四声部。试听时低音较柔，开头乐句落回 D，适合与短促的终端音分开。以 Ambience 0.3 离线线性重采样，整段峰值 0.017843，减少声音动态后 0.009529，RMS 分别 −51.25 和 −55.62 dBFS。

游戏内当前没有房间配乐接线。独立宿主测试采用与实验室一致的 ALWAYS 父级，音乐子节点显式使用 PAUSABLE。覆盖连续三次释放与重建、房间隐藏、可见背景上的模态、暂停、静音、减少声音动态、焦点信号处理及整个周期的推进。加速时钟只检查排程和声部上限。额外复查了连接前的四个乐句，乐句间留白充分。长期听感、真实语言切换时的听感、耳机与扬声器差异、Windows 设备和实际影片混音仍待试听。

**Win 接线建议**。若接受这版音乐，在 `src/lab/lab_home.gd` 成员区添加第一行，在 `_build_immersive_room()` 中房间已添加后放中间两行，在 `_process_immersive_room()` 的 `room.set_interaction_enabled(...)` 后放最后一行。

```gdscript
var room_score: Node

room_score = preload("res://src/lab/audio/room_score.gd").new()
room.add_child(room_score)

room_score.set_available(not blocked and not room_focus)
```

沿用现有总线和开关即可，不要在语言重建之外额外创建播放器。`localization/game.zh_CN.po` 与 `localization/game.en.po` 的 `settings.ambience` 可改为「环境音乐与运行氛围」和 “Room music and run ambience”。`settings.ambience.help` 建议「在实验室、快慢之间与双缓冲中试听。音量独立，切到后台时静音。」及 “Listen in the lab, The Waiting Remains and the double-buffer task. Independent volume. Silent in the background.”

## 复现、来源与限制

```sh
python3 scripts/verify-project.py --godot "$GODOT" \
  --suite test_trace_ambience --suite test_prelaunch_settings \
  --suite test_room_av_audio_capture --suite test_room_av_audio_relay --suite test_room_av_audio_music
python3 docs/verification/20261220-mac-av/audio/compare.py
```

在上述命令创建、已核实数据路径的隔离副本中，为每项分配独立 `VonNeumannBottleneckChecks/<run>/<case>`。依次以 `"$GODOT" --path "$QA" --script res://tests/test_room_av_audio_capture.gd` 和 relay、music 两个同名脚本复测。保持窗口前台。捕获输出在副本 `.godot/av-audio/`。起点只复制 capture 脚本。无头模式不启动播放，也不导出提示音。

原生起点目录为 `.godot/verification/20261219T212605Z-85e7e11a`，候选为 `20261219T213434Z-f610510c`。第一次原生采样在窗口取得焦点前触发，七种音均被拦下，记录在 `room_av_audio_capture-146fc0.log`。改为最多等五秒取得焦点后，`room_av_audio_capture-e0f8c0.log`、`room_av_audio_relay-c2b99d.log` 和 `room_av_audio_music-77ff1d.log` 通过。无头另有独立通过记录。

[原生接线复测脚本](audio/verify_host.gd) 只在隔离副本的真实 Hub 下临时挂载房间配乐。终端覆盖即停、设置关闭回房、第五章影片播放时同时停止提示音和音乐、跳过后旧结果音不续播、离开场景释放宿主均通过。见候选目录 `scripts-av_music-2832b0.log` 和第二轮 `scripts-av_music-7a3de2.log`。此处直接创建影片播放器，只测暂停与跳过，未靠游玩获得触发资格。复测需保留前台焦点。

```sh
cp docs/verification/20261220-mac-av/audio/verify_host.gd "$QA/scripts/av_music.gd"
"$GODOT" --path "$QA" --script res://scripts/av_music.gd
```

追加隔离检查后，`20261219T215205Z-cac77d5f` 的 `h:trace_ambience-a89ce6.log`、`h:room_av_audio_capture-e4d8b5.log`、`h:room_av_audio_relay-7c8c10.log` 和 `h:room_av_audio_music-66830d.log` 均通过。

## 原生混音复查

[混音脚本](audio/mixer.gd) 在此 QA 进程的 Master 挂载 AudioEffectCapture，仅统计数值，不读取系统或麦克风。第三轮复测中 macOS 窗口持续失焦，首次 `scripts-mixer-fdc86d.log` 读到了 48 kHz 缓冲区，但全部电平为零。改为明确等待聚焦后，全屏、窗口和系统启动均未激活，见 `scripts-mixer-819065.log`、`scripts-mixer-0f3dc4.log`、`scripts-mixer-6ef492.log`。这一批 `scripts-av_music-390fc9.log` 记录了语言实际切换、旧播放器释放和影片成功跳过，同时启动声音和恢复播放的断言失败。不能把无声当作前台试听通过。

锁屏期间另测 Godot 内部混音。第一次从命令行参数检查后端，Godot 已消费驱动参数，`scripts-mixer-3d1b01.log` 在采样前中止。改为查询实际驱动后，`20261219T215205Z-cac77d5f/scripts-mixer-4cad42.log` 确认 Dummy、44.1 kHz。使用与运行时相同的提示音声部和波形，在夹具内给运行氛围和配乐节点设置前台状态。本次测到的是引擎总线输出，未覆盖系统设备、扬声器或真实焦点。

| 场景 | 混音峰值 |
| --- | ---: |
| 达标，Effects 0.7 / 0.35 / 0 | 0.018387 / 0.009194 / 0 |
| Effects 1.0，连续 16 次操作 | 0.034256 |
| 计算与传输重叠 / 失焦处理后 | 0.009642 / 0 |
| 房间首音 / 房间被覆盖后 | 0.014498 / 0 |

```sh
cp docs/verification/20261220-mac-av/audio/mixer.gd "$QA/scripts/mixer.gd"
"$GODOT" --path "$QA" --audio-driver Dummy --windowed --resolution 1280x720 \
  --script res://scripts/mixer.gd -- --capture-size=1280x720 --mix-fixture
```

在可取得原生前台焦点的隔离副本里去掉 `--audio-driver Dummy` 和 `--mix-fixture`，复测正常事件调用与设备后端。

谱面、合成器及 WAV 为本轮原创，无第三方音源，随项目 MIT 许可。运行时仅使用 Godot。`python3 docs/verification/20261220-mac-av/audio/make_note.py` 可重建 `assets/audio/ceramic-d4.wav`。试听比较基于导出文件，不代表实机外放或真人长时体验。CG 影片和片内音乐均保持原样。
