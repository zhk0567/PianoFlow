# OMR 引擎评测台

固定 PDF 集上对比 **Audiveris / homr /（可选）SMT**，服务「少失败能练、草稿音更准」与专题论文实验。

## 文件

| 路径 | 说明 |
|------|------|
| `manifest.json` | 固定曲目与引擎声明 |
| `results/` | 每次跑分 JSON / 汇总 md（gitignore 可按需） |
| `../../scripts/omr_engine_bench.py` | 评测入口 |

## 环境（Windows PowerShell）

先确认在仓库根：

```powershell
Set-Location F:\commercial\PianoFlow
```

- Audiveris：已装在 `third_party/omr/.../Audiveris.exe`  
- homr：仓库根 `.venv-homr`（Python 3.12 + `homr[cpu]`）。权重默认从 GitHub `onnx_checkpoints` 拉取；国内可用 HuggingFace 镜像（`hf-mirror.com/leejsool/dsmuse-models` 的 `homr_segnet_308.onnx` / `homr_encoder_509.onnx` / `homr_decoder_509.onnx`，按包内文件名拷到 `segmentation/` 与 `transformer/`）。缓存可放 `third_party\omr\homr_checkpoints\`。推荐：

```powershell
# 探测是否可用（不跑整集）
python .\scripts\omr_engine_bench.py --probe

# 仅探测 + 检查 PDF 是否存在
python .\scripts\omr_engine_bench.py --dry-run

# 跑 Audiveris（五线谱基线）
python .\scripts\omr_engine_bench.py --engines audiveris --ids fur_elise_woo59

# 跑 homr
python .\scripts\omr_engine_bench.py --engines homr --ids fur_elise_woo59

# 双引擎小集（默认不含简谱负例）
python .\scripts\omr_engine_bench.py --engines audiveris,homr --ids fur_elise_woo59,pachelbel_canon_d,clayderman_reve_damour

# 含简谱负例（期望明确拒绝，不计引擎能力失败）
python .\scripts\omr_engine_bench.py --engines audiveris,homr --include-oos --ids xiao_xing_xing,bella_ciao
```

## 失败分类

| failure_class | 含义 |
|---------------|------|
| `out_of_scope_jianpu` | 简谱；西文 OMR 正确拒绝 |
| `no_western_staff` | 嗅探不到五线谱，拒喂引擎 |
| `export_empty` / `engine_error` | 引擎侧真实失败（才算能力差距） |


## 指标（v1）

- `export_ok`：是否产出可解析 MusicXML/MXL  
- `n_measures` / `n_notes`：粗结构量  
- `elapsed_s`：耗时  
- 音准 NED：有 GT 后再加（v2）

产物目录：`docs/papers/omr_bench/results/<run_id>/`，**不**自动入库、**不**升 formal。
