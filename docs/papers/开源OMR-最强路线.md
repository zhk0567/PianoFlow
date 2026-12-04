# 开源 OMR 最强路线（PianoFlow）

> 目标：**少失败能练** + **草稿音更准**。  
> 约束：无人校对 → 产物一律 `omrDraft`；禁止升 `formal`。  
> 启动：2026-12-04。配套评测台：[`omr_bench/`](./omr_bench/README.md)、`scripts/omr_engine_bench.py`。

---

## 1. 结论（先读）

| 角色 | 方案 | 为何 |
|------|------|------|
| **工程主攻** | [liebharc/homr](https://github.com/liebharc/homr) | PDF/图 → **MusicXML**；grand staff；TrOMR 系；相对 Audiveris/oemer 更贴现代 DL |
| **论文精度天花板** | [antoniorv6/SMT](https://github.com/antoniorv6/SMT) / SMT NeXt | 全页 pianoform；MIT；HF 权重；输出多为 **bekern**（需转 MusicXML） |
| **现网保底** | Audiveris 5.11（已接 `omr_pipeline`） | 可导出、可批处理；密谱失败率与音准上限一般 |
| **观望** | Cecilia（arXiv:2611.27465） | 指标强，~2B，**权重未公开** → 暂不能实装 |
| **对照** | oemer / OmniOMR·Zeus / Clarity-OMR | ablation；不期望当主线 |

**落地架构（目标态）：**

```text
PDF → 现有 preprocess
   → 并行/级联：Audiveris ‖ homr ‖（研）SMT→MusicXML
   → 选「可 parse 且指标更优」的稿 → _omr_work → finish-import（omrDraft）
```

许可注意：homr **AGPL-3.0** → 商用宜 **子进程/旁路**；SMT **MIT** 更友好。

---

## 2. 开源对照表

| 方案 | 输出 | 许可 | 钢琴/大谱表 | 与管线契合 |
|------|------|------|-------------|------------|
| Audiveris 5.x | MusicXML / MXL | AGPL 系 | 能，密谱易崩 | **已接** |
| oemer | MusicXML | 开源 | ≤2 谱表/组 | 作者指向 homr |
| **homr** | **MusicXML** | **AGPL-3.0** | **grand staff** | 直出，最易替换/旁路 |
| SMT / SMT NeXt | bekern 等 | MIT | 专攻 pianoform | 需转换层 |
| Zeus / OmniOMR | MusicXML / LMX | MIT | staff 级研究 | 拼页要自建 |
| Cecilia | → MusicXML | 论文 | 强 | 无权重 |

文献：

- SMT 全页钢琴：[arXiv:2405.12105](https://arxiv.org/html/2405.12105)（IJCV 2026）
- Cecilia：[`Cecilia-Layout-Inclusive-OMR.md`](./Cecilia-Layout-Inclusive-OMR.md)
- homr PyPI：`homr`（Python **3.11–3.12**；本机可用 `py -3.12` / `uvx`）

---

## 3. 「最强」拆成两条指标

1. **少失败能练**：整本导出成功率、MusicXML 可 parse、能进练习 JSON。  
2. **草稿音更准**：相对参考（公域 GT 或引擎间一致率）的 pitch / onset 编辑距离；听感抽检。

二者最优引擎可能不同 → **级联/投票**，不要只信论文榜。

域偏移：密织流行改编 PDF ≠ 合成 GrandStaff 域。必须以 **本仓库 `third_party/scores_pdf`** 定榜。

---

## 4. 评测集（固定，勿随意换）

见 [`omr_bench/manifest.json`](./omr_bench/manifest.json)。初版曲目：

| id | 难度标签 | 用途 |
|----|----------|------|
| `xiao_xing_xing` | 简单 | 成功率基线 |
| `bella_ciao` | 简单–中 | 导出稳定性 |
| `clayderman_reve_damour` | 中 | 钢琴织体 |
| `beethoven_moonlight_sonata` | 中–难 | 经典钢琴 |
| `hisaishi_castle_in_the_sky` | 中–难 | 改编谱 |
| `jue_bie_shu` | 难 | 密织；现网痛点 |
| `rush_e` | 难 | 极密；压力测试 |

---

## 5. 阶段计划

| 阶段 | 动作 | 状态 |
|------|------|------|
| R0 | 固定评测集 + `omr_engine_bench` | **进行中** |
| R1 | 同预处理下 Audiveris vs homr | 待跑 |
| R2 | SMT 单页/系统级 + bekern→MusicXML 试验 | 待 |
| R3 | 主引擎 + 失败回退写入产品旁路（仍 omrDraft） | 待证据后 |
| R4 | Cecilia 权重公开后再比 | 远 |

---

## 6. 诚实上限

- 开源 SOTA ≠ 出版级；无人校对 **永不** 自动 `formal`。  
- 版面还原（Cecilia 强项）对跟弹中轴影响小；优先 **音高/时值/可导入**。  
- 「最强」以本机评测 JSON 为准，不以口号为准。
