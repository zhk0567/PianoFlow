# OMR audit — `bios_guilty_crown`

- Generated: 2026-12-05 12:27
- scoreKind: **omrDraft**
- PDF: `third_party\scores_pdf\bios_guilty_crown.pdf`
- MusicXML: `assets\scores\musicxml\bios_guilty_crown.musicxml`
- JSON: `assets\scores\bios_guilty_crown.json`
- JSON ≡ reparse: **True** (4378/4378 notes)
- BPM JSON/parse: 100 / 100
- keySignature JSON/parse: 3 / 3
- Promote to formal? **NO** (automated audits never promote)

## Issues
- (none)

## Warnings
- omrDraft: PDF image proofreading required before scoreKind=formal
- MusicXML has no tempo; parser default bpm=100 (JSON bpm=100) — practice tempo may be a catalog default
- 1108 same-hand leap(s) ≥12 semitones (OMR risk)
- 40 unusual duration value(s)

## MusicXML structure
- clefs: `[('F', '4', None), ('G', '2', None)]`
- has_key: True
- has_tempo: False
- octave_changes: `{}`
- times: `{"('4', '4')": 1}`

## Same-hand leaps ≥12st
- right leap 12st @ beat 48.000: 66→54
- right leap 14st @ beat 55.750: 71→57
- right leap 12st @ beat 63.250: 66→78
- right leap 13st @ beat 64.000: 78→65
- right leap 12st @ beat 65.000: 66→78
- right leap 12st @ beat 66.000: 78→66
- right leap 12st @ beat 71.250: 66→78
- right leap 13st @ beat 72.000: 78→65
- right leap 12st @ beat 73.000: 66→78
- right leap 12st @ beat 74.000: 78→66
- right leap 16st @ beat 94.750: 70→54
- right leap 12st @ beat 94.750: 54→66
- right leap 12st @ beat 95.000: 66→54
- right leap 12st @ beat 95.500: 54→66
- right leap 12st @ beat 95.500: 66→78
- right leap 14st @ beat 96.000: 78→64
- right leap 12st @ beat 97.000: 77→65
- right leap 12st @ beat 97.500: 89→77
- right leap 17st @ beat 98.000: 77→60
- right leap 12st @ beat 98.500: 89→77
- right leap 24st @ beat 98.750: 77→53
- right leap 12st @ beat 98.750: 53→65
- right leap 12st @ beat 99.000: 65→53
- right leap 28st @ beat 99.000: 53→81
- right leap 27st @ beat 99.500: 89→62
- right leap 12st @ beat 99.500: 62→74
- right leap 16st @ beat 101.000: 76→60
- right leap 12st @ beat 101.500: 88→76
- right leap 16st @ beat 102.000: 76→60
- right leap 12st @ beat 102.000: 67→79

## Promote blockers
- Human visual proofread against PDF not automated (PDF is image-only).
- Policy: omrDraft must not become formal without checklist in 曲谱导入SOP.md

## Next human steps
1. Open PDF + MusicXML in MuseScore side-by-side
2. Check opening 8 bars, mid 8, ending 8 vs PDF (SOP checklist)
3. Fix MusicXML, re-run `python .\scripts\musicxml_to_score.py --id ...`
4. Re-run this audit; only then set `scoreKind: formal`
