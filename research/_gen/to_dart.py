"""research/cameras.json → look.dart 새 카메라 블록 + 기존 카메라 photo/credit/spec."""
import json, re, sys
from pathlib import Path
d = json.loads(Path('research/cameras.json').read_text(encoding='utf-8'))
meta = {  # code, tagEn, color, body
 'coolpix': ('S3000', 'SOFT WARM\nNIKON COMPACT', 0xFF2B2B2E, 'slim'),
 'exilim': ('EX-Z750', 'LOUD COLOR\nCASIO CCD', 0xFFC9CBCE, 'slim'),
 'samsung': ('L730', 'CLEAN CRISP\nKOREAN DIGICAM', 0xFF3A3D44, 'slim'),
 'grd': ('GR DIGITAL IV', 'STREET SNAP\nPOSITIVE FILM', 0xFF1E1E20, 'compact'),
 'g10': ('G10', 'DIAL CLASSIC\nCANON CCD', 0xFF242426, 'compact'),
 'x100v': ('X100V', 'FILM SIMULATION\nCLASSIC NEG', 0xFFD4D2CC, 'rangefinder'),
 'm9': ('M9', 'KODAK CCD\nFULL FRAME', 0xFF1F1F21, 'rangefinder'),
 'd200': ('D200', 'CCD KING\nDENSE COLOR', 0xFF202022, 'dslr'),
 'eos5d2': ('5D MARK II', 'WARM SKIN\nFULL FRAME', 0xFF222224, 'dslr'),
 'e500': ('E-500', 'KODAK CCD\nVIVID DEFAULT', 0xFF26272A, 'dslr'),
 's5pro': ('S5 PRO', 'SUPER CCD\nSOFT HIGHLIGHT', 0xFF1F2022, 'dslr'),
 'k10d': ('K10D', 'BOLD RED GREEN\nPENTAX CCD', 0xFF232325, 'dslr'),
}
def q(s): return "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('\n', '\\n') + "'"
def num(v):
    if isinstance(v, bool): return 'true' if v else 'false'
    if isinstance(v, list): return 'const [' + ', '.join(num(x) for x in v) + ']'
    return repr(v)
def credit(c):
    p = c.get('photo') or c.get('photo_candidate')
    return f"{p['author']} · {p['license']} · Wikimedia Commons" if p else ''
def spec(c): return f"{c['year']} · {c['sensor']}"
out = []
for c in d:
    if c['existing']: continue
    code, tag, color, body = meta[c['id']]
    desc = re.split(r'(?<=요)\. ', c['character_ko'])[0].rstrip('.')
    films = []
    for f in c['films']:
        p = dict(f['params'])
        if 'res' in p: p['res'] = min(int(p['res']), 1600)
        if 'jpeg' in p: p['jpeg'] = int(p['jpeg'])
        args = ', '.join(f'{k}: {num(v)}' for k, v in p.items())
        films.append(f"      Film(\n          id: '{c['id']}_{f['code'].lower()}', code: {q(f['code'])}, name: {q(f['name_ko'])}, mood: {q(f['mood_ko'])},\n          {args}),")
    out.append(f"""  Camera(
    id: '{c['id']}',
    code: {q(code)},
    model: {q(c['model'].upper())},
    spec: {q(spec(c))},
    tagEn: {q(tag)},
    desc: {q(desc)},
    story: {q(c['character_ko'])},
    best: {q(c['best_ko'])},
    tip: {q(c['tip_ko'])},
    color: Color(0x{color:08X}),
    body: Body.{body},
    photo: true,
    credit: {q(credit(c))},
    films: [
{chr(10).join(films)}
    ],
  ),""")
Path('research/_gen/new_cameras.dart.txt').write_text('\n'.join(out) + '\n', encoding='utf-8')
ex = {c['id']: (credit(c), spec(c), c['model']) for c in d if c['existing']}
Path('research/_gen/existing.json').write_text(json.dumps(ex, ensure_ascii=False, indent=1), encoding='utf-8')
print(len(out), 'new')
