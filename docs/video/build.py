"""Renders the two videos from their scripts.

    python docs/video/build.py tanitim --clips <folder> --voice <folder> --out <file.mp4>
    python docs/video/build.py anlatim --clips <folder> --out <file.mp4>

The promo video gets the synthetic voice and captions. The explanation video is silent and
comes with an .srt and a timed script, so it can be narrated over. Needs Edge or Chrome,
ffmpeg (FFMPEG=<path>) and `pip install pygments`. Clips are phone or desktop recordings.
"""
import argparse
import html
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

from pygments import highlight
from pygments.formatters import HtmlFormatter
from pygments.lexers import get_lexer_for_filename

HERE = Path(__file__).parent
ROOT = HERE.parent.parent
FFMPEG = os.environ.get("FFMPEG", "ffmpeg")
FFPROBE = str(Path(FFMPEG).with_name("ffprobe.exe")) if "FFMPEG" in os.environ else "ffprobe"
BROWSER = next(
    p for p in (
        r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
        r"C:\Program Files\Google\Chrome\Application\chrome.exe",
    ) if Path(p).exists()
)
FPS = 30
WORDS_PER_MINUTE = 122
CSS = f"""
@font-face {{ font-family: SG; src: url('{(ROOT / "packages/ui/fonts/SpaceGrotesk.ttf").as_uri()}'); font-weight: 300 700; }}
@font-face {{ font-family: Inter; src: url('{(ROOT / "packages/ui/fonts/Inter.ttf").as_uri()}'); font-weight: 100 900; }}
* {{ box-sizing: border-box; margin: 0; }}
body {{ width: 1920px; height: 1080px; overflow: hidden; font-family: Inter; background: #16211f; color: #f3f5f0; }}
h1, h2 {{ font-family: SG; font-weight: 600; letter-spacing: -.01em; }}
"""


def run(*args: str) -> None:
    result = subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if result.returncode:
        sys.exit(f"{Path(args[0]).name} failed:\n{result.stderr[-2000:]}")


def duration(path: Path) -> float:
    out = subprocess.run(
        [FFPROBE, "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
        capture_output=True, text=True, check=True,
    )
    return float(out.stdout)


def page(body: str, out: Path, transparent: bool = False) -> None:
    source = out.with_suffix(".html")
    extra = "body{background:transparent!important}" if transparent else ""
    source.write_text(
        f"<!doctype html><meta charset=utf-8><style>{CSS}{extra}</style>{body}", encoding="utf-8"
    )
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
        run(
            BROWSER, "--headless=new", "--disable-gpu", "--hide-scrollbars",
            f"--user-data-dir={profile}", "--window-size=1920,1080",
            "--force-device-scale-factor=1", "--virtual-time-budget=4000",
            *(["--default-background-color=00000000"] if transparent else []),
            f"--screenshot={out}", source.as_uri(),
        )


def code_slide(spec: str, out: Path) -> None:
    name, needle = spec.split("@", 1)
    path = ROOT / name
    lines = path.read_text(encoding="utf-8").split("\n")
    at = next((i for i, line in enumerate(lines) if needle in line), None)
    if at is None:
        sys.exit(f"not found: {needle} in {name}")
    start = at
    while start and lines[start - 1].lstrip().startswith(("///", "//", "#")) and at - start < 6:
        start -= 1
    shown = lines[start:start + 24]
    lexer = get_lexer_for_filename(path.name, stripnl=False)
    formatter = HtmlFormatter(style="material", nowrap=True)
    numbered = "\n".join(
        f'<i>{start + 1 + i}</i>{line}'
        for i, line in enumerate(highlight("\n".join(shown), lexer, formatter).rstrip("\n").split("\n"))
    )
    page(
        f"<style>{formatter.get_style_defs('pre')} body{{background:#101917}} "
        ".bar{height:92px;padding:0 64px;display:flex;align-items:center;gap:20px;background:#0f5e52;font:600 30px SG}"
        ".bar span{font:400 24px Consolas;color:#d5e6e1} pre{padding:34px 64px;font:29px/40px Consolas;background:none!important}"
        "pre i{display:inline-block;width:84px;color:#5f736c;font-style:normal}</style>"
        f"<div class=bar>{html.escape(name.split('/')[-1])}<span>{html.escape(name)}</span></div>"
        f"<pre>{numbered}</pre>",
        out,
    )


def still(image: Path, seconds: float, out: Path) -> None:
    run(
        FFMPEG, "-y", "-loop", "1", "-framerate", str(FPS), "-t", f"{seconds:.3f}", "-i", str(image),
        "-vf", f"fade=t=in:d=0.25,fade=t=out:st={max(0, seconds - .25):.3f}:d=0.25,format=yuv420p",
        "-c:v", "libx264", "-crf", "18", "-preset", "veryfast", "-r", str(FPS), str(out),
    )


def clip_scene(clip: Path, title: str, seconds: float, out: Path, work: Path, start: float) -> None:
    """Puts a recording on the project background, with a rounded frame and a text."""
    probe = subprocess.run(
        [FFPROBE, "-v", "error", "-select_streams", "v", "-show_entries", "stream=width,height",
         "-of", "csv=p=0", str(clip)], capture_output=True, text=True, check=True,
    ).stdout.strip().split(",")
    width, height = int(probe[0]), int(probe[1])
    portrait = height > width
    box_h = 1000 if portrait else round(1500 * height / width)
    box_w = round(box_h * width / height) if portrait else 1500
    if not portrait and box_h > 860:
        box_h, box_w = 860, round(860 * width / height)
    box_w, box_h = box_w // 2 * 2, box_h // 2 * 2
    x = 1920 - box_w - 220 if portrait else (1920 - box_w) // 2
    y = (1080 - box_h) // 2 if portrait else 1080 - box_h - 50
    text = (
        f"<h1 style='position:absolute;left:150px;top:0;height:1080px;width:{x - 270}px;display:flex;"
        f"align-items:center;font-size:76px;line-height:1.12'>{html.escape(title)}</h1>" if portrait else
        f"<h1 style='position:absolute;left:0;top:0;width:1920px;height:{y}px;display:flex;align-items:center;"
        f"justify-content:center;text-align:center;font-size:54px'>{html.escape(title)}</h1>"
    )
    back = work / f"{out.stem}-back.png"
    page(text, back)
    mask = work / f"{out.stem}-mask.png"
    page(
        "<style>body{background:#000!important}</style>"
        f"<div style='width:{box_w}px;height:{box_h}px;background:#fff;border-radius:{34 if portrait else 20}px'></div>",
        mask,
    )
    length = duration(clip) - start
    pad = f",tpad=stop_mode=clone:stop_duration={max(0, seconds - length) + .1:.3f}"
    run(
        FFMPEG, "-y", "-loop", "1", "-framerate", str(FPS), "-i", str(back), "-ss", str(start), "-i", str(clip),
        "-loop", "1", "-framerate", str(FPS), "-i", str(mask), "-filter_complex",
        f"[1:v]fps={FPS},scale={box_w}:{box_h}{pad},setsar=1[c];[2:v]crop={box_w}:{box_h}:0:0,format=gray[m];"
        f"[c][m]alphamerge[r];[0:v][r]overlay={x}:{y}:shortest=0,fade=t=in:d=0.25,"
        f"fade=t=out:st={max(0, seconds - .25):.3f}:d=0.25,format=yuv420p[v]",
        "-map", "[v]", "-t", f"{seconds:.3f}", "-c:v", "libx264", "-crf", "18", "-preset", "veryfast",
        "-r", str(FPS), str(out),
    )


def stamp(seconds: float, srt: bool = True) -> str:
    ms = round(seconds * 1000)
    base = f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02}"
    return f"{base},{ms % 1000:03}" if srt else base[3:]


def scenes_of(name: str) -> list[dict]:
    if name == "tanitim":
        return json.loads((HERE / "tanitim.json").read_text(encoding="utf-8"))
    text = (HERE / "anlatim.md").read_text(encoding="utf-8")
    return [
        {"id": m[1], "gorsel": m[2], "ses": m[3].strip()}
        for m in re.finditer(r"^## (\w+) \[([^\n]+)\]\n(.*?)(?=^## |\Z)", text, re.M | re.S)
    ]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("name", choices=["tanitim", "anlatim"])
    parser.add_argument("--clips", type=Path, required=True)
    parser.add_argument("--voice", type=Path)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--only", help="comma separated scene IDs, for a quick look")
    args = parser.parse_args()
    logo = (ROOT / "packages/ui/assets/logo.png").as_uri()
    slides = {
        f.stem: f.read_text(encoding="utf-8").replace("@@LOGO@@", logo)
        for f in (HERE / "slaytlar").glob("*.html")
    }
    titles = json.loads((HERE / "basliklar.json").read_text(encoding="utf-8"))
    scenes = scenes_of(args.name)
    if args.only:
        scenes = [s for s in scenes if s["id"] in args.only.split(",")]
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as folder:
        work = Path(folder)
        parts, voices, srt, script, now = [], [], [], [], 0.0
        for index, scene in enumerate(scenes, 1):
            kind, _, value = scene["gorsel"].partition(":")
            voice = args.voice / f"{scene['id']}.wav" if args.voice else None
            if voice:
                seconds = duration(voice) + .9
            else:
                seconds = len(scene["ses"].split()) * 60 / WORDS_PER_MINUTE + 2.5
            if kind == "clip" and not voice:
                seconds = max(seconds, duration(args.clips / f"{value}.mp4") + .5)
            out = work / f"{scene['id']}.mp4"
            if kind == "clip":
                title = scene.get("altyazi") or titles[value]
                clip_scene(args.clips / f"{value}.mp4", title, seconds, out, work, scene.get("bas", 0))
            else:
                image = work / f"{scene['id']}.png"
                if kind == "kod":
                    code_slide(value, image)
                else:
                    page(slides[value or kind], image)
                still(image, seconds, out)
            parts.append(out)
            voices.append((voice, seconds))
            srt.append(f"{index}\n{stamp(now)} --> {stamp(now + seconds)}\n{scene['ses']}\n")
            script.append(f"[{stamp(now, False)} - {stamp(now + seconds, False)}]\n{scene['ses']}\n")
            now += seconds
            print(scene["id"], f"{seconds:.1f}s", flush=True)
        listing = work / "list.txt"
        listing.write_text("".join(f"file '{p.as_posix()}'\n" for p in parts), encoding="utf-8")
        silent = work / "silent.mp4"
        run(FFMPEG, "-y", "-f", "concat", "-safe", "0", "-i", str(listing), "-c", "copy", str(silent))
        args.out.parent.mkdir(parents=True, exist_ok=True)
        if args.voice:
            inputs, graph = [], ""
            for i, (voice, seconds) in enumerate(voices):
                inputs += ["-i", str(voice)]
                graph += f"[{i + 1}:a]aresample=48000,adelay=350:all=1,apad,atrim=0:{seconds:.3f},asetpts=N/SR/TB[a{i}];"
            graph += "".join(f"[a{i}]" for i in range(len(voices)))
            graph += f"concat=n={len(voices)}:v=0:a=1,loudnorm=I=-16:TP=-1.5[a]"
            run(FFMPEG, "-y", "-i", str(silent), *inputs, "-filter_complex", graph, "-map", "0:v",
                "-map", "[a]", "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", str(args.out))
        else:
            run(FFMPEG, "-y", "-i", str(silent), "-c", "copy", "-movflags", "+faststart", str(args.out))
        args.out.with_suffix(".srt").write_text("\n".join(srt), encoding="utf-8")
        args.out.with_suffix(".txt").write_text("\n".join(script), encoding="utf-8")
    print(args.out, stamp(now, False))


if __name__ == "__main__":
    main()
