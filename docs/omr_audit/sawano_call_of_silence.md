# OMR audit — `sawano_call_of_silence`

- Generated: 2026-12-05 10:24
- scoreKind: **omrDraft**
- PDF: `third_party\scores_pdf\sawano_call_of_silence.pdf`
- MusicXML: `assets\scores\musicxml\sawano_call_of_silence.musicxml`
- JSON: `assets\scores\sawano_call_of_silence.json`
- JSON ≡ reparse: **True** (1751/1751 notes)
- BPM JSON/parse: 60 / 100
- keySignature JSON/parse: 3 / 3
- Promote to formal? **NO** (automated audits never promote)

## Issues
- (none)

## Warnings
- omrDraft: PDF image proofreading required before scoreKind=formal
- MusicXML has no tempo; parser default bpm=100 (JSON bpm=60) — practice tempo may be a catalog default
- 435 same-hand leap(s) ≥12 semitones (OMR risk)
- 40 unusual duration value(s)

## MusicXML structure
- clefs: `[('F', '4', None), ('G', '2', None)]`
- has_key: True
- has_tempo: False
- octave_changes: `{}`
- times: `{"('4', '4')": 3, "('2', '4')": 3}`

## Same-hand leaps ≥12st
- right leap 12st @ beat 4.000: 80→68
- right leap 12st @ beat 7.000: 78→90
- right leap 24st @ beat 8.000: 90→66
- right leap 12st @ beat 14.000: 69→81
- right leap 17st @ beat 15.000: 93→76
- right leap 12st @ beat 15.000: 76→88
- right leap 22st @ beat 15.333: 88→66
- right leap 12st @ beat 15.333: 66→78
- right leap 12st @ beat 15.833: 69→81
- right leap 17st @ beat 20.000: 85→68
- right leap 12st @ beat 20.000: 68→80
- right leap 12st @ beat 20.500: 69→81
- right leap 14st @ beat 22.000: 83→69
- right leap 12st @ beat 27.500: 73→85
- right leap 17st @ beat 28.000: 85→68
- right leap 12st @ beat 28.000: 68→80
- right leap 12st @ beat 28.500: 69→81
- right leap 12st @ beat 33.000: 76→64
- right leap 22st @ beat 38.000: 76→54
- right leap 12st @ beat 49.000: 68→56
- right leap 16st @ beat 56.500: 56→40
- right leap 12st @ beat 56.500: 40→52
- right leap 17st @ beat 56.750: 52→35
- right leap 12st @ beat 58.750: 49→37
- right leap 13st @ beat 63.000: 44→57
- right leap 14st @ beat 71.000: 66→80
- right leap 12st @ beat 71.250: 80→68
- right leap 12st @ beat 72.000: 80→68
- right leap 12st @ beat 74.000: 81→69
- right leap 12st @ beat 76.000: 83→71

## Promote blockers
- Human visual proofread against PDF not automated (PDF is image-only).
- Policy: omrDraft must not become formal without checklist in 曲谱导入SOP.md

## Next human steps
1. Open PDF + MusicXML in MuseScore side-by-side
2. Check opening 8 bars, mid 8, ending 8 vs PDF (SOP checklist)
3. Fix MusicXML, re-run `python .\scripts\musicxml_to_score.py --id ...`
4. Re-run this audit; only then set `scoreKind: formal`
