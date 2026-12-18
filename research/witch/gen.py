import json, numpy as np
from PIL import Image, ImageDraw, ImageFilter
L = json.load(open('landmarks.json'))
OVAL=[10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109]
LEYE=[33,7,163,144,145,153,154,155,133,173,157,158,159,160,161,246]
REYE=[263,249,390,373,374,380,381,382,362,398,384,385,386,387,388,466]
LIPS_IN=[78,95,88,178,87,14,317,402,318,324,308,415,310,311,312,13,82,81,80,191]
LIPS_OUT=[61,146,91,181,84,17,314,405,321,375,291,409,270,269,267,0,37,39,40,185]
tris=[]
for line in open('canonical_face_model.obj'):
    if line.startswith('f '):
        tris += [int(t.split('/')[0])-1 for t in line.split()[1:]]
assert len(tris)==898*3 and max(tris)==467
p = np.array(L['tex_src.png'])
src = Image.open('tex_src.png').convert('RGB')
x0,y0 = p.min(0); x1,y1 = p.max(0)
m = (x1-x0)*0.04
box = (int(x0-m), int(y0-m), int(x1+m)+1, int(y1+m)+1)
crop = src.crop(box)
S = 512/max(crop.size)
size = (round(crop.size[0]*S), round(crop.size[1]*S))
crop = crop.resize(size, Image.LANCZOS)
q = (p - [box[0],box[1]])*S
fw = float(q[:,0].max()-q[:,0].min())
def poly(idx): return [(float(q[i][0]), float(q[i][1])) for i in idx]
big = 4
A = Image.new('L', (size[0]*big, size[1]*big), 0); d = ImageDraw.Draw(A)
d.polygon([(x*big,y*big) for x,y in poly(OVAL)], fill=255)
A = A.resize(size, Image.LANCZOS).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(fw*0.035))
H = Image.new('L', size, 0); d = ImageDraw.Draw(H)
for idx in (LEYE, REYE, LIPS_IN): d.polygon(poly(idx), fill=255)
H = H.filter(ImageFilter.GaussianBlur(fw*0.006))
a = np.array(A).astype(float)*(1-np.array(H)/255.0)
rgba = np.dstack([np.array(crop), a.clip(0,255).astype(np.uint8)])
Image.fromarray(rgba,'RGBA').save('../../assets/fx/witch.webp', lossless=False, quality=88)
Image.fromarray(rgba,'RGBA').save('witch_tex_alpha.png')
uv = (q / [size[0], size[1]]).round(5)
def fmt(l, per=24): return ',\n'.join('  '+', '.join(str(v) for v in l[i:i+per]) for i in range(0,len(l),per))
out = f"""// 생성: research/witch/gen.py (손으로 고치지 말 것)
// 얼굴 메시 468점(MediaPipe/ML Kit 같은 번호)과 마녀 텍스처(assets/fx/witch.webp) 위 위치.

/// 텍스처 위 점 위치 (x0, y0, x1, y1, ...), 0~1.
const witchUV = <double>[
{fmt([float(v) for v in uv.flatten()], 16)},
];

/// 삼각형 (점 번호 3개씩) — canonical_face_model.obj.
const meshTris = <int>[
{fmt(tris, 30)},
];

const meshOval = <int>{OVAL};
const meshLeftEye = <int>{LEYE};
const meshRightEye = <int>{REYE};
const meshLipsOut = <int>{LIPS_OUT};
"""
open('../../lib/witch_mesh.dart','w',encoding='utf-8',newline='\n').write(out)
json.dump({k: v for k, v in L.items() if k.startswith('demo')}, open('../../test/witch_demo_landmarks.json','w'))
print(size, len(tris)//3)
