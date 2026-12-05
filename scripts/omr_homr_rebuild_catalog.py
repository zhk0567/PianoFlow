"""Rebuild catalog omrDraft scores from PDF via homr (replace Audiveris drafts).

Policy:
  - Only scoreKind=omrDraft that came from western-staff PDF OMR (Audiveris/homr).
  - Jianpu drafts are skipped (western OMR out of scope).
  - formal / simplified untouched.
  - Output stays omrDraft — never formal.
  - Optional: drop jue_bie_shu_omr_audiveris A/B entry (formal 诀别书 already exists).

Usage (PowerShell, repo root):
  python .\\scripts\\omr_homr_rebuild_catalog.py --dry-run
  python .\\scripts\\omr_homr_rebuild_catalog.py --ids clayderman_reve_damour
  python .\\scripts\\omr_homr_rebuild_catalog.py --all
  python .\\scripts\\omr_homr_rebuild_catalog.py --all --resume
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / "scripts"))

from omr_engine_bench import (  # noqa: E402
    prepare_feed_pdf,
    probe_engines,
    run_homr_one,
    summarize_musicxml,
)
from omr_pipeline import sniff_notation_kind  # noqa: E402

CATALOG = REPO / "assets" / "scores" / "catalog.json"
PDF_DIR = REPO / "third_party" / "scores_pdf"
WORK_ROOT = REPO / "third_party" / "scores_musicxml" / "_omr_work"
REPORT_DIR = REPO / "docs" / "papers" / "omr_bench" / "results"
PS = shutil.which("pwsh") or shutil.which("powershell") or "powershell"


def log(msg: str) -> None:
    print(f"[PianoFlow/homr_rebuild] {msg}", flush=True)


def load_songs() -> list[dict]:
    return json.loads(CATALOG.read_text(encoding="utf-8"))["songs"]


def pdf_for(score_id: str) -> Path | None:
    if score_id.startswith("jue_bie_shu_omr"):
        p = PDF_DIR / "jue_bie_shu.pdf"
        return p if p.is_file() else None
    p = PDF_DIR / f"{score_id}.pdf"
    return p if p.is_file() else None


def is_jianpu_draft(song: dict) -> bool:
    d = song.get("description") or ""
    return "Jianpu" in d or "简谱" in d


def is_pdf_omr_draft(song: dict) -> bool:
    if song.get("scoreKind") != "omrDraft":
        return False
    if is_jianpu_draft(song):
        return False
    d = song.get("description") or ""
    if "Audiveris" in d or "homr" in d.lower() or "OMR" in d:
        return pdf_for(song["id"]) is not None
    return False


def plan_ids(explicit: list[str] | None) -> list[dict]:
    songs = {s["id"]: s for s in load_songs()}
    if explicit:
        out = []
        for sid in explicit:
            s = songs.get(sid)
            if s is None:
                log(f"SKIP missing catalog id={sid}")
                continue
            if s.get("scoreKind") != "omrDraft":
                log(f"SKIP not omrDraft id={sid} kind={s.get('scoreKind')}")
                continue
            if is_jianpu_draft(s):
                log(f"SKIP jianpu id={sid}")
                continue
            if pdf_for(sid) is None:
                log(f"SKIP no PDF id={sid}")
                continue
            out.append(s)
        return out
    return [s for s in load_songs() if is_pdf_omr_draft(s)]


def remove_catalog_id(score_id: str) -> None:
    """Remove a draft compare entry (assets + catalog). Does not touch formal.

    Always prunes stale omrProvenanceIds even if the catalog row is already gone,
    so finish-import scoreKind guard cannot fail on orphan policy entries.
    """
    data = json.loads(CATALOG.read_text(encoding="utf-8"))
    before = len(data["songs"])
    data["songs"] = [s for s in data["songs"] if s.get("id") != score_id]
    if len(data["songs"]) != before:
        CATALOG.write_text(
            json.dumps(data, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
    else:
        log(f"remove: id not in catalog ({score_id})")
    for rel in (
        f"assets/scores/{score_id}.json",
        f"assets/scores/musicxml/{score_id}.musicxml",
        f"third_party/scores_musicxml/{score_id}.musicxml",
    ):
        p = REPO / rel
        if p.is_file():
            p.unlink()
            log(f"removed file {rel}")
    # Prune stale provenance so finish-import scoreKind guard does not fail.
    try:
        pol_path = REPO / "assets" / "scores" / "score_kind_policy.json"
        pol = json.loads(pol_path.read_text(encoding="utf-8"))
        ids = [x for x in (pol.get("omrProvenanceIds") or []) if x != score_id]
        if len(ids) != len(pol.get("omrProvenanceIds") or []):
            pol["omrProvenanceIds"] = sorted(set(str(x) for x in ids))
            pol_path.write_text(
                json.dumps(pol, ensure_ascii=False, indent=2) + "\n",
                encoding="utf-8",
            )
            log(f"pruned policy omrProvenanceIds: {score_id}")
            subprocess.run(
                [
                    sys.executable,
                    str(REPO / "scripts" / "score_kind_policy_sync.py"),
                    "--rewrite-dart",
                ],
                cwd=str(REPO),
                check=False,
            )
            subprocess.run(
                [
                    sys.executable,
                    str(REPO / "scripts" / "score_kind_policy_sync.py"),
                    "--check",
                ],
                cwd=str(REPO),
                check=False,
            )
    except Exception as e:  # noqa: BLE001
        log(f"policy prune after remove: {e}")
    log(f"removed catalog id={score_id}")


def finish_import(song: dict, source: Path) -> int:
    desc = (
        f"OMR草稿（homr←PDF，{datetime.now(timezone.utc).strftime('%Y-%m-%d')} 重识）。"
        f"对照 third_party/scores_pdf/"
        f"{'jue_bie_shu' if song['id'].startswith('jue_bie_shu_omr') else song['id']}.pdf。"
        f"未逐音校对，不可升正式谱。非 MIDI。替换原 Audiveris 草稿。"
    )
    cmd = [
        PS,
        "-NoProfile",
        "-ExecutionPolicy",
        "Bypass",
        "-File",
        str(REPO / "scripts" / "omr-finish-import.ps1"),
        "-Id",
        song["id"],
        "-Title",
        song.get("title") or song["id"],
        "-Artist",
        song.get("artist") or "",
        "-Genre",
        song.get("genre") or "Classical",
        "-Difficulty",
        str(int(song.get("difficulty") or 3)),
        "-Description",
        desc,
        "-ForceOmr",
    ]
    # omr-finish-import looks under _omr_work/<id>/omr_draft.*
    # Ensure source is staged there first.
    work = WORK_ROOT / song["id"]
    work.mkdir(parents=True, exist_ok=True)
    staged = work / "omr_draft.musicxml"
    if source.resolve() != staged.resolve():
        shutil.copy2(source, staged)
    log(f"import {song['id']} ← {staged.name}")
    r = subprocess.run(cmd, cwd=str(REPO))
    return r.returncode


def rebuild_one(song: dict) -> dict:
    sid = song["id"]
    pdf = pdf_for(sid)
    assert pdf is not None
    work = WORK_ROOT / sid
    work.mkdir(parents=True, exist_ok=True)
    shutil.copy2(pdf, work / "source.pdf")

    sniff = sniff_notation_kind(pdf)
    if sniff.get("kind") == "jianpu":
        return {
            "id": sid,
            "export_ok": False,
            "error": "sniffed jianpu",
            "failure_class": "out_of_scope_jianpu",
            "sniff": sniff,
        }

    row = run_homr_one(sid, pdf, work, manifest_notation="western_staff")
    row["id"] = sid
    if not row.get("export_ok"):
        return row

    src = work / "homr.musicxml"
    if not src.is_file():
        # run_homr_one writes work/homr.musicxml when ok
        return {
            "id": sid,
            "export_ok": False,
            "error": "homr.musicxml missing after ok",
        }

    # Canonical for finish-import
    staged = work / "omr_draft.musicxml"
    shutil.copy2(src, staged)
    try:
        row.update(summarize_musicxml(staged))
    except Exception as e:  # noqa: BLE001
        return {"id": sid, "export_ok": False, "error": f"summarize: {e}"}

    code = finish_import(song, staged)
    row["import_ok"] = code == 0
    row["import_exit"] = code
    if code != 0:
        row["export_ok"] = False
        row["error"] = f"import exit={code}"
    return row


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("--all", action="store_true", help="All PDF→omrDraft (excl. jianpu)")
    ap.add_argument("--ids", default="", help="Comma-separated ids")
    ap.add_argument(
        "--resume",
        action="store_true",
        help="Skip ids whose description already says homr重识 today",
    )
    ap.add_argument(
        "--drop-jue-audiveris-ab",
        action="store_true",
        default=True,
        help="Remove jue_bie_shu_omr_audiveris compare entry (default on)",
    )
    ap.add_argument(
        "--keep-jue-audiveris-ab",
        action="store_true",
        help="Do not remove jue_bie_shu_omr_audiveris",
    )
    args = ap.parse_args()

    explicit = [x.strip() for x in args.ids.split(",") if x.strip()]
    if not args.all and not explicit and not args.dry_run:
        log("pass --all or --ids …")
        return 2

    probe = probe_engines()
    if not probe.get("homr", {}).get("available"):
        log(f"homr unavailable: {probe.get('homr')}")
        return 1
    log(f"homr ok: {probe['homr'].get('runner')}")

    drop_ab = args.drop_jue_audiveris_ab and not args.keep_jue_audiveris_ab
    planned = plan_ids(explicit if explicit else None)
    if args.resume:
        today = datetime.now(timezone.utc).strftime("%Y-%m-%d")
        kept = []
        for s in planned:
            d = s.get("description") or ""
            if "homr←PDF" in d and today in d:
                log(f"resume skip already rebuilt today: {s['id']}")
                continue
            kept.append(s)
        planned = kept

    log(f"planned {len(planned)} rebuilds")
    for s in planned:
        log(f"  - {s['id']}")

    if drop_ab and not explicit:
        log("will drop catalog id jue_bie_shu_omr_audiveris after run start")

    if args.dry_run:
        return 0

    if drop_ab and (args.all or "jue_bie_shu_omr_audiveris" in explicit):
        remove_catalog_id("jue_bie_shu_omr_audiveris")
        planned = [s for s in planned if s["id"] != "jue_bie_shu_omr_audiveris"]

    run_id = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%SZ")
    out_dir = REPORT_DIR / f"homr_rebuild_{run_id}"
    out_dir.mkdir(parents=True, exist_ok=True)
    rows: list[dict] = []
    ok, fail = [], []
    t0 = time.time()
    for i, song in enumerate(planned, 1):
        log(f"[{i}/{len(planned)}] {song['id']}")
        try:
            row = rebuild_one(song)
        except Exception as e:  # noqa: BLE001
            row = {"id": song["id"], "export_ok": False, "error": str(e)}
            log(f"  EXC {e}")
        rows.append(row)
        if row.get("export_ok") and row.get("import_ok", True):
            ok.append(song["id"])
            log(
                f"  OK notes={row.get('n_notes')} measures={row.get('n_measures')} "
                f"{row.get('elapsed_s')}s"
            )
        else:
            fail.append(song["id"])
            log(f"  FAIL {row.get('error') or row}")
        # Checkpoint report each song
        report = {
            "run_id": run_id,
            "engine": "homr",
            "policy": "omrDraft only; replace Audiveris PDF drafts",
            "ok": ok,
            "fail": fail,
            "rows": rows,
            "elapsed_s": round(time.time() - t0, 1),
        }
        (out_dir / "report.json").write_text(
            json.dumps(report, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )

    log(f"done ok={len(ok)} fail={len(fail)} → {out_dir}")
    for sid in fail:
        log(f"  fail: {sid}")
    return 0 if not fail else 1


if __name__ == "__main__":
    raise SystemExit(main())
