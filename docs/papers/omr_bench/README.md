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
- homr：仓库根 `.venv-homr`（Python 3.12 + `homr[cpu]`）。首次推理从 GitHub 拉 ONNX（国内可能很慢）；权重在 `.venv-homr\Lib\site-packages\homr\`。也可先下到 `third_party\omr\homr_checkpoints\` 再拷入。推荐：

```powershell
# 探测是否可用（不跑整集）
python .\scripts\omr_engine_bench.py --probe

# 仅探测 + 检查 PDF 是否存在
python .\scripts\omr_engine_bench.py --dry-run

# 跑 Audiveris（可先 --ids xiao_xing_xing）
python .\scripts\omr_engine_bench.py --engines audiveris --ids xiao_xing_xing

# 跑 homr（内部用 py -3.12 / uvx）
python .\scripts\omr_engine_bench.py --engines homr --ids xiao_xing_xing

# 双引擎小集
python .\scripts\omr_engine_bench.py --engines audiveris,homr --ids xiao_xing_xing,bella_ciao
```

## 指标（v1）

- `export_ok`：是否产出可解析 MusicXML/MXL  
- `n_measures` / `n_notes`：粗结构量  
- `elapsed_s`：耗时  
- 音准 NED：有 GT 后再加（v2）

产物目录：`docs/papers/omr_bench/results/<run_id>/`，**不**自动入库、**不**升 formal。
