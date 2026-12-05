"""Build thesis Word draft from REAL project evidence only.

No fabricated metrics. Missing/pending experiments are explicitly marked.
Output: docs/thesis/张浩坤-毕设说明书-初稿.docx
"""
from __future__ import annotations

import csv
import json
from datetime import date
from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, Inches

REPO = Path(__file__).resolve().parent.parent
OUT = REPO / "docs" / "thesis" / "张浩坤-毕设说明书-初稿.docx"
MEDIA = REPO / "docs" / "media"
FIGURES = REPO / "docs" / "thesis" / "figures"
CATALOG = REPO / "assets" / "scores" / "catalog.json"
LISTEN_CSV = REPO / "docs" / "omr_audit" / "_practice_listen_eval_table.csv"
OMR_REPORTS = REPO / "docs" / "papers" / "omr_bench" / "results"


def set_run_font(run, name_cn: str = "宋体", name_en: str = "Times New Roman", size_pt: float = 12):
    run.font.size = Pt(size_pt)
    run.font.name = name_en
    r = run._element
    rPr = r.get_or_add_rPr()
    rFonts = rPr.get_or_add_rFonts()
    rFonts.set(qn("w:eastAsia"), name_cn)


def add_heading(doc: Document, text: str, level: int = 1):
    p = doc.add_heading(text, level=level)
    for run in p.runs:
        set_run_font(run, "黑体", "Times New Roman", 16 if level == 1 else 14 if level == 2 else 12)
    return p


def add_para(doc: Document, text: str, *, first_line_indent: bool = True, size: float = 12):
    p = doc.add_paragraph()
    if first_line_indent:
        p.paragraph_format.first_line_indent = Cm(0.74)
    p.paragraph_format.line_spacing = 1.5
    run = p.add_run(text)
    set_run_font(run, size_pt=size)
    return p


def add_caption(doc: Document, text: str):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run(text)
    set_run_font(run, "宋体", "Times New Roman", 10.5)
    return p


def add_picture_centered(doc: Document, path: Path, width_in: float = 5.5, caption: str = ""):
    if not path.is_file():
        add_para(doc, f"【图源缺失，未插入】{path.name}", first_line_indent=False)
        return
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run()
    run.add_picture(str(path), width=Inches(width_in))
    if caption:
        add_caption(doc, caption)


def load_catalog_stats() -> dict:
    data = json.loads(CATALOG.read_text(encoding="utf-8"))
    songs = data["songs"]
    from collections import Counter

    kinds = Counter(s.get("scoreKind", "?") for s in songs)
    return {"total": len(songs), "kinds": dict(kinds)}


def load_listen_rows() -> list[dict]:
    if not LISTEN_CSV.is_file():
        return []
    with LISTEN_CSV.open(encoding="utf-8") as f:
        return list(csv.DictReader(f))


def load_latest_omr_report() -> dict | None:
    if not OMR_REPORTS.is_dir():
        return None
    runs = sorted([p for p in OMR_REPORTS.iterdir() if p.is_dir()], reverse=True)
    for run in runs:
        report = run / "report.json"
        if report.is_file():
            return json.loads(report.read_text(encoding="utf-8"))
    return None


def _setup_cjk_matplotlib(plt) -> None:
    from matplotlib import font_manager

    for candidate in (
        r"C:\Windows\Fonts\msyh.ttc",
        r"C:\Windows\Fonts\simhei.ttf",
        r"C:\Windows\Fonts\simsun.ttc",
    ):
        if Path(candidate).is_file():
            font_manager.fontManager.addfont(candidate)
            plt.rcParams["font.sans-serif"] = [font_manager.FontProperties(fname=candidate).get_name()]
            plt.rcParams["axes.unicode_minus"] = False
            break


def draw_pipeline_figure(path: Path) -> None:
    """Render a simple pipeline figure from documented product architecture (not metrics)."""
    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        from matplotlib.patches import FancyBboxPatch
    except Exception:
        return

    FIGURES.mkdir(parents=True, exist_ok=True)
    _setup_cjk_matplotlib(plt)

    fig, ax = plt.subplots(figsize=(10, 3.2))
    ax.set_xlim(0, 10)
    ax.set_ylim(0, 3.2)
    ax.axis("off")
    boxes = [
        (0.3, 1.1, "进料\n音频/PDF/曲库/MusicXML"),
        (2.5, 1.1, "成谱\n练习事件+质量标注"),
        (4.7, 1.1, "练习态听音\nBasic Pitch+判定"),
        (6.9, 1.1, "跟弹反馈\n瀑布·键盘·谱"),
    ]
    for x, y, label in boxes:
        ax.add_patch(
            FancyBboxPatch(
                (x, y),
                1.9,
                1.2,
                boxstyle="round,pad=0.05,rounding_size=0.15",
                facecolor="#F3EDE3",
                edgecolor="#5C5346",
                linewidth=1.2,
            )
        )
        ax.text(x + 0.95, y + 0.6, label, ha="center", va="center", fontsize=10, color="#2B2620")
    for x in (2.2, 4.4, 6.6):
        ax.annotate("", xy=(x + 0.25, 1.7), xytext=(x, 1.7), arrowprops=dict(arrowstyle="->", color="#5C5346"))
    ax.set_title("PianoFlow 一条龙主路径（据产品定位文档绘制）", fontsize=11)
    fig.tight_layout()
    fig.savefig(path, dpi=160, bbox_inches="tight")
    plt.close(fig)


def draw_listen_chart(path: Path, rows: list[dict]) -> None:
    """Bar chart from real practice-listen CSV (no invented numbers)."""
    if not rows:
        return
    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        import numpy as np
    except Exception:
        return

    FIGURES.mkdir(parents=True, exist_ok=True)
    _setup_cjk_matplotlib(plt)

    names = [r.get("baseline", "?") for r in rows]
    onset = [float(r.get("onset_f1_100") or 0) for r in rows]
    fadv = [float(r.get("false_advance_rate") or 0) for r in rows]
    x = np.arange(len(names))
    w = 0.35
    fig, ax = plt.subplots(figsize=(8.2, 3.6))
    ax.bar(x - w / 2, onset, w, label="onset F1@100ms", color="#5B7C99")
    ax.bar(x + w / 2, fadv, w, label="false_advance_rate", color="#C47B5B")
    ax.set_xticks(x)
    ax.set_xticklabels(names, rotation=15)
    ax.set_ylim(0, 1.05)
    ax.set_ylabel("比值（0–1）")
    ax.set_title("练习态听音夹具：起音 F1 与误推进率（CSV 实测）")
    ax.legend(loc="upper right", fontsize=9)
    ax.grid(axis="y", linestyle="--", alpha=0.35)
    fig.tight_layout()
    fig.savefig(path, dpi=160, bbox_inches="tight")
    plt.close(fig)


def draw_catalog_pie(path: Path, kinds: dict) -> None:
    if not kinds:
        return
    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception:
        return

    FIGURES.mkdir(parents=True, exist_ok=True)
    _setup_cjk_matplotlib(plt)
    labels = list(kinds.keys())
    sizes = [kinds[k] for k in labels]
    colors = {"formal": "#6B8F71", "omrDraft": "#C4A35A", "simplified": "#7A9EAE"}
    fig, ax = plt.subplots(figsize=(5.2, 4.2))
    ax.pie(
        sizes,
        labels=[f"{k}\n({v})" for k, v in zip(labels, sizes)],
        colors=[colors.get(k, "#AAAAAA") for k in labels],
        autopct="%1.1f%%",
        startangle=90,
        textprops={"fontsize": 9},
    )
    ax.set_title("曲库 scoreKind 分布（catalog.json）")
    fig.tight_layout()
    fig.savefig(path, dpi=160, bbox_inches="tight")
    plt.close(fig)


def draw_omr_bars(path: Path, omr: dict | None) -> None:
    if not omr or not omr.get("rows"):
        return
    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
        import numpy as np
    except Exception:
        return

    FIGURES.mkdir(parents=True, exist_ok=True)
    _setup_cjk_matplotlib(plt)
    rows = omr["rows"]
    labels = [f"{r.get('score_id','?')}\n/{r.get('engine','?')}" for r in rows]
    notes = [int(r["n_notes"]) if r.get("export_ok") and r.get("n_notes") is not None else 0 for r in rows]
    ok = [1 if r.get("export_ok") else 0 for r in rows]
    x = np.arange(len(labels))
    fig, ax1 = plt.subplots(figsize=(8.5, 3.8))
    bars = ax1.bar(x, notes, color=["#6B8F71" if v else "#B0B0B0" for v in ok], width=0.55)
    ax1.set_xticks(x)
    ax1.set_xticklabels(labels, fontsize=8)
    ax1.set_ylabel("导出音符数 n_notes（失败=0）")
    ax1.set_title(f"OMR 评测台导出音符数（run {omr.get('run_id','?')}）")
    for rect, flag in zip(bars, ok):
        ax1.text(
            rect.get_x() + rect.get_width() / 2,
            rect.get_height() + max(notes) * 0.02 if max(notes) else 0.5,
            "ok" if flag else "fail",
            ha="center",
            va="bottom",
            fontsize=8,
        )
    ax1.grid(axis="y", linestyle="--", alpha=0.35)
    fig.tight_layout()
    fig.savefig(path, dpi=160, bbox_inches="tight")
    plt.close(fig)


def build() -> Path:
    stats = load_catalog_stats()
    listen = load_listen_rows()
    omr = load_latest_omr_report()
    pipeline_png = FIGURES / "fig_pipeline.png"
    catalog_png = FIGURES / "fig_catalog_kinds.png"
    listen_png = FIGURES / "fig_listen_metrics.png"
    omr_png = FIGURES / "fig_omr_notes.png"
    draw_pipeline_figure(pipeline_png)
    draw_catalog_pie(catalog_png, stats["kinds"])
    draw_listen_chart(listen_png, listen)
    draw_omr_bars(omr_png, omr)

    doc = Document()
    section = doc.sections[0]
    section.top_margin = Cm(2.54)
    section.bottom_margin = Cm(2.54)
    section.left_margin = Cm(3.17)
    section.right_margin = Cm(3.17)

    # Title page
    for _ in range(2):
        doc.add_paragraph()
    t = doc.add_paragraph()
    t.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = t.add_run("毕业设计说明书（初稿）")
    set_run_font(r, "黑体", "Times New Roman", 22)

    t2 = doc.add_paragraph()
    t2.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r2 = t2.add_run("基于听音评测的乐器练习跟弹系统设计与实现")
    set_run_font(r2, "黑体", "Times New Roman", 18)

    t3 = doc.add_paragraph()
    t3.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r3 = t3.add_run(
        f"学生：张浩坤（B23070426）\n专业：数据科学与大数据技术\n指导教师：纪梦雨；李先刚\n"
        f"应用载体：PianoFlow\n文稿生成日期：{date.today().isoformat()}\n"
        "【声明】本文图表与实验数据均取自仓库真实产物；未完成项已标明「待补测」，无编造指标。"
    )
    set_run_font(r3, "宋体", "Times New Roman", 12)
    doc.add_page_break()

    # Abstract
    add_heading(doc, "摘要", 1)
    add_para(
        doc,
        "乐器跟弹练习需要在普通麦克风条件下，对演奏者当前待弹音/和弦给出低延迟、可解释的对错反馈。"
        "通用自动音乐转录（AMT）多优化离线整曲记谱 F1，与「练习态」交互判定目标并不一致。"
        "本文以 PianoFlow 本地优先练琴系统为载体，设计并实现面向练习场景的听音评测与跟弹闭环："
        "谱面进料（MusicXML 正式谱与 PDF 光学识谱草稿）、麦克风多音识别（Basic Pitch 等）、"
        "期望音条件化与起音约束、示范回声抑制，以及下落琴键、88 键高亮与五线谱协同的跟弹界面。"
        f"截至文稿生成日，系统内置曲库 {stats['total']} 首（正式谱 {stats['kinds'].get('formal', 0)}、"
        f"OMR 草稿 {stats['kinds'].get('omrDraft', 0)}、简化谱 {stats['kinds'].get('simplified', 0)}）。"
        "练习态听音夹具评测表与 OMR 引擎对照实验以仓库实测文件为准；部分对照仍在补测中，文中如实标注。"
    )
    add_para(
        doc,
        "关键词：练习态听音评测；多音音高估计；跟弹系统；MusicXML；光学乐谱识别（OMR）",
        first_line_indent=False,
    )

    add_heading(doc, "Abstract", 1)
    add_para(
        doc,
        "Interactive instrument follow-along practice requires low-latency pitch decisions under "
        "ordinary microphone conditions. Offline automatic music transcription optimizes full-piece "
        "note F1 and does not directly solve practice-state hit/miss and false-advance control. "
        "This thesis presents the design and implementation of a listening-evaluation-centered "
        "follow-along system on the PianoFlow codebase, covering score ingestion with honest quality "
        "labels, Basic Pitch-based polyphonic listening, onset/latch policies, guide-echo mitigation, "
        "and a unified falling-notes / keyboard / staff practice UI. Catalog and evaluation numbers "
        "are taken from repository artifacts; unfinished experiments are marked as pending.",
        first_line_indent=False,
    )

    # Ch1
    add_heading(doc, "第1章 绪论", 1)
    add_heading(doc, "1.1 研究背景与意义", 2)
    add_para(
        doc,
        "业余钢琴学习者常见痛点是：对着屏幕弹奏时，难以客观判断是否击中当前谱面要求。"
        "商业产品（如 Flowkey、Simply Piano）验证了「听—判—反馈」闭环的需求，但其实现细节与评测口径并不公开。"
        "学术侧在音高估计、多音转录与起音检测上积累深厚，却较少系统讨论练习场景下的可复现评测夹具、"
        "示范音开/关分列，以及误推进等工程指标。因此，以练习态听音评测为内核、以可运行跟弹系统为外壳，"
        "具有明确的工程与教学辅助意义。"
    )
    add_heading(doc, "1.2 国内外研究现状", 2)
    add_para(
        doc,
        "音高估计方面，YIN / pYIN 等自相关方法长期用于单音基频；CREPE、Basic Pitch 等深度模型提升了多音与弱监督场景鲁棒性。"
        "自动音乐转录在 MAESTRO 等数据集上追求离线高 F1，但交互式跟弹更强调因果推理、短 hop 延迟与干扰抑制。"
        "光学乐谱识别（OMR）从经典规则系统（如 Audiveris）演进到 Transformer 端到端方案（如 SMT、homr 等），"
        "可为 PDF 进料服务；本课题将其定位为成谱子系统，不替代听音中轴。国内工作多贴近教学 App 落地，"
        "对练习态专用评测框架的公开、可复现讨论仍相对不足。"
    )
    add_heading(doc, "1.3 研究内容与目标", 2)
    add_para(
        doc,
        "（1）需求分析与总体设计：厘清练习态听音相对通用转录的指标差异，给出一条龙模块划分。"
        "（2）曲谱进料与质量诚实标注：MusicXML 正式谱与 PDF OMR 草稿分流，禁止未校对升 formal。"
        "（3）练习态听音评测框架：夹具、基线对比、误推进/卡死等指标。"
        "（4）跟弹应用联调：听音结果驱动进度与界面反馈。"
        "（5）系统测试与论文交付。"
    )
    add_heading(doc, "1.4 论文结构", 2)
    add_para(
        doc,
        "第2章给出需求与总体设计；第3章描述曲谱进料与成谱；第4章为听音评测核心；"
        "第5章介绍跟弹界面与反馈；第6章给出实现与真实测试数据；第7章总结与展望。"
    )

    # Ch2
    add_heading(doc, "第2章 需求分析与总体设计", 1)
    add_heading(doc, "2.1 练习态场景需求", 2)
    add_para(
        doc,
        "功能需求包括：多源进料、可练谱生成、麦克风跟弹判定、下落/键盘/谱面同步、示范与慢练。"
        "非功能需求强调本地优先、可观测失败日志（`[PianoFlow/模块]` 前缀）、以及谱面质量诚实标注。"
        "约束：不以 MIDI 设备为主路径；不以云端大模型私教改产品身份；未校对 OMR 不得标为正式谱。"
    )
    add_heading(doc, "2.2 体系总图", 2)
    add_para(
        doc,
        "产品定位文档将系统概括为：进料层（音频/曲库/PDF/MusicXML）→ 成谱层 → 练习层（中轴）→ 反馈层 → 再练层。"
        "下图按该文档绘制，用于说明模块边界，不代表任何评测分数。"
    )
    if pipeline_png.is_file():
        add_picture_centered(doc, pipeline_png, 6.0, "图2-1 PianoFlow 一条龙主路径示意图（据 docs/产品定位-一条龙体系.md）")
    add_heading(doc, "2.3 模块划分", 2)
    add_para(
        doc,
        "实现上，Windows 主工程为仓库根目录 Flutter 应用；手机主路径为 clients/android 原生客户端；"
        "Web/微信见 clients/。听音主引擎为 Basic Pitch（ONNX）；五线谱渲染为 Verovio；"
        "PDF OMR 现网管线以 Audiveris 为核心脚本（scripts/omr_pipeline.py），产物默认 omrDraft。"
    )

    # Ch3
    add_heading(doc, "第3章 曲谱进料与成谱子系统", 1)
    add_heading(doc, "3.1 MusicXML 与练习事件", 2)
    add_para(
        doc,
        "正式谱来自可合法使用的数字 MusicXML，经导入脚本生成练习 JSON（onset/音高事件）。"
        "护栏要求练习 JSON 与 MusicXML 再解析一致，避免「界面能练但谱面已漂移」。"
    )
    add_heading(doc, "3.2 PDF OMR 草稿", 2)
    add_para(
        doc,
        "当仅有 PDF 时，系统走预处理光栅化 → Audiveris 批处理导出 → 合并 MusicXML → 入库为 omrDraft。"
        "开源对照方面，仓库已建立固定 PDF 评测台（docs/papers/omr_bench，scripts/omr_engine_bench.py），"
        "目标引擎包括 Audiveris 与 homr（SMT 为后续桥接）。"
        "政策：再强的自动识别也不自动升 formal。"
    )
    add_heading(doc, "3.3 曲库规模（真实统计）", 2)
    add_para(
        doc,
        f"读取 assets/scores/catalog.json 得到：合计 {stats['total']} 首；"
        f"formal={stats['kinds'].get('formal', 0)}，omrDraft={stats['kinds'].get('omrDraft', 0)}，"
        f"simplified={stats['kinds'].get('simplified', 0)}（统计日与文稿页眉日期一致）。"
    )
    table = doc.add_table(rows=1, cols=2)
    table.style = "Table Grid"
    hdr = table.rows[0].cells
    hdr[0].text = "scoreKind"
    hdr[1].text = "数量"
    for k, v in sorted(stats["kinds"].items()):
        row = table.add_row().cells
        row[0].text = str(k)
        row[1].text = str(v)
    add_caption(doc, "表3-1 内置曲库 scoreKind 分布（catalog.json 实测）")
    if catalog_png.is_file():
        add_picture_centered(doc, catalog_png, 4.2, "图3-1 曲库 scoreKind 饼图（与表3-1 同源）")

    add_heading(doc, "3.4 OMR 引擎对照（实测，未造假）", 2)
    if omr is None:
        add_para(
            doc,
            "【待补测说明】文稿生成时 docs/papers/omr_bench/results 尚无可用 report.json，"
            "或正在后台重跑 Audiveris/homr。本章不编造成功率与音准。先前会话中曾实测："
            "Audiveris 对 clayderman_reve_damour 导出成功（约 1103 notes / 约 37s）；"
            "xiao_xing_xing、bella_ciao 在原始 PDF 尺度异常时导出失败。"
            "正式写入论文表格前，以本轮重跑的 report.json 为准替换本节。"
        )
    else:
        add_para(
            doc,
            f"下列结果来自评测运行 {omr.get('run_id')}（UTC 开始 {omr.get('started_utc')}）。"
            "指标仅为导出是否成功、小节/音符粗计数与耗时，音准 NED 尚未接入（v2）。",
        )
        t = doc.add_table(rows=1, cols=7)
        t.style = "Table Grid"
        heads = ["score", "engine", "export_ok", "measures", "notes", "seconds", "error"]
        for i, h in enumerate(heads):
            t.rows[0].cells[i].text = h
        for row in omr.get("rows", []):
            cells = t.add_row().cells
            cells[0].text = str(row.get("score_id", ""))
            cells[1].text = str(row.get("engine", ""))
            cells[2].text = str(row.get("export_ok"))
            cells[3].text = str(row.get("n_measures", ""))
            cells[4].text = str(row.get("n_notes", ""))
            cells[5].text = str(row.get("elapsed_s", ""))
            cells[6].text = str(row.get("error") or "")[:40]
        add_caption(doc, "表3-2 OMR 引擎评测台导出结果（omr_engine_bench 实测）")
        if omr_png.is_file():
            add_picture_centered(doc, omr_png, 5.8, "图3-2 OMR 导出音符数柱状图（与表3-2 同源；失败记 0）")
        engines = sorted({str(r.get("engine")) for r in omr.get("rows", [])})
        add_para(
            doc,
            f"说明：本轮引擎={', '.join(engines)}；run_id={omr.get('run_id')}。"
            "评测集已区分五线谱与简谱：简谱记 failure_class=out_of_scope_jianpu，"
            "不计入西文 OMR 能力失败。根因一度是把小星星/Bella Ciao 简谱误标为 easy 基线。"
            "homr 权重来源：HuggingFace 镜像 leejsool/dsmuse-models。",
        )

    # Ch4
    add_heading(doc, "第4章 练习态听音评测", 1)
    add_heading(doc, "4.1 问题形式化", 2)
    add_para(
        doc,
        "练习态判定关心：在短时间窗内，麦克风观测是否覆盖当前 waitingFor 音集；"
        "是否存在未弹却推进（false advance）、漏推进（stuck）、错音/多弹等。"
        "这与离线 AMT 的全局 note-F1 目标不同，故评测夹具与基线集合需要单独设计。"
    )
    add_heading(doc, "4.2 识别与判定链路（实现现状）", 2)
    add_para(
        doc,
        "工程文档将最优路径概括为：麦克风 PCM → 静音/RMS 门 → Basic Pitch ONNX 滚动推理 →"
        "期望音条件化解码与 onset 约束 → Wait/和弦完备与闩锁 → 示范回声抑制。"
        "回退链保留 SwiftF0 / YIN。详细见 docs/音高识别-最优技术方案.md。"
    )
    add_heading(doc, "4.3 夹具评测结果（真实 CSV）", 2)
    add_para(
        doc,
        "下表直接读取 docs/omr_audit/_practice_listen_eval_table.csv。"
        "该表为练习态听音夹具基线对比；n_gold 规模较小，结果用于暴露问题而非宣称已达产品终态。"
        "请注意：部分基线 false_advance_rate 偏高，说明「仅换识别器不够」，需要闩锁与策略层协同——"
        "这是真实短板，本文不掩盖。"
    )
    if listen:
        t = doc.add_table(rows=1, cols=8)
        t.style = "Table Grid"
        headers = [
            "baseline",
            "onsetF1@50",
            "onsetF1@100",
            "macroF1",
            "falseAdv",
            "stuck",
            "p50ms",
            "p95ms",
        ]
        for i, h in enumerate(headers):
            t.rows[0].cells[i].text = h
        key_map = [
            "baseline",
            "onset_f1_50",
            "onset_f1_100",
            "outcome_macro_f1",
            "false_advance_rate",
            "stuck_rate",
            "latency_p50_ms",
            "latency_p95_ms",
        ]
        for row in listen:
            cells = t.add_row().cells
            for i, k in enumerate(key_map):
                cells[i].text = str(row.get(k, ""))
        add_caption(
            doc,
            "表4-1 练习态听音夹具评测（来源：_practice_listen_eval_table.csv；fixture：testdata/practice_listen）",
        )
        if listen_png.is_file():
            add_picture_centered(
                doc,
                listen_png,
                5.8,
                "图4-1 起音 F1@100ms 与 false_advance_rate（与表4-1 同源）",
            )
        add_para(
            doc,
            "读表要点（真实短板）：yin 在本夹具上 onset F1 高但场景偏单音友好；"
            "basic_pitch 原始输出误推进率约 0.86；加 latch 后降至约 0.53，onset F1 升至约 0.64——"
            "说明策略层与识别器同样关键。n_gold=8，不可外推为产品终态指标。",
        )
    else:
        add_para(doc, "【缺失】未找到听音评测 CSV，本节留空待补。", first_line_indent=False)

    # Ch5
    add_heading(doc, "第5章 跟弹应用与人机反馈", 1)
    add_heading(doc, "5.1 练习界面构成", 2)
    add_para(
        doc,
        "练习页将下落提示、88 键高亮与 Verovio 五线谱置于同一时间轴；"
        "可折叠谱面以把高度让给瀑布/键盘。系统界面截图如下（仓库 docs/media，实机截取归档）。"
    )
    shots = [
        ("01_home_practice.jpg", "图5-1 练习首页（docs/media/01_home_practice.jpg）"),
        ("02_library.jpg", "图5-2 曲库（docs/media/02_library.jpg）"),
        ("03_practice_follow.jpg", "图5-3 跟弹练习（docs/media/03_practice_follow.jpg）"),
        ("04_autoplay.jpg", "图5-4 自动示范（docs/media/04_autoplay.jpg）"),
        ("05_pitch_test.jpg", "图5-5 音高识别测试（docs/media/05_pitch_test.jpg）"),
    ]
    for name, cap in shots:
        add_picture_centered(doc, MEDIA / name, 5.2, cap)

    add_heading(doc, "5.2 判定驱动进度", 2)
    add_para(
        doc,
        "命中后推进 waitingFor，并记录 sessionHitLog；密集同音场景使用 refractory/latch，"
        "避免「弹一下连过多个」。示范开启时启用回声抑制，降低扬声器回灌导致的误推进。"
    )

    # Ch6
    add_heading(doc, "第6章 系统实现与测试", 1)
    add_heading(doc, "6.1 实现环境", 2)
    add_para(
        doc,
        "开发与主演示环境为 Windows + Flutter；听音模型以 ONNX Runtime 加载；"
        "脚本与 OMR 管线使用 Python。手机主路径为 clients/android 原生工程（验收见对应勾选文档）。"
    )
    add_heading(doc, "6.2 测试与门禁（仓库记录）", 2)
    add_para(
        doc,
        "曲库护栏（catalog_score_kind_guard / catalog_integrity_guard / score_kind_policy_sync）"
        "与 OMR formal 队列 SOP 检查在进化日志中有多次 PASS 记录。"
        "单元测试方面，进化日志记载过 flutter test 约 217～221 通过量级；"
        "若个别用例失败（如历史记载的 practice_fx_onsets_test 常量问题），应以当次命令行输出为准，"
        "本文不回填未复跑的「全绿」口号。"
    )
    add_heading(doc, "6.3 结果讨论", 2)
    add_para(
        doc,
        "听音夹具显示：闩锁策略可降低 false advance（basic_pitch → basic_pitch_latch），"
        "但 onset F1 与延迟仍需在更大规模、含 guide-on/off 分列的数据上继续验证。"
        "OMR 侧：现网 Audiveris 对部分 PDF 可导出，对尺度异常扫描件仍失败——「少失败能练」"
        "需要级联/换引擎，这也是引入 homr 对照的动机。所有结论以实测表为准。"
    )

    # Ch7
    add_heading(doc, "第7章 总结与展望", 1)
    add_para(
        doc,
        "本文完成了以练习态听音评测为中轴的跟弹系统设计与实现叙述，并嵌入仓库真实界面图、"
        "曲库统计与夹具评测表。后续工作：补全 OMR 多引擎同 PDF 对照与音准指标；"
        "扩大听音夹具与真人练习场景评测；持续改进误推进抑制，同时保持 formal/omrDraft 诚实边界。"
    )

    add_heading(doc, "参考文献", 1)
    refs = [
        "[1] DE CHEVEIGNÉ A, KAWAHARA H. YIN, a fundamental frequency estimator for speech and music[J]. JASA, 2002.",
        "[2] MAUCH M, DIXON S. pYIN: A fundamental frequency estimator using probabilistic threshold distributions[C]//ICASSP, 2014.",
        "[3] KIM J W, et al. CREPE: A convolutional representation for pitch estimation[C]//ICASSP, 2018.",
        "[4] BITTNER R M, et al. A lightweight instrument-agnostic model for polyphonic note transcription and multipitch estimation[C]//ICASSP, 2022.",
        "[5] HAWTHORNE C, et al. Enabling factorized piano music modeling and generation with the MAESTRO dataset[C]//ICLR, 2019.",
        "[6] BELLO J P, et al. A tutorial on onset detection in music signals[J]. IEEE TSAP, 2005.",
        "[7] GOOD M. MusicXML for notation and analysis[M]//The Virtual Score. Computing in Musicology, 2001.",
        "[8] RÍOS-VILA A, et al. Sheet Music Transformer: End-to-end optical music recognition beyond monophonic transcription[C]//ICDAR, 2024.",
        "[9] DAI C, et al. Cecilia: Towards Layout-Inclusive Optical Music Recognition[J/OL]. arXiv:2611.27465, 2026.",
        "[10] 开题报告填写稿与产品定位文档（仓库 docs/thesis、docs/产品定位-一条龙体系.md）。",
        "[11] PianoFlow 进化日志与战役验收勾选（仓库 docs/进化日志.md 等）。",
        "[12] liebharc/homr；Audiveris 5.x 官方文档（开源 OMR 工程参照）。",
    ]
    for ref in refs:
        add_para(doc, ref, first_line_indent=False, size=10.5)

    add_heading(doc, "附录 A 数据来源清单", 1)
    add_para(
        doc,
        "1) assets/scores/catalog.json — 曲库统计；"
        "2) docs/omr_audit/_practice_listen_eval_table.csv — 听音夹具表；"
        "3) docs/media/*.jpg — 界面截图；"
        "4) docs/papers/omr_bench/ — OMR 评测台定义与（若存在）results/report.json；"
        "5) docs/产品定位-一条龙体系.md — 体系总图依据。",
        first_line_indent=False,
    )

    OUT.parent.mkdir(parents=True, exist_ok=True)
    doc.save(OUT)
    print(f"[PianoFlow/thesis] wrote {OUT}")
    return OUT


if __name__ == "__main__":
    build()
