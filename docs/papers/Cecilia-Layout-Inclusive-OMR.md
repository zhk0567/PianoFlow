# Cecilia：面向含版面信息的光学乐谱识别（阅读笔记）

> 记录日期：2026-11-24  
> 用途：进料/OMR 相关工作对照；**非**练习听音中轴战役任务。  
> 原文已存：[`Cecilia-Layout-Inclusive-OMR-2611.27465.pdf`](./Cecilia-Layout-Inclusive-OMR-2611.27465.pdf)

## 文献信息

| 项 | 内容 |
|----|------|
| 标题 | **Cecilia: Towards Layout-Inclusive Optical Music Recognition** |
| 全称释义 | Context-Enhanced Conversion of Images into Layout-Inclusive Musical Annotations |
| 作者 | Congren Dai, Zhancheng Guo, Xiaobing Li, Maosong Sun |
| 单位 | 中央音乐学院；清华大学 |
| 预印本 | [arXiv:2611.27465](https://arxiv.org/abs/2611.27465)（cs.CV / cs.AI） |
| 提交 | 2026-11-20（v1） |
| HTML | [arXiv HTML](https://arxiv.org/html/2611.27465) |
| PDF | [arXiv PDF](https://arxiv.org/pdf/2611.27465.pdf) · 本地副本约 2.7 MB |
| 许可 | [CC BY 4.0](http://creativecommons.org/licenses/by/4.0/) |

## 问题意识（作者视角）

可编辑乐谱不仅需要音符事件，还需要：

- 歌词与音符的挂接  
- **小节如何组成谱行（system）**  
- **换行 / 换页** 等版面指令  

常见 OMR 目标往往丢掉部分上述信息；直接预测完整 MusicXML 又会因重复标签导致序列极长。  
ABC 等格式可带部分内容，但版面属性常依赖渲染默认值；Legato 系列对歌词/版面覆盖不完整。

## 方法要点

### 1. Cecilia 表示

- 对 **canonical MusicXML 树** 做紧凑编码（固定结构码 + 内联字面量；罕见结构走泛型括号形式）。  
- **保留**：音符、歌词附着、标题/credits、版面（含 `print` 的 `new-system` / `new-page`、小节宽度、system margins 等）。  
- **去掉/规范化**：来源溯源、部分 MIDI 播放字段、乐器 ID 与 XML 格式噪声等。  
- 同 tokenizer 下，1000 份完整谱：MusicXML 平均序列长度约为 Cecilia 的 **27.73×**。  
- 编解码声称在可表示树上可精确还原 retained tree（文中式 (1)）。

### 2. Cecilia-OMR 模型（约 20 亿参数量级）

- **ViT** 将谱面图 pad 到 \(1024\times1024\)，得到共享视觉记忆 \(M_I\)。  
- 输出拆成 **metadata 单元** + **按小节边界切分的 music 片段**；**count head** 预测片段数（1–128）。  
- 各片段复用同一视觉记忆、独立自注意力缓存。  
- 训练：NotaGen 预训练语料约 **160 万** 曲目 → Cecilia 记号；再 **SFT**（OpenScore / CVC-MUSCIMA）+ **GRPO**。  
- 推理：语法前缀约束 + 以能否产出可用 MusicXML 做候选选择。

## 主要结果（摘录）

- OpenScore 四条件宏平均 **OMR-NED**：Cecilia-OMR **0.2232** vs Legato 2 **0.2998**（越低越好）。  
- Camera 弦乐四重奏、Rendered/Camera Lieder 等条件上优于 Legato 2；Rendered 弦乐四重奏上 Legato 2 仍更好（0.1710 vs 0.2513）。  
- 手写 CVC-MUSCIMA：GPT 系直接出 XML 更强（约 0.33），Cecilia-OMR 约 **0.53**。  
- **版面消融**（同 48 页、音乐与歌词相同，仅有无版面指令）：  

  | 指标 | 有预测 layout | 自动 layout |
  |------|---------------|-------------|
  | System-break F1 ↑ | **0.6917** | 0.2063 |
  | Measure IoU ↑ | **0.2734** | 0.1319 |
  | Page-break F1 ↑ | 0.5417 | **0.6667**（自动更高） |

  → 作者强调：layout 指令对 **行内小节分组 / 换行一致性** 贡献大；换页等个别指标自动排版未必更差。

- 承诺将释放 CVC-MUSCIMA 专家转录 MusicXML（文末；截至本笔记写入时以 arXiv 声明为准）。

## 与 PianoFlow 的关系（结论）

### 对当前中轴：实际影响很小

练习态主路径是：

1. MusicXML / OMR → `musicxml_to_score` → **按拍的时间线 JSON**（不保留 `new-system` / `new-page`）  
2. 练习页：`score_to_musicxml` 再生成无 print 换行的 XML  
3. Verovio **`breaks: none`** 单行横条 + 等宽小节；完整浏览用 **`breaks: auto`** 重排，并会剥掉 `<print>`  

因此 Cecilia 主打的「layout-inclusive / 小节按行分组 / 换行换页」**不是**跟弹听音评测所依赖的表示；与 [战役-练习态听音评测](../战役-练习态听音评测.md) 无直接冲突、也无强制跟进义务。

### 可能的间接价值（战役外）

| 方向 | 说明 |
|------|------|
| 进料 OMR 替代/对照 | 若未来开源权重或可商用 API，可与 Audiveris 草稿在「音高/时值准确率」上对照；layout 仍可在导入时丢弃 |
| 「完整曲谱长得像 PDF」 | 才真正吃 layout 字段；目前非北极星 |
| 开题相关工作 | 可一句话区分：layout-inclusive OMR vs 本课题练习态时序听音 |

### 不可做

- 不要把对方闭源模型权重/未授权数据并入产品曲库或默认引擎。  
- 不要为对齐 Cecilia 去改练习条为多系统分页（会破坏跟弹连续横滚）。

## PianoFlow 侧对应代码（便于回溯）

- 导入丢布局：`scripts/musicxml_to_score.py`（按 measure 抽 note；跳过 print）  
- 练习再生成：`lib/features/practice/staff/score_to_musicxml.dart`  
- 剥 print + strip/paged：`assets/verovio/viewer.html`（`stripPartLabels`、`breaks: none|auto`）  
- 现行进料：`scripts/omr_pipeline.py`（Audiveris）

## 推荐引用（预印本）

```text
Dai, C., Guo, Z., Li, X., & Sun, M. (2026). Cecilia: Towards Layout-Inclusive
Optical Music Recognition. arXiv:2611.27465.
```

## 变更

| 日期 | 记事 |
|------|------|
| 2026-11-24 | 下载 arXiv PDF；写本笔记；记入战役外 backlog / 进化日志 |
