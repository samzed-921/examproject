#!/usr/bin/env python3
"""Force-stop persistence check on the emulator.

Prereq: app is on the home screen (after playthrough). The script starts a fresh
investigation, collects two clues, opens the save dialog, saves manual slot 2,
force-stops the app, relaunches it and captures the restored home / resumed scene.
"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ui_auto as ui  # noqa: E402
import playthrough as pt  # noqa: E402

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass


def main():
    log = pt.log
    # Resume ending -> restart -> intro
    pt.wait_text("继续调查", timeout=15)
    pt.tap_text("继续调查", exact=False, pick="first")
    pt.wait_text("真相大白", timeout=12)
    time.sleep(1.0)
    for _ in range(4):
        ui.swipe_up(700)
        time.sleep(0.35)
    pt.tap_text("重新调查", exact=True, pick="largest", scroll=True)
    pt.wait_text("接受调查", timeout=12)
    time.sleep(0.6)
    pt.tap_text("接受调查 · 签下名字", exact=True, pick="largest")
    pt.wait_text("现场勘查", timeout=10)
    time.sleep(0.8)

    # Collect two clues + unlock archive
    pt.node_action("值班记录本", "翻阅值班记录本")
    pt.node_action("值班登记簿", "翻查登记簿与台面")
    pt.node_action("林老师", "申请进入档案室勘查")
    time.sleep(0.8)

    # Open save dialog and capture
    pt.tap_text("存档", exact=True, pick="first")
    pt.wait_text("档案柜 · 存档管理", timeout=10)
    time.sleep(1.0)
    pt.shoot("15-save-dialog.jpeg")
    # Save to manual slot 2 (second "存入")
    items = pt.matches("存入", exact=True, y_min=700, y_max=2500)
    if len(items) >= 2:
        pt.tap_center(items[1][1])
        log("saved to manual slot 2")
        time.sleep(1.2)
    pt.tap_text("继续调查", exact=True, pick="first", scroll=False)
    time.sleep(1.0)

    # Force-stop and relaunch
    log("force-stop app")
    ui.stop_app()
    time.sleep(1.2)
    ui.start_app()
    time.sleep(3.0)
    pt.wait_text("继续调查", timeout=15)
    time.sleep(1.0)
    summary = pt.matches("继续调查", exact=False, y_min=1400, y_max=2400)
    if summary:
        log("home summary: " + summary[0][0])
    pt.shoot("16-restore-home.jpeg")

    # Continue and capture restored scene
    pt.tap_text("继续调查", exact=False, pick="first")
    pt.wait_text("现场勘查", timeout=12)
    time.sleep(1.2)
    pt.shoot("17-resume-after-restart.jpeg")
    text = pt.matches("已调查", exact=False, y_min=700, y_max=2500)
    log(f"resumed scene '已调查' markers: {len(text)}")
    log("persistence check done")


if __name__ == "__main__":
    main()
