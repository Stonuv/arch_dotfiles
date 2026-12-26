"""Generate the Ayu Mirage two-step theme and an optional desktop preview."""
import argparse
import math
from pathlib import Path
import shutil
import subprocess
import json

base = Path(__file__).resolve().parents[2]
palette = json.loads((base / ".config/ayu/palette.json").read_text())
bg, sky, gold, blue, mint, text, dim = [palette[k][0] for k in
    ("base", "background", "accent", "blue", "mint", "text", "border")]


def svg(w, h, body):
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}">{body}</svg>'


def png(path, content):
    subprocess.run(["rsvg-convert", "-o", str(path)], input=content, text=True, check=True)


def frame(n):
    phase = n * math.tau / 30
    dots = ""
    for i in range(7):
        a = (1 + math.cos(phase - (i - 3) * .75)) / 2
        dots += f'<circle cx="{98 + 14*i}" cy="180" r="{2 + 1.4*a}" opacity="{.22+.78*a}" fill="#{gold}"/>'
    return f"""
    <circle cx="158" cy="48" r="32" fill="#{gold}" opacity=".085"/>
    <circle cx="158" cy="48" r="23" fill="#{gold}"/>
    <path d="M56 110L120 32L174 104L140 85L120 57Z" fill="#{blue}"/>
    <path d="M118 109L177 63L224 110L177 85Z" fill="#{mint}"/>
    <path d="M56 110L120 57L95 99Z" fill="#{blue}" opacity=".35"/>
    <text x="142" y="146" font-family="Noto Sans" font-weight="600" font-size="16"
          text-anchor="middle" letter-spacing="5" fill="#{text}">ARCH LINUX</text>
    {dots}"""


def render(dest, source):
    dest.mkdir(parents=True, exist_ok=True)
    for name in ("bullet", "capslock", "entry", "keyboard", "keymap-render", "lock"):
        shutil.copyfile(source / (name + ".png"), dest / (name + ".png"))
    for i in range(30):
        png(dest / f"throbber-{i+1:04}.png", svg(280, 210, frame(i)))
    # Keep Plymouth's native prompt handling and offline update modes.
    template = (source / "spinner.plymouth").read_text()
    modes = template[template.index("[boot-up]"):]
    (dest / "ayu-mirage.plymouth").write_text(f"""[Plymouth Theme]
Name=Ayu Mirage
Description=Mountain sunrise with a pulsing activity indicator
ModuleName=two-step

[two-step]
ImageDir=/usr/share/plymouth/themes/ayu-mirage
Font=Noto Sans 12
MonospaceFont=monospace 12
HorizontalAlignment=.5
VerticalAlignment=.5
DialogHorizontalAlignment=.5
DialogVerticalAlignment=.5
MessageBelowAnimation=true
BackgroundStartColor=0x{sky}
BackgroundEndColor=0x{bg}
ProgressBarBackgroundColor=0x{dim}
ProgressBarForegroundColor=0x{gold}
Transition=none
TransitionDuration=0.0

{modes}""")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("dest", type=Path)
    parser.add_argument("--source", type=Path, default=Path("/usr/share/plymouth/themes/spinner"))
    parser.add_argument("--preview", action="store_true")
    args = parser.parse_args()
    if args.preview:
        args.dest.mkdir(parents=True, exist_ok=True)
        for i in range(30):
            png(args.dest / f"frame-{i:02}.png", svg(1280, 800, f"""
            <defs><linearGradient id="sky" x2="0" y2="1"><stop stop-color="#{sky}"/>
            <stop offset="1" stop-color="#{bg}"/></linearGradient></defs>
            <rect width="1280" height="800" fill="url(#sky)"/>
            <g transform="translate(500 295)">{frame(i)}</g>"""))
    else:
        render(args.dest, args.source)
