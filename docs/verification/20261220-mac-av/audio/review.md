# Windows 快速试听与回退

[原接线说明](../audio.md)里的 [verify_host.gd](verify_host.gd) 在找不到配乐节点时会主动挂载一个。因此它适合接线前试听，即使忘记在游戏中接线也可能通过。接线后用下方严格版本，首次进房和切换语言后都必须已有且仅有一个房间配乐节点。

## 先听素材

保持同一设备、同一音量。按顺序比较 [旧提示](cues-before.wav)、[新提示](cues-after.wav)、[旧双缓冲](buffers-before.wav)、[新双缓冲](buffers-after.wav)，再听 [《日班》开头](day-shift.wav)。七种提示依次为接线、拒绝、运行、失败、达标、改进、保存。

从仓库根运行 `python -B docs/verification/20261220-mac-av/audio/review.py`，只读检查交付的 PCM。已复核七个新提示的半秒片段首采样和末 100 ms 均为零。双缓冲最后一秒从 −55.50 降到 −70.66 dBFS，末采样由 50 降至 0。该对照片段含运行和释放，不应首尾循环播放。运行时循环的是三个四秒波形，接缝斜率和两半重合检查见 `tests/test_trace_ambience.gd:50–55` 与 `20261219T214140Z-11a00bd1/h:trace_ambience-4a635d.log`。

《日班》末音从第 70 秒开始，以半速播放四秒素材，第 78 秒结束，至周期结束还有 8.4 秒。另以原始 PCM 线性重采样复算了开头 16 秒，与提交的样品逐采样相同。设备端另有 Godot 音频导入、混音和系统输出，试听样品不代表它们的实际电平。

## 在隔离工程比较

使用 Godot 4.7.1 stable，每次从 `scripts/verify-project.py` 得到对应代码的新工程。下面的 PowerShell 变量 `$GODOT` 指向引擎，`$QA` 指向本次验证目录下的 `project`。确认工程使用 `VonNeumannBottleneckChecks/` 独立用户目录并保持前台。两次各用一份新副本，脚本会在副本中调整声音和切换语言。

接线前让测试宿主临时挂载，或直接播放上述样品。

```powershell
$audio = 'docs/verification/20261220-mac-av/audio'
Copy-Item "$audio/verify_host.gd" "$QA/scripts/av_music.gd"
& $GODOT --path $QA --script res://scripts/av_music.gd
```

接线后在新副本用实际房间节点。生成器只向标准输出写 GDScript。严格版还会弹出退出确认，核对房间可见时音乐已停，然后取消。已在临时集成副本演练节点合同。Windows 整合后的实际设备仍待复测。

```powershell
$audio = 'docs/verification/20261220-mac-av/audio'
$probe = python -B "$audio/review.py" --integrated-probe
if ($LASTEXITCODE -ne 0) { throw 'Failed to generate the integrated score probe' }
$probe | Set-Content -Encoding ascii "$QA/scripts/av_integrated.gd"
& $GODOT --path $QA --script res://scripts/av_integrated.gd
```

- 在普通隔离启动中另查默认关闭。打开 Ambience 并设为 0.3 后回房，第一音约在 1.2 秒出现。确认框、终端、设置、窗口失焦和影片应停播。跳过影片后旧结果音不能重播。回房时等下一音，乐句之间本就有休止。
- Effects 管操作音、完成和弦及影片，Ambience 管房间配乐和第一章、第三章的运行氛围。分别调零，再恢复。不要靠关 Effects 来隔离影片与提示音，它们共用总线。实际调用见 `src/ui/cinematic_player.gd:75–95`、`src/ui/level_completion_overlay.gd:270–278`、`src/system_lab/system_lab.gd:344`、`src/overlap_chapter/overlap_chapter.gd:138`。第四章首次通关时完成和弦仍可与结果音叠加，建议在此处试听层次。
- 临时静音可关 Ambience，同时会关闭运行氛围。只撤回房间配乐时，在 Windows 接线提交中撤掉 `lab_home.gd` 的成员、挂载、可用性更新，并还原两种语言的设置文案。保留现有总线、运行氛围、操作音及玩家设置。回退后用普通游戏确认房间静音、双缓冲照常发声。临时挂载脚本仍会有音乐，不能据此判断回退失败。

## Mac 临时集成演练

两份全新隔离工程源自 `20261219T230454Z-2e7166b8`。第一份原样保留，严格探针按预期报 `Expected one integrated room score, found 0` 并退出 1。第二份只在临时副本按上文给出的成员、挂载与可用性更新接线。初建与换语言后都找到唯一的 `/root/PrototypeHub/Laboratory/ImmersiveRoom/RoomScore`，打开确认、取消、终端覆盖、设置、第五章影片接手、跳过、旧结果音不续播和宿主释放均符合预期，退出 0。未把临时接线写进产品或导出包。

本机日志为 `.godot/journey-mac/integration-de71678490e6455585a48f69ba6b88e2/` 下的 `unwired.log`、`wired.log` 和 `result.json`。两份演练均用真实渲染窗口、Dummy 声音驱动。锁屏期间仅在派生探针内调用配乐节点的 `_gain_focus()` 和提示音内部 `_play_relay()`，模拟前台可播放条件。未模拟系统焦点事件或改动设备设置。生成的严格版仍要求实际前台焦点和公开播放路径。
