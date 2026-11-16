#!/usr/bin/env python3
"""Render a KDE splash QML file to video, frame-exact.

The splash files expose `externalClock`, `stage` and `tick(dt)`, so the
renderer drives the clock itself and simulates ksplash's stage messages.
Run under a real (or virtual) X display so Qt Quick renders with OpenGL:

    xvfb-run -s "-screen 0 1920x1080x24" python3 render_preview.py Splash.qml out.mp4
"""
import argparse
import subprocess
import sys

from PySide6.QtCore import Q_ARG, QDate, QDateTime, QMetaObject, QTime, QUrl, Qt, qInstallMessageHandler
from PySide6.QtGui import QGuiApplication, QImage
from PySide6.QtQuick import QQuickView

ap = argparse.ArgumentParser()
ap.add_argument("qml")
ap.add_argument("out")
ap.add_argument("--size", default="1920x1200")
ap.add_argument("--fps", type=int, default=60)
# seconds at which ksplash advances to stage 2, 3, 4, 5 (stage 6 = quit)
ap.add_argument("--stages", default="0.5,1.7,3.0,5.2")
ap.add_argument("--tail", type=float, default=1.1, help="seconds rendered after the outro starts")
ap.add_argument("--stills", default="", help="comma-separated times to also save as PNG")
ap.add_argument("--crf", default="17")
ap.add_argument("--preset", default="veryfast")
args = ap.parse_args()

problems = []
def handler(mode, ctx, msg):
    problems.append(msg)
    print("QML:", msg, file=sys.stderr)
qInstallMessageHandler(handler)

w, h = map(int, args.size.split("x"))
app = QGuiApplication(sys.argv)
view = QQuickView()
view.setResizeMode(QQuickView.SizeRootObjectToView)
view.setInitialProperties({"externalClock": True})
view.setSource(QUrl.fromLocalFile(args.qml))
if view.status() != QQuickView.Ready:
    for e in view.errors():
        print("ERROR:", e.toString(), file=sys.stderr)
    sys.exit(1)
view.resize(w, h)
view.show()
root = view.rootObject()
root.setProperty("width", w)
root.setProperty("height", h)
for _ in range(5):
    app.processEvents()
if root.metaObject().indexOfProperty("fixedTime") >= 0:
    root.setProperty("fixedTime", QDateTime(QDate(2026, 11, 9), QTime(7, 42)))

stage_times = [float(x) for x in args.stages.split(",")]
stills = sorted(float(x) for x in args.stills.split(",") if x)
dt = 1.0 / args.fps

ff = subprocess.Popen([
    "ffmpeg", "-loglevel", "error", "-y",
    "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{w}x{h}", "-r", str(args.fps), "-i", "-",
    "-c:v", "libx264", "-preset", args.preset, "-crf", args.crf, "-tune", "animation", "-pix_fmt", "yuv420p",
    "-movflags", "+faststart", args.out,
], stdin=subprocess.PIPE)

frame = 0
t = 0.0
end_at = None
while True:
    stage = 1 + sum(1 for s in stage_times if t >= s)
    root.setProperty("stage", stage)
    QMetaObject.invokeMethod(root, "tick", Q_ARG("QVariant", dt))  # advances root.t + progress
    t += dt
    outro_start = root.property("outroStart")
    if end_at is None and outro_start >= 0:
        end_at = outro_start + args.tail
    img = view.grabWindow().convertToFormat(QImage.Format_RGBA8888)
    if img.width() != w or img.height() != h:
        img = img.scaled(w, h, Qt.IgnoreAspectRatio, Qt.SmoothTransformation)
    ff.stdin.write(bytes(img.constBits()))
    while stills and t >= stills[0]:
        img.save(f"{args.out.rsplit('.', 1)[0]}_{stills.pop(0):.1f}s.png")
    frame += 1
    if end_at is not None and t >= end_at:
        break
    if t > 30:
        break

ff.stdin.close()
ff.wait()
print(f"rendered {frame} frames ({t:.2f}s), {len(problems)} QML messages")
