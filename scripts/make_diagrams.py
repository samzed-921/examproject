#!/usr/bin/env python3
"""Generate architecture and business-flow diagrams for the Misty Files docs."""
import math
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGES = os.path.join(ROOT, "docs", "images")
os.makedirs(IMAGES, exist_ok=True)

FONT_REG = r"C:\Windows\Fonts\msyh.ttc"
FONT_BOLD = r"C:\Windows\Fonts\msyhbd.ttc"

INK = "#14213D"
NAVY = "#223B63"
GOLD = "#B8862B"
GOLD_BG = "#FBF4E4"
GREEN = "#2F6B5A"
GREEN_BG = "#EEF7F3"
RED = "#A34A42"
GREY = "#5B6779"
BG = "#FFFFFF"


def font(size, bold=False):
    return ImageFont.truetype(FONT_BOLD if bold else FONT_REG, size)


def wrap(draw, text, fnt, max_width):
    lines = []
    for raw in text.split("\n"):
        cur = ""
        for ch in raw:
            if draw.textlength(cur + ch, font=fnt) <= max_width:
                cur += ch
            else:
                if cur:
                    lines.append(cur)
                cur = ch
        lines.append(cur)
    return lines


def draw_box(draw, xy, fill, outline, width=2, radius=16):
    draw.rounded_rectangle(xy, radius=radius, fill=fill, outline=outline, width=width)


def draw_text(draw, xy, text, size=18, color=INK, bold=False, anchor="la", max_width=None, line_gap=6):
    fnt = font(size, bold)
    if max_width is None:
        draw.text(xy, text, font=fnt, fill=color, anchor=anchor)
        return xy[1] + size + line_gap
    lines = wrap(draw, text, fnt, max_width)
    x, y = xy
    for line in lines:
        draw.text((x, y), line, font=fnt, fill=color, anchor="la")
        y += size + line_gap
    return y


def draw_box_title(draw, x, y, title, subtitle=None, color=INK, w=None):
    y2 = draw_text(draw, (x, y), title, 20, color, bold=True)
    if subtitle:
        y2 = draw_text(draw, (x, y2 + 2), subtitle, 14, GREY, max_width=w)
    return y2


def arrow(draw, start, end, color=NAVY, width=3, head=14, both=False):
    x1, y1 = start
    x2, y2 = end
    draw.line([(x1, y1), (x2, y2)], fill=color, width=width)
    angle = math.atan2(y2 - y1, x2 - x1)
    def head_at(x, y, ang):
        p1 = (x - head * math.cos(ang - 0.42), y - head * math.sin(ang - 0.42))
        p2 = (x - head * math.cos(ang + 0.42), y - head * math.sin(ang + 0.42))
        draw.polygon([(x, y), p1, p2], fill=color)
    head_at(x2, y2, angle)
    if both:
        head_at(x1, y1, angle + math.pi)


def poly_arrow(draw, points, color=NAVY, width=3, head=14):
    for i in range(len(points) - 1):
        draw.line([points[i], points[i + 1]], fill=color, width=width)
    x1, y1 = points[-2]
    x2, y2 = points[-1]
    angle = math.atan2(y2 - y1, x2 - x1)
    p1 = (x2 - head * math.cos(angle - 0.42), y2 - head * math.sin(angle - 0.42))
    p2 = (x2 - head * math.cos(angle + 0.42), y2 - head * math.sin(angle + 0.42))
    draw.polygon([(x2, y2), p1, p2], fill=color)


def pill(draw, xy, text, fill="#FFF4D6", outline=GOLD, color="#7A5A14", size=15):
    fnt = font(size, True)
    tw = draw.textlength(text, font=fnt)
    x, y = xy
    w = int(tw + 26)
    h = size + 14
    draw.rounded_rectangle((x, y, x + w, y + h), radius=h // 2, fill=fill, outline=outline, width=2)
    draw.text((x + 13, y + 6), text, font=fnt, fill=color)
    return w, h


def make_architecture():
    W, H = 1680, 1200
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)

    draw_text(d, (50, 28), "迷雾档案 App 系统架构图", 36, INK, bold=True)
    draw_text(d, (50, 80), "分层架构 · 箭头表示调用与数据流 · 本项目由 samzed-921 独立完成（本人负责全部模块）", 18, GREY)
    pill(d, (W - 380, 34), "本人负责：全部模块（独立完成）", size=16)

    # ---------- UI layer ----------
    draw_box(d, (50, 130, W - 50, 410), "#F1F5FB", NAVY, width=2)
    draw_text(d, (72, 144), "表现层（ArkUI / ArkTS 声明式 UI）", 22, NAVY, bold=True)
    pill(d, (W - 330, 142), "负责人：samzed-921（本人）", fill="#E8F0FC", outline="#6C8FC4", color=NAVY, size=14)

    ui_boxes = [
        (72, 198, 345, 190, "pages/Index.ets · 根页面",
         "启动加载 Preferences\n屏幕路由：首页 / 游戏 / 结局\n@Watch('onStateChanged') 自动存档\n回调分发与 Toast 反馈"),
        (432, 198, 332, 190, "view/HomeView.ets · 首页",
         "档案风封面与委托简报\n继续调查 / 开始新调查（覆盖确认）\n档案柜：3 个手动存档位读取/删除\n徽章呼吸动画"),
        (779, 198, 475, 190, "view/GameView.ets · 调查主界面",
         "阶段进度条 + 关键状态条（线索/推理/场景/周明远/陈屿/林老师）\n四页签：现场 / 线索板 / 推理 / 终审\n事件底部面板：选项 → 结果 / 获得线索 / 关键状态\n存档弹窗、终审确认、重开确认"),
        (1269, 198, 340, 190, "view/EndingView.ets · 结局页",
         "结局徽标、标题与故事段落淡入动画\n结案判定、卷宗附记、调查提示\n线索/推理/行动统计\n重新调查 / 返回首页"),
    ]
    for x, y, w, h, title, body in ui_boxes:
        draw_box(d, (x, y, x + w, y + h), "#FFFFFF", "#9DB4D6", width=2, radius=14)
        y2 = draw_text(d, (x + 16, y + 12), title, 18, NAVY, bold=True)
        draw_text(d, (x + 16, y2 + 8), body, 15, INK, max_width=w - 32, line_gap=7)

    # ---------- Business layer ----------
    draw_box(d, (50, 450, W - 50, 700), GOLD_BG, GOLD, width=2)
    draw_text(d, (72, 464), "业务逻辑层（纯 ArkTS，零设备依赖，可在主机环境运行单元测试）", 22, "#7A5A14", bold=True)
    pill(d, (W - 330, 462), "负责人：samzed-921（本人）", size=14)

    draw_box(d, (72, 512, 1085, 678), "#FFFFFF", "#D4B976", width=2, radius=14)
    draw_text(d, (90, 524), "service/GameEngine.ets · 推理业务引擎", 19, "#7A5A14", bold=True)
    cols = [
        "createNewState / cloneState\nacceptCase：intro → investigate\nisSceneUnlocked / setCurrentScene\ngetOptionViews / chooseOption",
        "hasClue / hasFlag\n线索与标志写入 · 风险分支后果\ngetDeductionStatus / verifyDeduction\n首次验证成功 → deduce 阶段",
        "canEnterJudgment / enterJudgment\nsubmitJudgment：三结局判定\ngetProgress / getStageLabel\nserializeState / deserializeState",
    ]
    for i, col in enumerate(cols):
        draw_text(d, (90 + i * 335, 560), col, 14, INK, max_width=320, line_gap=6)

    draw_box(d, (1105, 512, W - 72, 678), "#FFFFFF", "#D4B976", width=2, radius=14)
    draw_text(d, (1123, 524), "自动化测试与回归", 19, "#7A5A14", bold=True)
    draw_text(d, (1123, 560),
              "Hypium 本地单元测试 25 条（正常 16 / 边界 6 / 异常 3）\nGameEngine.test.ets · SaveManager.test.ets\nFakeStore：Mock KeyValueStore（成功/损坏/抛错）\nscripts/ui_auto.py · playthrough.py：模拟器回归与录屏",
              14, INK, max_width=470, line_gap=6)

    # ---------- Data layer ----------
    draw_box(d, (50, 740, W - 50, 1030), GREEN_BG, GREEN, width=2)
    draw_text(d, (72, 754), "数据层与本地持久化", 22, GREEN, bold=True)
    pill(d, (W - 330, 752), "负责人：samzed-921（本人）", fill="#E3F3EC", outline="#6FAF9D", color=GREEN, size=14)

    data_boxes = [
        (72, 800, 365, 200, "model/GameTypes.ets · 数据模型",
         "枚举：Stage / Flag / ClueId / SceneId\nGameState：stage、clues、flags、\nverifiedDeductions、visitedNodes、usedOptions、\nchenTrust、actionCount、endingId、时间戳\nActionResult / SlotInfo / DeductionStatus / JudgeGate"),
        (457, 800, 365, 200, "data/StoryData.ets · 剧情与规则数据",
         "4 个场景 / 18 个事件节点 / 28 个可选行动\n9 条线索（C-01 ~ C-09）\n3 条推理验证（D1 ~ D3）\n3 个结局（truth / mist / wrong）\n4 嫌疑人 / 4 手法 / 4 去向 + 查询函数"),
        (842, 800, 385, 200, "service/SaveManager.ets · 存档管理",
         "依赖 KeyValueStore 接口（可 Mock）\nsaveAuto / loadAuto / clearAuto / hasAuto\nsaveSlot / loadSlot / deleteSlot\ngetSlotInfo / getSlots / buildSlotSummary\n读取失败与损坏 JSON 的降级处理"),
        (1247, 800, 362, 200, "PreferencesStore · 适配器与主题",
         "PreferencesStore implements KeyValueStore\n@kit.ArkData preferences 适配\nget / set / remove / flush\ncreateSaveManager(context)\ncommon/Theme.ets 统一深色档案主题"),
    ]
    for x, y, w, h, title, body in data_boxes:
        draw_box(d, (x, y, x + w, y + h), "#FFFFFF", "#8AB7A8", width=2, radius=14)
        y2 = draw_text(d, (x + 14, y + 12), title, 17, GREEN, bold=True)
        draw_text(d, (x + 14, y2 + 6), body, 13, INK, max_width=w - 28, line_gap=5)

    # ---------- Device storage ----------
    draw_box(d, (72, 1048, W - 72, 1158), "#12235A", "#0C1740", width=2, radius=14)
    draw_text(d, (96, 1062),
              "设备本地存储：Preferences 实例 misty_files_store → misty_files_auto_save（自动存档）/ misty_files_slot_1 ~ 3（手动存档）",
              16, "#F3EAD8", bold=True, max_width=W - 150)
    draw_text(d, (96, 1100),
              "读取路径：Index.init() → SaveManager.loadAuto()/getSlots() → PreferencesStore.get() → deserializeState() 校验并恢复 GameState；写入后调用 flush() 落盘",
              15, "#E8E3D8", max_width=W - 150)

    # ---------- Arrows ----------
    # UI <-> engine
    arrow(d, (700, 410), (700, 450), NAVY, 3, both=True)
    draw_text(d, (712, 416), "按钮事件 → 调用引擎；返回 ActionResult.state 驱动 UI 更新", 13, GREY)
    # Index -> SaveManager (auto save)
    poly_arrow(d, [(105, 388), (105, 440), (40, 440), (40, 790), (842, 790), (842, 800)], "#8B6A1F", 3)
    draw_text(d, (48, 726), "Index @Watch 自动存档 / 手动槽位回调", 13, "#7A5A14")
    # GameEngine -> StoryData & GameTypes
    arrow(d, (430, 678), (430, 800), GREEN, 3)
    draw_text(d, (444, 712), "查询线索/节点/推理/结局定义", 13, GREEN)
    arrow(d, (258, 800), (258, 678), GREEN, 2, head=11)
    # SaveManager -> PreferencesStore
    arrow(d, (1227, 900), (1247, 900), GREEN, 3)
    # PreferencesStore -> storage
    arrow(d, (1428, 1000), (1428, 1048), GREEN, 3)
    draw_text(d, (1442, 1006), "put + flush", 13, GREEN)

    out = os.path.join(IMAGES, "architecture.png")
    img.save(out)
    print("saved", out)


def make_flow():
    W, H = 1680, 1280
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)

    draw_text(d, (50, 28), "《迷雾档案》核心业务流程图", 36, INK, bold=True)
    draw_text(d, (50, 80), "从接案到结局：线索、风险选择、推理验证与条件判定共同决定结局（负责人：samzed-921，独立完成）", 18, GREY)

    def node(x, y, w, h, title, body="", fill="#FFFFFF", outline="#9DB4D6", title_color=NAVY):
        draw_box(d, (x, y, x + w, y + h), fill, outline, width=2, radius=14)
        draw_text(d, (x + w // 2, y + 12), title, 18, title_color, bold=True, anchor="ma")
        if body:
            draw_text(d, (x + 14, y + 42), body, 14, INK, max_width=w - 28, line_gap=5)

    # Row 1: start -> accept -> investigate
    node(60, 140, 250, 80, "启动应用", "Preferences 加载自动存档", "#F1F5FB", NAVY)
    node(380, 140, 300, 80, "首页", "继续调查（恢复）/ 开始新调查", "#F1F5FB", NAVY)
    node(750, 130, 300, 100, "委托阶段 intro", "阅读委托书 → 接受调查\nactionCount+1 · 自动存档", GOLD_BG, GOLD, "#7A5A14")
    node(1120, 130, 500, 100, "勘查阶段 investigate", "现场页签探索 4 个场景（档案室/钟楼需解锁条件）\n18 个事件节点 · 每次行动自动存档", "#F1F5FB", NAVY)

    arrow(d, (310, 180), (380, 180))
    arrow(d, (680, 180), (750, 180))
    arrow(d, (1050, 180), (1120, 180))

    # Row 2: explore node & choice branches
    node(60, 290, 420, 130, "事件节点：getOptionViews 校验",
         "场景是否解锁 / 前置线索 / 前置标志 / 是否已执行\n置灰并展示 lockedReason；引擎再次校验输入", "#F1F5FB", NAVY)
    node(560, 290, 450, 130, "chooseOption 结算选项",
         "调查：获得线索、设置标志、解锁场景\n对话：改变陈屿信任 / 林老师态度 / 苏晚晴证词\n风险：可能永久关闭后续线索", GOLD_BG, GOLD, "#7A5A14")
    node(1090, 290, 530, 130, "风险选择的真实后果（状态分支）",
         "惊动周明远 → 值班登记簿残页 C-01 丢失；储物柜清空致 C-07 丢失\n施压陈屿 → 陈屿拒绝配合，C-03 永久不可得\n无端质问苏晚晴 → su_offended，影响结局附记与错误指认说明", "#FDEFEC", RED, RED)

    arrow(d, (1120, 230), (270, 290))
    arrow(d, (480, 355), (560, 355))
    arrow(d, (1010, 355), (1090, 355), RED, 3)

    # Row 3: clue board + deductions
    node(60, 490, 400, 150, "线索板 / 线索板状态",
         "已归档线索可查看详情；未归档显示「未发现线索」\n当前线索 x/9、推理 x/3、场景解锁、周明远警觉状态\n实时刷新于状态条", "#F1F5FB", NAVY)
    node(540, 490, 470, 150, "推理页签：verifyDeduction",
         "D1 手法 ← C-01+C-02+C-04+C-08\nD2 动机 ← C-03+C-06+C-07\nD3 去向 ← C-05+C-09\n缺线索 → 返回缺失名称；齐全 → 记录 verifiedDeductions", GREEN_BG, GREEN, GREEN)
    node(1090, 490, 520, 150, "阶段推进 & 终审准入 canEnterJudgment",
         "首次验证成功：investigate → deduce（阶段进度条更新）\n准入条件：已接案 + 至少 4 条线索 + 至少 1 条推理验证\n未满足 → 终审页签显示条件清单与提示", GOLD_BG, GOLD, "#7A5A14")

    arrow(d, (1120, 420), (260, 490))
    arrow(d, (460, 565), (540, 565))
    arrow(d, (1010, 565), (1090, 565))

    # Row 4: judge
    node(60, 720, 500, 130, "终审阶段 judge：enterJudgment",
         "进入终审表单，选择三项判断：\n① 嫌疑人（周明远/苏晚晴/陈屿/林老师）\n② 手法（备用钥匙+伪造后窗/撬锁/通风管道/门禁卡）\n③ 去向（钟楼旧广播室/阅览室/档案室/校外）", "#F1F5FB", NAVY)
    node(680, 720, 440, 130, "确认提交：submitJudgment",
         "字段缺失 / 非法选项 / 未进入终审 → 拒绝并提示\n提交成功后 → ending 阶段\n记录 endingId、endingReason，自动存档", GOLD_BG, GOLD, "#7A5A14")
    arrow(d, (1610, 565), (1640, 565), GOLD, 2)
    poly_arrow(d, [(1640, 565), (1640, 690), (310, 690), (310, 720)], GOLD, 3)
    arrow(d, (560, 785), (680, 785))

    # Row 5: endings
    node(60, 960, 480, 150, "结局 1 · 真相大白 truth",
         "条件：嫌疑人=周明远 ∧ 手法=备用钥匙+后窗伪造 ∧ 去向=钟楼旧广播室\n∧ 已验证 3/3 推理 ∧ 收集 9/9 线索\n结果：完整证据链闭合，怀表回归展柜", "#FBF4E4", GOLD, "#7A5A14")
    node(590, 960, 480, 150, "结局 2 · 迷雾未散 mist",
         "条件：嫌疑人=周明远，但推理 <3、线索不全、\n手法判断错误或去向判断错误\n结果：证据链不完整，周明远脱身，怀表下落成谜", "#F2F6FA", "#6E86A8", NAVY)
    node(1120, 960, 500, 150, "结局 3 · 错位的指控 wrong",
         "条件：嫌疑人 ≠ 周明远（苏晚晴 / 陈屿 / 林老师）\n若曾无端质问苏晚晴，结案说明附加更严厉的附记\n结果：真凶趁乱带走怀表，无辜者蒙受阴影", "#FDEFEC", RED, RED)

    poly_arrow(d, [(400, 850), (400, 905), (300, 905), (300, 960)], GOLD, 3)
    poly_arrow(d, [(900, 850), (900, 905), (830, 905), (830, 960)], NAVY, 2)
    poly_arrow(d, [(1100, 850), (1100, 905), (1370, 905), (1370, 960)], RED, 3)

    node(60, 1150, 1560, 80, "结局页 EndingView & 后续操作",
         "展示结局标题、故事段落、结案判定、附记、统计（线索/推理/行动次数）与已归档线索 → 重新调查（新 GameState，覆盖自动存档）或 返回首页（保留手动存档位）",
         "#F1F5FB", NAVY)
    arrow(d, (300, 1110), (300, 1150), GOLD, 3)
    arrow(d, (830, 1110), (830, 1150), NAVY, 3)
    arrow(d, (1370, 1110), (1370, 1150), RED, 3)

    out = os.path.join(IMAGES, "flow.png")
    img.save(out)
    print("saved", out)


if __name__ == "__main__":
    make_architecture()
    make_flow()
