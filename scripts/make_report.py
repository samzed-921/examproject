#!/usr/bin/env python3
"""Generate the final personal report (.docx) for the Misty Files project.

Usage:
  python scripts/make_report.py
  STUDENT_NAME=杨宇程 STUDENT_ID=20230313122 CLASS_NAME=23物联1 python scripts/make_report.py
"""
import os
import re
import subprocess
import sys

from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

try:
    sys.stdout.reconfigure(encoding="utf-8")
except Exception:
    pass

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, "docs", "screenshots")
IMAGES = os.path.join(ROOT, "docs", "images")

STUDENT_NAME = os.environ.get("STUDENT_NAME", "姓名")
STUDENT_ID = os.environ.get("STUDENT_ID", "学号")
CLASS_NAME = os.environ.get("CLASS_NAME", "23物联1/2")
GITHUB_USER = "samzed-921"
REPO_URL = "https://github.com/samzed-921/examproject"

INK = "14213D"
HEAD_FILL = "DCE6F2"
CODE_FILL = "F4F6F9"


# ----------------------------------------------------------------------------
# low-level docx helpers
# ----------------------------------------------------------------------------
def set_run_font(run, name="宋体", size=10.5, bold=False, color=None, italic=False):
    run.font.name = name
    rpr = run._element.get_or_add_rPr()
    rfonts = rpr.find(qn("w:rFonts"))
    if rfonts is None:
        rfonts = OxmlElement("w:rFonts")
        rpr.append(rfonts)
    rfonts.set(qn("w:eastAsia"), name)
    run.font.size = Pt(size)
    run.font.bold = bold
    run.font.italic = italic
    if color:
        run.font.color.rgb = RGBColor.from_string(color)


def shade(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill)
    tc_pr.append(shd)


def set_cell_bottom_border(cell, color="808080"):
    tc_pr = cell._tc.get_or_add_tcPr()
    borders = OxmlElement("w:tcBorders")
    bottom = OxmlElement("w:bottom")
    bottom.set(qn("w:val"), "single")
    bottom.set(qn("w:sz"), "6")
    bottom.set(qn("w:space"), "0")
    bottom.set(qn("w:color"), color)
    borders.append(bottom)
    tc_pr.append(borders)


def set_repeat_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def add_page_number_footer(section):
    footer = section.footer
    p = footer.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run()
    fld_char1 = OxmlElement("w:fldChar")
    fld_char1.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = " PAGE "
    fld_char2 = OxmlElement("w:fldChar")
    fld_char2.set(qn("w:fldCharType"), "end")
    run._r.append(fld_char1)
    run._r.append(instr)
    run._r.append(fld_char2)
    set_run_font(run, "宋体", 9, color="666666")


def setup_document():
    doc = Document()
    sec = doc.sections[0]
    sec.top_margin = Cm(2.5)
    sec.bottom_margin = Cm(2.3)
    sec.left_margin = Cm(2.7)
    sec.right_margin = Cm(2.7)

    normal = doc.styles["Normal"]
    normal.font.name = "宋体"
    normal.font.size = Pt(10.5)
    rpr = normal.element.get_or_add_rPr()
    rfonts = rpr.find(qn("w:rFonts"))
    if rfonts is None:
        rfonts = OxmlElement("w:rFonts")
        rpr.append(rfonts)
    rfonts.set(qn("w:eastAsia"), "宋体")
    pf = normal.paragraph_format
    pf.line_spacing = 1.5
    pf.space_after = Pt(3)

    for name, size, color in [("Heading 1", 16, INK), ("Heading 2", 13, INK), ("Heading 3", 11.5, INK)]:
        st = doc.styles[name]
        st.font.name = "黑体"
        st.font.size = Pt(size)
        st.font.bold = True
        st.font.color.rgb = RGBColor.from_string(color)
        r = st.element.get_or_add_rPr()
        rf = r.find(qn("w:rFonts"))
        if rf is None:
            rf = OxmlElement("w:rFonts")
            r.append(rf)
        rf.set(qn("w:eastAsia"), "黑体")
        st.paragraph_format.space_before = Pt(12 if name == "Heading 1" else 8)
        st.paragraph_format.space_after = Pt(6)
        st.paragraph_format.line_spacing = 1.25

    add_page_number_footer(sec)
    return doc


def h(doc, text, level=1):
    p = doc.add_heading(level=level)
    run = p.add_run(text)
    set_run_font(run, "黑体", {1: 16, 2: 13, 3: 11.5}[level], bold=True, color=INK)
    return p


def para(doc, text, indent=True, bold=False, align=None, size=10.5, color=None, space_after=3):
    p = doc.add_paragraph()
    if indent:
        p.paragraph_format.first_line_indent = Pt(size * 2)
    if align == "center":
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    elif align == "right":
        p.alignment = WD_ALIGN_PARAGRAPH.RIGHT
    p.paragraph_format.line_spacing = 1.5
    p.paragraph_format.space_after = Pt(space_after)
    run = p.add_run(text)
    set_run_font(run, "宋体", size, bold=bold, color=color)
    return p


def rich_para(doc, parts, indent=True):
    p = doc.add_paragraph()
    if indent:
        p.paragraph_format.first_line_indent = Pt(21)
    p.paragraph_format.line_spacing = 1.5
    p.paragraph_format.space_after = Pt(3)
    for text, bold in parts:
        run = p.add_run(text)
        set_run_font(run, "宋体", 10.5, bold=bold)
    return p


def bullet(doc, text):
    p = doc.add_paragraph(style="List Bullet")
    p.paragraph_format.line_spacing = 1.4
    p.paragraph_format.space_after = Pt(2)
    run = p.add_run(text)
    set_run_font(run, "宋体", 10.5)


def caption(doc, text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(3)
    p.paragraph_format.space_after = Pt(6)
    run = p.add_run(text)
    set_run_font(run, "宋体", 9, bold=True, color="404A5C")


def add_table(doc, headers, rows, widths=None, font_size=9, caption_text=None):
    if caption_text:
        caption(doc, caption_text)
    table = doc.add_table(rows=1, cols=len(headers))
    table.style = "Table Grid"
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.autofit = True
    hdr = table.rows[0]
    set_repeat_header(hdr)
    for i, text in enumerate(headers):
        cell = hdr.cells[i]
        shade(cell, HEAD_FILL)
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        run = p.add_run(text)
        set_run_font(run, "黑体", font_size, bold=True)
    for row in rows:
        cells = table.add_row().cells
        for i, text in enumerate(row):
            p = cells[i].paragraphs[0]
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.line_spacing = 1.15
            run = p.add_run(str(text))
            set_run_font(run, "宋体", font_size)
    if widths:
        for row in table.rows:
            for i, w in enumerate(widths):
                row.cells[i].width = Cm(w)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)
    return table


def add_image(doc, filename, caption_text, width_cm=15.2):
    path = os.path.join(SHOTS, filename)
    if not os.path.exists(path):
        path = os.path.join(IMAGES, filename)
    if not os.path.exists(path):
        para(doc, f"[图片缺失：{filename}]", indent=False, align="center", color="AA0000")
        return
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_before = Pt(6)
    p.paragraph_format.space_after = Pt(2)
    run = p.add_run()
    run.add_picture(path, width=Cm(width_cm))
    caption(doc, caption_text)


def add_code(doc, code, caption_text=None, font_size=8):
    if caption_text:
        caption(doc, caption_text)
    table = doc.add_table(rows=1, cols=1)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    table.style = "Table Grid"
    cell = table.rows[0].cells[0]
    shade(cell, CODE_FILL)
    cell.paragraphs[0].text = ""
    lines = code.rstrip("\n").split("\n")
    for i, line in enumerate(lines):
        p = cell.paragraphs[0] if i == 0 else cell.add_paragraph()
        p.paragraph_format.space_before = Pt(0)
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.line_spacing = 1.0
        run = p.add_run(line if line else " ")
        run.font.name = "Consolas"
        rpr = run._element.get_or_add_rPr()
        rfonts = OxmlElement("w:rFonts")
        rfonts.set(qn("w:ascii"), "Consolas")
        rfonts.set(qn("w:hAnsi"), "Consolas")
        rfonts.set(qn("w:eastAsia"), "宋体")
        rpr.append(rfonts)
        run.font.size = Pt(font_size)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)


def read_lines(rel_path):
    with open(os.path.join(ROOT, rel_path), "r", encoding="utf-8") as f:
        return f.read().splitlines()


def extract_between(lines, start_sub, end_sub, include_end=False):
    si = next(i for i, line in enumerate(lines) if start_sub in line)
    ei = next(i for i, line in enumerate(lines[si + 1:], si + 1) if end_sub in line)
    return "\n".join(lines[si:ei + (1 if include_end else 0)])


def extract_case(lines, case_name):
    si = next(i for i, line in enumerate(lines) if f"case '{case_name}':" in line)
    ei = next(i for i in range(si + 1, len(lines)) if lines[i].strip() == "break;")
    return "\n".join(lines[si:ei + 1])


def git_commits():
    try:
        out = subprocess.run(
            ["git", "-C", ROOT, "log", "--reverse", "--pretty=format:%h%x1f%s"],
            capture_output=True, timeout=15
        )
        text = out.stdout.decode("utf-8", errors="replace").strip()
        if not text:
            return []
        commits = []
        for line in text.splitlines():
            if "\x1f" not in line:
                continue
            short, subject = line.split("\x1f", 1)
            show = subprocess.run(
                ["git", "-C", ROOT, "show", "--name-only", "--pretty=format:", short],
                capture_output=True, timeout=15
            )
            files = [f.strip() for f in show.stdout.decode("utf-8", errors="replace").splitlines() if f.strip()]
            commits.append((short, subject, files))
        return commits
    except Exception:
        return []


# ----------------------------------------------------------------------------
# report content
# ----------------------------------------------------------------------------
def build_cover(doc):
    for _ in range(3):
        doc.add_paragraph()
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("大作业（报告）")
    set_run_font(run, "黑体", 30, bold=True, color=INK)
    p2 = doc.add_paragraph()
    p2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p2.paragraph_format.space_before = Pt(10)
    run2 = p2.add_run("鸿蒙高级应用开发工程师认证")
    set_run_font(run2, "黑体", 20, bold=True, color=INK)
    for _ in range(4):
        doc.add_paragraph()

    fields = [
        ("课程名称", "鸿蒙高级应用开发工程师认证"),
        ("学    院", "信息工程学院"),
        ("专    业", "物联网工程（华为班）"),
        ("班    级", CLASS_NAME),
        ("学生姓名", STUDENT_NAME),
        ("学    号", STUDENT_ID),
        ("指导教师", "王  旗"),
        ("成    绩", ""),
        ("开课时间", "2026—2027 学年  一  学期"),
    ]
    table = doc.add_table(rows=len(fields), cols=2)
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    for i, (label, value) in enumerate(fields):
        c0, c1 = table.rows[i].cells
        c0.width = Cm(4.2)
        c1.width = Cm(9.8)
        p0 = c0.paragraphs[0]
        p0.alignment = WD_ALIGN_PARAGRAPH.RIGHT
        r0 = p0.add_run(label + "：")
        set_run_font(r0, "黑体", 14, bold=True, color=INK)
        p1 = c1.paragraphs[0]
        p1.alignment = WD_ALIGN_PARAGRAPH.CENTER
        r1 = p1.add_run(value if value else " " * 24)
        set_run_font(r1, "宋体", 14, color=INK)
        set_cell_bottom_border(c1, "404A5C")
        p0.paragraph_format.space_after = Pt(10)
        p1.paragraph_format.space_after = Pt(10)
    doc.add_page_break()


def build_toc(doc):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run("目  录")
    set_run_font(r, "黑体", 16, bold=True, color=INK)
    doc.add_paragraph()
    toc_items = [
        ("1 项目概述", 0),
        ("1.1 基本信息", 1), ("1.2 项目简介", 1), ("1.3 需求完成情况", 1),
        ("2 系统架构", 0),
        ("2.1 整体架构", 1), ("2.2 模块划分", 1), ("2.3 本人职责", 1),
        ("3 模块设计", 0),
        ("3.1 功能设计", 1), ("3.2 数据设计", 1), ("3.3 接口设计", 1),
        ("4 代码实现与贡献", 0),
        ("4.1 核心代码", 1), ("4.2 技术应用", 1), ("4.3 Git 提交记录", 1),
        ("5 模块测试", 0),
        ("5.1 Mock 测试设计", 1), ("5.2 测试结果", 1), ("5.3 问题与修复", 1),
        ("6 运行与总结", 0),
        ("6.1 运行效果", 1), ("6.2 数据恢复与集成", 1), ("6.3 个人总结", 1),
        ("参考资料", 0),
    ]
    for text, level in toc_items:
        p = doc.add_paragraph()
        p.paragraph_format.left_indent = Cm(0.8 + level * 0.8)
        p.paragraph_format.space_after = Pt(4)
        p.paragraph_format.line_spacing = 1.3
        run = p.add_run(text)
        set_run_font(run, "宋体", 11.5 if level == 0 else 10.5, bold=(level == 0))
    doc.add_page_break()


def build_section1(doc):
    h(doc, "1 项目概述", 1)
    h(doc, "1.1 基本信息", 2)
    add_table(doc, ["项目要素", "填写内容"], [
        ["作品名称", "迷雾档案——校园线索推理与多结局探索 App"],
        ["指定主题", "主题一：迷雾档案——校园线索推理与多结局探索 App"],
        ["姓名（学号）", f"{STUDENT_NAME}（{STUDENT_ID}）"],
        ["GitHub 账号", GITHUB_USER],
        ["GitHub 仓库链接", REPO_URL],
        ["小组成员", "无（独立完成）"],
        ["开发环境", "DevEco Studio 5.0.5、HarmonyOS SDK 5.0.5(17) / API 17、ArkTS、ArkUI（Stage 模型）、hvigor 5.17.6"],
        ["运行环境", "HarmonyOS 5.0.5(17) 模拟器（Huawei_Phone，x86，1260×2720）"],
        ["测试框架", "@ohos/hypium 1.0.21 本地单元测试；scripts/ui_auto.py、playthrough.py 模拟器 UI 自动化回归"],
    ], widths=[4.0, 11.5], caption_text="表1.1 项目基本信息")

    h(doc, "1.2 项目简介", 2)
    para(doc, "《迷雾档案》是一款面向喜爱推理解谜和校园悬疑题材学生的单机文字探索游戏。游戏把玩家放在青岚大学 110 周年校庆前夜的校史馆：镇馆之宝「星轨怀表」在闭馆后的档案室中失窃，校史馆负责老师林老师在凌晨 00:10 把一份空白卷宗交给玩家，要求在天亮前查明真相。玩家需要在四个校园场景中四处走访、翻查记录、与四名关键人物对话并作出选择，收集九条线索，在线索板上验证三条推理，最后在终审中判断嫌疑人、作案手法与怀表去向。")
    para(doc, "项目解决的核心问题是让「文字互动」真正变成「有后果的调查」：游戏不是点击按钮跳转文本，而是由统一的状态机和业务规则驱动。玩家当面质问周明远会惊动对方，使值班登记簿残页和储物柜中的估价单永久消失；对摄影社成员陈屿施压会让他彻底拒绝配合，失去关键照片线索；推理验证必须集齐指定线索组合才能提交；终审结局由嫌疑人、手法、去向三项选择以及已验证推理数量、线索完整度共同决定，共有「真相大白」「迷雾未散」「错位的指控」三个结局。")
    para(doc, "应用围绕一条完整主流程组织：接受调查 → 场景探索与搜集线索 → 验证推理条件 → 作出最终判断 → 进入对应结局。页面提供线索板、关键状态提示、五阶段进度、自动存档与三个手动存档位以及重新开始功能。所有核心状态保存在本机 Preferences 中，退出应用进程后重新打开可以从原处继续。全部功能离线运行，不依赖 AI 生成剧情或在线服务器。")

    h(doc, "1.3 需求完成情况", 2)
    para(doc, "对照《软件需求说明书》与真机运行结果，选题要求的全部功能均已完成，具体如下表所示（截图编号见第 6 章及仓库 docs/screenshots 目录）。")
    add_table(doc, ["功能点", "完成情况", "用户操作与应用结果", "证据"], [
        ["接案与委托书", "已完成", "首页「开始调查」→ 阅读委托书 →「接受调查 · 签下名字」；阶段由接案进入勘查并自动存档", "图6-1(a)(b)"],
        ["4 场景 / 18 节点探索", "已完成", "现场页签切换 4 个场景；档案室需向林老师申请门禁或由未警觉的周明远开门，钟楼需取得钟楼钥匙借用条后解锁", "图6-1(c)(e)(f)"],
        ["线索收集与线索板", "已完成", "共 9 条线索；未发现显示占位卡片，点击已归档线索展开详情；线索进度条与计数实时刷新", "图6-1(g)(h)"],
        ["人物对话与分支后果", "已完成", "林老师、周明远、陈屿、苏晚晴多轮对话；风险选项触发永久性后果与状态提示", "图6-1(d)、表5.1"],
        ["推理验证", "已完成", "3 条推理各绑定线索组合；集齐后「提交验证」输出结论并推动阶段进入推理", "图6-1(i)(j)"],
        ["终审与多结局", "已完成", "满足「≥4 条线索 + ≥1 条推理」后进入终审，选择嫌疑人/手法/去向并确认；三种结局按条件触发", "图6-1(k)(l)(m)、图6-3、表5.1"],
        ["阶段进度与关键状态", "已完成", "顶部五阶段进度条与线索/推理/档案室/钟楼/周明远/陈屿/林老师状态条实时更新", "图6-1(c) 等各运行截图"],
        ["存档与重开", "已完成", "每次行动自动保存到 Preferences；3 个手动存档位可存入/读取/删除；重开前弹出确认并覆盖自动存档，不影响手动槽位", "图6-2(a)、表5.1"],
        ["进程重启恢复", "已完成", "force-stop 结束进程后重启，首页显示「继续调查 · 勘查 · 线索 x/9 · 推理 x/3」，点击后恢复原场景、阶段、线索与标志", "图6-2(b)(c)"],
        ["自动化测试", "已完成", "Hypium 本地单元测试 25 条（正常 16 / 边界 6 / 异常 3）全部通过；UI 自动化脚本完成真结局回归", "表5.1、docs/test-result.txt"],
        ["文档与演示", "已完成", "仓库包含需求说明书、README、架构图、真机截图与演示视频", "docs/、README.md"],
    ], widths=[2.6, 1.4, 7.4, 3.8], font_size=8.5, caption_text="表1.2 需求完成情况对照表")
    para(doc, "未纳入本版本的内容：在线云同步、多语言、音效与震动（均不属于选题强制要求）。")

    h(doc, "1.4 边界与异常分析", 2)
    para(doc, "项目在设计阶段重点分析了两类边界与异常情况。第一类是「业务边界」：线索恰好 4 条且已验证 1 条推理时终审入口恰好开放；重复执行一次性选项或重复提交同一推理必须被拒绝且不污染状态；未接案、未解锁场景、缺少前置线索/标志、线索不足、未进入终审就提交、提交非法嫌疑人/手法/去向等非法调用必须返回明确错误且不改变状态；案件结束后继续操作必须被拒绝。第二类是「数据与存储异常」：自动存档或手动存档出现非法 JSON、缺少字段、未知阶段、未知或重复线索 ID、非法结局 ID 时，读取流程不能崩溃；Preferences 读写或 flush 抛错时保存返回 false、读取返回 null，界面给出提示并允许继续游玩。上述情况在 GameEngine 与 SaveManager 中均有对应处理，并由 6 条边界测试与 3 条异常测试覆盖（详见第 5 章）。")


def build_section2(doc):
    h(doc, "2 系统架构", 1)
    h(doc, "2.1 整体架构", 2)
    para(doc, "应用采用清晰的三层结构：表现层（ArkUI 页面与组件）负责渲染与收集用户操作；业务逻辑层（GameEngine）是不依赖任何设备 API 的纯 ArkTS 模块，负责状态机、选项结算、线索与标志、推理验证、终审条件与结局计算；数据层由数据模型（GameTypes）、剧情与规则数据（StoryData）、存档管理（SaveManager）以及 HarmonyOS Preferences 适配器（PreferencesStore）组成。根页面 Index 负责启动时加载存档、屏幕路由、监听状态变化并触发自动存档。")
    add_image(doc, "architecture.png", "图2.1 系统架构图（图中各层均标注负责人：samzed-921，本项目为独立完成，全部模块由本人负责）", width_cm=15.6)
    para(doc, "以一次典型操作为例说明数据在各模块间的流转：玩家在现场页签点击「值班登记簿」并选择「翻查登记簿与台面」后，GameView 调用 GameEngine.chooseOption(state, 'hall_desk', 'desk_search', now)；引擎先克隆 GameState，校验阶段、场景解锁、选项是否执行过以及前置线索/标志，再根据选项 ID 写入线索 C-01（若周明远已警觉则不写入）并更新 visitedNodes、usedOptions、actionCount 与 updatedAt，最后通过 ActionResult 返回新状态。GameView 将新状态通过 onStateChange 回调交给 Index，Index 的 @State state 被整体替换，@Watch('onStateChanged') 随即触发 persistAuto()，经 SaveManager → PreferencesStore 调用 put 与 flush 将 JSON 写入自动存档键；同时新的 @Prop state 驱动顶部状态条、节点「已调查」标记、线索板计数和推理可验证状态同步刷新。")

    h(doc, "2.2 模块划分", 2)
    add_table(doc, ["模块名称", "主要职责", "输入 / 输出", "负责人"], [
        ["model/GameTypes.ets", "定义阶段、标志、线索 ID 枚举与全部数据结构、返回类型", "供所有模块引用的类型契约 → 类型定义", "samzed-921"],
        ["data/StoryData.ets", "维护 4 场景、18 节点、28 行动、9 线索、3 推理、3 结局及嫌疑人/手法/去向选项与查询函数", "ID/场景名 → 静态定义对象与标题文本", "samzed-921"],
        ["service/GameEngine.ets", "纯业务引擎：状态机、选项校验与结算、风险分支、推理验证、终审准入、结局判定、序列化校验", "GameState + 操作参数 → ActionResult（新 GameState + 文案 + 线索/标志变化 + 错误）", "samzed-921"],
        ["service/SaveManager.ets", "自动/手动存档读写、槽位摘要、损坏与异常兜底，依赖 KeyValueStore 抽象", "GameState / 槽位号 → 存档 JSON 或 SlotInfo / boolean / null", "samzed-921"],
        ["service/PreferencesStore.ets", "将 @kit.ArkData preferences 适配为 KeyValueStore 并创建 SaveManager", "UIAbilityContext → SaveManager；键值读写与 flush", "samzed-921"],
        ["pages/Index.ets", "根页面：启动加载自动存档与槽位、屏幕路由、@Watch 自动保存、子组件回调分发", "生命周期与子组件回调 → 状态更新与持久化", "samzed-921"],
        ["view/HomeView.ets", "档案风首页、委托简报、继续/新调查确认、档案柜槽位读取与删除", "@Prop 存档摘要与槽位 → 回调", "samzed-921"],
        ["view/GameView.ets", "调查主界面：阶段进度、关键状态条、四页签、事件底部面板、存档管理、终审确认、重开确认", "@Prop state → 用户操作回调与界面状态", "samzed-921"],
        ["view/EndingView.ets", "结局展示：徽标、标题、段落、判定、附记、统计、线索复盘与重新调查/返回首页", "@Prop state → 回调", "samzed-921"],
        ["common/Theme.ets", "统一深色档案主题颜色常量", "— → 颜色字符串", "samzed-921"],
        ["entry/src/test/*.test.ets", "Hypium 本地单元测试（25 条）与 FakeStore Mock", "测试用例 → Success / Failure", "samzed-921"],
        ["scripts/ui_auto.py、playthrough.py、make_diagrams.py、make_report.py", "模拟器 UI 自动化回归、演示录屏帧采集与合成、架构/流程图和报告生成", "模拟器/仓库数据 → 截图、MP4、PNG、DOCX", "samzed-921"],
    ], widths=[4.1, 6.2, 3.5, 1.8], font_size=8.5, caption_text="表2.1 系统模块及接口关系")
    para(doc, "各模块协同完成一次完整功能的方式是「统一状态源 + 不可变更新 + 分层回调」：GameEngine 只接收并返回 GameState 与 ActionResult，不直接触碰界面或存储；SaveManager 只关心 KeyValueStore 接口而不关心具体存储实现；界面层只读取引擎返回的状态并调用回调，不自行修改业务字段。开发过程中最典型的一次模块衔接是自动存档链路：GameView 在每次 chooseOption/verifyDeduction/enterJudgment/submitJudgment 成功后调用 onStateChange(next)，Index 的 @Watch 方法 persistAuto() 将 state 交给 SaveManager.saveAuto()，PreferencesStore 完成 put 与 flush；启动时 Index.init() 反向调用 loadAuto() 与 getSlots() 并通过 deserializeState() 校验，恢复为同一 GameState 后交给 GameView 渲染，实现了「引擎—根页面—存储适配器」的闭环。")

    h(doc, "2.3 本人职责", 2)
    para(doc, "本项目为独立完成，没有组员，本人（GitHub 账号 samzed-921）承担了从需求分析、架构设计、数据建模、业务引擎、持久化、ArkUI 界面、测试、问题修复到文档与演示的全部工作，对应源码包括 entry/src/main/ets 下的 model、data、service、view、pages、common 目录，entry/src/test 下的测试文件，以及 scripts 与 docs 目录。系统架构图中的表现层、业务逻辑层、数据层、自动化测试与本地存储均由本人负责，图中已逐层标注「负责人：samzed-921（本人）」。")
    para(doc, "开发中作出的关键设计决定包括：① 将全部业务规则收敛到纯函数式引擎 GameEngine，每次操作返回新的 GameState，避免 UI 与规则耦合，使 25 条单元测试可以直接在主机环境运行；② 用「风险选择产生不可逆线索损失」保证线索与选择真实改变后续事件：惊动周明远会使 C-01 与 C-07 消失，施压陈屿会使 C-03 永久不可得，这些后果均写入状态并影响推理验证、终审条件与结局；③ 用 KeyValueStore 接口隔离 Preferences，SaveManager 可被 FakeStore Mock 测试真实存储失败、损坏 JSON 等异常；④ 将自动保存放在根页面 @Watch 中，任何状态更新都会落盘，用户无需手动点击存档；⑤ 用终审准入门槛与结局判定优先级（错误指认 > 证据/推理不足 > 完整真相）把「阶段进度—推理验证—最终判断」串联为可验收的业务流程。")
    para(doc, "集成效果：GameView 与 EndingView 通过 @Prop 接收统一状态，Index 负责持久化与路由，HomeView 展示自动存档摘要与手动槽位；在模拟器上完成完整真结局流程后关闭进程再重启，应用能从「勘查」阶段与已收集线索恢复；重开、读档、删除存档与三种结局均由真实代码路径触发。相关源码位置：业务规则 entry/src/main/ets/service/GameEngine.ets；存档与适配 entry/src/main/ets/service/SaveManager.ets、PreferencesStore.ets；页面 pages/Index.ets、view/GameView.ets；测试 entry/src/test/GameEngine.test.ets、SaveManager.test.ets。")


def build_section3(doc):
    h(doc, "3 模块设计", 1)
    h(doc, "3.1 功能设计", 2)
    para(doc, "本人负责的核心业务是「调查结算与结局判定」。从用户发起操作开始，业务流程如下：玩家在首页点击开始或继续调查，Index 加载或创建 GameState；在委托阶段点击「接受调查」触发 acceptCase，阶段由 intro 变为 investigate；随后现场页签展示当前场景的节点卡片，点击节点后 getOptionViews 根据阶段、场景解锁、前置线索、前置标志与是否已执行计算每个选项的可用性与提示文案；玩家选择行动后 chooseOption 在克隆状态上校验输入、执行对应分支（获得线索、设置标志、解锁场景、改变人物态度或触发风险后果），返回新状态与叙事、获得线索列表、关键状态变化列表；每次成功操作都会更新 updatedAt 与 actionCount 并触发自动存档。")
    add_image(doc, "flow.png", "图3.1 核心业务流程图（本人负责全部模块）", width_cm=15.6)
    para(doc, "线索板页签列出 9 条线索的已归档/未发现状态与详情；推理页签根据 getDeductionStatus 展示每条推理所需线索的拥有情况，玩家集齐线索后调用 verifyDeduction，验证成功后写入 verifiedDeductions 并在首次验证时把阶段从 investigate 推进到 deduce；终审页签先通过 canEnterJudgment 展示三条准入条件（已接案、≥4 条线索、≥1 条推理），满足后调用 enterJudgment 进入 judge 阶段并展示嫌疑人、手法、去向三组单选卡片；确认提交时 submitJudgment 按优先级计算结局：嫌疑人不是周明远立即进入 wrong；嫌疑人是周明远时依次检查推理是否 3/3、9 条线索是否齐全、手法与去向是否完全正确，全部满足才进入 truth，否则进入 mist。提交成功后阶段变为 ending 并记录 endingId、endingReason 与结束时间。")
    para(doc, "边界情况处理：usedOptions 保证一次性选项不会重复结算；requiresClue/requiresFlag 与场景解锁判断同时作用于选项展示与引擎入口，避免绕过 UI 直接非法调用；verifyDeduction 缺线索时返回缺失线索标题且状态不变；submitJudgment 在字段缺失、非法选项或未进入 judge 阶段时拒绝执行；ending 阶段拒绝任何后续调查与验证。风险分支方面，zhou_accuse 会写入 zhou_alerted，使 desk_search 拿不到 C-01、locker_search 拿不到 C-07、zhou_ask_archive 被拒绝；chen_pressure 会写入 chen_refused，使 chen_promise 与 chen_show_sketch 返回错误且选项在视图中置灰；su_accuse 写入 su_offended，在错误指认苏晚晴时使结案说明附加更严厉的附记。测试与真机操作均已验证这些分支会产生可见且持续的影响。")

    h(doc, "3.2 数据设计", 2)
    add_table(doc, ["类 / 数据对象", "关键字段与类型", "业务含义", "存储与读取方式"], [
        ["GameState", "version:number；stage:string；currentSceneId:string；clues:string[]；flags:string[]；verifiedDeductions:string[]；visitedNodes:string[]；usedOptions:string[]；chenTrust:number；actionCount:number；endingId:string；endingReason:string；startedAt/updatedAt:number", "一局调查的全部业务状态，所有模块共享的唯一状态源", "serializeState → JSON 写入 Preferences 自动存档键 misty_files_auto_save 或手动槽位键 misty_files_slot_1..3；启动时 deserializeState 校验恢复"],
        ["ClueDef", "id、code、title、category、summary、detail、core:boolean", "9 条线索的编号、标题、摘要、详情与是否核心线索", "静态定义于 data/StoryData.ets，只读查询"],
        ["SceneDef / NodeDef / OptionDef", "SceneDef：id、name、location、tagline、description、glyph、colors、accent、unlockHint；NodeDef：id、sceneId、index、title、subtitle、teaser、intro、doneText、options；OptionDef：id、label、subtext、tag、requiresClue、requiresFlag、once、risk", "4 个场景、18 个事件节点、28 个行动及其解锁与条件元数据", "静态定义；运行时结合 GameState.visitedNodes/usedOptions/clues/flags 计算可用状态"],
        ["DeductionDef / EndingDef", "DeductionDef：id、code、title、subtitle、requiredClues、summary、conclusion；EndingDef：id、index、badge、title、subtitle、paragraphs、accent、colors、hint", "3 条推理验证的线索组合与结论；3 个结局的文案与视觉主题", "静态定义；验证状态存于 GameState.verifiedDeductions，结局记录于 endingId"],
        ["ActionResult / DeductionStatus / JudgeGate", "ActionResult：ok、state、narrative、gainedClueIds、flagsAdded、verifiedDeductionId、endingId、error；DeductionStatus：verified、ready、missingCount、clueStatuses；JudgeGate：allowed、checks", "引擎统一返回结构及推理验证、终审准入的界面状态", "内存中由引擎即时返回/计算，不单独持久化"],
        ["SlotInfo", "slot:number、empty:boolean、summary、stageLabel、clueCount、deductionCount、updatedAt", "手动存档位摘要，用于首页档案柜与存档弹窗展示", "SaveManager.getSlotInfo(slot) 读取槽位并解析生成；损坏存档标记为「存档损坏」"],
    ], widths=[2.6, 5.4, 4.0, 3.6], font_size=8.0, caption_text="表3.1 主要数据模型")
    para(doc, "持久化使用 Preferences 实例 misty_files_store，自动存档键为 misty_files_auto_save，三个手动槽位键为 misty_files_slot_1、misty_files_slot_2、misty_files_slot_3，值均为完整 GameState 的 JSON 字符串。每次状态变化后 Index 的 persistAuto() 调用 SaveManager.saveAuto()，内部执行 set 后调用 flush() 将内存修改刷入磁盘；读取时 deserializeState() 检查空串、非法 JSON、null、未知阶段与必要数组字段，过滤未知线索/推理 ID 并去重，结局阶段若结局 ID 非法则回退为 mist。手动槽位损坏时不会被当作空槽位，而是展示「存档损坏，建议删除」，用户可删除或忽略，不影响自动存档与游戏运行。")

    h(doc, "3.3 接口设计", 2)
    add_table(doc, ["接口 / 方法", "输入参数", "返回值", "异常 / 边界处理"], [
        ["createNewState(now)", "now:number 起始时间戳", "GameState（stage=intro，空线索/标志）", "无外部依赖；重复调用相互独立"],
        ["acceptCase(state, now)", "GameState、now:number", "ActionResult", "非 intro 阶段返回错误「调查委托已经接受过了」；ending 拒绝"],
        ["isSceneUnlocked(state, sceneId)", "GameState、sceneId:string", "boolean", "hall/library 恒可用；archive 需 archive_unlocked；clock_tower 需 tower_unlocked；未知场景返回 false"],
        ["getOptionViews(state, nodeId)", "GameState、nodeId:string", "OptionView[]", "未知节点返回空数组；自动隐藏已执行的一次性选项；缺前置条件时 enabled=false 并给出 lockedReason（缺少线索标题或前置提示、陈屿拒绝配合）"],
        ["chooseOption(state, nodeId, optionId, now)", "GameState、节点/选项 ID、now:number", "ActionResult（新状态 + 叙事 + 获得线索 + 新增标志 + error）", "拒绝 ending/intro 阶段、未知节点或选项、未解锁场景、重复执行、缺前置线索/标志、对已拒绝的陈屿继续对话；非法调用不修改状态且 actionCount 不变"],
        ["getDeductionStatus(state, id) / getAllDeductionStatuses(state)", "GameState、推理 ID", "DeductionStatus / DeductionStatus[]", "未知推理 ID 返回空状态对象"],
        ["verifyDeduction(state, deductionId, now)", "GameState、deductionId、now:number", "ActionResult", "拒绝 ending/intro、未知推理、重复验证；缺少所需线索时返回缺失线索标题且状态不变；首次成功将 investigate 推进到 deduce"],
        ["canEnterJudgment(state)", "GameState", "JudgeGate（allowed + 3 条检查项）", "ending 阶段恒不允许；逐项给出 passed 与 hint"],
        ["enterJudgment(state, now)", "GameState、now:number", "ActionResult", "不满足准入时返回失败条件清单；已处于 judge 时幂等返回 ok；ending 拒绝"],
        ["submitJudgment(state, input, now)", "GameState、JudgeInput（suspectId/methodId/locationId）、now:number", "ActionResult（endingId = truth/mist/wrong）", "非 judge 阶段、字段为空、非法嫌疑人/手法/去向均拒绝；成功后阶段置为 ending，拒绝后续操作"],
        ["serializeState(state) / deserializeState(raw)", "GameState / string", "string / GameState | null", "空串、坏 JSON、null、未知阶段、缺少数组字段返回 null；过滤未知/重复 ID；非法结局回退 mist"],
        ["SaveManager.saveAuto / loadAuto / hasAuto / clearAuto", "GameState / 无", "Promise<boolean> / Promise<GameState | null>", "内部 try/catch；存储抛错返回 false 或 null，不向上抛出"],
        ["SaveManager.saveSlot / loadSlot / deleteSlot / getSlotInfo / getSlots", "槽位号 1..3、GameState", "Promise<boolean> / Promise<GameState | null> / Promise<SlotInfo[]>", "非法槽位（0、4、99 等）直接返回 false/空信息；损坏 JSON 在 SlotInfo 中标记「存档损坏」，读取返回 null"],
        ["createSaveManager(context)", "common.UIAbilityContext", "Promise<SaveManager>", "初始化 Preferences 失败时由 Index 捕获并提示以内存模式运行"],
    ], widths=[3.6, 3.3, 4.0, 4.7], font_size=8.0, caption_text="表3.2 模块接口")
    para(doc, "关键方法在业务环节中的调用位置：acceptCase 在 GameView 的委托书按钮中调用；getOptionViews/chooseOption 在事件面板打开与点击选项时调用；getAllDeductionStatuses/verifyDeduction 在推理页签渲染与「提交验证」时调用；canEnterJudgment/enterJudgment 在推理页底部入口和终审页锁定提示中调用；submitJudgment 在终审确认弹窗的「确认提交」中调用；serializeState/deserializeState 由 SaveManager 在每次存取时调用。对于输入不符合预期的情况，引擎统一返回 ok=false 与中文 error，界面通过 promptAction Toast 展示且不改变状态；存储层则通过返回 false/null 与槽位损坏标记降级处理，确保非法输入、重复操作或存储故障都不会导致应用崩溃或数据被错误覆盖。")


def build_section4(doc):
    h(doc, "4 代码实现与贡献", 1)
    h(doc, "4.1 核心代码", 2)
    engine = read_lines("entry/src/main/ets/service/GameEngine.ets")
    index_lines = read_lines("entry/src/main/ets/pages/Index.ets")
    save_lines = read_lines("entry/src/main/ets/service/SaveManager.ets")
    pref_lines = read_lines("entry/src/main/ets/service/PreferencesStore.ets")

    para(doc, "（1）选项校验与风险分支。chooseOption 是调查结算的核心入口，它先基于克隆状态做完整的前置校验，再在 switch 中按选项 ID 执行真实的业务效果；其中 desk_search / zhou_accuse / locker_search / chen_pressure 等分支体现了「线索与选择真实改变后续事件」的设计。代码位于 entry/src/main/ets/service/GameEngine.ets 的 chooseOption 方法（下方为节选，省略了其余对话与调查分支）。")
    header = extract_between(engine, "export function chooseOption(", "const next = result.state;", include_end=True)
    cases = "\n".join([
        extract_case(engine, "desk_search"),
        "    // ……（其余调查与对话分支略）",
        extract_case(engine, "zhou_accuse"),
        extract_case(engine, "chen_pressure"),
        extract_case(engine, "locker_search"),
    ])
    code1 = header + "\n\n  // ……（switch 中节选以下分支）\n" + cases
    add_code(doc, code1, caption_text="代码4-1 chooseOption 的输入校验与风险分支（entry/src/main/ets/service/GameEngine.ets）", font_size=7.5)
    para(doc, "这段实现先校验阶段（intro/ending 不可操作）、节点是否存在、场景是否解锁、选项是否存在、once 选项是否已执行、requiresClue/requiresFlag 以及陈屿拒绝配合的上下文，任何一项不满足都直接返回 ActionResult（error 字段给出中文原因）且不修改原状态。校验通过后才进入 switch：desk_search 在未警觉时授予 C-01，已警觉时只返回「记录被抽走」的叙事；zhou_accuse 写入 zhou_alerted 并决定后续储物柜是否还能找到 C-07；chen_pressure 写入 chen_refused 并把 chenTrust 减 2；locker_search 根据 zhou_alerted 分别授予 C-07 或只留下被清空的柜子。执行完毕后统一标记 visitedNodes/usedOptions、actionCount+1、更新时间。实际运行中，玩家选择「翻查登记簿与台面」后事件面板立即展示获得线索「借阅登记残页」并归档（见图6-1(d)）；单元测试 normal_risk_branch_zhou_alerted_blocks_clues 与 normal_risk_branch_chen_refused_blocks_photo_clue 验证了风险分支的永久后果。")

    para(doc, "（2）推理条件验证。verifyDeduction 把「验证推理」从文字提示变成可执行的业务规则：先校验阶段与推理定义，再逐条检查所需线索是否拥有，收集缺失线索标题；只有全部满足时才向 verifiedDeductions 追加推理 ID，并在首次验证成功时将阶段从 investigate 推进到 deduce。")
    code2 = extract_between(engine, "export function verifyDeduction(", "export function canEnterJudgment(")
    add_code(doc, code2, caption_text="代码4-2 推理验证 verifyDeduction（entry/src/main/ets/service/GameEngine.ets）", font_size=7.8)
    para(doc, "该实现的关键是「失败无副作用」：函数操作的是 cloneState 得到的新状态，任何校验失败都返回原状态副本与错误信息。验证成功返回的 narrative 为对应推理结论，界面在卡片中展示「验证结论」并打上「已验证」标记；重复提交同一推理会收到「这条推理已经验证过了」的错误，边界测试 boundary_duplicate_verify_and_repeat_once_option_rejected 覆盖了该行为。三次验证全部完成后，线索板与推理页分别显示 9/9 与 3/3，阶段进度条推进至「推理」。")

    para(doc, "（3）终审准入与多结局判定。canEnterJudgment 把「至少 4 条线索、至少 1 条推理、已接案」组织成可展示的检查项列表，enterJudgment 在其上设置 judge 阶段；submitJudgment 则按优先级依次判定错位指控、迷雾未散与真相大白，并把判定原因写入 endingReason 供结局页展示。")
    code3 = extract_between(engine, "export function submitJudgment(", "export function isValidStage(")
    add_code(doc, code3, caption_text="代码4-3 终审提交与结局判定 submitJudgment（entry/src/main/ets/service/GameEngine.ets）", font_size=7.4)
    para(doc, "判定优先级保证了结局与条件严格对应：首先校验当前处于 judge 阶段以及三项选择非空且属于合法选项；若嫌疑人不是周明远，直接进入 wrong 并生成包含指认对象姓名的原因（若曾无端质问苏晚晴则追加附记）；若嫌疑人是周明远，依次检查已验证推理数是否达到 3、9 条核心线索是否齐全、手法与去向是否完全正确，任一不满足即进入 mist 并给出具体原因（如「推理链尚未完成（已验证 1/3）」），全部满足才进入 truth。这样，玩家可以选择提前终审或指认错误对象，从而在真实运行中进入三个不同结局；单元测试 normal_full_flow_reaches_truth_ending、normal_insufficient_deduction_leads_to_mist_ending、normal_wrong_suspect_leads_to_wrong_ending 与 normal_wrong_method_or_location_with_complete_evidence_is_mist 分别覆盖了这些路径。")

    para(doc, "（4）自动存档与 Preferences 适配。Index 通过 @Watch 监听根状态变化并调用 persistAuto()，SaveManager.saveAuto() 先序列化再 set，最后 flush 将数据刷入磁盘；PreferencesStore 封装了 @kit.ArkData preferences 的键值读写，使 SaveManager 可以独立于设备 API 进行单元测试。")
    code4 = extract_between(index_lines, "private async persistAuto(", "private async refreshSlots(")
    code5 = extract_between(save_lines, "async saveAuto(", "async hasAuto(")
    code6 = extract_between(pref_lines, "export class PreferencesStore", "export async function createSaveManager(")
    add_code(doc, code4, caption_text="代码4-4 根页面自动存档 persistAuto（entry/src/main/ets/pages/Index.ets）", font_size=7.8)
    add_code(doc, code5, caption_text="代码4-5 SaveManager 自动存档读写（entry/src/main/ets/service/SaveManager.ets）", font_size=7.8)
    add_code(doc, code6, caption_text="代码4-6 PreferencesStore 适配器（entry/src/main/ets/service/PreferencesStore.ets）", font_size=7.8)
    para(doc, "实现细节上，persistAuto 使用 saving/pendingSave 两个标志把并发触发合并为串行写入，避免连续快速操作时旧快照覆盖新快照；saveAuto 与 loadAuto 内部 try/catch，失败时分别返回 false 与 null，界面据此更新 saveStatus 并给出存档失败提示，而不会导致未捕获异常退出。真机验证中，执行一次调查后强杀应用进程再启动，首页能从 Preferences 读取到「继续调查 · 勘查 · 线索 2/9 · 推理 0/3」并恢复原场景，证明 put+flush 链路有效。")

    h(doc, "4.2 技术应用", 2)
    para(doc, "ArkTS 语言与 ArkUI 状态管理：应用使用 Stage 模型与 V1 状态装饰器，Index 用 @State 持有根状态并以 @Watch 驱动自动存档，HomeView/GameView/EndingView 通过 @Prop 接收单向状态快照，GameView 内部用 @State 管理页签、当前场景、事件面板与弹窗开关；所有业务状态更新遵循不可变原则，引擎返回新的 GameState 后整体替换，确保 @Prop 能观察到引用变化并刷新界面。开发过程中实际踩到了 V1 @Builder 的刷新限制（见 5.3 节），最终通过在主组件 build 中直接读取状态、让 @Builder 仅承担纯展示，以及给 ForEach 的 key 加入状态维度（线索是否拥有/是否选中、节点是否已调查、推理是否已验证、单选是否选中、存档摘要更新时间）解决。")
    para(doc, "交互与动画：首页徽章使用 opacity/scale 与 animation 实现呼吸效果；阶段进度条、线索进度条与推理进度条宽度变化带动画；结局标题与故事段落通过 opacity/translate/animation 实现淡入上移；场景英雄区使用 linearGradient 与 clip 呈现不同地点氛围；事件面板、存档弹窗与确认弹窗用 Stack 叠加实现；按钮点击效果与 Toast 通过 ArkUI 默认反馈与 promptAction 完成。EntryAbility 还通过 window.setWindowSystemBarProperties 将状态栏与导航栏设置为深色主题色，保证沉浸感。")
    para(doc, "HarmonyOS 数据持久化：选择 Preferences 而不是 RDB，是因为本项目的核心数据是单局游戏状态（一个 JSON 字符串，体积约 1 KB 级）以及三个手动存档槽，属于典型的小规模键值数据。官方文档说明 Preferences 适合轻量级配置或草稿类数据，put/putSync 只修改内存，必须调用 flush() 才会写入持久化文件，因此 SaveManager 每次保存都显式 flush；同时官方也指出 XML 模式不适合多进程并发访问且数据量建议控制在较小规模，所以项目采用「单进程 + 单实例 + 小 JSON」的使用方式，并通过 KeyValueStore 抽象保留迁移到 RDB 的可能。")
    para(doc, "业务数据建模与单元测试：剧情与规则拆分为 StoryData（静态数据）与 GameEngine（动态规则），使内容扩充无需改动引擎，规则调整不影响 UI；测试框架使用工程自带的 @ohos/hypium 1.0.21，在 entry/src/test 下编写本地单元测试，通过 hvigor 的 test 任务在主机环境真实运行；SaveManager 依赖 KeyValueStore 接口，测试中用 FakeStore 模拟正常存储、损坏 JSON 以及 get/set/remove 分别抛错三类依赖行为，从而在不接触真实设备存储的前提下覆盖异常路径。")
    para(doc, "工程与工具：DevEco Studio 5.0.5 创建 Stage 工程，hvigor 5.17.6 执行 assembleHap 与 test 任务；为在没有 IDE 的情况下自动化验证，编写了 scripts/ui_auto.py 与 playthrough.py，通过 hdc 与 uitest dumpLayout/uiInput 定位文本并点击、截图、在设备端循环采集 snapshot_display 帧并合成 MP4，完成了从接案到真相结局的完整回归，并生成本文使用的截图与演示视频。")

    h(doc, "4.3 Git 提交记录", 2)
    commits = git_commits()
    rows = []
    for short, subject, files in commits:
        if files:
            brief = "；".join(files[:3])
            if len(files) > 3:
                brief += f" 等 {len(files)} 个文件"
        else:
            brief = "合并提交"
        rows.append([short, subject, brief])
    if rows:
        add_table(doc, ["Commit 短哈希", "提交说明", "涉及文件 / 功能"], rows, widths=[2.3, 6.2, 7.0], font_size=7.8, caption_text="表4.1 本人 Git 提交记录（来自本仓库真实 git log）")
    else:
        para(doc, "（提交记录将在提交后由脚本自动写入。）")
    para(doc, f"以上提交均由本人 GitHub 账号 {GITHUB_USER} 完成并推送到 {REPO_URL}；个人贡献以 GitHub 实际代码变更及提交记录为准，评审可通过仓库提交历史逐条核对每项功能与文档。")


def build_section5(doc):
    h(doc, "5 模块测试", 1)
    h(doc, "5.1 Mock 测试设计", 2)
    para(doc, "本人负责的业务规则集中在 GameEngine 与 SaveManager 两个模块。测试目标是验证：完整调查路径能否从接案走到真相结局；风险选择是否产生不可逆的线索损失；推理验证、终审准入与三个结局的判定是否严格按数据条件执行；重复操作与非法输入是否被拒绝且不污染状态；存档 JSON 与损坏数据的序列化/反序列化是否健壮；存储层在读写失败时是否优雅降级。测试框架采用工程自带的 @ohos/hypium 1.0.21，用例位于 entry/src/test/GameEngine.test.ets 与 SaveManager.test.ets，通过 hvigor 的 test 任务在主机环境真实执行（命令：node \"E:/DevEco Studio/tools/hvigor/bin/hvigorw.js\" test --mode module -p module=entry@default -p product=default --no-daemon）。")
    para(doc, "Mock 设计：GameEngine 不依赖任何设备 API，测试直接构造 GameState 并通过辅助函数 step/collectFullEvidence/correctInput 组织输入，不需要 Mock 基础设施；SaveManager 依赖 KeyValueStore 接口，测试中实现 FakeStore（内部 Map<string,string> 模拟持久化数据，提供 failGet/failSet/failRemove 三个开关分别抛出异常，并统计 flushCount），从而在不接触真实 Preferences 的情况下测试成功保存、损坏 JSON、越界槽位与存储异常三类情况。每条用例都检查返回值、状态字段（stage/clues/flags/verifiedDeductions/actionCount/endingId/endingReason 等）与错误信息，避免只断言布尔结果。")
    para(doc, "测试用例选取原则：正常类覆盖完整真结局路径、两种关键风险分支、两种推理/证据不足结局、错误指认结局、存档存取与清理；边界类选取恰好 4 条线索且 1 条推理的终审门槛、重复执行 once 选项与重复验证、空串/坏 JSON/缺字段/未知阶段/未知与重复线索 ID、槽位 0/4/99 与损坏槽位；异常类覆盖未接案即操作、未知节点/选项、未解锁场景、缺前置线索/标志、未知推理、线索不足、未进入终审提交、空输入、非法嫌疑人/手法/去向、结局后继续操作，以及存储 get/set/remove 抛错。共 25 条，其中正常 16 条、边界 6 条、异常 3 条，超过作业要求的至少 6 条并完整覆盖三类。")

    h(doc, "5.2 测试结果", 2)
    para(doc, "在本地执行上述 hvigor test 命令，25 条用例全部通过，实际输出于 entry/.test/default/intermediates/test/coverage_data/test_result.txt（已复制到仓库 docs/test-result.txt）。执行摘要与代表性用例如下：")
    sample_log = "\n".join([
        "class=GameEngine",
        "test=content_has_required_scale          result=Success",
        "test=normal_full_flow_reaches_truth_ending result=Success",
        "test=normal_risk_branch_zhou_alerted_blocks_clues result=Success",
        "test=boundary_gate_requires_four_clues_and_one_deduction result=Success",
        "test=exception_invalid_inputs_are_rejected_without_side_effects result=Success",
        "test=normal_state_serialization_roundtrip result=Success",
        "class=SaveManager",
        "test=normal_auto_save_and_load           result=Success",
        "test=boundary_corrupted_slot_reported_and_deletable result=Success",
        "test=exception_store_failures_are_handled_gracefully result=Success",
        "Tests run: 25, Failure: 0, Error: 0, Pass: 25, Ignore: 0",
    ])
    add_code(doc, sample_log, caption_text="测试执行结果摘录（完整输出见 docs/test-result.txt）", font_size=8.5)
    add_table(doc, ["类别", "Mock 输入 / 前置条件", "预期结果", "实际结果与证据"], [
        ["正常", "完整路径：取得 9 条线索（C-01～C-09），验证 D1/D2/D3，进入终审并提交正确三项（周明远 / 钥匙+后窗 / 钟楼）", "endingId=truth，stage=ending，线索 9/9，推理 3/3，reason 含「证据链完整」", "通过（normal_full_flow_reaches_truth_ending；模拟器图6-1(m) 与 docs/demo.mp4）"],
        ["正常", "先 zhou_accuse 惊动周明远，再检查值班登记簿与储物柜；再请求周明远带路", "C-01、C-07 均不得；zhou_alerted=true；档案室仍未解锁", "通过（normal_risk_branch_zhou_alerted_blocks_clues）"],
        ["正常", "先 chen_pressure 施压，再尝试 chen_promise 与出示草图", "两次均返回「不愿再与你交谈」；C-03 未获得；getOptionViews 对应项 enabled=false", "通过（normal_risk_branch_chen_refused_blocks_photo_clue）"],
        ["正常", "4 条线索（C-01/C-02/C-04/C-08）+ 仅验证 D1，进入终审提交正确三项", "endingId=mist，reason 含「推理链尚未完成」", "通过（normal_insufficient_deduction_leads_to_mist_ending）"],
        ["正常", "完整证据但指认苏晚晴（suspectId=su）", "endingId=wrong，reason 含「苏晚晴」", "通过（normal_wrong_suspect_leads_to_wrong_ending）"],
        ["正常", "完整证据但手法选 pry_lock / 去向选 library", "均为 mist，reason 分别含「手法」「去向」", "通过（normal_wrong_method_or_location_with_complete_evidence_is_mist）"],
        ["正常", "truth 结束状态执行 serializeState → deserializeState；FakeStore 中自动存档、槽位存读删", "字段与时间戳一致；摘要含「勘查」「线索 2/9」「推理 0/3」", "通过（normal_state_serialization_roundtrip、SaveManager 4 条 normal 用例）"],
        ["边界", "恰好 4 条线索、0 条推理 → 验证 D1；重复执行 desk_search 与重复验证 D1", "验证前终审不允许，验证后恰好允许（checks=3）；重复操作 ok=false 且计数不变", "通过（boundary_gate_requires_four_clues_and_one_deduction 等 2 条）"],
        ["边界", "空串、坏 JSON、null、缺字段、未知阶段、未知/重复线索 ID、未知推理 ID、非法结局 ID；槽位 0/4/99；损坏槽位 2", "非法输入返回 null，未知/重复 ID 被过滤，非法结局回退 mist；非法槽位返回 false/空，损坏槽位标记「存档损坏」且可删除", "通过（boundary_deserialize_rejects_corruption、boundary_slot_range_validation、boundary_corrupted_slot_reported_and_deletable）"],
        ["异常", "未接案即 chooseOption/verifyDeduction；未知节点/选项；未解锁场景；缺线索/前置标志；未知推理；线索不足", "全部 ok=false 并返回明确中文 error；actionCount 保持 1，无副作用", "通过（exception_invalid_inputs_are_rejected_without_side_effects）"],
        ["异常", "未进入终审即 submitJudgment；空字段；非法嫌疑人/手法/去向；结局后继续 chooseOption/submitJudgment", "全部被拒绝并给出对应错误；合法提交后拒绝后续操作", "通过（exception_judgment_validation）"],
        ["异常", "FakeStore 分别令 get/set/remove 抛错，调用 saveAuto/saveSlot/loadAuto/loadSlot/clearAuto/deleteSlot/getSlotInfo", "save 返回 false，load 返回 null，getSlotInfo 标记「读取失败」，无未捕获异常", "通过（exception_store_failures_are_handled_gracefully）"],
    ], widths=[1.2, 5.4, 4.2, 4.8], font_size=7.8, caption_text="表5.1 模块测试记录")
    para(doc, "除单元测试外，还进行了模拟器 UI 自动化回归：scripts/playthrough.py 通过 uitest 驱动真实模拟器依次完成「委托书接案 → 大厅 3 个节点 → 阅览室 4 个节点 → 档案室 2 个节点 → 钟楼 1 个节点 → 线索板核对 9/9 → 推理验证 3/3 → 终审选择并确认 → 真相大白结局 → 返回首页」的完整流程；录屏阶段由脚本自动完成到推理验证并进入终审，终审与结局以同一轮模拟器截图及视频末尾关键画面呈现（docs/screenshots/、docs/demo.mp4，设备端以 snapshot_display 循环采集真实屏幕帧并降采样合成）。持久化方面另行执行 force-stop 测试：在一次调查中途强制结束进程并重新启动应用，首页显示自动存档摘要，继续调查后恢复原场景、阶段、线索与标志（详见 6.2 节与图6-2）。")

    h(doc, "5.3 问题与修复", 2)
    para(doc, "开发中最具代表性的真实问题是「状态更新后部分界面不刷新」。在模拟器上收集第一条线索（C-01）并关闭事件面板后，线索板已显示 1/9，但顶部关键状态条仍然显示「线索 0/9」；同时场景/节点已调查标记、推理卡状态、终审单选与存档槽位等依赖状态变化的局部区域也存在不刷新的风险。复现步骤稳定：接案 → 打开值班登记簿 → 选择翻查 → 收起记录，观察顶部状态条。")
    para(doc, "定位过程：最初怀疑是 @Prop 没有收到父组件新状态，但 ClueTab 在切换页签后能正确读取 state，说明状态本身已同步；进一步通过对比发现未刷新内容全部位于带参数的 @Builder（StatusChip(label, color)、SceneCard(scene)、NodeCard(node) 等）或 key 不变（key 仅为 clue.id / node.id）的 ForEach 中。查阅华为官方文档《@Builder装饰器：自定义构建函数》与 FAQ《@Builder装饰器参数传递限制与使用方式介绍》后确认：ArkUI V1 中 @Builder 默认按值传参，传入基础类型或多个参数时，状态变量变化不会触发 @Builder 内 UI 刷新；按引用传递仅在「单参数 + 对象字面量」时生效。同时 ForEach 以不变 key 复用子项时不会因为内部读取的状态变化而重新创建节点。")
    para(doc, "修复方法：① 将顶部状态条改为在 build 中直接读取 this.state（线索/推理/场景/人物状态），不再通过按值参数传入 @Builder；② 为所有动态列表的 ForEach key 加入状态维度，例如线索卡使用 clue.id + (owned ? '_o' : '_l') + (selected ? '_s' : '_n')，节点使用 node.id + (visited ? '_v' : '_u')，推理卡使用 st.id + verified + ready + missingCount，终审单选使用 opt.id + (selected ? '_s' : '_n')，存档槽位使用 slot + empty + updatedAt + summary；③ 场景卡、节点卡等 @Builder 在 key 变化时会重新构建，保证内部基于状态的样式同步。")
    add_code(doc,
             "// 修复前：@Builder 参数按值传递，状态变化不刷新\nthis.StatusChip('线索 ' + this.state.clues.length.toString() + '/9', Theme.GOLD)\n\n// 修复后：在主组件 build 中直接读取状态，并让 ForEach key 携带状态\nText('线索 ' + this.state.clues.length.toString() + '/9')\n  .fontSize(11).fontColor(Theme.GOLD) /* ... */.borderRadius(12)\n\nForEach(CLUES, (clue: ClueDef) => { /* 线索卡片 */ },\n  (clue: ClueDef) => clue.id + (this.isOwnedClue(clue.id) ? '_o' : '_l') +\n    (this.selectedClueId === clue.id ? '_s' : '_n'))",
             caption_text="代码5-1 状态刷新问题的修复前后对比（view/GameView.ets）", font_size=7.8)
    para(doc, "修复后重新编译安装并验证：接案后依次完成值班记录本与值班登记簿，关闭面板时顶部状态条立即显示「线索 2/9」，场景内「已调查 2/6」与节点「已调查」徽标同步出现；申请档案室门禁后状态条立即变为「档案室 · 已解锁」，场景卡从「未解锁」变为「可探索」；获得钟楼钥匙后钟楼状态条与场景卡同步解锁；推理验证与存档槽位也恢复实时刷新。该问题排查记录已作为本人对 ArkUI 状态管理理解的实践依据写入 6.3 节。")
    para(doc, "另外三个已修复的问题：① 事件底部面板首次打开时正文被垂直居中、顶部出现大块空白；原因是 Scroll 内容子项高度小于视口时默认对齐方式不符合预期，通过在事件面板与存档弹窗的 Scroll 上添加 .align(Alignment.TopStart) 修复（相关 API 可在本地 SDK component/common.d.ts 中核实）；② Preferences 的 put 只修改内存，若不 flush 则进程被 kill 后数据可能丢失；查阅官方《通过用户首选项实现数据持久化 (ArkTS)》后在 SaveManager 中统一先 set 再 flush，并通过 force-stop 重启验证恢复成功；③ 切换页签或从推理页底部点击「进入终审」后，主内容 Scroll 保留了上一页的滚动位置，导致终审表单直接停在中段；为 GameView 的主 Scroll 绑定 Scroller，并在 selectTab、handleEnterJudge 与 resetUi 中调用 scrollTo({ xOffset: 0, yOffset: 0, animation: false }) 回到顶部，重新验证进入终审后从「一、谁拿走了星轨怀表？」开始显示（相关 API 见本地 SDK component/scroll.d.ts）。")


def build_section6(doc):
    h(doc, "6 运行与总结", 1)
    h(doc, "6.1 运行效果", 2)
    para(doc, "以下围绕一条完整真结局操作流程说明应用运行效果（截图均来自 HarmonyOS 5.0.5 模拟器实际运行，演示录屏 docs/demo.mp4 记录场景探索 → 线索板 → 推理验证的真实屏幕帧，并附终审与真结局关键画面）。")
    para(doc, "启动应用后进入首页（图6-1(a)）：深蓝档案风封面展示「迷雾档案」标题、委托简报与开始按钮；若存在自动存档则显示「继续调查 · 阶段 · 线索 x/9 · 推理 x/3」以及三个手动存档位。点击「开始调查」进入调查委托书（图6-1(b)），阅读委托信息与规则要点后点击「接受调查 · 签下名字」，阶段由接案进入勘查并自动保存。")
    add_image(doc, "01-home.jpeg", "图6-1 应用运行效果（a）首页：档案风封面、委托简报与档案柜", width_cm=7.6)
    add_image(doc, "02-intro.jpeg", "图6-1 应用运行效果（b）调查委托书：接案与规则说明", width_cm=7.6)
    para(doc, "进入校史馆大厅（图6-1(c)）：顶部依次为标题与当前阶段、五阶段进度条、横向滚动的关键状态条（线索 0/9、推理 0/3、档案室上锁、钟楼上锁、周明远未惊动）以及现场/线索板/推理/终审四个页签；中部为四个场景卡片与当前场景英雄区；下方是 6 个事件节点。依次调查「值班记录本」取得 C-08、调查「值班登记簿」取得 C-01（图6-1(d) 展示事件结果面板的叙事、获得线索与关键状态反馈），再与林老师对话申请进入档案室，顶部状态条即时变为「档案室 · 已解锁」且场景卡变为「可探索」。")
    add_image(doc, "03-scene-hall.jpeg", "图6-1 应用运行效果（c）场景探索：阶段进度、关键状态条与事件节点列表", width_cm=7.6)
    add_image(doc, "04-event-clue.jpeg", "图6-1 应用运行效果（d）事件结算：翻查值班登记簿获得线索「借阅登记残页」", width_cm=7.6)
    para(doc, "切换到旧报刊阅览室（图6-1(e)），依次检查阅览桌取得监控盲区草图 C-04、翻查文学社专架取得截稿单 C-06、与陈屿对话并承诺保密取得取景条 C-03、翻阅服务台借还登记取得钟楼钥匙借用条 C-05（钟楼随之解锁）。随后进入档案室检查后窗取得 C-02、搜查周明远储物柜取得估价单 C-07；钟楼解锁后上到旧广播室（图6-1(f)），在播音台抽屉夹层找到星轨怀表 C-09。此时线索板（图6-1(g)）9 格全部点亮，点击任一线索可展开详情（图6-1(h)）。")
    add_image(doc, "05-scene-library.jpeg", "图6-1 应用运行效果（e）旧报刊阅览室场景", width_cm=7.6)
    add_image(doc, "06-scene-clocktower.jpeg", "图6-1 应用运行效果（f）钟楼旧广播室场景", width_cm=7.6)
    add_image(doc, "07-clue-board.jpeg", "图6-1 应用运行效果（g）线索板：9/9 线索归档与进度", width_cm=7.6)
    add_image(doc, "08-clue-detail.jpeg", "图6-1 应用运行效果（h）线索详情展开", width_cm=7.6)
    para(doc, "进入推理页签（图6-1(i)(j)）：三条推理卡分别列出所需线索的拥有状态，集齐后按钮变为金色「提交验证」。依次提交 D1、D2、D3，卡片变为绿色「已验证」并展示推理结论，阶段进度推进到「推理」；下方终审入口检查项全部通过后点击「进入终审」。终审页签（图6-1(k)）选择嫌疑人「周明远」、手法「用代管的备用钥匙进入，再从后窗离开并伪造入侵」、去向「钟楼旧广播室」，点击「作出最终判断」后在确认弹窗（图6-1(l)）核对三项选择并确认提交。")
    add_image(doc, "09-deduce-before.jpeg", "图6-1 应用运行效果（i）推理验证：所需线索与提交验证入口", width_cm=7.6)
    add_image(doc, "10-deduce-verified.jpeg", "图6-1 应用运行效果（j）推理验证完成：3/3 已验证与结论", width_cm=7.6)
    add_image(doc, "11-judge-selected.jpeg", "图6-1 应用运行效果（k）终审表单：三组单选完成", width_cm=7.6)
    add_image(doc, "12-judge-confirm.jpeg", "图6-1 应用运行效果（l）终审提交确认弹窗", width_cm=7.6)
    para(doc, "提交后进入结局页（图6-1(m)）：标题淡入展示「真相大白 · 凌晨的交接」，正文叙述周明远认罪、老K在钟楼侧门被拦下、怀表回归展柜；下方统计卡显示线索 9/9、推理验证 3/3、调查行动次数，结案判定为「证据链完整闭合，指控成立」，并依据林老师通气、是否惊动周明远、是否冒犯苏晚晴等标志展示卷宗附记。点击「重新调查」会创建全新 GameState 并覆盖自动存档，点击「返回首页」保留手动存档位。另两个结局（证据不足/手法去向错误触发「迷雾未散」，指认非周明远触发「错位的指控」）已由单元测试与引擎规则验证，可在游戏流程中通过提前终审或选择其他嫌疑人复现。")
    add_image(doc, "13-ending-truth.jpeg", "图6-1 应用运行效果（m）真相大白结局：剧情、判定与统计", width_cm=8.2)
    add_image(doc, "14-home-after-ending.jpeg", "图6-1 应用运行效果（n）结局后返回首页：可继续查看结局/新调查/读取手动存档", width_cm=7.6)
    if os.path.exists(os.path.join(SHOTS, "18-ending-mist.jpeg")):
        para(doc, "为验证不同条件触发的其他结局，脚本进一步从手动存档读取一个「4 条线索 + 仅验证 D1」的进度并进入终审：选择周明远、正确手法与去向时，因推理链未完成而进入「迷雾未散」结局（图6-3(a)）；在同样证据条件下改指认苏晚晴，则进入「错位的指控」结局（图6-3(b)）。两种结果与引擎判定优先级、单元测试预期完全一致。")
        add_image(doc, "18-ending-mist.jpeg", "图6-3 其他结局运行效果（a）迷雾未散：指认正确但证据链未完成", width_cm=7.6)
        add_image(doc, "19-ending-wrong.jpeg", "图6-3 其他结局运行效果（b）错位的指控：指认非真凶", width_cm=7.6)

    h(doc, "6.2 数据恢复与集成", 2)
    para(doc, "持久化数据以 GameState 为核心产生和修改：接案后 stage 由 intro 变为 investigate，调查节点会更新 clues、flags、visitedNodes、usedOptions 与 actionCount，验证推理会追加 verifiedDeductions，终审提交会写入 endingId、endingReason 并进入 ending。每次状态变化由 Index 的 @Watch('onStateChanged') 调用 persistAuto()，SaveManager 将 state 序列化为 JSON 通过 PreferencesStore 写入 Preferences 实例 misty_files_store 的 misty_files_auto_save 键并 flush 到磁盘；手动存档位 1～3 保存相同 JSON，读取时统一经过 deserializeState 校验。")
    para(doc, "真实恢复验证步骤：① 在模拟器中进行到调查中段（完成接案并取得部分线索），打开「存档」弹窗可见自动存档时间与三个手动槽位（图6-2(a)），将当前进度存入档案位 01；② 执行 hdc shell aa force-stop com.example.examproject 强制结束应用进程；③ 重新启动应用，首页从 Preferences 加载自动存档，显示「上次自动存档：勘查 · 线索 x/9 · 推理 y/3」与「继续调查」按钮（图6-2(b)）；④ 点击继续调查，应用恢复到上次所在场景，顶部状态条保留线索数、场景解锁与人物状态，节点保留已调查标记（图6-2(c)），验证结束后可继续完成推理与终审。")
    add_image(doc, "15-save-dialog.jpeg", "图6-2 数据恢复与集成结果（a）存档管理：自动存档实时状态与三个手动存档位", width_cm=7.6)
    add_image(doc, "16-restore-home.jpeg", "图6-2 数据恢复与集成结果（b）强杀进程后重启：首页恢复自动存档摘要", width_cm=7.6)
    add_image(doc, "17-resume-after-restart.jpeg", "图6-2 数据恢复与集成结果（c）继续调查恢复原场景、线索与关键状态", width_cm=7.6)
    para(doc, "集成层面，HomeView、GameView、EndingView 均不直接读写 Preferences：Index 统一创建 PreferencesStore/SaveManager 并暴露回调（onSaveSlot/onLoadSlot/onDeleteSlot/onListSlots），GameView 只在操作成功后调用 onStateChange 把新状态交回 Index，Index 负责持久化与屏幕切换（stage=ending 时切换 EndingView）。这种集成方式使手动槽位、自动存档、重开与结局回溯共享同一套状态与校验逻辑，槽位摘要损坏或读取失败也不会破坏当前游戏进度。")

    h(doc, "6.3 个人总结", 2)
    para(doc, "这次独立开发让我第一次完整经历了一个 HarmonyOS 应用从需求、建模、界面到测试与交付的闭环。开始动手前，我给自己定下的原则是「规则先行」：先把案件、场景、线索、推理与结局写成结构化的数据和纯函数引擎，再让 ArkUI 界面只负责呈现与收集输入。事实证明这个选择在后期排查问题时非常关键——当界面出现刷新异常时，25 条在主机环境直接运行的单元测试能迅速证明引擎行为是正确的，问题可以收敛到 UI 框架的状态与刷新规则上，而不必在业务与界面之间反复猜测。")
    para(doc, "项目中我遇到的两个具体技术疑问，促使我去查阅并比较了一手资料。第一个疑问是「为什么把状态传给 @Builder 后数据变了界面却不刷新」。我最初凭直觉认为是 @Prop 同步问题，后来改为阅读华为开发者文档《状态管理概述》《@Builder装饰器：自定义构建函数》以及 FAQ《@Builder装饰器参数传递限制与使用方式介绍》，并与本地 SDK 中 scroll.d.ts、common.d.ts 的声明以及实际运行日志相互印证，才确认 ArkUI V1 的 @Builder 默认按值传参不会在状态变化时刷新，只有在单参数对象字面量引用传递或直接读取组件状态时才会更新；同时 ForEach 以不变 key 复用节点也不会因为内部状态变化自动重建。基于这个认识，我把关键状态改为在主组件 build 中内联读取，并给所有动态 ForEach 的 key 加入状态维度，最终让状态条、节点标记、推理卡、单选与存档槽位全部实时刷新。这件事让我认识到：V1 状态管理在 API 17 上成熟稳定，但它的刷新粒度依赖开发者对「引用传递、直接读取、key 变化」的理解，若需要更细粒度的属性级观察，V2 的 @ObservedV2/@Trace 与 @Local/@Param 会是更合适的选择；不能只凭经验套用装饰器，必须查证对应版本的官方规则。")
    para(doc, "第二个疑问是「如何保证用户强杀进程后进度不丢」。我查阅了《通过用户首选项实现数据持久化 (ArkTS)》与《@ohos.data.preferences (用户首选项)》API 参考（本地 SDK 为 API 17，@ohos.data.preferences 自 API 9 起提供），确认 Preferences 适合本游戏这种约 1 KB 的单局 JSON 与少量归档槽位；同时资料也明确指出 XML 模式下 put/putSync 只修改内存，需要 flush 才写入持久化文件，且不适合多进程并发与大规模数据。据此我在 SaveManager 中统一 set 后立即 flush，并在每次状态变化时通过 @Watch 自动保存，还用 FakeStore 模拟读写抛错与损坏 JSON 验证降级逻辑；最后在模拟器上执行 force-stop 重启，确认阶段、线索、解锁状态与人物标志均可恢复。这个过程也让我认识到 Preferences 的局限：它没有查询能力、不适合多周目检索与历史记录分析，数据量增大后应考虑迁移到 RDB（RelationalStore），而通过 KeyValueStore 抽象隔离存储实现正是为未来迁移保留的退路。")
    para(doc, "下一步我有三个具体的学习计划，并已想好核查路径。第一，学习 ArkUI 状态管理 V2（@ObservedV2/@Trace、@Local/@Param、@Monitor），在官方文档「状态管理概述」与「@Builder装饰器」页面核对 API 17/18 及以上版本的差异，再把 GameView 迁移到一个小分支并保持现有 25 条单元测试与 UI 回归全部通过作为验收标准；第二，学习 HarmonyOS 关系型数据库 RelationalStore，查阅官方 RDB 开发指南与本地 SDK 的 @ohos.data.relationalStore.d.ts，设计一个「多周目存档与结局记录」的练习：用独立表保存每局状态与历史，比较 Preferences 与 RDB 在 100 条以上记录下的读写耗时与升级迁移体验，并以单元测试/仪器测试验证数据完整性；第三，持续跟进 HarmonyOS API 版本更新对已用能力的影响（例如 Preferences 的存储类型与多进程限制、ArkUI 组件与状态管理演进），具体做法是固定查阅华为开发者联盟官方文档与 OpenHarmony/docs 镜像的对应版本条目，结合本地 SDK 的 d.ts 签名与 DevEco Studio 真机/模拟器运行结果交叉验证，避免仅依赖二手博客或旧版教程。")
    para(doc, "最后，这次作业也让我体会到文档与自动化证据的重要：需求说明书中的接口契约、README 中的运行方法、25 条测试与 UI 自动化脚本、真实截图与录屏，不只是交付要求，更帮助我在最后阶段反复回归、快速发现回归问题。未来若继续迭代，我希望在保持规则严谨与测试覆盖的前提下，增加更多章节与线索类型，并用 RDB 和多周目记录提升重玩价值。")

    h(doc, "参考资料", 1)
    refs = [
        ("[1] 华为开发者联盟. 通过用户首选项实现数据持久化 (ArkTS)[EB/OL]. 指南-应用框架-ArkData-应用数据持久化. https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/data-persistence-by-preferences（访问日期 2026-12-25）.", 10),
        ("[2] 华为开发者联盟. @ohos.data.preferences (用户首选项) API 参考[EB/OL]. API 参考-应用框架-ArkData- ArkTS API，@ohos.data.preferences 自 API 9 起提供. https://developer.huawei.com/consumer/cn/doc/HarmonyOS-references/js-apis-data-preferences（访问日期 2026-12-25）.", 10),
        ("[3] 华为开发者联盟. 状态管理概述[EB/OL]. 指南-应用框架-ArkUI-UI 开发（ArkTS 声明式开发范式）-学习 UI 范式状态管理. https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-state-management-overview（访问日期 2026-12-25）.", 10),
        ("[4] 华为开发者联盟. @Builder 装饰器：自定义构建函数[EB/OL]. 指南-应用框架-ArkUI-UI 开发（ArkTS 声明式开发范式）-学习 UI 范式基本语法-组件扩展. https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-builder（访问日期 2026-12-25）.", 10),
        ("[5] 华为开发者联盟. @Builder 装饰器参数传递限制与使用方式介绍[EB/OL]. 应用框架开发-UI 界面 FAQ（faqs-arkui-1078）. https://developer.huawei.com/consumer/cn/doc/harmonyos-faqs/faqs-arkui-1078（访问日期 2026-12-25）.", 10),
        ("[6] 华为开发者联盟. 单元测试框架使用指导[EB/OL]. 测试-应用测试-单元测试和 UI 测试-自动化测试框架使用指导. https://developer.huawei.com/consumer/cn/doc/doccenter-testing/unittest-guidelines（访问日期 2026-12-25）.", 10),
        ("[7] OpenHarmony 文档镜像. zh-cn/application-dev/ui/state-management/arkts-builder.md 与 zh-cn/application-dev/reference/apis-arkdata/js-apis-data-preferences.md[EB/OL]. https://github.com/openharmony/docs（访问日期 2026-12-25，用于交叉核对华为官网文档内容）.", 10),
        ("[8] 本地开发环境与 SDK 声明：DevEco Studio 5.0.5；HarmonyOS SDK 5.0.5(17)，E:/DevEco Studio/sdk/default/openharmony/ets/api/@ohos.data.preferences.d.ts、@ohos.data.relationalStore.d.ts 与 component/common.d.ts（align 等属性）；工程 build-profile.json5 中 targetSdkVersion / compatibleSdkVersion 为 5.0.5(17)（核对日期 2026-12-25）.", 10),
    ]
    for text, size in refs:
        p = doc.add_paragraph()
        p.paragraph_format.line_spacing = 1.35
        p.paragraph_format.space_after = Pt(3)
        p.paragraph_format.first_line_indent = Pt(-16)
        p.paragraph_format.left_indent = Pt(16)
        run = p.add_run(text)
        set_run_font(run, "宋体", size)


def main():
    doc = setup_document()
    build_cover(doc)
    build_toc(doc)
    build_section1(doc)
    build_section2(doc)
    build_section3(doc)
    build_section4(doc)
    build_section5(doc)
    build_section6(doc)
    filename = f"鸿蒙高级应用开发工程师认证-{STUDENT_ID}-{STUDENT_NAME}-期末大作业报告.docx"
    out_path = os.path.join(ROOT, filename)
    doc.save(out_path)
    print("saved", out_path)


if __name__ == "__main__":
    main()
