#!/usr/bin/env python3
"""HarmonyOS emulator UI automation helper for Misty Files (hdc + uitest).

Usage (examples):
  python scripts/ui_auto.py layout
  python scripts/ui_auto.py tap-text "开始调查"
  python scripts/ui_auto.py tap-text "调查 >" --nth 0
  python scripts/ui_auto.py tap-xy 630 2100
  python scripts/ui_auto.py swipe-up
  python scripts/ui_auto.py shot path/to/file.jpeg
  python scripts/ui_auto.py start
  python scripts/ui_auto.py stop
"""
import argparse
import json
import os
import subprocess
import sys
import tempfile
import time

HDC = r"E:\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
BUNDLE = "com.example.examproject"
ABILITY = "EntryAbility"


def run_hdc(args, timeout=30, check=False):
    proc = subprocess.run([HDC] + args, capture_output=True, timeout=timeout)
    out = proc.stdout.decode("utf-8", errors="replace") + proc.stderr.decode("utf-8", errors="replace")
    if check and proc.returncode != 0:
        raise RuntimeError(f"hdc failed: {args}\n{out}")
    return out


def shell(cmd, timeout=30):
    return run_hdc(["shell", cmd], timeout=timeout)


def start_app():
    shell(f"aa force-stop {BUNDLE}")
    return shell(f"aa start -a {ABILITY} -b {BUNDLE}")


def stop_app():
    return shell(f"aa force-stop {BUNDLE}")


def dump_layout():
    remote = "/data/local/tmp/ui_layout.json"
    shell(f"uitest dumpLayout -p {remote}")
    tmp = os.path.join(tempfile.gettempdir(), "misty_ui_layout.json")
    if os.path.exists(tmp):
        os.remove(tmp)
    out = run_hdc(["file", "recv", remote, tmp])
    if not os.path.exists(tmp):
        raise RuntimeError(f"layout dump failed: {out}")
    with open(tmp, "r", encoding="utf-8") as f:
        return json.load(f)


def iter_nodes(node):
    yield node
    for child in node.get("children", []) or []:
        yield from iter_nodes(child)


def parse_bounds(bound_str):
    # "[x1,y1][x2,y2]"
    try:
        left, rest = bound_str.split("]", 1)
        x1, y1 = left.lstrip("[").split(",")
        x2, y2 = rest.lstrip("[").rstrip("]").split(",")
        return int(x1), int(y1), int(x2), int(y2)
    except Exception:
        return None


def find_text_nodes(layout, needle, exact=False):
    matches = []
    for node in iter_nodes(layout):
        attrs = node.get("attributes", {})
        text = attrs.get("text", "")
        if not text:
            continue
        if exact:
            ok = text.strip() == needle
        else:
            ok = needle in text
        if ok:
            bounds = parse_bounds(attrs.get("bounds", ""))
            if bounds and bounds[2] > bounds[0] and bounds[3] > bounds[1]:
                matches.append((text, bounds, attrs))
    return matches


def tap_xy(x, y):
    return shell(f"uitest uiInput click {int(x)} {int(y)}")


def tap_text(needle, exact=False, nth=0, pick="first"):
    layout = dump_layout()
    matches = find_text_nodes(layout, needle, exact=exact)
    if not matches:
        raise RuntimeError(f"text not found on screen: {needle!r}")
    visible = [(t, b, a) for (t, b, a) in matches if b[1] >= 126]
    if not visible:
        visible = matches
    if pick == "smallest":
        visible.sort(key=lambda m: (m[1][2] - m[1][0]) * (m[1][3] - m[1][1]))
    elif pick == "largest":
        visible.sort(key=lambda m: -((m[1][2] - m[1][0]) * (m[1][3] - m[1][1])))
    elif pick == "lowest":
        visible.sort(key=lambda m: -m[1][1])
    elif pick == "highest":
        visible.sort(key=lambda m: m[1][1])
    else:
        visible.sort(key=lambda m: (m[1][1], m[1][0]))
    text, bounds, _ = visible[min(nth, len(visible) - 1)]
    cx, cy = (bounds[0] + bounds[2]) // 2, (bounds[1] + bounds[3]) // 2
    tap_xy(cx, cy)
    return text, (cx, cy), len(visible)


def screenshot(local_path):
    remote = "/data/local/tmp/misty_shot.jpeg"
    shell(f"snapshot_display -f {remote}")
    out = run_hdc(["file", "recv", remote, os.path.abspath(local_path)])
    if not os.path.exists(local_path):
        raise RuntimeError(f"screenshot failed: {out}")
    return local_path


def swipe(x1, y1, x2, y2, speed=800):
    return shell(f"uitest uiInput swipe {x1} {y1} {x2} {y2} {speed}", timeout=30)


def swipe_up(distance=700):
    return swipe(630, 1900, 630, 1900 - distance, 900)


def swipe_down(distance=700):
    return swipe(630, 1000, 630, 1000 + distance, 900)


def swipe_left():
    return swipe(1100, 1100, 300, 1100, 900)


def swipe_right():
    return swipe(200, 1100, 1000, 1100, 900)


def main():
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="cmd", required=True)
    sub.add_parser("layout")
    sub.add_parser("start")
    sub.add_parser("stop")
    p_tap = sub.add_parser("tap-text")
    p_tap.add_argument("text")
    p_tap.add_argument("--exact", action="store_true")
    p_tap.add_argument("--nth", type=int, default=0)
    p_tap.add_argument("--pick", default="first")
    p_xy = sub.add_parser("tap-xy")
    p_xy.add_argument("x", type=int)
    p_xy.add_argument("y", type=int)
    p_shot = sub.add_parser("shot")
    p_shot.add_argument("path")
    subs = sub.add_parser("swipe")
    subs.add_argument("direction", choices=["up", "down", "left", "right"])
    p_wait = sub.add_parser("wait-text")
    p_wait.add_argument("text")
    p_wait.add_argument("--timeout", type=float, default=10)
    sub.add_parser("texts")
    args = parser.parse_args()

    if args.cmd == "layout":
        print(json.dumps(dump_layout(), ensure_ascii=False)[:4000])
    elif args.cmd == "start":
        print(start_app())
    elif args.cmd == "stop":
        print(stop_app())
    elif args.cmd == "tap-text":
        text, point, count = tap_text(args.text, exact=args.exact, nth=args.nth, pick=args.pick)
        print(f"tapped {text!r} at {point} (matches={count})")
    elif args.cmd == "tap-xy":
        print(tap_xy(args.x, args.y))
    elif args.cmd == "shot":
        print(screenshot(args.path))
    elif args.cmd == "swipe":
        if args.direction == "up":
            print(swipe_up())
        elif args.direction == "down":
            print(swipe_down())
        elif args.direction == "left":
            print(swipe_left())
        else:
            print(swipe_right())
    elif args.cmd == "wait-text":
        deadline = time.time() + args.timeout
        while time.time() < deadline:
            layout = dump_layout()
            if find_text_nodes(layout, args.text):
                print(f"found: {args.text}")
                return
            time.sleep(0.6)
        raise SystemExit(f"timeout waiting for text: {args.text}")
    elif args.cmd == "texts":
        layout = dump_layout()
        seen = []
        for node in iter_nodes(layout):
            attrs = node.get("attributes", {})
            text = attrs.get("text", "")
            bounds = attrs.get("bounds", "")
            if text and bounds and bounds.startswith("[") and int(bounds.split(",")[1].split("]")[0]) >= 126:
                seen.append(f"{text!r} {bounds}")
        print("\n".join(seen))


if __name__ == "__main__":
    main()
