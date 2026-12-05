"""Fixed-PDF OMR engine bench: Audiveris vs homr (SMT stub).

Writes results under docs/papers/omr_bench/results/<run_id>/.
Never imports into catalog; never promotes to formal.

Usage (PowerShell, repo root):
  python .\\scripts\\omr_engine_bench.py --probe
  python .\\scripts\\omr_engine_bench.py --dry-run
  python .\\scripts\\omr_engine_bench.py --engines audiveris,homr --ids xiao_xing_xing
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import time
import zipfile
from datetime import datetime, timezone
from pathlib import Path
from xml.etree import ElementTree as ET

REPO = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / "scripts"))

import fitz  # noqa: E402
from omr_pipeline import (  # noqa: E402
    _render_zoom_for_page,
    find_audiveris,
    preprocess_pdf_for_omr,
    run_omr,
    sniff_notation_kind,
)

MANIFEST = REPO / "docs" / "papers" / "omr_bench" / "manifest.json"
RESULTS_ROOT = REPO / "docs" / "papers" / "omr_bench" / "results"
BENCH_WORK = REPO / "third_party" / "scores_musicxml" / "_omr_bench"


def log(msg: str) -> None:
    print(f"[PianoFlow/omr_bench] {msg}", flush=True)


def load_manifest() -> dict:
    return json.loads(MANIFEST.read_text(encoding="utf-8"))


def resolve_pdf(rel: str) -> Path:
    return (REPO / rel).resolve()


def _xml_local(tag: str) -> str:
    return tag.rsplit("}", 1)[-1]


def read_musicxml_root(path: Path) -> ET.Element:
    if path.suffix.lower() == ".mxl":
        with zipfile.ZipFile(path) as zf:
            names = [
                n
                for n in zf.namelist()
                if n.endswith((".musicxml", ".xml")) and not n.startswith("META")
            ]
            if not names:
                raise RuntimeError(f"no xml in {path}")
            names.sort(key=lambda n: (0 if "score" in n.lower() else 1, len(n)))
            data = zf.read(names[0])
        return ET.fromstring(data)
    return ET.fromstring(path.read_bytes())


def summarize_musicxml(path: Path) -> dict:
    root = read_musicxml_root(path)
    n_measures = 0
    n_notes = 0
    n_rests = 0
    for el in root.iter():
        name = _xml_local(el.tag)
        if name == "measure":
            n_measures += 1
        elif name == "note":
            if any(_xml_local(c.tag) == "rest" for c in el):
                n_rests += 1
            else:
                n_notes += 1
    return {
        "path": str(path.relative_to(REPO)).replace("\\", "/"),
        "bytes": path.stat().st_size,
        "n_measures": n_measures,
        "n_notes": n_notes,
        "n_rests": n_rests,
        "parse_ok": True,
    }


def probe_engines() -> dict:
    aud = find_audiveris()
    out: dict = {
        "audiveris": {
            "available": bool(aud and aud.is_file()),
            "path": str(aud) if aud else None,
        },
        "homr": {"available": False, "runner": None, "detail": None},
        "smt": {"available": False, "status": "stub"},
        "python_default": sys.version.split()[0],
    }

    details: list[str] = []
    venv_homr = REPO / ".venv-homr" / "Scripts" / "homr.exe"
    venv_py = REPO / ".venv-homr" / "Scripts" / "python.exe"
    if venv_homr.is_file() and venv_py.is_file():
        try:
            r = subprocess.run(
                [str(venv_py), "-c", "import homr; print('ok')"],
                capture_output=True,
                text=True,
                timeout=60,
            )
            if r.returncode == 0 and "ok" in (r.stdout or ""):
                out["homr"] = {
                    "available": True,
                    "runner": str(venv_homr),
                    "detail": "venv-homr: console script ok",
                    "cmd": [str(venv_homr)],
                }
                return out
            details.append(f"venv-homr: {(r.stderr or r.stdout or '')[:200]}")
        except Exception as e:  # noqa: BLE001
            details.append(f"venv-homr: {e}")

    uvx = shutil.which("uvx")
    if uvx:
        out["homr"] = {
            "available": True,
            "runner": "uvx --from homr[cpu] homr",
            "detail": "uvx present; first run may download wheels",
            "cmd": ["uvx", "--from", "homr[cpu]", "homr"],
        }
        return out

    out["homr"]["detail"] = (
        "; ".join(details)
        or 'install: uv venv --python 3.12 .venv-homr && uv pip install --python .venv-homr\\Scripts\\python.exe "homr[cpu]"'
    )
    return out


def force_raster_pdf(src_pdf: Path, dest_pdf: Path, dpi: int = 300) -> int:
    """Rasterize every page @dpi without staff-row filter (bench fairness)."""
    doc = fitz.open(src_pdf)
    out = fitz.open()
    max_pixels = 18_000_000
    for i in range(len(doc)):
        page = doc[i]
        zoom = _render_zoom_for_page(page, dpi=dpi, max_pixels=max_pixels)
        pix = page.get_pixmap(matrix=fitz.Matrix(zoom, zoom), alpha=False)
        while pix.width * pix.height > max_pixels and zoom > 0.15:
            zoom *= 0.85
            pix = page.get_pixmap(matrix=fitz.Matrix(zoom, zoom), alpha=False)
        w_pt = pix.width * 72.0 / 300.0
        h_pt = pix.height * 72.0 / 300.0
        npage = out.new_page(width=w_pt, height=h_pt)
        npage.insert_image(npage.rect, pixmap=pix)
    n = len(doc)
    doc.close()
    dest_pdf.parent.mkdir(parents=True, exist_ok=True)
    out.save(dest_pdf, deflate=True, garbage=3)
    out.close()
    return n


def prepare_feed_pdf(pdf: Path, work: Path) -> Path:
    """Prefer product staff filter; if empty, force-raster all pages for bench."""
    clean = work / "source_staff300.pdf"
    try:
        kept, total = preprocess_pdf_for_omr(pdf, clean, dpi=300)
        log(f"preprocess staff-filter kept {kept}/{total}")
        return clean
    except Exception as e:  # noqa: BLE001
        log(f"staff-filter failed ({e}); force-raster all pages")
        n = force_raster_pdf(pdf, clean, dpi=300)
        log(f"force-raster pages={n} → {clean.name}")
        return clean


def _gate_western_omr(pdf: Path, work: Path, manifest_notation: str | None) -> dict | None:
    """Return a skip/fail row if PDF is not western staff; else None to proceed."""
    sniff = sniff_notation_kind(pdf)
    (work / "notation_sniff.json").write_text(
        json.dumps({"manifest_notation": manifest_notation, **sniff}, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    kind = (manifest_notation or sniff.get("kind") or "unknown").strip()
    # manifest 显式 jianpu 优先；否则用 sniff
    if manifest_notation == "jianpu" or sniff.get("kind") == "jianpu":
        return {
            "export_ok": False,
            "error": "notation=jianpu (western OMR out of scope)",
            "failure_class": "out_of_scope_jianpu",
            "notation": "jianpu",
            "notation_evidence": sniff.get("evidence"),
            "elapsed_s": 0.0,
            "expected_fail": True,
        }
    if sniff.get("kind") == "unknown" and sniff.get("staffish_pages", 0) == 0:
        # 无谱线：强制光栅后再喂引擎只会得到 No staffs / 伪 interline，提前切断
        log(
            f"[PianoFlow/omr_bench] refuse western OMR: sniff={sniff.get('evidence')}"
        )
        return {
            "export_ok": False,
            "error": f"no western staff detected ({sniff.get('evidence')})",
            "failure_class": "no_western_staff",
            "notation": kind if kind != "western_staff" else "unknown",
            "notation_evidence": sniff.get("evidence"),
            "elapsed_s": 0.0,
            "expected_fail": True,
        }
    return None


def run_audiveris_one(
    score_id: str, pdf: Path, work: Path, *, manifest_notation: str | None = None
) -> dict:
    t0 = time.time()
    gated = _gate_western_omr(pdf, work, manifest_notation)
    if gated is not None:
        return {"engine": "audiveris", **gated}
    feed = prepare_feed_pdf(pdf, work)
    # Isolate from product _omr_work: use unique id prefix
    bench_id = f"bench_{score_id}"
    try:
        draft = run_omr(bench_id, feed, archive_pdf=False)
    except Exception as e:  # noqa: BLE001
        return {
            "engine": "audiveris",
            "export_ok": False,
            "error": str(e),
            "failure_class": "engine_error",
            "elapsed_s": round(time.time() - t0, 1),
        }
    elapsed = round(time.time() - t0, 1)
    if draft is None or not draft.is_file():
        return {
            "engine": "audiveris",
            "export_ok": False,
            "error": "no draft MusicXML",
            "failure_class": "export_empty",
            "elapsed_s": elapsed,
        }
    dest = work / f"audiveris{draft.suffix.lower()}"
    shutil.copy2(draft, dest)
    try:
        summary = summarize_musicxml(dest)
    except Exception as e:  # noqa: BLE001
        return {
            "engine": "audiveris",
            "export_ok": False,
            "error": f"parse failed: {e}",
            "elapsed_s": elapsed,
            "raw_path": str(dest.relative_to(REPO)).replace("\\", "/"),
        }
    return {
        "engine": "audiveris",
        "export_ok": True,
        "elapsed_s": elapsed,
        **summary,
    }


def _homr_cmd(input_path: Path) -> list[str] | None:
    probe = probe_engines()["homr"]
    if not probe.get("available"):
        return None
    base = probe.get("cmd")
    if isinstance(base, list) and base:
        return [*base, str(input_path)]
    runner = probe.get("runner") or ""
    if "uvx" in runner:
        return ["uvx", "--from", "homr[cpu]", "homr", str(input_path)]
    if "homr" in runner:
        # "python -m homr" style
        parts = runner.split()
        return [*parts, str(input_path)]
    return None


def run_homr_one(
    score_id: str, pdf: Path, work: Path, *, manifest_notation: str | None = None
) -> dict:
    t0 = time.time()
    gated = _gate_western_omr(pdf, work, manifest_notation)
    if gated is not None:
        return {"engine": "homr", **gated}
    cmd = _homr_cmd(pdf)
    if cmd is None:
        return {
            "engine": "homr",
            "export_ok": False,
            "error": "homr not available (need py3.12 module or uvx)",
            "failure_class": "engine_unavailable",
            "elapsed_s": 0.0,
        }

    input_path = prepare_feed_pdf(pdf, work)

    cmd = _homr_cmd(input_path)
    assert cmd is not None
    log_path = work / "homr.log"
    log(f"homr ← {score_id}: {' '.join(cmd)}")
    try:
        with open(log_path, "w", encoding="utf-8", errors="replace") as lf:
            proc = subprocess.run(
                cmd,
                cwd=str(work),
                stdout=lf,
                stderr=subprocess.STDOUT,
                timeout=60 * 90,
            )
    except subprocess.TimeoutExpired:
        return {
            "engine": "homr",
            "export_ok": False,
            "error": "timeout 90min",
            "elapsed_s": round(time.time() - t0, 1),
        }
    except Exception as e:  # noqa: BLE001
        return {
            "engine": "homr",
            "export_ok": False,
            "error": str(e),
            "elapsed_s": round(time.time() - t0, 1),
        }

    elapsed = round(time.time() - t0, 1)
    # homr writes beside input
    candidates = list(input_path.parent.glob("*.musicxml")) + list(work.glob("*.musicxml"))
    candidates = [c for c in candidates if c.is_file()]
    if not candidates:
        return {
            "engine": "homr",
            "export_ok": False,
            "error": f"no musicxml (exit={proc.returncode})",
            "elapsed_s": elapsed,
            "log": str(log_path.relative_to(REPO)).replace("\\", "/"),
        }
    best = max(candidates, key=lambda p: p.stat().st_mtime)
    dest = work / "homr.musicxml"
    shutil.copy2(best, dest)
    try:
        summary = summarize_musicxml(dest)
    except Exception as e:  # noqa: BLE001
        return {
            "engine": "homr",
            "export_ok": False,
            "error": f"parse failed: {e}",
            "elapsed_s": elapsed,
        }
    return {
        "engine": "homr",
        "export_ok": True,
        "elapsed_s": elapsed,
        "exit_code": proc.returncode,
        **summary,
    }


def run_smt_one(
    _score_id: str, _pdf: Path, _work: Path, *, manifest_notation: str | None = None
) -> dict:
    return {
        "engine": "smt",
        "export_ok": False,
        "error": "stub: bekern→MusicXML bridge not wired yet",
        "failure_class": "stub",
        "elapsed_s": 0.0,
    }


ENGINES = {
    "audiveris": run_audiveris_one,
    "homr": run_homr_one,
    "smt": run_smt_one,
}


def write_summary_md(run_dir: Path, report: dict) -> None:
    lines = [
        f"# OMR bench {report['run_id']}",
        "",
        f"- started: `{report['started_utc']}`",
        f"- engines: `{', '.join(report['engines'])}`",
        f"- policy: omrDraft only / no catalog import",
        "",
        "| score | tier | notation | engine | export_ok | measures | notes | seconds | failure_class | error |",
        "|-------|------|----------|--------|-----------|----------|-------|---------|---------------|-------|",
    ]
    for row in report["rows"]:
        lines.append(
            "| {score_id} | {tier} | {notation} | {engine} | {export_ok} | {n_measures} | {n_notes} | {elapsed_s} | {failure_class} | {error} |".format(
                score_id=row.get("score_id", ""),
                tier=row.get("tier", ""),
                notation=row.get("notation") or row.get("manifest_notation") or "",
                engine=row.get("engine", ""),
                export_ok=row.get("export_ok"),
                n_measures=row.get("n_measures", ""),
                n_notes=row.get("n_notes", ""),
                elapsed_s=row.get("elapsed_s", ""),
                failure_class=row.get("failure_class") or "",
                error=(row.get("error") or "")[:80].replace("|", "/"),
            )
        )
    (run_dir / "summary.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


def main() -> int:
    ap = argparse.ArgumentParser(description="PianoFlow OMR engine bench")
    ap.add_argument("--probe", action="store_true", help="print engine availability")
    ap.add_argument("--dry-run", action="store_true", help="check manifest PDFs only")
    ap.add_argument(
        "--engines",
        default="audiveris,homr",
        help="comma list: audiveris,homr,smt",
    )
    ap.add_argument(
        "--ids",
        default="",
        help="comma score ids; empty = western_staff tiers only (excludes out_of_scope)",
    )
    ap.add_argument(
        "--include-oos",
        action="store_true",
        help="also run out_of_scope / jianpu negative cases",
    )
    args = ap.parse_args()

    if args.probe:
        print(json.dumps(probe_engines(), ensure_ascii=False, indent=2))
        return 0

    manifest = load_manifest()
    scores = manifest["scores"]
    if args.ids.strip():
        want = {x.strip() for x in args.ids.split(",") if x.strip()}
        scores = [s for s in scores if s["id"] in want]
        missing = want - {s["id"] for s in scores}
        if missing:
            log(f"unknown ids: {sorted(missing)}")
            return 1
    elif not args.include_oos:
        scores = [
            s
            for s in scores
            if s.get("tier") != "out_of_scope" and s.get("notation") != "jianpu"
        ]

    engines = [e.strip() for e in args.engines.split(",") if e.strip()]
    for e in engines:
        if e not in ENGINES:
            log(f"unknown engine: {e}")
            return 1

    pdf_ok = True
    for s in scores:
        p = resolve_pdf(s["pdf"])
        exists = p.is_file()
        log(
            f"PDF {s['id']}: {'OK' if exists else 'MISSING'} "
            f"notation={s.get('notation','?')} tier={s.get('tier')} ({s['pdf']})"
        )
        if not exists:
            pdf_ok = False
    if args.dry_run:
        probe = probe_engines()
        log(f"probe: {json.dumps(probe, ensure_ascii=False)}")
        return 0 if pdf_ok else 2
    if not pdf_ok:
        return 2

    run_id = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    run_dir = RESULTS_ROOT / run_id
    run_dir.mkdir(parents=True, exist_ok=True)
    rows: list[dict] = []
    report = {
        "run_id": run_id,
        "started_utc": datetime.now(timezone.utc).isoformat(),
        "engines": engines,
        "probe": probe_engines(),
        "rows": rows,
        "policy": "omrDraft only; no formal; no catalog import",
        "manifest_version": manifest.get("version"),
    }

    for s in scores:
        sid = s["id"]
        pdf = resolve_pdf(s["pdf"])
        work = BENCH_WORK / run_id / sid
        work.mkdir(parents=True, exist_ok=True)
        shutil.copy2(pdf, work / "source.pdf")
        for eng in engines:
            log(f"=== {sid} / {eng} ===")
            fn = ENGINES[eng]
            result = fn(sid, pdf, work, manifest_notation=s.get("notation"))
            row = {
                "score_id": sid,
                "tier": s.get("tier"),
                "manifest_notation": s.get("notation"),
                **result,
            }
            rows.append(row)
            (work / f"{eng}_result.json").write_text(
                json.dumps(row, ensure_ascii=False, indent=2),
                encoding="utf-8",
            )
            log(
                f"→ export_ok={row.get('export_ok')} notes={row.get('n_notes')} "
                f"sec={row.get('elapsed_s')} err={row.get('error')}"
            )

    report["finished_utc"] = datetime.now(timezone.utc).isoformat()
    (run_dir / "report.json").write_text(
        json.dumps(report, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    write_summary_md(run_dir, report)
    log(f"done → {run_dir.relative_to(REPO)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
