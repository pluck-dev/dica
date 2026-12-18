# DICA 카메라 리서치 (2026-12-18)

기존 6종 + 새 12종(소형 5, 레인지파인더형 2, DSLR 5). 숫자 파라미터는 look.dart `Film` 필드 그대로(빠진 필드 = 기본값). 기종별 공식 색 수치는 없어서 리뷰·매뉴얼 표현을 과장해 옮긴 **제안값**이에요. 비교 시트(`DICA_SAMPLE=<사진> flutter test test/look_sheet_test.dart`)로 눈 확인 후 조정 권장.

## 메모 / 주의

- **res**: DSLR·X100V·M9는 1800~2048로 제안(기존 최대 1600). 처리 속도·메모리 부담이 크면 1600으로 낮춰도 돼요.
- **mono 필름엔 갈라 물들이기 불가**: `_color`는 `mono`일 때 shadow/highlight를 건너뛰어요. 그래서 시아노타입·레트로(세피아)·블루 톤은 `saturation: 0`(또는 낮게) + 틴트로 표현했어요.
- **기존 fuji B "클래식 크롬"**: Classic Chrome은 2014년(X30)부터 나온 필름 시뮬레이션이라 FinePix S6500fd 시대엔 없었어요. "실제 있던 모드만" 원칙을 지키려면 이 필름 이름을 바꾸고(예: FinePix의 "F-Chrome"/"크롬" 색 모드, 또는 그냥 "차분한 크롬"), 진짜 Classic Chrome은 새 X100V에 두는 걸 추천.
- **Exilim**: 색·모드 근거는 EX-Z750(2005) 리뷰, 사진은 같은 Exilim Zoom 계열 EX-Z75(2007). EX-Z750 제품 사진은 Commons에서 못 찾았어요.
- **Olympus 기존 카드**: 앱은 bridge 몸체인데 대표 사진은 C-350 Zoom(작은 몸체). 브리지형 C-8080 사진은 배경이 복잡해서 뺐어요.
- **M9 흑백**: Color Saturation 메뉴의 B&W 옵션은 포럼·M8 매뉴얼 기준(M9 공식 매뉴얼 원문은 403으로 못 읽음). "Vintage B&W"도 있다는 포럼 글이 있으나 미확인이라 안 썼어요.
- **Samsung 색 평가**는 근거가 약해요(리뷰 한 줄 "some colour issues", 중고 판매글 "또렷하고 담백한"). 모드(Colour: B/W, Sepia, Red, Green, Blue, Negative, Custom)는 매뉴얼로 확인.
- **5D Mark II의 "따뜻한 캐논 피부"**는 널리 알려진 평판이지만 측정 근거는 없어요. Portrait 스타일이 피부를 붉은 쪽으로 밝게 한다는 건 캐논 공식 설명.
- 사진 라이선스는 대부분 CC BY / BY-SA라 앱에 쓰면 저작자·라이선스 표기 필요(BY-SA는 수정본도 같은 라이선스).

## 사진 확인 상태

- 원본 URL(HEAD 200, image/jpeg)과 파일 페이지 둘 다 확인: sony, canon, lumix, olympus, exilim, grd
- 파일 페이지만 확인(원본은 Wikimedia 429 속도 제한으로 재확인 못 함): kodak, fuji, coolpix, samsung, g10, x100v
- 미확인(Commons API로 찾았지만 HEAD 확인 전 중단): m9, d200, eos5d2, e500, s5pro, k10d
- 미확인 건은 JSON에서 `photo: null`, 후보는 `photo_candidate`에 넣었어요(모두 Commons API가 돌려준 실제 파일이라 대부분 유효할 것).

## 카메라

### sony — Sony Cyber-shot DSC-W170 (W 계열 대표) (2008) · 기존

- 센서: CCD 1/2.3", 10.1MP · 몸체: slim
- 특징: 2000년대 후반 CCD 똑딱이 느낌이에요. 피부는 주황빛으로 따뜻하고, 어두운 곳엔 초록 기운이 돌아요. 밝은 곳은 쉽게 하얗게 날아가요.
- 어울리는 장면: 밤거리 플래시 셀카, 실내 조명, 친구 사진 / 팁: 플래시를 켜고 가까이서 찍으면 제일 그 시절 같아요.
- 필름: A CCD 오리지널 (주황빛 피부 · 초록 그림자 · 밝은 곳 날림) / B 블루 아워 (해 질 녘처럼 차갑고 푸르게)
- 사진: [File:Sony_DSC-W170.jpg](https://commons.wikimedia.org/wiki/File:Sony_DSC-W170.jpg) — CC BY-SA 3.0, Pierre Bauduin (2316×1782) · 확인됨
- 출처: https://newneek.co/@gosum_beat/article/43890

### canon — Canon Digital IXUS 70 (IXUS 계열 대표) (2007) · 기존

- 센서: CCD 1/2.5", 7.1MP · 몸체: compact
- 특징: 얇은 금속 몸체 똑딱이 느낌이에요. 피부가 하얗고 맑게, 볼은 살짝 분홍빛으로 나와요. 대비가 약하고 밝은 곳이 뽀얗게 번져요.
- 어울리는 장면: 인물, 데이트 사진, 카페 창가 / 팁: 역광이나 창가에서 찍으면 뽀얀 번짐이 잘 살아요.
- 필름: A 맑은 피부 (하얗고 맑은 피부 · 뽀얀 번짐) / B 핑크 무드 (전체가 분홍빛, 사랑스럽게)
- 사진: [File:Canon_Digital_IXUS_70_-_front-4307.jpg](https://commons.wikimedia.org/wiki/File:Canon_Digital_IXUS_70_-_front-4307.jpg) — CC BY-SA 4.0, Raimond Spekking (3499×2624) · 확인됨
- 출처: https://newneek.co/@gosum_beat/article/43890

### kodak — Kodak EasyShare C360 (C 계열 대표) (2005) · 기존

- 센서: CCD 1/2.5", 5MP · 몸체: compact
- 특징: 저렴한 보급형 디카 느낌이에요. 전체가 노랗고 따뜻하게 물들고, 검정이 회색으로 떠서 빛바랜 사진 같아요. 화소가 낮고 JPEG가 뭉개져 거칠어요.
- 어울리는 장면: 여행, 낮 산책, 노을, 바다 / 팁: 해가 있는 낮이나 노을 때 찍으면 금빛이 확 살아요.
- 필름: A 골드 (노을빛 금색 · 거친 입자) / B 바랜 여름 (빛샘 들어간 오래된 앨범)
- 사진: [File:Kodak_EasyShare_C360.jpg](https://commons.wikimedia.org/wiki/File:Kodak_EasyShare_C360.jpg) — CC BY-SA 3.0, Giligone (3057×2273) · 미확인: file page 200; original URL not re-checked (Wikimedia rate limit)
- 출처: https://www.esquirekorea.co.kr/article/1864410, https://newneek.co/@gosum_beat/article/43890

### lumix — Panasonic Lumix DMC-FX33 (FX 계열 대표) (2007) · 기존

- 센서: CCD 1/2.5", 8.1MP · 몸체: slim
- 특징: 라이카 이름이 붙은 렌즈를 단 얇은 디카 느낌이에요. 윤곽이 또렷하고 검정은 깊고, 빨강·파랑이 진하게 나와요.
- 어울리는 장면: 거리 풍경, 건물, 음식, 낮 사진 / 팁: 빛이 강한 낮에 그림자까지 넣어서 찍으면 멋있어요.
- 필름: A 쨍한 선명 (진한 색 · 깊은 검정 · 또렷함) / B 시네마 (청록 그림자 · 주황 빛 (영화처럼))
- 사진: [File:Panasonic_Lumix_DMC-FX33_bruin,_-26_May_2008_a.jpg](https://commons.wikimedia.org/wiki/File:Panasonic_Lumix_DMC-FX33_bruin,_-26_May_2008_a.jpg) — CC BY 2.0, Anssi Koskinen from Turku, Finland (2845×1891) · 확인됨
- 출처: https://newneek.co/@gosum_beat/article/43890

### fuji — Fujifilm FinePix S6500fd (FinePix 계열 대표) (2006) · 기존

- 센서: SuperCCD HR 1/1.7", 6.3MP · 몸체: bridge
- 특징: 필름 회사의 디카답게 초록과 하늘색이 맑고 진해요. 그림자는 청록빛, 밝은 곳은 살짝 자줏빛이 돌아서 전체가 차분하고 시원해요.
- 어울리는 장면: 공원, 숲, 하늘, 바닷가 / 팁: 나무나 하늘이 같이 나오게 찍으면 색이 제일 예뻐요.
- 필름: A 내추럴 그린 (청록 그림자 · 맑은 하늘 · 진한 초록) / B 클래식 크롬 (채도는 낮게, 그림자는 단단하게 (주의: FinePix S6500fd엔 없던 모드 — 아래 메모 참고))
- 사진: [File:Fujifilm_FinePix_S6500fd_(front_view).jpg](https://commons.wikimedia.org/wiki/File:Fujifilm_FinePix_S6500fd_(front_view).jpg) — CC BY-SA 3.0, Kirk (1275×1002) · 미확인: file page 200; original URL not re-checked (Wikimedia rate limit)
- 출처: https://www.esquirekorea.co.kr/article/1864410

### olympus — Olympus Camedia C-350 Zoom (Camedia 계열 대표) (2004) · 기존

- 센서: CCD 1/2.5", 3.2MP · 몸체: bridge
- 특징: 두툼한 옛 디카 느낌이에요. 진한 색을 눌러 차분하게 만들고, 그림자는 청록, 밝은 곳은 따뜻하게 갈라져요. 필름처럼 붉게 번지고 입자가 굵어요.
- 어울리는 장면: 분위기 있는 실내, 흐린 날, 밤 조명 / 팁: 조명이 어두운 곳에서 찍으면 번짐과 입자가 멋스러워요.
- 필름: A 앰비언트 (눌린 색 · 붉은 번짐 · 굵은 입자) / B 모노 (깊은 흑백 · 굵은 입자)
- 사진: [File:Olympus_C-350Z.jpg](https://commons.wikimedia.org/wiki/File:Olympus_C-350Z.jpg) — CC BY-SA 3.0, AlepouTheFox (3061×2041) · 확인됨
- 출처: (기존 앱 설명 그대로)

### coolpix — Nikon Coolpix S3000 (2010)

- 센서: CCD 1/2.3", 12MP · 몸체: slim
- 특징: 얇고 가벼운 니콘 똑딱이예요. 피부가 따뜻하지만 과하지 않게 나오고, 색은 수수하고 무난한 편이에요. 풍경은 살짝 어둡게 찍히는 버릇이 있어요.
- 어울리는 장면: 일상 기록, 친구 사진, 여행 스냅 / 팁: 풍경을 찍을 땐 노출을 조금 올리면 그 시절 니콘 색이 살아요.
- 필름: A 스탠다드 컬러 (따뜻한 피부 · 수수한 색 · 살짝 어두운 노출) / B 시아노타입 (청사진처럼 푸른 단색 (카메라 Color options의 Cyanotype))
- 사진: [File:Nikon_Coolpix_S3000.jpg](https://commons.wikimedia.org/wiki/File:Nikon_Coolpix_S3000.jpg) — Public domain, Io. (1159×681) · 미확인: file page 200; original URL not re-checked (Wikimedia rate limit)
- 출처: https://www.techradar.com/reviews/cameras-and-camcorders/cameras/compact-cameras/nikon-coolpix-s3000-704985/review/3, https://www.photographyblog.com/reviews/nikon_coolpix_s3000_review/conclusion, https://www.manualsdir.com/manuals/431408/nikon-s3000.html?page=55, https://www.abt.com/Nikon-COOLPIX-S3000-Plum-12-Megapixel-Digital-Camera-26211/p/44898.html

### exilim — Casio Exilim Zoom EX-Z750 (사진은 같은 계열 EX-Z75) (2005)

- 센서: CCD 1/1.8", 7.2MP · 몸체: slim
- 특징: 색이 아주 쨍하고 진하게 나오는 카시오 디카예요. 리뷰에서도 "요란할 만큼 밝은 색"이라고 할 정도로 채도와 대비가 세고, 피부는 살짝 따뜻하게 나와요.
- 어울리는 장면: 꽃, 간판, 놀이공원, 원색 옷 / 팁: 색이 많은 곳에서 찍을수록 엑실림다운 쨍함이 나와요.
- 필름: A 엑실림 비비드 (진한 원색 · 센 대비 · 따뜻한 피부) / B 레트로 (낮은 대비 + 세피아 (BEST SHOT "Retro"))
- 사진: [File:CASIO_EXILIM_EX-Z75.jpg](https://commons.wikimedia.org/wiki/File:CASIO_EXILIM_EX-Z75.jpg) — CC BY-SA 4.0, Varzio (12000×9000) · 확인됨
- 출처: https://www.dpreview.com/reviews/casioz750, https://old.imaging-resource.com/PRODS/Z750/Z750A.HTM, https://kenrockwell.com/casio/exz750p4lens.htm, https://www.esquirekorea.co.kr/article/1864410

### samsung — Samsung VLUU L730 (Digimax L730) (2007)

- 센서: CCD 1/2.5", 7.2MP · 몸체: slim
- 특징: 한국 사람이라면 한 번쯤 써 본 삼성 블루 디카예요. 선명하게 또렷하고 색은 담백한 편이에요. 어두운 곳에선 노이즈가 좀 끼어요.
- 어울리는 장면: 교복 시절 같은 일상, 교실·학원, 친구들 단체 사진 / 팁: 밝은 낮에 찍으면 또렷하고, 실내에선 노이즈가 그 시절 느낌을 더해 줘요.
- 필름: A 담백한 또렷함 (깨끗한 흰색 · 담백한 색 · 또렷한 윤곽) / B 블루 (푸른 톤으로 물든 사진 (카메라 Colour 효과 "Blue"))
- 사진: [File:Samsung_L730.JPG](https://commons.wikimedia.org/wiki/File:Samsung_L730.JPG) — CC BY-SA 3.0, Bourgeois.A (800×678) · 미확인: file page 200; original URL not re-checked (Wikimedia rate limit)
- 출처: https://old.imaging-resource.com/PRODS/L730/L730A.HTM, https://alatest.com/reviews/digital-camera-reviews/samsung-l730/po3-1000423968,147, https://www.manualsdir.com/manuals/420635/samsung-l730-l830.html?page=36, https://fruitsfamily.com/product/4nk4p/%EC%82%BC%EC%84%B1-samsung-vluu-l830-%EB%A0%88%EB%93%9C

### grd — Ricoh GR Digital IV (2011)

- 센서: CCD 1/1.7", 10MP (28mm F1.9 단렌즈) · 몸체: compact
- 특징: 거리 사진가들이 주머니에 넣고 다니던 스냅 카메라예요. "포지티브 필름" 모드는 색이 진하고 살짝 포스터처럼 나오고, 고대비 흑백은 입자가 거칠고 강렬해요.
- 어울리는 장면: 거리 스냅, 골목, 그림자 진 건물 / 팁: 한 걸음 다가가서 그림자를 크게 넣어 찍어 보세요.
- 필름: A 포지티브 필름 (진한 슬라이드 필름 · 살짝 포스터 같은 색) / B 하이 콘트라스트 흑백 (거친 입자 · 깊은 검정 · 강한 비네팅)
- 사진: [File:Ricoh_GR_Digital_IV,_-1_Sep._2012_a.jpg](https://commons.wikimedia.org/wiki/File:Ricoh_GR_Digital_IV,_-1_Sep._2012_a.jpg) — CC BY-SA 2.0, Toshiyuki IMAI from Kyoto, Japan (3200×1960) · 확인됨
- 출처: https://www.ricoh-imaging.co.jp/english/r_dc/support/faq/bp/grd4/gr04404.html, https://cdn.shutterbug.com/node/421064, https://www.dpreview.com/reviews/ricohgrdiv, https://www.ricoh-imaging.co.jp/english/products/gr-digital4/features3.html

### g10 — Canon PowerShot G10 (2008)

- 센서: CCD 1/1.7", 14.7MP · 몸체: compact
- 특징: 묵직한 다이얼이 달린 캐논의 고급 똑딱이예요. 기본 색은 정확하고 차분한 편이고, "포지티브 필름" 모드로 바꾸면 파랑·초록·빨강이 필름처럼 진해져요.
- 어울리는 장면: 여행 풍경, 하늘과 바다, 꽃밭 / 팁: 맑은 날 하늘을 넉넉히 넣으면 포지티브 필름의 파랑이 예뻐요.
- 필름: A 마이 컬러 끔 (정확하고 차분한 색 · 깨끗한 화질) / B 포지티브 필름 (파랑·초록·빨강을 필름처럼 진하게 (My Colors "Positive Film"))
- 사진: [File:Canon_G10_IMG_2195.jpg](https://commons.wikimedia.org/wiki/File:Canon_G10_IMG_2195.jpg) — CC BY-SA 2.0 fr, Rama (2629×2629) · 미확인: file page 200; original URL not re-checked (Wikimedia rate limit)
- 출처: https://www.manualsdir.com/manuals/600925/canon-g10.html?page=148, https://www.techradar.com/reviews/cameras-and-camcorders/cameras/compact-cameras/canon-powershot-g10-486695/review, https://www.photographyblog.com/pages/reviews/reviews_canon_powershot_g10_2.php, https://digitaltrends.com/digital-camera-reviews/canon-powershot-g10-review

### x100v — Fujifilm X100V (2020)

- 센서: X-Trans CMOS 4, APS-C, 26.1MP · 몸체: rangefinder
- 특징: 요즘 가장 인기 있는 "필름 감성" 디지털 카메라예요. 클래식 네거티브는 슈페리아 필름처럼 단단한 대비에 그림자는 청록, 밝은 곳은 자줏빛으로 갈라지고, 클래식 크롬은 채도를 눌러 잡지 사진처럼 차분해요.
- 어울리는 장면: 카페, 골목, 여행 일상, 노을 / 팁: 클래식 네거티브는 노출을 살짝 밝게 찍을 때 제일 예뻐요.
- 필름: A 클래식 네거티브 (단단한 대비 · 청록 그림자 · 자줏빛 하이라이트) / B 클래식 크롬 (눌린 채도 · 차가운 그림자 · 자주색 억제)
- 사진: [File:Fujifilm_X100V_9_feb_2020a.jpg](https://commons.wikimedia.org/wiki/File:Fujifilm_X100V_9_feb_2020a.jpg) — CC BY-SA 4.0, 昼落ち (3600×2500) · 미확인: file page 200; original URL not re-checked (Wikimedia rate limit)
- 출처: https://www.fujifilm-x.com/products/film-simulation/classic-chrome/, https://www.fujifilm-x.com/fi-fi/products/film-simulation/classic-neg/, https://fujifilm-x.com/global/stories/x-pro3-stories-2-learning-from-film/, https://fujixweekly.com/tag/fujifilm-x100v-classic-negative/

### m9 — Leica M9 (2009)

- 센서: Kodak KAF-18500 CCD, 35mm 풀프레임, 18MP · 몸체: rangefinder
- 특징: 코닥 CCD를 단 마지막 세대 라이카예요. 코다크롬 슬라이드를 목표로 만들었다는 이야기가 있을 만큼 빨강은 짙고 살짝 자줏빛, 파랑은 진하고 깊게 나와요. 선이 또렷하면서도 필름처럼 묵직한 맛이 있어요.
- 어울리는 장면: 골목의 빨간 간판, 파란 하늘, 인물 스냅 / 팁: 빨강이나 파랑이 들어간 장면에서 M9 특유의 짙은 색이 살아나요.
- 필름: A M9 CCD 컬러 (짙은 자줏빛 빨강 · 깊은 파랑 · 묵직한 대비) / B 블랙 앤 화이트 (고운 입자의 단단한 흑백 (Color Saturation → B&W))
- 사진: [File:Leica_M9_Front.jpg](https://commons.wikimedia.org/wiki/File:Leica_M9_Front.jpg) — CC BY 2.0, Julien Min GONG (3872×2592) · 미확인: not checked (Wikimedia rate limit); found via Commons API
- 출처: https://www.l-camera-forum.com/topic/291126-m9-colors, https://www.fredmiranda.com/forum/topic/1923894/0, https://www.ephotozine.com/article/leica-m9-12837, https://www.dpreview.com/reviews/leicam9, https://www.l-camera-forum.com/topic/377900-setting-m-9-for-black-and-white

### d200 — Nikon D200 (2005)

- 센서: CCD DX (23.6×15.8mm), 10.2MP · 몸체: dslr
- 특징: "CCD 색감의 왕"이라고 불리는 니콘 DSLR이에요. 색이 짙고 덩어리감 있게 나와서 요즘 카메라로는 이 맛을 내기 어렵다는 평이 많아요. "모어 비비드"로 두면 색이 한층 더 튀어요.
- 어울리는 장면: 풍경, 가을 단풍, 자동차·간판 같은 원색 / 팁: 햇빛이 비스듬한 오후에 찍으면 짙은 CCD 색이 잘 살아요.
- 필름: A 노멀 (짙고 덩어리감 있는 CCD 색 · 단단한 그림자) / B 모어 비비드 (채도와 대비를 한껏 올린 색 (Optimize Image "More vivid"))
- 사진: [File:Nikon_D200_body_front.jpg](https://commons.wikimedia.org/wiki/File:Nikon_D200_body_front.jpg) — CC BY 2.5, Jastrow (2550×1917) · 미확인: not checked (Wikimedia rate limit); found via Commons API
- 출처: https://www.dpreview.com/reviews/nikond200/12, https://photonstophotos.net/D200Info/D200_Optimize_Image_Settings.htm, https://steven-robinson-534y.squarespace.com/blog/2024/11/5/using-the-nikon-d200-ccd-colour-king-with-modern-cameras, https://petapixel.com/2024/12/02/nearly-20-years-later-the-nikon-d200s-10mp-ccd-sensor-still-shines, https://www.dpreview.com/forums/posts/71346465/

### eos5d2 — Canon EOS 5D Mark II (2008)

- 센서: CMOS 35mm 풀프레임, 21.1MP · 몸체: dslr
- 특징: 웨딩·인물 사진가들이 오래 쓴 "오두막"이에요. 캐논 색답게 피부가 따뜻하고 발그레하게 나오는 걸로 유명해요. "포트레이트" 스타일은 피부를 붉은 쪽으로 밝게, "페이스풀"은 눈으로 본 색 그대로 담백하게 담아요.
- 어울리는 장면: 인물, 웨딩, 실내 자연광 / 팁: 창가 자연광에서 인물을 찍으면 캐논 피부색이 제일 예뻐요.
- 필름: A 포트레이트 (따뜻하고 발그레한 피부 · 부드러운 선명도) / B 페이스풀 (눈으로 본 그대로 · 담백한 대비 · 샤픈 없음)
- 사진: [File:Canon_EOS_5D_Mark_II_with_50mm_1.4_edit1.jpg](https://commons.wikimedia.org/wiki/File:Canon_EOS_5D_Mark_II_with_50mm_1.4_edit1.jpg) — CC BY-SA 3.0, Charles Lanteigne; edited by jjron (increased canvas size) (3340×2907) · 미확인: not checked (Wikimedia rate limit); found via Commons API
- 출처: https://www.dpreview.com/reviews/canoneos5dmarkii, https://global.canon/en/imaging/picturestyle/style/portrait.html, https://global.canon/en/imaging/picturestyle/style/faithful.html, https://www.canon.co.uk/pro/infobank/picture-style/

### e500 — Olympus E-500 (EVOLT) (2005)

- 센서: Kodak 풀프레임 전송 CCD, 포서드(17.3×13mm), 8MP · 몸체: dslr
- 특징: 코닥 CCD를 쓴 올림푸스 DSLR이에요. 기본값부터 "비비드"라서 색이 밝고 진하게 나오고, 정확한 색보다는 보기 좋은 색 쪽이에요. "뮤티드"로 바꾸면 납작하고 차분한 톤이 돼요.
- 어울리는 장면: 꽃, 하늘, 여행 풍경 / 팁: 파란 하늘이 있는 날 찍으면 코닥 CCD의 맑은 파랑이 살아요.
- 필름: A 비비드 (밝고 진한 색 · 맑은 파랑 · 보기 좋은 색) / B 뮤티드 (납작한 톤 · 눌린 채도 (Picture Mode "Muted"))
- 사진: [File:E-500_Body.jpg](https://commons.wikimedia.org/wiki/File:E-500_Body.jpg) — CC BY 2.0, Michael Gatchell from Upplands Väsby, Sweden (3136×2352) · 미확인: not checked (Wikimedia rate limit); found via Commons API
- 출처: https://www.dpreview.com/reviews/olympuse500, https://www.reviewed.com/cameras/content/olympus-evolt-e-500-digital-camera-review, https://www.manualsdir.com/manuals/483053/olympus-e-500.html?page=93, https://old.imaging-resource.com/PRODS/EV500/EV500A11.HTM

### s5pro — Fujifilm FinePix S5 Pro (2006)

- 센서: Super CCD SR Pro, APS-C, 12MP (S+R 화소 각 6.17M) · 몸체: dslr
- 특징: 니콘 D200 몸체에 후지 센서를 넣은 카메라예요. 밝은 곳이 잘 안 날아가고 아주 부드럽게 넘어가서, 피부색이 풍부하고 고운 걸로 유명해요. F1은 네거티브 필름처럼 부드럽고, F2는 슬라이드 필름처럼 진하고 쨍해요.
- 어울리는 장면: 인물, 웨딩, 역광 사진 / 팁: 역광이나 하늘이 밝은 장면에서도 겁내지 말고 찍어 보세요. 밝은 곳이 부드럽게 남아요.
- 필름: A F1 네거티브 (고운 피부 · 부드럽게 눌린 밝은 곳 · 넓은 계조) / B F2 슬라이드 (높은 대비 · 높은 채도 (슬라이드 필름))
- 사진: [File:Fujifilm_FinePix_S5_Pro.jpg](https://commons.wikimedia.org/wiki/File:Fujifilm_FinePix_S5_Pro.jpg) — CC BY-SA 2.0, Arne List (3514×2343) · 미확인: not checked (Wikimedia rate limit); found via Commons API
- 출처: https://www.dpreview.com/reviews/fujifilms5pro/4, https://www.techradar.com/reviews/cameras-and-camcorders/cameras/digital-slrs-hybrids/fujifilm-finepix-s5-pro-71038/review, https://en.wikipedia.org/wiki/Fujifilm_FinePix_S5_Pro

### k10d — Pentax K10D (2006)

- 센서: CCD APS-C (23.5×15.7mm), 10.2MP · 몸체: dslr
- 특징: 튼튼한 방진방적 몸체의 펜탁스 CCD DSLR이에요. 빨강과 초록이 살짝 과하게 진하고, 노랑은 초록 쪽으로, 빨강은 주황 쪽으로 기우는 개성이 있어요. "브라이트"는 진하고 또렷하게, "내추럴"은 차분하게 나와요.
- 어울리는 장면: 숲, 들판, 가을 산, 자연 풍경 / 팁: 초록이 많은 곳에서 브라이트로 찍으면 펜탁스 초록이 확 살아요.
- 필름: A 브라이트 (진한 초록 · 주황빛 빨강 · 또렷한 대비) / B 내추럴 (차분한 채도 · 부드러운 대비 (기본값))
- 사진: [File:Pentax_K10D_Vit_bakgrund.jpg](https://commons.wikimedia.org/wiki/File:Pentax_K10D_Vit_bakgrund.jpg) — CC BY-SA 3.0, Henrik Jönsson (1600×1200) · 미확인: not checked (Wikimedia rate limit); found via Commons API
- 출처: https://imaging-resource.com/PRODS/K10D/K10DA5.HTM, https://www.dpreview.com/reviews/pentaxk10d/9, https://www.cameralabs.com/PentaxK10D/5, https://www.reviewed.com/cameras/content/pentax-k10d-digital-camera-review-16595
