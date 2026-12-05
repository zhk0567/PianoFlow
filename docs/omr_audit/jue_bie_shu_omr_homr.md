# OMR audit — `jue_bie_shu_omr_homr`

- Generated: 2026-12-05 12:39
- scoreKind: **omrDraft**
- PDF: `MISSING`
- MusicXML: `assets\scores\musicxml\jue_bie_shu_omr_homr.musicxml`
- JSON: `assets\scores\jue_bie_shu_omr_homr.json`
- JSON ≡ reparse: **True** (1478/1478 notes)
- BPM JSON/parse: 100 / 100
- keySignature JSON/parse: -1 / -1
- Promote to formal? **NO** (automated audits never promote)

## Issues
- (none)

## Warnings
- omrDraft: PDF image proofreading required before scoreKind=formal
- no reference PDF under third_party/scores_pdf/
- MusicXML has no tempo; parser default bpm=100 (JSON bpm=100) — practice tempo may be a catalog default
- 195 same-hand leap(s) ≥12 semitones (OMR risk)
- 10 unusual duration value(s)

## MusicXML structure
- clefs: `[('F', '4', None), ('G', '2', None)]`
- has_key: True
- has_tempo: False
- octave_changes: `{}`
- times: `{"('4', '4')": 1}`

## Same-hand leaps ≥12st
- right leap 12st @ beat 96.000: 86→74
- right leap 24st @ beat 128.000: 86→62
- right leap 12st @ beat 190.500: 86→74
- right leap 12st @ beat 190.500: 74→86
- right leap 12st @ beat 191.000: 76→88
- right leap 12st @ beat 191.500: 77→89
- right leap 12st @ beat 195.500: 81→93
- right leap 14st @ beat 197.000: 93→79
- right leap 12st @ beat 197.000: 79→91
- right leap 12st @ beat 197.500: 91→79
- right leap 19st @ beat 201.000: 88→69
- right leap 12st @ beat 207.500: 62→74
- right leap 15st @ beat 210.000: 84→69
- right leap 12st @ beat 210.500: 81→69
- right leap 15st @ beat 213.000: 85→70
- right leap 12st @ beat 213.500: 82→70
- right leap 14st @ beat 215.500: 81→67
- right leap 14st @ beat 217.000: 79→65
- right leap 12st @ beat 217.500: 77→65
- right leap 12st @ beat 219.500: 81→69
- right leap 12st @ beat 222.500: 74→86
- right leap 12st @ beat 223.000: 76→88
- right leap 12st @ beat 223.500: 77→89
- right leap 12st @ beat 226.000: 86→74
- right leap 12st @ beat 226.000: 74→86
- right leap 16st @ beat 228.000: 93→77
- right leap 12st @ beat 228.000: 77→89
- right leap 12st @ beat 229.000: 79→91
- right leap 12st @ beat 229.500: 91→79
- right leap 14st @ beat 233.000: 95→81

## Promote blockers
- Human visual proofread against PDF not automated (PDF is image-only).
- Policy: omrDraft must not become formal without checklist in 曲谱导入SOP.md

## Next human steps
1. Open PDF + MusicXML in MuseScore side-by-side
2. Check opening 8 bars, mid 8, ending 8 vs PDF (SOP checklist)
3. Fix MusicXML, re-run `python .\scripts\musicxml_to_score.py --id ...`
4. Re-run this audit; only then set `scoreKind: formal`
