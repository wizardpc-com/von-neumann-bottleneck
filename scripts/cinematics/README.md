# 旁路 · 序章演出候选

24 秒独立镜头和原创配乐。断桥的红灯保持闪烁，旁路继电器合闸后，青色脉冲沿低桥到达远岸。短暂断声后，主塔和街区先后亮起。镜头不表现人物，也不声称玩家已修好断桥。现有四段影片、剧情触发与玩家记录保持原样。

## 离线制作

使用支持 OpenGL 3.3 的桌面环境、Python 3、NumPy、ModernGL 和 FFmpeg。静帧预览另需 Pillow。命令从仓库根目录执行，FFmpeg 需含 libx264、AAC、libtheora 和 libvorbis。文件名请选未占用的路径。

```sh
python scripts/cinematics/relay_score.py relay.wav
python scripts/cinematics/relay_film.py bypass.png --width 1280 --at 10.7 --samples 4
python scripts/cinematics/relay_film.py relay.mp4 --width 1920 --fps 30 --samples 12 --score relay.wav
ffmpeg -n -i relay.mp4 -i relay.wav -map 0:v:0 -map 1:a:0 -vf scale=1280:720:flags=lanczos -c:v libtheora -q:v 9 -c:a libvorbis -q:a 6 -pix_fmt yuv420p relay.ogv
```

可用 `--ffmpeg` 指定可执行文件。也可让渲染器直接输出 `.ogv`。首选 MP4 审片，另用 OGV 在隔离工程内验证播放。音频为 48 kHz 双声道，随机序列固定。色调映射和镜头散射在 `relay_grade.glsl` 中处理，几何、镜头、天气、水面反射和逐级送电在 `relay_film.glsl` 中计算。不同显卡与编码器可能产生细微像素差异。

## 核对镜头

| 时间 | 关键动作 |
| --- | --- |
| 0–4.5 秒 | 雨夜的高架线断开，后景能看到较低的备用线 |
| 4.5–9 秒 | 铜触点在 7.75 秒合拢，火花衰减后接通 |
| 9–14.7 秒 | 断口和旁路同框，摄影机跟随电流越过栏灯，接收器点亮 |
| 14.7–15.2 秒 | 画面切黑，配乐收住 |
| 15.2–24 秒 | 主塔先响应，沿岸和住区随后复电，水面保留反光 |

本目录只用于离线制作。程序化模型、着色器、音色和旋律随项目许可提供，无需给玩家安装制作依赖。
