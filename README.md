# PianoFlow

**一条龙练琴体系**（本地优先）：多源进料（音频 / 曲库 / PDF / MusicXML）→ 成谱 → 跟弹练习 → 反馈再练。  
总纲（防忘本）：[docs/产品定位-一条龙体系.md](docs/产品定位-一条龙体系.md)。

练习中轴：麦克风听你弹得对不对；下落 + 88 键 + 五线谱一体。不绑课、不收费墙。  
工程取舍：**谱面诚实标注 > 识别/跟弹体验 ≈ Flowkey > 可观测性 > 其它**。

战役状态（已冻结，无 Fail 时「可更好」只进 backlog）：

- [体系通关](docs/战役终态验收勾选.md) · [四端收工](docs/四端收工验收勾选.md) · [Android 原生对齐 Windows](docs/Android原生对齐Windows-验收勾选.md)

## 界面一览

<p align="center">
  <img src="docs/media/01_home_practice.jpg" alt="练习首页" width="48%" />
  <img src="docs/media/02_library.jpg" alt="曲库" width="48%" />
</p>
<p align="center">
  <img src="docs/media/03_practice_follow.jpg" alt="跟弹练习" width="48%" />
  <img src="docs/media/04_autoplay.jpg" alt="自动示范" width="48%" />
</p>
<p align="center">
  <img src="docs/media/05_pitch_test.jpg" alt="音高识别测试" width="72%" />
</p>

| 图 | 说明 |
|----|------|
| 练习首页 | 继续练 / 曲库入口；底部玻璃 Dock + 迷你播放 |
| 曲库 | 难度·风格筛选；正式谱 / OMR 草稿诚实标注；封面墙 |
| 跟弹练习 | 下落 + 88 键 + Verovio 谱；麦克风判定 |
| 自动示范 | 钢琴采样示范，可切换左右手 |
| 音高识别测试 | Basic Pitch 多音，门限与命中可视化 |

> 截图可能略滞后于最新壳层 UI；以实机为准。

## 能做什么

- **跟弹 / 自动播放**：下落对准琴键；慢速、循环、单手
- **麦克风识音**：Basic Pitch 为主，SwiftF0/YIN 兜底；静音门限与幽灵音抑制
- **跟弹判定**：onset + 闩锁/不应期，降低误推进；示范回声隔离
- **五线谱**：Verovio 标准谱，跟弹同步高亮；可折叠让出瀑布/键盘
- **曲库与进度**：收藏、最近练习；正式谱与 OMR 草稿分档展示
- **进料**：数字 MusicXML 入库；PDF 走 OMR → **仅 `omrDraft`**（无人校对不升 formal）

## 曲库规模

内置曲目（`assets/scores/catalog.json`，截至 **2026-12-04**）：**84 首**  
其中正式谱 **28**、OMR 草稿 **54**、简化谱 **2**。用户自行导入不计入。

## 怎么打开用

1. 资源管理器打开本仓库根目录  
2. **双击 `启动.bat`** → 清理残留后打开已编译程序（日常最快，无 Dart 日志）  
3. 要看报错：双击 **`命令行启动.bat`**（默认 `flutter run`，日志前缀 `[PianoFlow/`）

改过 Dart / Verovio 后请用 **`命令行启动.bat`**（或下面的 `flutter run`），不要只开旧 exe。

**四端：**

| 端 | 路径 | 说明 |
|----|------|------|
| Windows | 本仓库 Flutter | 主开发与演示端 |
| **手机** | [`clients/android`](clients/android/) **原生** | 主路径；**禁止**用根目录 Flutter APK 冒充 |
| Web | [`clients/web`](clients/web/) | `.\serve.ps1` → http://127.0.0.1:8765/ |
| 微信 | [`clients/wechat`](clients/wechat/) | 降级交付 |

## 首次准备

- 从未编过 Windows Flutter：先跑 `scripts\安装Windows编译环境.bat`，并装好 Flutter。  
- 麦克风：系统允许本 App 使用，否则识音不可用。  
- 缺模型 / Verovio：见 [音高识别](docs/音高识别.md)、[五线谱](docs/五线谱.md)。

## 文档地图

| 想了解… | 看这里 |
|--------|--------|
| 产品总身份（一条龙） | [产品定位-一条龙体系](docs/产品定位-一条龙体系.md) |
| 现行功能 | [需求汇总](docs/需求汇总.md) |
| 四端 / Android 验收 | [四端收工](docs/四端收工验收勾选.md) · [Android 对齐](docs/Android原生对齐Windows-验收勾选.md) |
| 冻结后「可更好」 | [战役外-backlog](docs/战役外-backlog.md) |
| 麦克风识音 | [音高识别](docs/音高识别.md) · [最优技术方案](docs/音高识别-最优技术方案.md) |
| 练习态听音评测 | [战役-练习态听音评测](docs/战役-练习态听音评测.md) |
| 五线谱 | [五线谱](docs/五线谱.md) |
| 曲谱来源 / 导入 | [曲谱来源](docs/曲谱来源.md) · [曲谱导入SOP](docs/曲谱导入SOP.md) |
| **开源 OMR 路线 + 评测台** | [开源OMR-最强路线](docs/papers/开源OMR-最强路线.md) · [omr_bench](docs/papers/omr_bench/) |
| **论文 / 毕设方向** | [论文与毕设方向](docs/papers/论文与毕设方向.md) · [毕设目录骨架](docs/thesis/毕设说明书-目录骨架.md) |
| 文献笔记 | [docs/papers](docs/papers/) |
| 仓库怎么摆 | [仓库目录说明](docs/仓库目录说明.md) |
| 变更流水 | [进化日志](docs/进化日志.md) |

---

<details>
<summary>进阶 / 开发（命令行与构建）</summary>

```powershell
Set-Location F:\commercial\PianoFlow

.\命令行启动.bat
.\启动.bat

$env:PATH = "F:\Other\flutter\bin;" + $env:PATH
flutter pub get
flutter analyze
flutter test
flutter build windows --debug
```

OMR 引擎对照（Audiveris / homr）：

```powershell
python .\scripts\omr_engine_bench.py --probe
python .\scripts\omr_engine_bench.py --dry-run
python .\scripts\omr_engine_bench.py --engines audiveris --ids clayderman_reve_damour
```

练习态听音离线评测：`scripts/practice_listen_eval/`（见战役文档）。  
homr 本地环境（可选）：`uv venv --python 3.12 .venv-homr` 后装 `homr[cpu]`（AGPL；权重勿提交）。

</details>
