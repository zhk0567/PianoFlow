# OMR audit — `haruhikage`

- Generated: 2026-12-05 10:17
- scoreKind: **omrDraft**
- PDF: `third_party\scores_pdf\haruhikage.pdf`
- MusicXML: `assets\scores\musicxml\haruhikage.musicxml`
- JSON: `assets\scores\haruhikage.json`
- JSON ≡ reparse: **True** (897/897 notes)
- BPM JSON/parse: 97 / 100
- keySignature JSON/parse: 5 / 5
- Promote to formal? **NO** (automated audits never promote)

## Issues
- (none)

## Warnings
- omrDraft: PDF image proofreading required before scoreKind=formal
- MusicXML has no tempo; parser default bpm=100 (JSON bpm=97) — practice tempo may be a catalog default
- 199 same-hand leap(s) ≥12 semitones (OMR risk)
- 1 unusual duration value(s)

## MusicXML structure
- clefs: `[('F', '4', None), ('G', '2', None)]`
- has_key: True
- has_tempo: False
- octave_changes: `{}`
- times: `{"('6', '8')": 1, "('3', '4')": 1}`

## Same-hand leaps ≥12st
- right leap 12st @ beat 35.000: 66→78
- right leap 12st @ beat 35.500: 71→83
- right leap 12st @ beat 36.000: 83→71
- right leap 12st @ beat 37.500: 83→71
- right leap 15st @ beat 47.500: 77→62
- right leap 18st @ beat 51.000: 71→53
- right leap 12st @ beat 58.000: 83→71
- right leap 12st @ beat 58.000: 71→83
- right leap 12st @ beat 61.000: 83→71
- right leap 12st @ beat 61.000: 71→83
- right leap 12st @ beat 62.000: 83→71
- right leap 12st @ beat 65.000: 66→78
- right leap 12st @ beat 65.500: 71→83
- right leap 12st @ beat 66.000: 83→71
- right leap 12st @ beat 67.500: 83→71
- right leap 14st @ beat 78.000: 78→64
- right leap 15st @ beat 83.500: 78→63
- right leap 16st @ beat 87.000: 70→54
- right leap 14st @ beat 96.000: 73→59
- right leap 12st @ beat 100.500: 59→71
- right leap 13st @ beat 100.750: 71→58
- right leap 12st @ beat 112.500: 71→83
- right leap 16st @ beat 123.000: 70→54
- right leap 22st @ beat 126.000: 73→51
- right leap 12st @ beat 126.000: 51→63
- right leap 14st @ beat 126.250: 63→49
- right leap 12st @ beat 126.250: 49→61
- right leap 12st @ beat 126.750: 51→63
- right leap 12st @ beat 127.250: 63→51
- right leap 12st @ beat 127.250: 51→63

## Promote blockers
- Human visual proofread against PDF not automated (PDF is image-only).
- Policy: omrDraft must not become formal without checklist in 曲谱导入SOP.md

## Next human steps
1. Open PDF + MusicXML in MuseScore side-by-side
2. Check opening 8 bars, mid 8, ending 8 vs PDF (SOP checklist)
3. Fix MusicXML, re-run `python .\scripts\musicxml_to_score.py --id ...`
4. Re-run this audit; only then set `scoreKind: formal`
