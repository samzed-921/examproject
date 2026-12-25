#!/usr/bin/env python3
"""Drive the Misty Files app through a complete true-ending playthrough on the emulator.

Captures key screenshots to docs/screenshots and (optionally) a screen recording
from real emulator frames to docs/demo.mp4.
"""
import argparse
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ui_auto as ui  # noqa: E402

try:
    sys.stdout.reconfigure(encoding="utf-8")
    sys.stderr.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, "docs", "screenshots")


def log(msg):
    print(f"[playthrough] {msg}", flush=True)


def within_viewport(bounds, y_min=160, y_max=2560):
    return bounds and y_min <= (bounds[1] + bounds[3]) // 2 <= y_max


def matches(needle, exact=False, y_min=160, y_max=2560):
    layout = ui.dump_layout()
    out = []
    for text, bounds, attrs in ui.find_text_nodes(layout, needle, exact=exact):
        if within_viewport(bounds, y_min, y_max):
            out.append((text, bounds))
    out.sort(key=lambda item: (item[1][1], item[1][0]))
    return out


def pick_match(items, pick="first"):
    if not items:
        return None
    if pick == "largest":
        return sorted(items, key=lambda m: -((m[1][2] - m[1][0]) * (m[1][3] - m[1][1])))[0]
    if pick == "smallest":
        return sorted(items, key=lambda m: ((m[1][2] - m[1][0]) * (m[1][3] - m[1][1])))[0]
    if pick == "lowest":
        return sorted(items, key=lambda m: -m[1][1])[0]
    if pick == "highest":
        return sorted(items, key=lambda m: m[1][1])[0]
    return items[0]


def tap_center(bounds):
    cx = (bounds[0] + bounds[2]) // 2
    cy = (bounds[1] + bounds[3]) // 2
    ui.tap_xy(cx, cy)
    return cx, cy


def wait_text(needle, exact=False, timeout=12.0, y_min=160, y_max=2560):
    deadline = time.time() + timeout
    while time.time() < deadline:
        if matches(needle, exact=exact, y_min=y_min, y_max=y_max):
            return True
        time.sleep(0.45)
    raise RuntimeError(f"timeout waiting for text: {needle!r}")


def wait_text_gone(needle, exact=False, timeout=8.0):
    deadline = time.time() + timeout
    while time.time() < deadline:
        if not matches(needle, exact=exact):
            return True
        time.sleep(0.35)
    raise RuntimeError(f"timeout waiting for text to disappear: {needle!r}")


def scroll_top():
    for _ in range(3):
        ui.swipe(630, 900, 630, 2000, 1200)
        time.sleep(0.35)


def find_with_scroll(needle, exact=False, pick="first", max_scroll=8, y_min=700, y_max=2500):
    item = pick_match(matches(needle, exact=exact, y_min=y_min, y_max=y_max), pick)
    if item is not None:
        return item
    for _ in range(max_scroll):
        ui.swipe_up(620)
        time.sleep(0.55)
        item = pick_match(matches(needle, exact=exact, y_min=y_min, y_max=y_max), pick)
        if item is not None:
            return item
    return None


def tap_text(needle, exact=False, pick="first", scroll=False, y_min=160, y_max=2560):
    if scroll:
        item = find_with_scroll(needle, exact=exact, pick=pick, y_min=max(y_min, 700), y_max=min(y_max, 2500))
    else:
        item = pick_match(matches(needle, exact=exact, y_min=y_min, y_max=y_max), pick)
    if item is None:
        texts = [t for t, _ in matches("", exact=False, y_min=0, y_max=3000)][:40]
        raise RuntimeError(f"text not found: {needle!r}; visible sample: {texts[:25]}")
    cx, cy = tap_center(item[1])
    log(f"tap {item[0]!r} @ ({cx},{cy})")
    return item


def tap_tab(label):
    item = pick_match(matches(label, exact=True, y_min=520, y_max=680), "first")
    if item is None:
        raise RuntimeError(f"tab not found: {label}")
    tap_center(item[1])
    log(f"tab -> {label}")
    time.sleep(0.8)


def select_scene(name, expect_text):
    for attempt in range(5):
        scroll_top()
        time.sleep(0.4)
        candidates = matches(name, exact=True, y_min=980, y_max=1280)
        card = pick_match(candidates, "first")
        if card is None:
            log(f"scene card {name!r} not visible, swipe scene row left")
            ui.swipe(1100, 1120, 260, 1120, 900)
            time.sleep(0.7)
            continue
        tap_center(card[1])
        log(f"scene -> {name}")
        time.sleep(1.0)
        wait_text(expect_text, timeout=8.0)
        return
    raise RuntimeError(f"could not select scene {name}")


def shoot(name):
    os.makedirs(SHOTS, exist_ok=True)
    path = os.path.join(SHOTS, name)
    ui.screenshot(path)
    log(f"shot {name}")


def open_node(title):
    scroll_top()
    time.sleep(0.3)
    item = find_with_scroll(title, exact=True, pick="first", y_min=1850, y_max=2500)
    if item is None:
        raise RuntimeError(f"node not found: {title}")
    time.sleep(0.35)
    item = find_with_scroll(title, exact=True, pick="first", y_min=1850, y_max=2500)
    if item is None:
        raise RuntimeError(f"node disappeared: {title}")
    tap_center(item[1])
    log(f"open node -> {title}")
    wait_text("选择行动", timeout=8.0)


def choose_option(option, shot_name=None):
    time.sleep(0.35)
    tap_text(option, exact=True, pick="first", scroll=True)
    wait_text("调查记录", timeout=8.0)
    if shot_name:
        time.sleep(0.6)
        shoot(shot_name)
    time.sleep(0.4)
    tap_text("收起记录", exact=True, pick="largest")
    wait_text_gone("调查记录", timeout=8.0)
    time.sleep(0.35)


def node_action(title, option, shot_name=None):
    open_node(title)
    choose_option(option, shot_name=shot_name)


def start_recording():
    ui.shell("rm -rf /data/local/tmp/frames /data/local/tmp/stop_record; mkdir -p /data/local/tmp/frames")
    cmd = ("i=0; while [ ! -f /data/local/tmp/stop_record ]; do "
           "snapshot_display -f /data/local/tmp/frames/f_$(printf '%05d' $i).jpeg >/dev/null 2>&1; "
           "i=$((i+1)); sleep 0.12; done")
    proc = subprocess.Popen([ui.HDC, "shell", cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(1.0)
    return proc


def stop_recording(proc, out_mp4):
    ui.shell("touch /data/local/tmp/stop_record")
    try:
        proc.wait(timeout=15)
    except Exception:
        proc.kill()
    time.sleep(0.5)
    ui.shell("cd /data/local/tmp && rm -f frames.tar && tar -cf frames.tar frames", timeout=300)
    tmpdir = tempfile.mkdtemp(prefix="misty_frames_")
    tar_local = os.path.join(tmpdir, "frames.tar")
    ui.run_hdc(["file", "recv", "/data/local/tmp/frames.tar", tar_local], timeout=600)
    if not os.path.exists(tar_local):
        log("frame archive not received; skip video")
        return None
    with tarfile.open(tar_local, "r") as tf:
        try:
            tf.extractall(tmpdir, filter="data")
        except TypeError:
            tf.extractall(tmpdir)
    frame_dir = os.path.join(tmpdir, "frames")
    frames = sorted(f for f in os.listdir(frame_dir) if f.endswith(".jpeg"))
    log(f"captured {len(frames)} frames")
    if not frames:
        return None
    import cv2
    first = cv2.imread(os.path.join(frame_dir, frames[0]))
    if first is None:
        log("cannot read first frame; skip video")
        return None
    target_w = 630
    target_h = int(first.shape[0] * target_w / first.shape[1])
    fps = 2.0
    os.makedirs(os.path.dirname(out_mp4), exist_ok=True)
    writer = cv2.VideoWriter(out_mp4, cv2.VideoWriter_fourcc(*"mp4v"), fps, (target_w, target_h))
    for name in frames:
        img = cv2.imread(os.path.join(frame_dir, name))
        if img is None:
            continue
        img = cv2.resize(img, (target_w, target_h), interpolation=cv2.INTER_AREA)
        writer.write(img)
    writer.release()
    shutil.rmtree(tmpdir, ignore_errors=True)
    log(f"video written: {out_mp4} ({len(frames)} frames @ {fps} fps, {len(frames)/fps:.0f}s)")
    return out_mp4


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--no-record", action="store_true")
    parser.add_argument("--fresh", action="store_true", help="expects intro screen (restart first)")
    args = parser.parse_args()

    os.makedirs(SHOTS, exist_ok=True)
    rec = None
    if not args.no_record:
        log("start frame recording")
        rec = start_recording()
    t0 = time.time()
    try:
        wait_text("接受调查", timeout=10.0)
        time.sleep(0.5)
        tap_text("接受调查 · 签下名字", exact=True, pick="largest")
        wait_text("现场勘查", timeout=10.0)
        time.sleep(1.0)
        shoot("02-scene-hall.jpeg")

        # ---------- 校史馆大厅 ----------
        node_action("值班记录本", "翻阅值班记录本")
        node_action("值班登记簿", "翻查登记簿与台面", shot_name="03-event-clue.jpeg")
        node_action("林老师", "申请进入档案室勘查")

        # ---------- 图书馆旧报刊阅览室 ----------
        select_scene("旧报刊阅览室", "文学社专架")
        time.sleep(0.6)
        shoot("04-scene-library.jpeg")
        node_action("阅览桌角落", "检查阅览桌上的遗落物")
        node_action("文学社专架", "翻看文学社的截稿材料")
        node_action("陈屿", "承诺替他保密，不公开照片来源")
        node_action("服务台借还登记", "翻阅服务台的借还登记")

        # ---------- 档案室 ----------
        select_scene("档案室", "空展柜")
        node_action("档案室后窗", "检查后窗窗栓与窗台")
        node_action("周明远的储物柜", "搜查周明远的储物柜")

        # ---------- 钟楼旧广播室 ----------
        select_scene("钟楼旧广播室", "钟楼铁门与锁芯")
        time.sleep(0.6)
        shoot("05-scene-clocktower.jpeg")
        node_action("旧广播室播音台", "搜查旧广播室的播音台")
        time.sleep(0.8)

        # ---------- 线索板 ----------
        scroll_top()
        tap_tab("线索板")
        wait_text("已归档 9/9", timeout=8.0)
        time.sleep(0.8)
        shoot("06-clue-board.jpeg")
        tap_text("借阅登记残页", exact=True, pick="first", scroll=False)
        time.sleep(1.0)
        shoot("07-clue-detail.jpeg")
        tap_text("收起", exact=True, pick="smallest")

        # ---------- 推理验证 ----------
        tap_tab("推理")
        wait_text("推理验证", timeout=8.0)
        time.sleep(0.8)
        shoot("08-deduce-before.jpeg")
        for i in range(3):
            time.sleep(0.4)
            tap_text("提交验证", exact=True, pick="first", scroll=True)
            time.sleep(1.2)
            log(f"verified deduction {i + 1}")
        scroll_top()
        time.sleep(0.8)
        wait_text("已验证", exact=True, timeout=8.0)
        shoot("09-deduce-verified.jpeg")
        time.sleep(0.4)
        tap_text("进入终审", exact=True, pick="largest", scroll=True)
        wait_text("一、谁拿走了星轨怀表？", timeout=30.0)
        log("entered judge stage")

        # ---------- 最终判断 ----------
        scroll_top()
        time.sleep(0.7)
        tap_text("周明远", exact=True, pick="first", y_min=700, y_max=2500)
        time.sleep(0.5)
        tap_text("用代管的备用钥匙进入，再从后窗离开并伪造入侵", exact=True, pick="first", scroll=True)
        time.sleep(0.5)
        tap_text("钟楼旧广播室", exact=True, pick="first", scroll=True)
        time.sleep(0.5)
        shoot("10-judge-selected.jpeg")
        time.sleep(0.3)
        tap_text("作出最终判断", exact=True, pick="largest", scroll=True)
        wait_text("确认提交最终判断？", timeout=8.0)
        time.sleep(0.8)
        shoot("11-judge-confirm.jpeg")
        tap_text("确认提交", exact=True, pick="smallest")
        wait_text("真相大白", timeout=10.0)
        time.sleep(1.6)
        shoot("12-ending-truth.jpeg")
        log("reached TRUE ending")

        # scroll to bottom, back home
        for _ in range(4):
            ui.swipe_up(700)
            time.sleep(0.35)
        tap_text("返回首页", exact=True, pick="largest", scroll=True)
        wait_text("继续调查", timeout=10.0)
        time.sleep(1.0)
        shoot("13-home-after-ending.jpeg")
    finally:
        if rec is not None:
            stop_recording(rec, os.path.join(ROOT, "docs", "demo.mp4"))
    log(f"done in {time.time() - t0:.1f}s")


if __name__ == "__main__":
    main()
