#!/usr/bin/env python3
"""Capture the mist and wrong endings on the emulator using manual save slot 1.

Prereq: app is on the game screen (after persistence_check); manual slot 1
contains a mid-investigation save (2 clues + archive unlocked).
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


def go_home():
    # Works from game screen (header "首页") or ending screen (bottom "返回首页").
    if pt.matches("首页", exact=True, y_min=150, y_max=320):
        pt.tap_text("首页", exact=True, pick="first", y_min=150, y_max=320)
    else:
        for _ in range(5):
            ui.swipe_up(700)
            time.sleep(0.35)
        pt.tap_text("返回首页", exact=True, pick="largest", scroll=True)
    pt.wait_text("继续调查", timeout=15)
    time.sleep(0.8)


def load_slot1():
    scroll_top = pt.scroll_top
    scroll_top()
    time.sleep(0.6)
    item = pt.pick_match(pt.matches("读取", exact=True, y_min=700, y_max=2500), "highest")
    if item is None:
        item = pt.find_with_scroll("读取", exact=True, pick="highest", y_min=700, y_max=2500)
    if item is None:
        raise RuntimeError("no loadable manual slot found on home")
    pt.tap_center(item[1])
    pt.log("load manual slot 1")
    pt.wait_text("现场勘查", timeout=12)
    time.sleep(1.0)


def prepare_gate():
    # Ensure archive scene and collect C-02, then C-04 in library, verify D1.
    pt.select_scene("档案室", "空展柜")
    pt.node_action("档案室后窗", "检查后窗窗栓与窗台")
    pt.select_scene("旧报刊阅览室", "文学社专架")
    pt.node_action("阅览桌角落", "检查阅览桌上的遗落物")
    time.sleep(0.6)
    pt.tap_tab("推理")
    pt.wait_text("推理验证", timeout=10)
    time.sleep(0.8)
    pt.tap_text("提交验证", exact=True, pick="first", scroll=True)
    time.sleep(1.4)
    pt.scroll_top()
    time.sleep(0.5)
    enter_judge()
    pt.wait_text("一、谁拿走了星轨怀表？", timeout=15)
    time.sleep(0.6)
    pt.scroll_top()
    time.sleep(0.5)


def enter_judge():
    for _ in range(5):
        ui.swipe_up(700)
        time.sleep(0.4)
    items = pt.matches("进入终审", exact=True, y_min=700, y_max=2550)
    if not items:
        raise RuntimeError("enter-judge button not found")
    # The small label sits higher in the gate card; the clickable action row is the lowest match.
    item = pt.pick_match(items, "lowest")
    pt.tap_center(item[1])
    pt.log("tap enter-judge button")


def choose(suspect, method, location, shot=None):
    pt.tap_text(suspect, exact=True, pick="first", y_min=700, y_max=2500)
    time.sleep(0.5)
    pt.tap_text(method, exact=True, pick="first", scroll=True)
    time.sleep(0.5)
    pt.tap_text(location, exact=True, pick="first", scroll=True)
    time.sleep(0.5)
    if shot:
        pt.shoot(shot)
    pt.tap_text("作出最终判断", exact=True, pick="largest", scroll=True)
    pt.wait_text("确认提交最终判断？", timeout=10)
    time.sleep(0.6)
    pt.tap_text("确认提交", exact=True, pick="smallest")
    time.sleep(1.6)


def main():
    log = pt.log
    go_home()

    # ---- Mist ending: correct suspect, only D1 verified + 4 clues ----
    load_slot1()
    prepare_gate()
    choose("周明远", "用代管的备用钥匙进入，再从后窗离开并伪造入侵", "钟楼旧广播室")
    pt.wait_text("迷雾未散", timeout=12)
    time.sleep(1.6)
    pt.shoot("18-ending-mist.jpeg")
    log("captured MIST ending")
    go_home()

    # ---- Wrong ending: accuse Su Wanqing ----
    load_slot1()
    prepare_gate()
    choose("苏晚晴", "撬开展柜与档案室门锁", "图书馆旧报刊阅览室")
    pt.wait_text("错位的指控", timeout=12)
    time.sleep(1.6)
    pt.shoot("19-ending-wrong.jpeg")
    log("captured WRONG ending")
    go_home()
    log("endings demo done")


if __name__ == "__main__":
    main()
