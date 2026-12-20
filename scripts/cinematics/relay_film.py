"""Render a deterministic 24 s offline cinematic with OpenGL and FFmpeg."""
import argparse
from pathlib import Path
import subprocess
import time

import moderngl as gl


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("output", type=Path)
    ap.add_argument("--ffmpeg", default="ffmpeg")
    ap.add_argument("--score", type=Path)
    ap.add_argument("--width", default=1600, type=int)
    ap.add_argument("--fps", default=30, type=int)
    ap.add_argument("--at", type=float, help="Render a single still using Pillow")
    ap.add_argument("--samples", type=int, default=2)
    args = ap.parse_args()
    if args.width % 32 or args.width < 320 or not 1 <= args.samples <= 16 or not 1 <= args.fps <= 60:
        ap.error("Use a width divisible by 32, 1–16 samples and 1–60 fps")
    w, h = args.width, args.width * 9 // 16
    ctx = gl.create_standalone_context(require=330)
    vert = """#version 330
    void main(){gl_Position=vec4(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.,0.,1.);}"""
    src = Path(__file__).with_suffix(".glsl").read_text(encoding="utf8")
    shader = ctx.program(vertex_shader=vert, fragment_shader=src)
    shader["size"] = w, h
    shader["samples"] = args.samples
    shader["fps"] = args.fps
    vao = ctx.vertex_array(shader, [])
    linear = ctx.texture((w, h), 4, dtype="f2")
    linear.repeat_x = linear.repeat_y = False
    scene = ctx.framebuffer(color_attachments=[linear])
    grade = Path(__file__).with_name("relay_grade.glsl").read_text(encoding="utf8")
    post = ctx.program(vertex_shader=vert, fragment_shader=grade)
    post["size"] = w, h
    post["negative"] = 0
    lens = ctx.vertex_array(post, [])
    fbo = ctx.simple_framebuffer((w, h), components=3)

    def render(t):
        shader["time"] = post["time"] = t
        scene.use()
        vao.render(vertices=3)
        linear.build_mipmaps()
        fbo.use()
        linear.use(location=0)
        lens.render(vertices=3)
        return fbo.read(components=3, alignment=1)

    args.output.parent.mkdir(parents=True, exist_ok=True)
    if args.at is not None:
        from PIL import Image
        Image.frombytes("RGB", (w, h), render(args.at)).save(args.output)
        return
    cmd = [args.ffmpeg, "-nostdin", "-v", "error", "-n", "-f", "rawvideo", "-pix_fmt", "rgb24",
           "-s", f"{w}x{h}", "-framerate", str(args.fps), "-i", "pipe:0"]
    if args.score:
        cmd += ["-i", str(args.score), "-map", "0:v", "-map", "1:a"]
    if args.output.suffix == ".ogv":
        cmd += ["-c:v", "libtheora", "-q:v", "9", "-c:a", "libvorbis", "-q:a", "6"]
    else:
        cmd += ["-c:v", "libx264", "-crf", "16", "-preset", "fast", "-threads", "4",
                "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart"]
    cmd += ["-pix_fmt", "yuv420p", str(args.output)]
    start = time.monotonic()
    with subprocess.Popen(cmd, stdin=subprocess.PIPE) as proc:
        for i in range(24 * args.fps):
            proc.stdin.write(render(i / args.fps))
            if i % args.fps == 0:
                print(f"{i // args.fps:2d}s  elapsed {time.monotonic() - start:.1f}s", flush=True)
        proc.stdin.close()
        if proc.wait():
            raise SystemExit("FFmpeg encoding failed")


if __name__ == "__main__":
    main()
