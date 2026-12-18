import json,re,sys
base=sys.argv[1]
info=json.load(open(base+'/_tmp/sheet1.json',encoding='utf-8'))
# original file HEAD 200 + file page 200 confirmed (run 2026-12-18); others: page 200 only or not checked (rate-limited)
VER={'sony','canon','lumix','olympus','exilim','grd'}
PAGE_OK={'kodak','fuji','coolpix','samsung','g10','x100v'}
pick={'sony':'File:Sony DSC-W170.jpg','canon':'File:Canon Digital IXUS 70 - front-4307.jpg','kodak':'File:Kodak EasyShare C360.jpg','lumix':'File:Panasonic Lumix DMC-FX33 bruin, -26 May 2008 a.jpg','fuji':'File:Fujifilm FinePix S6500fd (front view).jpg','olympus':'File:Olympus C-350Z.jpg',
'coolpix':'File:Nikon Coolpix S3000.jpg','exilim':'File:CASIO EXILIM EX-Z75.jpg','samsung':'File:Samsung L730.JPG','grd':'File:Ricoh GR Digital IV, -1 Sep. 2012 a.jpg','g10':'File:Canon G10 IMG 2195.jpg','x100v':'File:Fujifilm X100V 9 feb 2020a.jpg','m9':'File:Leica M9 Front.jpg','d200':'File:Nikon D200 body front.jpg','eos5d2':'File:Canon EOS 5D Mark II with 50mm 1.4 edit1.jpg','e500':'File:E-500 Body.jpg','s5pro':'File:Fujifilm FinePix S5 Pro.jpg','k10d':'File:Pentax K10D Vit bakgrund.jpg'}
def photo(k):
    p=info[pick[k]];ii=p['imageinfo'][0];m=ii.get('extmetadata',{})
    a=re.sub(r'<[^>]+>','',m.get('Artist',{}).get('value','')).strip().split('\n')[0].strip()
    d=dict(url=ii['url'],page=ii['descriptionurl'],author=a,license=m.get('LicenseShortName',{}).get('value',''),width=ii['width'],height=ii['height'])
    return d
def F(code,name,mood,**p): return dict(code=code,name_ko=name,mood_ko=mood,params=p)
C=[]
def cam(**k): C.append(k)
# ---------------- existing ----------------
cam(id='sony',existing=True,model='Sony Cyber-shot DSC-W170 (W 계열 대표)',year=2008,sensor='CCD 1/2.3", 10.1MP',kind='slim',
 character_ko='2000년대 후반 CCD 똑딱이 느낌이에요. 피부는 주황빛으로 따뜻하고, 어두운 곳엔 초록 기운이 돌아요. 밝은 곳은 쉽게 하얗게 날아가요.',
 best_ko='밤거리 플래시 셀카, 실내 조명, 친구 사진',tip_ko='플래시를 켜고 가까이서 찍으면 제일 그 시절 같아요.',sources=['https://newneek.co/@gosum_beat/article/43890'],
 films=[F('A','CCD 오리지널','주황빛 피부 · 초록 그림자 · 밝은 곳 날림',gain=[1.10,1.02,0.86],exposure=1.08,contrast=1.25,saturation=1.18,mix=[1.05,-0.02,-0.03,-0.04,1.06,-0.02,-0.02,0.04,0.98],shadow=[-0.02,0.05,0.0],highlight=[0.05,0.02,-0.05],clip=0.18,res=1280,sharpen=0.5,bloom=0.18,chroma=0.8,grain=0.04,vignette=0.25,jpeg=78,ev=0.3),
        F('B','블루 아워','해 질 녘처럼 차갑고 푸르게',gain=[0.86,0.98,1.16],exposure=1.02,contrast=1.2,saturation=1.1,shadow=[-0.03,0.0,0.08],highlight=[-0.02,0.03,0.06],clip=0.12,res=1280,sharpen=0.5,bloom=0.15,chroma=0.8,grain=0.045,vignette=0.3,jpeg=78)])
cam(id='canon',existing=True,model='Canon Digital IXUS 70 (IXUS 계열 대표)',year=2007,sensor='CCD 1/2.5", 7.1MP',kind='compact',
 character_ko='얇은 금속 몸체 똑딱이 느낌이에요. 피부가 하얗고 맑게, 볼은 살짝 분홍빛으로 나와요. 대비가 약하고 밝은 곳이 뽀얗게 번져요.',
 best_ko='인물, 데이트 사진, 카페 창가',tip_ko='역광이나 창가에서 찍으면 뽀얀 번짐이 잘 살아요.',sources=['https://newneek.co/@gosum_beat/article/43890'],
 films=[F('A','맑은 피부','하얗고 맑은 피부 · 뽀얀 번짐',gain=[1.04,1.0,1.0],exposure=1.22,contrast=0.9,saturation=1.04,mix=[1.04,0.0,-0.04,-0.02,1.02,0.0,0.0,-0.02,1.02],shadow=[0.04,0.0,0.05],highlight=[0.04,0.01,0.02],fade=0.04,roll=0.5,res=1360,bloom=0.38,grain=0.02,vignette=0.12,jpeg=85,soft=0.6,ev=0.5),
        F('B','핑크 무드','전체가 분홍빛, 사랑스럽게',gain=[1.1,0.96,1.02],exposure=1.12,contrast=0.88,saturation=0.95,shadow=[0.08,0.0,0.07],highlight=[0.07,0.0,0.03],fade=0.08,roll=0.5,res=1360,bloom=0.45,halation=0.1,grain=0.025,vignette=0.15,jpeg=85,soft=0.8,ev=0.5)])
cam(id='kodak',existing=True,model='Kodak EasyShare C360 (C 계열 대표)',year=2005,sensor='CCD 1/2.5", 5MP',kind='compact',
 character_ko='저렴한 보급형 디카 느낌이에요. 전체가 노랗고 따뜻하게 물들고, 검정이 회색으로 떠서 빛바랜 사진 같아요. 화소가 낮고 JPEG가 뭉개져 거칠어요.',
 best_ko='여행, 낮 산책, 노을, 바다',tip_ko='해가 있는 낮이나 노을 때 찍으면 금빛이 확 살아요.',sources=['https://www.esquirekorea.co.kr/article/1864410','https://newneek.co/@gosum_beat/article/43890'],
 films=[F('A','골드','노을빛 금색 · 거친 입자',gain=[1.2,1.06,0.72],exposure=1.12,contrast=1.08,saturation=1.1,mix=[1.04,0.02,-0.06,0.02,1.0,-0.02,-0.04,0.04,0.98],shadow=[0.04,0.02,-0.04],highlight=[0.08,0.04,-0.07],fade=0.08,roll=0.3,res=960,bloom=0.25,chroma=2.0,grain=0.08,grainSize=1.8,vignette=0.4,jpeg=55,soft=0.5,ev=0.3),
        F('B','바랜 여름','빛샘 들어간 오래된 앨범',gain=[1.12,1.04,0.84],exposure=1.12,contrast=0.92,saturation=0.78,shadow=[0.04,0.05,0.0],highlight=[0.05,0.03,-0.05],fade=0.18,roll=0.4,res=900,bloom=0.3,halation=0.15,chroma=2.2,grain=0.09,grainSize=2.0,vignette=0.45,jpeg=50,leak=0.55,soft=0.7)])
cam(id='lumix',existing=True,model='Panasonic Lumix DMC-FX33 (FX 계열 대표)',year=2007,sensor='CCD 1/2.5", 8.1MP',kind='slim',
 character_ko='라이카 이름이 붙은 렌즈를 단 얇은 디카 느낌이에요. 윤곽이 또렷하고 검정은 깊고, 빨강·파랑이 진하게 나와요.',
 best_ko='거리 풍경, 건물, 음식, 낮 사진',tip_ko='빛이 강한 낮에 그림자까지 넣어서 찍으면 멋있어요.',sources=['https://newneek.co/@gosum_beat/article/43890'],
 films=[F('A','쨍한 선명','진한 색 · 깊은 검정 · 또렷함',gain=[1.02,1.0,0.98],exposure=0.98,contrast=1.4,saturation=1.38,mix=[1.12,-0.06,-0.06,-0.04,1.06,-0.02,-0.02,-0.04,1.06],shadow=[0.0,0.0,0.02],highlight=[0.01,0.01,0.0],res=1600,sharpen=1.0,grain=0.02,vignette=0.22,jpeg=90,ev=-0.3),
        F('B','시네마','청록 그림자 · 주황 빛 (영화처럼)',gain=[1.02,1.0,1.0],exposure=0.98,contrast=1.3,saturation=1.1,shadow=[-0.04,0.03,0.07],highlight=[0.07,0.03,-0.05],res=1600,sharpen=0.8,grain=0.03,vignette=0.3,jpeg=90,ev=-0.3)])
cam(id='fuji',existing=True,model='Fujifilm FinePix S6500fd (FinePix 계열 대표)',year=2006,sensor='SuperCCD HR 1/1.7", 6.3MP',kind='bridge',
 character_ko='필름 회사의 디카답게 초록과 하늘색이 맑고 진해요. 그림자는 청록빛, 밝은 곳은 살짝 자줏빛이 돌아서 전체가 차분하고 시원해요.',
 best_ko='공원, 숲, 하늘, 바닷가',tip_ko='나무나 하늘이 같이 나오게 찍으면 색이 제일 예뻐요.',sources=['https://www.esquirekorea.co.kr/article/1864410'],
 films=[F('A','내추럴 그린','청록 그림자 · 맑은 하늘 · 진한 초록',gain=[0.96,1.03,1.02],exposure=1.04,contrast=1.12,saturation=1.2,mix=[0.98,0.04,-0.02,-0.06,1.12,-0.06,-0.02,0.06,0.96],shadow=[-0.03,0.04,0.05],highlight=[0.03,0.0,0.03],res=1200,sharpen=0.3,bloom=0.1,chroma=0.8,grain=0.04,vignette=0.22,jpeg=72),
        F('B','클래식 크롬','채도는 낮게, 그림자는 단단하게 (주의: FinePix S6500fd엔 없던 모드 — 아래 메모 참고)',gain=[1.0,1.0,0.98],exposure=1.0,contrast=1.28,saturation=0.62,shadow=[-0.02,0.02,0.04],highlight=[0.04,0.03,0.0],roll=0.3,res=1200,sharpen=0.4,grain=0.05,grainSize=1.3,vignette=0.28,jpeg=72)])
cam(id='olympus',existing=True,model='Olympus Camedia C-350 Zoom (Camedia 계열 대표)',year=2004,sensor='CCD 1/2.5", 3.2MP',kind='bridge',
 character_ko='두툼한 옛 디카 느낌이에요. 진한 색을 눌러 차분하게 만들고, 그림자는 청록, 밝은 곳은 따뜻하게 갈라져요. 필름처럼 붉게 번지고 입자가 굵어요.',
 best_ko='분위기 있는 실내, 흐린 날, 밤 조명',tip_ko='조명이 어두운 곳에서 찍으면 번짐과 입자가 멋스러워요.',sources=[],
 films=[F('A','앰비언트','눌린 색 · 붉은 번짐 · 굵은 입자',gain=[1.04,1.0,0.96],exposure=1.0,contrast=1.08,saturation=0.78,shadow=[-0.03,0.03,0.05],highlight=[0.07,0.03,-0.03],fade=0.12,roll=0.5,res=860,bloom=0.2,halation=0.35,chroma=1.4,grain=0.1,grainSize=2.2,vignette=0.38,jpeg=62,soft=1.0),
        F('B','모노','깊은 흑백 · 굵은 입자',exposure=1.04,contrast=1.45,mono=True,fade=0.05,res=860,bloom=0.15,grain=0.12,grainSize=2.2,vignette=0.45,jpeg=62,soft=0.8)])
# ---------------- new compacts ----------------
cam(id='coolpix',existing=False,model='Nikon Coolpix S3000',year=2010,sensor='CCD 1/2.3", 12MP',kind='slim',
 character_ko='얇고 가벼운 니콘 똑딱이예요. 피부가 따뜻하지만 과하지 않게 나오고, 색은 수수하고 무난한 편이에요. 풍경은 살짝 어둡게 찍히는 버릇이 있어요.',
 best_ko='일상 기록, 친구 사진, 여행 스냅',tip_ko='풍경을 찍을 땐 노출을 조금 올리면 그 시절 니콘 색이 살아요.',
 sources=['https://www.techradar.com/reviews/cameras-and-camcorders/cameras/compact-cameras/nikon-coolpix-s3000-704985/review/3','https://www.photographyblog.com/reviews/nikon_coolpix_s3000_review/conclusion','https://www.manualsdir.com/manuals/431408/nikon-s3000.html?page=55','https://www.abt.com/Nikon-COOLPIX-S3000-Plum-12-Megapixel-Digital-Camera-26211/p/44898.html'],
 films=[F('A','스탠다드 컬러','따뜻한 피부 · 수수한 색 · 살짝 어두운 노출',gain=[1.06,1.0,0.92],exposure=0.98,contrast=1.12,saturation=1.06,mix=[1.04,-0.02,-0.02,-0.02,1.03,-0.01,-0.01,0.0,1.0],shadow=[0.0,0.01,0.02],highlight=[0.03,0.01,-0.02],clip=0.12,res=1280,sharpen=0.6,bloom=0.12,chroma=1.0,grain=0.045,vignette=0.22,jpeg=76),
        F('B','시아노타입','청사진처럼 푸른 단색 (카메라 Color options의 Cyanotype)',exposure=1.02,contrast=1.2,saturation=0.0,shadow=[-0.08,0.02,0.10],highlight=[-0.04,0.02,0.06],fade=0.04,res=1280,sharpen=0.5,chroma=0.8,grain=0.05,vignette=0.28,jpeg=76)])
cam(id='exilim',existing=False,model='Casio Exilim Zoom EX-Z750 (사진은 같은 계열 EX-Z75)',year=2005,sensor='CCD 1/1.8", 7.2MP',kind='slim',
 character_ko='색이 아주 쨍하고 진하게 나오는 카시오 디카예요. 리뷰에서도 "요란할 만큼 밝은 색"이라고 할 정도로 채도와 대비가 세고, 피부는 살짝 따뜻하게 나와요.',
 best_ko='꽃, 간판, 놀이공원, 원색 옷',tip_ko='색이 많은 곳에서 찍을수록 엑실림다운 쨍함이 나와요.',
 sources=['https://www.dpreview.com/reviews/casioz750','https://old.imaging-resource.com/PRODS/Z750/Z750A.HTM','https://kenrockwell.com/casio/exz750p4lens.htm','https://www.esquirekorea.co.kr/article/1864410'],
 films=[F('A','엑실림 비비드','진한 원색 · 센 대비 · 따뜻한 피부',gain=[1.06,1.0,0.94],exposure=1.04,contrast=1.35,saturation=1.42,mix=[1.08,-0.04,-0.04,-0.03,1.06,-0.03,-0.02,-0.02,1.04],shadow=[0.0,0.0,0.02],highlight=[0.03,0.02,-0.02],clip=0.14,res=1200,sharpen=0.9,bloom=0.1,chroma=1.2,grain=0.04,vignette=0.2,jpeg=74),
        F('B','레트로','낮은 대비 + 세피아 (BEST SHOT "Retro")',exposure=1.06,contrast=0.86,saturation=0.15,shadow=[0.05,0.02,-0.04],highlight=[0.08,0.04,-0.06],fade=0.12,roll=0.4,res=1200,sharpen=0.4,bloom=0.15,chroma=1.0,grain=0.06,grainSize=1.4,vignette=0.35,jpeg=72)])
cam(id='samsung',existing=False,model='Samsung VLUU L730 (Digimax L730)',year=2007,sensor='CCD 1/2.5", 7.2MP',kind='slim',
 character_ko='한국 사람이라면 한 번쯤 써 본 삼성 블루 디카예요. 선명하게 또렷하고 색은 담백한 편이에요. 어두운 곳에선 노이즈가 좀 끼어요.',
 best_ko='교복 시절 같은 일상, 교실·학원, 친구들 단체 사진',tip_ko='밝은 낮에 찍으면 또렷하고, 실내에선 노이즈가 그 시절 느낌을 더해 줘요.',
 sources=['https://old.imaging-resource.com/PRODS/L730/L730A.HTM','https://alatest.com/reviews/digital-camera-reviews/samsung-l730/po3-1000423968,147','https://www.manualsdir.com/manuals/420635/samsung-l730-l830.html?page=36','https://fruitsfamily.com/product/4nk4p/%EC%82%BC%EC%84%B1-samsung-vluu-l830-%EB%A0%88%EB%93%9C'],
 films=[F('A','담백한 또렷함','깨끗한 흰색 · 담백한 색 · 또렷한 윤곽',gain=[0.98,1.0,1.04],exposure=1.04,contrast=1.15,saturation=1.0,mix=[1.02,0.0,-0.02,-0.02,1.03,-0.01,0.0,0.0,1.02],shadow=[-0.01,0.0,0.03],highlight=[0.0,0.01,0.02],clip=0.1,res=1200,sharpen=0.8,bloom=0.08,chroma=1.2,grain=0.055,vignette=0.18,jpeg=72),
        F('B','블루','푸른 톤으로 물든 사진 (카메라 Colour 효과 "Blue")',exposure=1.04,contrast=1.1,saturation=0.3,shadow=[-0.05,0.0,0.10],highlight=[-0.03,0.01,0.07],fade=0.05,res=1200,sharpen=0.6,chroma=1.0,grain=0.06,vignette=0.25,jpeg=72)])
cam(id='grd',existing=False,model='Ricoh GR Digital IV',year=2011,sensor='CCD 1/1.7", 10MP (28mm F1.9 단렌즈)',kind='compact',
 character_ko='거리 사진가들이 주머니에 넣고 다니던 스냅 카메라예요. "포지티브 필름" 모드는 색이 진하고 살짝 포스터처럼 나오고, 고대비 흑백은 입자가 거칠고 강렬해요.',
 best_ko='거리 스냅, 골목, 그림자 진 건물',tip_ko='한 걸음 다가가서 그림자를 크게 넣어 찍어 보세요.',
 sources=['https://www.ricoh-imaging.co.jp/english/r_dc/support/faq/bp/grd4/gr04404.html','https://cdn.shutterbug.com/node/421064','https://www.dpreview.com/reviews/ricohgrdiv','https://www.ricoh-imaging.co.jp/english/products/gr-digital4/features3.html'],
 films=[F('A','포지티브 필름','진한 슬라이드 필름 · 살짝 포스터 같은 색',gain=[1.02,1.0,0.98],exposure=1.0,contrast=1.32,saturation=1.36,mix=[1.08,-0.04,-0.04,-0.04,1.08,-0.04,-0.03,-0.03,1.06],shadow=[-0.02,0.0,0.04],highlight=[0.04,0.02,-0.02],res=1440,sharpen=0.8,bloom=0.05,chroma=0.6,grain=0.035,vignette=0.32,jpeg=86,ev=-0.3),
        F('B','하이 콘트라스트 흑백','거친 입자 · 깊은 검정 · 강한 비네팅',exposure=1.04,contrast=1.75,mono=True,res=1440,sharpen=0.7,grain=0.15,grainSize=1.6,vignette=0.5,jpeg=84,ev=-0.3)])
cam(id='g10',existing=False,model='Canon PowerShot G10',year=2008,sensor='CCD 1/1.7", 14.7MP',kind='compact',
 character_ko='묵직한 다이얼이 달린 캐논의 고급 똑딱이예요. 기본 색은 정확하고 차분한 편이고, "포지티브 필름" 모드로 바꾸면 파랑·초록·빨강이 필름처럼 진해져요.',
 best_ko='여행 풍경, 하늘과 바다, 꽃밭',tip_ko='맑은 날 하늘을 넉넉히 넣으면 포지티브 필름의 파랑이 예뻐요.',
 sources=['https://www.manualsdir.com/manuals/600925/canon-g10.html?page=148','https://www.techradar.com/reviews/cameras-and-camcorders/cameras/compact-cameras/canon-powershot-g10-486695/review','https://www.photographyblog.com/pages/reviews/reviews_canon_powershot_g10_2.php','https://digitaltrends.com/digital-camera-reviews/canon-powershot-g10-review'],
 films=[F('A','마이 컬러 끔','정확하고 차분한 색 · 깨끗한 화질',gain=[1.02,1.0,0.98],exposure=1.02,contrast=1.05,saturation=1.02,shadow=[0.0,0.0,0.01],highlight=[0.01,0.01,0.0],clip=0.06,res=1600,sharpen=0.6,bloom=0.06,chroma=0.6,grain=0.03,vignette=0.15,jpeg=86),
        F('B','포지티브 필름','파랑·초록·빨강을 필름처럼 진하게 (My Colors "Positive Film")',gain=[1.0,1.0,1.0],exposure=1.0,contrast=1.16,saturation=1.3,mix=[1.12,-0.06,-0.06,-0.05,1.12,-0.07,-0.04,-0.06,1.12],shadow=[0.0,0.0,0.03],highlight=[0.02,0.01,-0.01],clip=0.06,res=1600,sharpen=0.6,chroma=0.6,grain=0.035,vignette=0.2,jpeg=86)])
# ---------------- rangefinder style ----------------
cam(id='x100v',existing=False,model='Fujifilm X100V',year=2020,sensor='X-Trans CMOS 4, APS-C, 26.1MP',kind='rangefinder',
 character_ko='요즘 가장 인기 있는 "필름 감성" 디지털 카메라예요. 클래식 네거티브는 슈페리아 필름처럼 단단한 대비에 그림자는 청록, 밝은 곳은 자줏빛으로 갈라지고, 클래식 크롬은 채도를 눌러 잡지 사진처럼 차분해요.',
 best_ko='카페, 골목, 여행 일상, 노을',tip_ko='클래식 네거티브는 노출을 살짝 밝게 찍을 때 제일 예뻐요.',
 sources=['https://www.fujifilm-x.com/products/film-simulation/classic-chrome/','https://www.fujifilm-x.com/fi-fi/products/film-simulation/classic-neg/','https://fujifilm-x.com/global/stories/x-pro3-stories-2-learning-from-film/','https://fujixweekly.com/tag/fujifilm-x100v-classic-negative/'],
 films=[F('A','클래식 네거티브','단단한 대비 · 청록 그림자 · 자줏빛 하이라이트',gain=[1.02,1.0,0.97],exposure=1.04,contrast=1.3,saturation=0.85,mix=[1.04,-0.02,-0.02,-0.03,1.05,-0.02,-0.02,0.05,0.97],shadow=[-0.04,0.04,0.04],highlight=[0.05,0.0,0.03],roll=0.3,res=1920,sharpen=0.4,bloom=0.05,grain=0.035,grainSize=1.2,vignette=0.2,jpeg=94,ev=0.3),
        F('B','클래식 크롬','눌린 채도 · 차가운 그림자 · 자주색 억제',gain=[1.0,1.0,0.98],exposure=1.0,contrast=1.25,saturation=0.68,mix=[1.0,0.02,-0.02,-0.02,1.02,0.0,0.0,0.02,0.98],shadow=[-0.02,0.01,0.05],highlight=[0.03,0.03,0.0],roll=0.35,res=1920,sharpen=0.4,grain=0.035,grainSize=1.2,vignette=0.22,jpeg=94)])
cam(id='m9',existing=False,model='Leica M9',year=2009,sensor='Kodak KAF-18500 CCD, 35mm 풀프레임, 18MP',kind='rangefinder',
 character_ko='코닥 CCD를 단 마지막 세대 라이카예요. 코다크롬 슬라이드를 목표로 만들었다는 이야기가 있을 만큼 빨강은 짙고 살짝 자줏빛, 파랑은 진하고 깊게 나와요. 선이 또렷하면서도 필름처럼 묵직한 맛이 있어요.',
 best_ko='골목의 빨간 간판, 파란 하늘, 인물 스냅',tip_ko='빨강이나 파랑이 들어간 장면에서 M9 특유의 짙은 색이 살아나요.',
 sources=['https://www.l-camera-forum.com/topic/291126-m9-colors','https://www.fredmiranda.com/forum/topic/1923894/0','https://www.ephotozine.com/article/leica-m9-12837','https://www.dpreview.com/reviews/leicam9','https://www.l-camera-forum.com/topic/377900-setting-m-9-for-black-and-white'],
 films=[F('A','M9 CCD 컬러','짙은 자줏빛 빨강 · 깊은 파랑 · 묵직한 대비',gain=[1.03,0.99,0.98],exposure=0.98,contrast=1.28,saturation=1.16,mix=[1.08,-0.06,-0.02,-0.03,1.04,-0.01,0.03,-0.05,1.10],shadow=[0.0,-0.01,0.03],highlight=[0.03,0.02,-0.01],roll=0.2,res=1920,sharpen=0.7,chroma=0.4,grain=0.03,vignette=0.3,jpeg=92,ev=-0.3),
        F('B','블랙 앤 화이트','고운 입자의 단단한 흑백 (Color Saturation → B&W)',exposure=1.0,contrast=1.35,mono=True,roll=0.2,res=1920,sharpen=0.7,grain=0.05,grainSize=1.1,vignette=0.32,jpeg=92)])
# ---------------- DSLRs ----------------
cam(id='d200',existing=False,model='Nikon D200',year=2005,sensor='CCD DX (23.6×15.8mm), 10.2MP',kind='dslr',
 character_ko='"CCD 색감의 왕"이라고 불리는 니콘 DSLR이에요. 색이 짙고 덩어리감 있게 나와서 요즘 카메라로는 이 맛을 내기 어렵다는 평이 많아요. "모어 비비드"로 두면 색이 한층 더 튀어요.',
 best_ko='풍경, 가을 단풍, 자동차·간판 같은 원색',tip_ko='햇빛이 비스듬한 오후에 찍으면 짙은 CCD 색이 잘 살아요.',
 sources=['https://www.dpreview.com/reviews/nikond200/12','https://photonstophotos.net/D200Info/D200_Optimize_Image_Settings.htm','https://steven-robinson-534y.squarespace.com/blog/2024/11/5/using-the-nikon-d200-ccd-colour-king-with-modern-cameras','https://petapixel.com/2024/12/02/nearly-20-years-later-the-nikon-d200s-10mp-ccd-sensor-still-shines','https://www.dpreview.com/forums/posts/71346465/'],
 films=[F('A','노멀','짙고 덩어리감 있는 CCD 색 · 단단한 그림자',gain=[1.03,1.01,0.96],exposure=1.0,contrast=1.2,saturation=1.14,mix=[1.06,-0.03,-0.03,-0.03,1.06,-0.03,-0.01,-0.02,1.03],shadow=[0.0,0.01,0.01],highlight=[0.02,0.01,-0.02],clip=0.08,res=2048,sharpen=0.6,grain=0.025,vignette=0.18,jpeg=92),
        F('B','모어 비비드','채도와 대비를 한껏 올린 색 (Optimize Image "More vivid")',gain=[1.03,1.0,0.96],exposure=1.0,contrast=1.36,saturation=1.4,mix=[1.1,-0.05,-0.05,-0.04,1.1,-0.06,-0.02,-0.04,1.06],shadow=[0.0,0.0,0.02],highlight=[0.02,0.01,-0.02],clip=0.1,res=2048,sharpen=0.9,grain=0.025,vignette=0.2,jpeg=92)])
cam(id='eos5d2',existing=False,model='Canon EOS 5D Mark II',year=2008,sensor='CMOS 35mm 풀프레임, 21.1MP',kind='dslr',
 character_ko='웨딩·인물 사진가들이 오래 쓴 "오두막"이에요. 캐논 색답게 피부가 따뜻하고 발그레하게 나오는 걸로 유명해요. "포트레이트" 스타일은 피부를 붉은 쪽으로 밝게, "페이스풀"은 눈으로 본 색 그대로 담백하게 담아요.',
 best_ko='인물, 웨딩, 실내 자연광',tip_ko='창가 자연광에서 인물을 찍으면 캐논 피부색이 제일 예뻐요.',
 sources=['https://www.dpreview.com/reviews/canoneos5dmarkii','https://global.canon/en/imaging/picturestyle/style/portrait.html','https://global.canon/en/imaging/picturestyle/style/faithful.html','https://www.canon.co.uk/pro/infobank/picture-style/'],
 films=[F('A','포트레이트','따뜻하고 발그레한 피부 · 부드러운 선명도',gain=[1.06,0.99,0.95],exposure=1.06,contrast=1.05,saturation=1.06,mix=[1.05,-0.01,-0.04,-0.01,1.02,-0.01,0.0,-0.01,1.0],shadow=[0.02,0.0,0.01],highlight=[0.04,0.01,0.0],roll=0.35,res=2048,sharpen=0.2,bloom=0.06,grain=0.02,vignette=0.18,jpeg=94,soft=0.2),
        F('B','페이스풀','눈으로 본 그대로 · 담백한 대비 · 샤픈 없음',gain=[1.0,1.0,1.0],exposure=1.0,contrast=0.95,saturation=0.95,roll=0.3,res=2048,sharpen=0.0,grain=0.02,vignette=0.12,jpeg=94)])
cam(id='e500',existing=False,model='Olympus E-500 (EVOLT)',year=2005,sensor='Kodak 풀프레임 전송 CCD, 포서드(17.3×13mm), 8MP',kind='dslr',
 character_ko='코닥 CCD를 쓴 올림푸스 DSLR이에요. 기본값부터 "비비드"라서 색이 밝고 진하게 나오고, 정확한 색보다는 보기 좋은 색 쪽이에요. "뮤티드"로 바꾸면 납작하고 차분한 톤이 돼요.',
 best_ko='꽃, 하늘, 여행 풍경',tip_ko='파란 하늘이 있는 날 찍으면 코닥 CCD의 맑은 파랑이 살아요.',
 sources=['https://www.dpreview.com/reviews/olympuse500','https://www.reviewed.com/cameras/content/olympus-evolt-e-500-digital-camera-review','https://www.manualsdir.com/manuals/483053/olympus-e-500.html?page=93','https://old.imaging-resource.com/PRODS/EV500/EV500A11.HTM'],
 films=[F('A','비비드','밝고 진한 색 · 맑은 파랑 · 보기 좋은 색',gain=[1.0,1.0,1.03],exposure=1.04,contrast=1.18,saturation=1.28,mix=[1.06,-0.03,-0.03,-0.04,1.06,-0.02,-0.02,-0.03,1.08],shadow=[-0.01,0.0,0.03],highlight=[0.02,0.01,0.0],clip=0.08,res=1800,sharpen=0.6,grain=0.035,vignette=0.2,jpeg=90),
        F('B','뮤티드','납작한 톤 · 눌린 채도 (Picture Mode "Muted")',gain=[1.01,1.0,1.0],exposure=1.02,contrast=0.86,saturation=0.82,shadow=[0.0,0.01,0.02],highlight=[0.02,0.01,0.0],fade=0.05,roll=0.3,res=1800,sharpen=0.4,grain=0.035,vignette=0.18,jpeg=90)])
cam(id='s5pro',existing=False,model='Fujifilm FinePix S5 Pro',year=2006,sensor='Super CCD SR Pro, APS-C, 12MP (S+R 화소 각 6.17M)',kind='dslr',
 character_ko='니콘 D200 몸체에 후지 센서를 넣은 카메라예요. 밝은 곳이 잘 안 날아가고 아주 부드럽게 넘어가서, 피부색이 풍부하고 고운 걸로 유명해요. F1은 네거티브 필름처럼 부드럽고, F2는 슬라이드 필름처럼 진하고 쨍해요.',
 best_ko='인물, 웨딩, 역광 사진',tip_ko='역광이나 하늘이 밝은 장면에서도 겁내지 말고 찍어 보세요. 밝은 곳이 부드럽게 남아요.',
 sources=['https://www.dpreview.com/reviews/fujifilms5pro/4','https://www.techradar.com/reviews/cameras-and-camcorders/cameras/digital-slrs-hybrids/fujifilm-finepix-s5-pro-71038/review','https://en.wikipedia.org/wiki/Fujifilm_FinePix_S5_Pro'],
 films=[F('A','F1 네거티브','고운 피부 · 부드럽게 눌린 밝은 곳 · 넓은 계조',gain=[1.04,1.0,0.97],exposure=1.04,contrast=0.96,saturation=1.04,mix=[1.03,0.0,-0.03,-0.02,1.03,-0.01,-0.01,0.02,0.99],shadow=[0.0,0.02,0.02],highlight=[0.03,0.01,0.0],roll=0.75,res=2048,sharpen=0.4,bloom=0.05,grain=0.025,vignette=0.15,jpeg=92),
        F('B','F2 슬라이드','높은 대비 · 높은 채도 (슬라이드 필름)',gain=[1.0,1.0,1.0],exposure=1.0,contrast=1.35,saturation=1.36,mix=[1.06,-0.03,-0.03,-0.04,1.1,-0.06,-0.02,-0.02,1.06],shadow=[-0.01,0.01,0.03],highlight=[0.02,0.01,0.0],roll=0.4,res=2048,sharpen=0.6,grain=0.025,vignette=0.2,jpeg=92)])
cam(id='k10d',existing=False,model='Pentax K10D',year=2006,sensor='CCD APS-C (23.5×15.7mm), 10.2MP',kind='dslr',
 character_ko='튼튼한 방진방적 몸체의 펜탁스 CCD DSLR이에요. 빨강과 초록이 살짝 과하게 진하고, 노랑은 초록 쪽으로, 빨강은 주황 쪽으로 기우는 개성이 있어요. "브라이트"는 진하고 또렷하게, "내추럴"은 차분하게 나와요.',
 best_ko='숲, 들판, 가을 산, 자연 풍경',tip_ko='초록이 많은 곳에서 브라이트로 찍으면 펜탁스 초록이 확 살아요.',
 sources=['https://imaging-resource.com/PRODS/K10D/K10DA5.HTM','https://www.dpreview.com/reviews/pentaxk10d/9','https://www.cameralabs.com/PentaxK10D/5','https://www.reviewed.com/cameras/content/pentax-k10d-digital-camera-review-16595'],
 films=[F('A','브라이트','진한 초록 · 주황빛 빨강 · 또렷한 대비',gain=[1.03,1.02,0.94],exposure=1.02,contrast=1.25,saturation=1.3,mix=[1.08,0.02,-0.10,-0.02,1.1,-0.08,-0.02,0.0,1.02],shadow=[-0.01,0.02,0.01],highlight=[0.03,0.02,-0.02],clip=0.06,res=2048,sharpen=0.8,grain=0.03,vignette=0.18,jpeg=90),
        F('B','내추럴','차분한 채도 · 부드러운 대비 (기본값)',gain=[1.02,1.01,0.97],exposure=1.02,contrast=1.05,saturation=1.04,mix=[1.04,0.01,-0.05,-0.01,1.05,-0.04,-0.01,0.0,1.01],shadow=[0.0,0.01,0.01],highlight=[0.02,0.01,-0.01],res=2048,sharpen=0.5,grain=0.03,vignette=0.15,jpeg=90)])
for c in C:
    p=photo(c['id'])
    if c['id'] in VER:
        p['verified']='original file HEAD 200 image/jpeg + file page 200'; c['photo']=p
    else:
        p['verified']=('file page 200; original URL not re-checked (Wikimedia rate limit)' if c['id'] in PAGE_OK else 'not checked (Wikimedia rate limit); found via Commons API')
        c['photo']=None; c['photo_candidate']=p
order=['id','existing','model','year','sensor','kind','character_ko','best_ko','tip_ko','sources','films','photo','photo_candidate']
C=[{k:c[k] for k in order if k in c} for c in C]
json.dump(C,open(base+'/cameras.json','w',encoding='utf-8'),ensure_ascii=False,indent=1)
# md
L=['# DICA 카메라 리서치 (2026-12-18)','','기존 6종 + 새 12종(소형 5, 레인지파인더형 2, DSLR 5). 숫자 파라미터는 look.dart `Film` 필드 그대로(빠진 필드 = 기본값). 기종별 공식 색 수치는 없어서 리뷰·매뉴얼 표현을 과장해 옮긴 **제안값**이에요. 비교 시트(`DICA_SAMPLE=<사진> flutter test test/look_sheet_test.dart`)로 눈 확인 후 조정 권장.','',
'## 메모 / 주의','',
'- **res**: DSLR·X100V·M9는 1800~2048로 제안(기존 최대 1600). 처리 속도·메모리 부담이 크면 1600으로 낮춰도 돼요.',
'- **mono 필름엔 갈라 물들이기 불가**: `_color`는 `mono`일 때 shadow/highlight를 건너뛰어요. 그래서 시아노타입·레트로(세피아)·블루 톤은 `saturation: 0`(또는 낮게) + 틴트로 표현했어요.',
'- **기존 fuji B "클래식 크롬"**: Classic Chrome은 2014년(X30)부터 나온 필름 시뮬레이션이라 FinePix S6500fd 시대엔 없었어요. "실제 있던 모드만" 원칙을 지키려면 이 필름 이름을 바꾸고(예: FinePix의 "F-Chrome"/"크롬" 색 모드, 또는 그냥 "차분한 크롬"), 진짜 Classic Chrome은 새 X100V에 두는 걸 추천.',
'- **Exilim**: 색·모드 근거는 EX-Z750(2005) 리뷰, 사진은 같은 Exilim Zoom 계열 EX-Z75(2007). EX-Z750 제품 사진은 Commons에서 못 찾았어요.',
'- **Olympus 기존 카드**: 앱은 bridge 몸체인데 대표 사진은 C-350 Zoom(작은 몸체). 브리지형 C-8080 사진은 배경이 복잡해서 뺐어요.',
'- **M9 흑백**: Color Saturation 메뉴의 B&W 옵션은 포럼·M8 매뉴얼 기준(M9 공식 매뉴얼 원문은 403으로 못 읽음). "Vintage B&W"도 있다는 포럼 글이 있으나 미확인이라 안 썼어요.',
'- **Samsung 색 평가**는 근거가 약해요(리뷰 한 줄 "some colour issues", 중고 판매글 "또렷하고 담백한"). 모드(Colour: B/W, Sepia, Red, Green, Blue, Negative, Custom)는 매뉴얼로 확인.',
'- **5D Mark II의 "따뜻한 캐논 피부"**는 널리 알려진 평판이지만 측정 근거는 없어요. Portrait 스타일이 피부를 붉은 쪽으로 밝게 한다는 건 캐논 공식 설명.',
'- 사진 라이선스는 대부분 CC BY / BY-SA라 앱에 쓰면 저작자·라이선스 표기 필요(BY-SA는 수정본도 같은 라이선스).','',
'## 사진 확인 상태','',
'- 원본 URL(HEAD 200, image/jpeg)과 파일 페이지 둘 다 확인: sony, canon, lumix, olympus, exilim, grd',
'- 파일 페이지만 확인(원본은 Wikimedia 429 속도 제한으로 재확인 못 함): kodak, fuji, coolpix, samsung, g10, x100v',
'- 미확인(Commons API로 찾았지만 HEAD 확인 전 중단): m9, d200, eos5d2, e500, s5pro, k10d',
'- 미확인 건은 JSON에서 `photo: null`, 후보는 `photo_candidate`에 넣었어요(모두 Commons API가 돌려준 실제 파일이라 대부분 유효할 것).','',
'## 카메라','']
for c in C:
    ph=c.get('photo') or c.get('photo_candidate')
    L+=[f"### {c['id']} — {c['model']} ({c['year']}){' · 기존' if c['existing'] else ''}",'',f"- 센서: {c['sensor']} · 몸체: {c['kind']}",f"- 특징: {c['character_ko']}",f"- 어울리는 장면: {c['best_ko']} / 팁: {c['tip_ko']}",
        '- 필름: '+' / '.join(f"{f['code']} {f['name_ko']} ({f['mood_ko']})" for f in c['films']),
        f"- 사진: [{ph['page'].split('/')[-1]}]({ph['page']}) — {ph['license']}, {ph['author']} ({ph['width']}×{ph['height']}) · {'확인됨' if c.get('photo') else '미확인: '+ph['verified']}",
        '- 출처: '+(', '.join(c['sources']) if c['sources'] else '(기존 앱 설명 그대로)'),'']
open(base+'/cameras.md','w',encoding='utf-8').write('\n'.join(L))
print(len(C),'cameras written')
