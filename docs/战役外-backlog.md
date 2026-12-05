# 战役外 backlog

> **冻结后唯一「可更好」入口。** 体系通关与四端战役均已冻结；无新 Fail / 无新战役时，默认不自动演进。  
> 权威验收：[`战役终态验收勾选.md`](./战役终态验收勾选.md)、[`四端收工验收勾选.md`](./四端收工验收勾选.md)。  
> **进行中企业级战役：** [`战役-企业级验收勾选.md`](./战役-企业级验收勾选.md)（门禁 `scripts/enterprise-gates.ps1`）。

## 体系通关战役外

- **D01 舞台视觉**：停用自研 Stage3D；下一轮嵌 MIT 现成卷帘（优先 `@xromdev/pianoroll` API 桥；备选 `WebGL-Piano` 单文件需拆 UI/采样；禁盖 Flutter 层在 WebView 上）
- ~~Android / Web：同款命中浮字、播放钮轻按压、练习页 Verovio 推送节流~~ → **企业级 P3 Pass**（浮字+Verovio 节流；播放钮按压仍可后补）
- ~~formal 人眼校对升格生产线~~ → **企业级 P4 工厂 Pass**；诀别书六页版升 formal 仍阻塞（见验收表）
- 跨平台 Verovio（通关时仅 Windows 完整通路）
- ~~实验室 ms / 误推进率仪表盘（非通关前置）~~ → 进行中见 [战役-跟弹可测与Android-BP.md](./战役-跟弹可测与Android-BP.md)
- ~~rtt 低延迟对照（不默认换主引擎）~~ → 脚手架见 [战役-rtt对照评测.md](./战役-rtt对照评测.md)
- 云私教 / 大模型聊天老师
- **文献对照（不主动开干）**：Cecilia layout-inclusive OMR（[笔记](./papers/Cecilia-Layout-Inclusive-OMR.md)）— 对练习听音中轴影响很小；仅当「进料 OMR 准确率 / 完整谱像原 PDF」升优先级时再评估
- **产品默认 OMR 进料**：`omr_pipeline` / `omr-from-pdf` 改为 **homr 主、Audiveris 仅失败回退**（仍一律 omrDraft）；曲库 PDF 草稿已全量 homr 重识 **52/52**（`homr_rebuild_20261205T021059Z` + 补跑 `…T044153Z`）。用户点名或新 Fail 再接线，不另开战役。

## 四端战役外

- Android：Oboe 采样级音频；Compose UI 迁移（Views 已对齐 Windows 效果）
- ~~Android 跟弹 Basic Pitch~~ → 进行中见同上战役（编译通过；真机待验）
- **勿**再把 Flutter APK 当手机主路径（已冻结：`Android原生对齐Windows-验收勾选.md`）
- 微信：真机预览截图、短句打分
- 四端像素级 UI 统一
- 原生端：横屏专用布局、跟弹实验室级延迟仪表盘

## 出局（禁止主动开干）

- iOS；Windows WinUI 推倒重写
- MIDI 设备主路径
- 无 Fail 时再拧 `quiet` / `hop` / `echoSuppress`
- 小程序完整瀑布 / 低延迟麦跟弹
- 未校对批量升 `formal`

## 使用方式

1. 只往本文件追加条目（简短、可验收）。
2. 若要动代码：先开新战役验收表或用户点名 Fail，再改。
3. 进化日志可记「写了 backlog」，不单独开刀。
