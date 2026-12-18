# AI 캐릭터 얼굴(fx_<이름>.png) → assets/fx/<이름>.webp(눈·입 구멍, 가장자리 페더) + lib/witch_mesh.dart(이름별 UV, 삼각형)
# 실행: D:\dev\tools\cutout-venv\Scripts\python.exe -I gen.py   (mediapipe tasks + face_landmarker.task)
import json, numpy as np, mediapipe as mp
from PIL import Image, ImageDraw, ImageFilter
from mediapipe.tasks.python import vision, BaseOptions
NAMES = ['witch', 'clown', 'skull', 'cyborg']
OVAL=[10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109]
LEYE=[33,7,163,144,145,153,154,155,133,173,157,158,159,160,161,246]
REYE=[263,249,390,373,374,380,381,382,362,398,384,385,386,387,388,466]
LIPS_IN=[78,95,88,178,87,14,317,402,318,324,308,415,310,311,312,13,82,81,80,191]
LIPS_OUT=[61,146,91,181,84,17,314,405,321,375,291,409,270,269,267,0,37,39,40,185]
det = vision.FaceLandmarker.create_from_options(vision.FaceLandmarkerOptions(base_options=BaseOptions(model_asset_path='face_landmarker.task'), num_faces=1))
tris=[]
for line in open('canonical_face_model.obj'):
    if line.startswith('f '): tris += [int(t.split('/')[0])-1 for t in line.split()[1:]]
assert len(tris)==898*3
uvs = {}
for name in NAMES:
    f = f'fx_{name}.png'
    im = mp.Image.create_from_file(f)
    r = det.detect(im)
    if not r.face_landmarks:  # 분장이 진해서(해골 등) 못 찾으면 편집 전 얼굴(base_src.png, 같은 구도)의 점을 쓴다
        print(name, '→ base_src 랜드마크 사용')
        r = det.detect(mp.Image.create_from_file('base_src.png'))
    p = np.array([[l.x*im.width, l.y*im.height] for l in r.face_landmarks[0][:468]])
    src = Image.open(f).convert('RGB')
    x0,y0 = p.min(0); x1,y1 = p.max(0); m = (x1-x0)*0.04
    box = (int(x0-m), int(y0-m), int(x1+m)+1, int(y1+m)+1)
    crop = src.crop(box); S = 512/max(crop.size)
    size = (round(crop.size[0]*S), round(crop.size[1]*S))
    crop = crop.resize(size, Image.LANCZOS)
    q = (p - [box[0],box[1]])*S
    fw = float(q[:,0].max()-q[:,0].min())
    poly = lambda idx: [(float(q[i][0]), float(q[i][1])) for i in idx]
    big=4; A = Image.new('L', (size[0]*big, size[1]*big), 0)
    ImageDraw.Draw(A).polygon([(x*big,y*big) for x,y in poly(OVAL)], fill=255)
    A = A.resize(size, Image.LANCZOS).filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(fw*0.035))
    H = Image.new('L', size, 0); d = ImageDraw.Draw(H)
    for idx in (LEYE, REYE, LIPS_IN): d.polygon(poly(idx), fill=255)
    H = H.filter(ImageFilter.GaussianBlur(fw*0.006))
    a = np.array(A).astype(float)*(1-np.array(H)/255.0)
    rgba = Image.fromarray(np.dstack([np.array(crop), a.clip(0,255).astype(np.uint8)]),'RGBA')
    rgba.save(f'../../assets/fx/{name}.webp', quality=88)
    rgba.save(f'tex_{name}_alpha.png')
    uvs[name] = [float(v) for v in (q/[size[0],size[1]]).round(5).flatten()]
    print(name, size)
def fmt(l, per): return ',\n'.join('    '+', '.join(str(v) for v in l[i:i+per]) for i in range(0,len(l),per))
body = '\n'.join(f"  '{n}': <double>[\n{fmt(uvs[n],16)},\n  ]," for n in NAMES)
out = f"""// 생성: research/witch/gen.py (손으로 고치지 말 것)
// 얼굴 메시 468점(MediaPipe = ML Kit face mesh 번호, 에뮬레이터에서 평균 4~7px 차이로 확인)과 캐릭터 텍스처(assets/fx/<이름>.webp) 위 위치.

/// 캐릭터별 텍스처 위 점 위치 (x0, y0, x1, y1, ...), 0~1.
const fxUV = <String, List<double>>{{
{body}
}};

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
