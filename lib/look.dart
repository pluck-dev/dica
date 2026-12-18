import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:image/image.dart' as img;

import 'beauty.dart';
import 'facefx.dart';

/// 필름 하나 = 색(색온도·채널 섞기·톤 곡선·갈라 물들이기) + 질감(화소·번짐·선명도·색수차·입자·JPEG 뭉개짐·빛샘).
/// 기종별 공식 설정값은 공개된 게 없어서, 리뷰·기사에 나온 경향을 눈에 띄게 과장해 옮겼다.
class Film {
  final String id;
  final String code; // FILM A
  final String name;
  final String mood;
  // 색
  final List<double> gain; // 화이트밸런스 r,g,b 배율
  final double exposure; // 밝기 배율
  final double contrast; // S자 곡선 세기(1 = 그대로)
  final double saturation;
  final List<double> mix; // 3x3 채널 섞기(행 우선)
  final List<double> shadow; // 어두운 곳에 더할 rgb (0~1)
  final List<double> highlight; // 밝은 곳에 더할 rgb
  final double fade; // 검정 들어 올리기 0~0.25
  final double roll; // 밝은 곳 부드럽게 누르기 0~1
  final double clip; // 밝은 곳 날리기(CCD) 0~0.3
  final bool mono;
  // 질감
  final int res; // 처리·저장 가로 화소
  final double sharpen;
  final double bloom; // 밝은 곳 번짐
  final double halation; // 붉은 번짐
  final double chroma; // 가장자리 색수차(1000px 기준 px)
  final double grain; // 입자 세기
  final double grainSize; // 입자 크기
  final double vignette;
  final int jpeg; // 옛 JPEG처럼 뭉개기(100 = 안 함)
  final double leak; // 빛샘
  final double soft; // 렌즈 흐림
  // 촬영
  final double ev; // 찍을 때 노출 보정(EV)
  const Film({
    required this.id,
    required this.code,
    required this.name,
    required this.mood,
    this.gain = const [1, 1, 1],
    this.exposure = 1,
    this.contrast = 1,
    this.saturation = 1,
    this.mix = const [1, 0, 0, 0, 1, 0, 0, 0, 1],
    this.shadow = const [0, 0, 0],
    this.highlight = const [0, 0, 0],
    this.fade = 0,
    this.roll = 0,
    this.clip = 0,
    this.mono = false,
    this.res = 1440,
    this.sharpen = 0,
    this.bloom = 0,
    this.halation = 0,
    this.chroma = 0,
    this.grain = 0.03,
    this.grainSize = 1,
    this.vignette = 0.2,
    this.jpeg = 100,
    this.leak = 0,
    this.soft = 0,
    this.ev = 0,
  });

  /// 화면 미리보기용 5x4 색 행렬. 실제 현상 색(_color)을 최소제곱으로 맞춘 근사.
  List<double> get previewMatrix => _matrixCache[id] ??= _fitMatrix(this);

  /// 카드에 보일 색 견본 (피부·하늘·풀·그림자·밝은 곳).
  List<Color> get swatch {
    Color at(double r, double g, double b) {
      final o = Float64List(3);
      _color(r, g, b, this, false, o);
      return Color.fromARGB(255, (o[0] * 255).round(), (o[1] * 255).round(), (o[2] * 255).round());
    }

    return [at(0.12, 0.12, 0.14), at(0.85, 0.62, 0.5), at(0.45, 0.62, 0.85), at(0.35, 0.55, 0.25), at(0.92, 0.92, 0.9)];
  }
}

final _matrixCache = <String, List<double>>{};

enum Body { compact, slim, bridge, dslr, rangefinder }

class Camera {
  final String id;
  final String code; // > CW 07 <
  final String model; // 참고한 기종 계열
  final String tagEn;
  final String desc; // 한 줄
  final String story; // 자세한 설명
  final String best; // 어울리는 장면
  final String tip; // 찍는 요령
  final Color color;
  final Body body;
  final List<Film> films;

  /// 실제 제품 사진(배경 지운 PNG, assets/cams/{id}.webp)과 출처(저작자·라이선스).
  final bool photo;
  final String credit;

  /// 나온 해·센서(예: 2009 · 21MP 풀프레임 CMOS).
  final String spec;
  bool get big => body == Body.dslr || body == Body.rangefinder;
  const Camera({
    required this.id,
    required this.code,
    required this.model,
    required this.tagEn,
    required this.desc,
    required this.story,
    required this.best,
    required this.tip,
    required this.color,
    required this.body,
    required this.films,
    this.photo = false,
    this.credit = '',
    this.spec = '',
  });
}

const cameras = <Camera>[
  Camera(
    id: 'sony',
    code: 'CW 07',
    model: 'SONY CYBER-SHOT W 계열',
    tagEn: 'WARM SKIN\nCCD ORIGINAL',
    desc: 'CCD 디카의 대표. 주황빛 피부, 초록 그림자',
    story:
        '2000년대 후반 CCD 센서 똑딱이 느낌이에요. 피부는 주황빛으로 따뜻하고, 어두운 곳엔 초록 기운이 돌아요. '
        '밝은 곳은 쉽게 하얗게 날아가고, 화소가 낮아 살짝 거칠어요. 요즘 "CCD 감성"이라고 부르는 바로 그 색이에요.',
    best: '밤거리 플래시 셀카, 실내 조명, 친구 사진',
    tip: '플래시를 켜고 가까이서 찍으면 제일 그 시절 같아요.',
    color: Color(0xFFCDD0D5),
    body: Body.slim,
    photo: true,
    credit: 'Pierre Bauduin · CC BY-SA 3.0 · Wikimedia Commons',
    spec: '사진 Sony Cyber-shot DSC-W170 · 2008 · CCD 1/2.3", 10.1MP',
    films: [
      Film(
        id: 'sony_w',
        code: 'A',
        name: 'CCD 오리지널',
        mood: '주황빛 피부 · 초록 그림자 · 밝은 곳 날림',
        gain: [1.10, 1.02, 0.86],
        exposure: 1.08,
        contrast: 1.25,
        saturation: 1.18,
        mix: [1.05, -0.02, -0.03, -0.04, 1.06, -0.02, -0.02, 0.04, 0.98],
        shadow: [-0.02, 0.05, 0.0],
        highlight: [0.05, 0.02, -0.05],
        clip: 0.18,
        res: 1280,
        sharpen: 0.5,
        bloom: 0.18,
        chroma: 0.8,
        grain: 0.04,
        vignette: 0.25,
        jpeg: 78,
        ev: 0.3,
      ),
      Film(
        id: 'sony_blue',
        code: 'B',
        name: '블루 아워',
        mood: '해 질 녘처럼 차갑고 푸르게',
        gain: [0.86, 0.98, 1.16],
        exposure: 1.02,
        contrast: 1.2,
        saturation: 1.1,
        shadow: [-0.03, 0.0, 0.08],
        highlight: [-0.02, 0.03, 0.06],
        clip: 0.12,
        res: 1280,
        sharpen: 0.5,
        bloom: 0.15,
        chroma: 0.8,
        grain: 0.045,
        vignette: 0.3,
        jpeg: 78,
      ),
    ],
  ),
  Camera(
    id: 'canon',
    code: 'IX 750',
    model: 'CANON IXUS 계열',
    tagEn: 'CLEAR SKIN\nSOFT PINK',
    desc: '맑고 뽀얀 피부. 밝고 부드러운 분홍빛',
    story:
        '얇은 금속 몸체 똑딱이 느낌이에요. 피부가 하얗고 맑게, 볼은 살짝 분홍빛으로 나와요. '
        '대비가 약하고 밝은 곳이 뽀얗게 번져서 인물이 예쁘게 나오는 쪽이에요.',
    best: '인물, 데이트 사진, 카페 창가',
    tip: '역광이나 창가에서 찍으면 뽀얀 번짐이 잘 살아요.',
    color: Color(0xFFE6E2DA),
    body: Body.compact,
    photo: true,
    credit: 'Raimond Spekking · CC BY-SA 4.0 · Wikimedia Commons',
    spec: '사진 Canon Digital IXUS 70 · 2007 · CCD 1/2.5", 7.1MP',
    films: [
      Film(
        id: 'canon_ixus',
        code: 'A',
        name: '맑은 피부',
        mood: '하얗고 맑은 피부 · 뽀얀 번짐',
        gain: [1.04, 1.0, 1.0],
        exposure: 1.22,
        contrast: 0.9,
        saturation: 1.04,
        mix: [1.04, 0.0, -0.04, -0.02, 1.02, 0.0, 0.0, -0.02, 1.02],
        shadow: [0.04, 0.0, 0.05],
        highlight: [0.04, 0.01, 0.02],
        fade: 0.04,
        roll: 0.5,
        res: 1360,
        bloom: 0.38,
        grain: 0.02,
        vignette: 0.12,
        jpeg: 85,
        soft: 0.6,
        ev: 0.5,
      ),
      Film(
        id: 'canon_pink',
        code: 'B',
        name: '핑크 무드',
        mood: '전체가 분홍빛, 사랑스럽게',
        gain: [1.1, 0.96, 1.02],
        exposure: 1.12,
        contrast: 0.88,
        saturation: 0.95,
        shadow: [0.08, 0.0, 0.07],
        highlight: [0.07, 0.0, 0.03],
        fade: 0.08,
        roll: 0.5,
        res: 1360,
        bloom: 0.45,
        halation: 0.1,
        grain: 0.025,
        vignette: 0.15,
        jpeg: 85,
        soft: 0.8,
        ev: 0.5,
      ),
    ],
  ),
  Camera(
    id: 'kodak',
    code: 'KC 713',
    model: 'KODAK EASYSHARE C 계열',
    tagEn: 'GLOW\nGOLDEN BLOOM',
    desc: '노랗고 따뜻한 금빛. 거칠고 빛바랜 질감',
    story:
        '저렴한 보급형 디카 느낌이에요. 전체가 노랗고 따뜻하게 물들고, 검정이 회색으로 떠서 빛바랜 사진 같아요. '
        '화소가 낮고 JPEG가 뭉개져서 거칠고, 가장자리에 색이 번져요. 그 "싼 맛"이 매력이에요.',
    best: '여행, 낮 산책, 노을, 바다',
    tip: '해가 있는 낮이나 노을 때 찍으면 금빛이 확 살아요.',
    color: Color(0xFF38383B),
    body: Body.compact,
    photo: true,
    credit: 'Giligone · CC BY-SA 3.0 · Wikimedia Commons',
    spec: '사진 Kodak EasyShare C360 · 2005 · CCD 1/2.5", 5MP',
    films: [
      Film(
        id: 'kodak_c',
        code: 'A',
        name: '골드',
        mood: '노을빛 금색 · 거친 입자',
        gain: [1.2, 1.06, 0.72],
        exposure: 1.12,
        contrast: 1.08,
        saturation: 1.1,
        mix: [1.04, 0.02, -0.06, 0.02, 1.0, -0.02, -0.04, 0.04, 0.98],
        shadow: [0.04, 0.02, -0.04],
        highlight: [0.08, 0.04, -0.07],
        fade: 0.08,
        roll: 0.3,
        res: 960,
        bloom: 0.25,
        chroma: 2.0,
        grain: 0.08,
        grainSize: 1.8,
        vignette: 0.4,
        jpeg: 55,
        soft: 0.5,
        ev: 0.3,
      ),
      Film(
        id: 'kodak_fade',
        code: 'B',
        name: '바랜 여름',
        mood: '빛샘 들어간 오래된 앨범',
        gain: [1.12, 1.04, 0.84],
        exposure: 1.12,
        contrast: 0.92,
        saturation: 0.78,
        shadow: [0.04, 0.05, 0.0],
        highlight: [0.05, 0.03, -0.05],
        fade: 0.18,
        roll: 0.4,
        res: 900,
        bloom: 0.3,
        halation: 0.15,
        chroma: 2.2,
        grain: 0.09,
        grainSize: 2.0,
        vignette: 0.45,
        jpeg: 50,
        leak: 0.55,
        soft: 0.7,
      ),
    ],
  ),
  Camera(
    id: 'lumix',
    code: 'FX 33',
    model: 'PANASONIC LUMIX FX 계열',
    tagEn: 'DEEP CONTRAST\nBOLD LIGHT',
    desc: '또렷한 윤곽과 진한 명암. 빨강이 강해요',
    story:
        '라이카 이름이 붙은 렌즈를 단 얇은 디카 느낌이에요. 윤곽이 또렷하고, 검정은 깊고, 빨강·파랑이 진하게 나와요. '
        '다른 카메라보다 깨끗하고 쨍한 쪽이에요.',
    best: '거리 풍경, 건물, 음식, 낮 사진',
    tip: '빛이 강한 낮에 그림자까지 넣어서 찍으면 멋있어요.',
    color: Color(0xFFB9BDC3),
    body: Body.slim,
    photo: true,
    credit: 'Anssi Koskinen from Turku, Finland · CC BY 2.0 · Wikimedia Commons',
    spec: '사진 Panasonic Lumix DMC-FX33 · 2007 · CCD 1/2.5", 8.1MP',
    films: [
      Film(
        id: 'lumix_fx',
        code: 'A',
        name: '쨍한 선명',
        mood: '진한 색 · 깊은 검정 · 또렷함',
        gain: [1.02, 1.0, 0.98],
        exposure: 0.98,
        contrast: 1.4,
        saturation: 1.38,
        mix: [1.12, -0.06, -0.06, -0.04, 1.06, -0.02, -0.02, -0.04, 1.06],
        shadow: [0.0, 0.0, 0.02],
        highlight: [0.01, 0.01, 0.0],
        res: 1600,
        sharpen: 1.0,
        grain: 0.02,
        vignette: 0.22,
        jpeg: 90,
        ev: -0.3,
      ),
      Film(
        id: 'lumix_deep',
        code: 'B',
        name: '시네마',
        mood: '청록 그림자 · 주황 빛 (영화처럼)',
        gain: [1.02, 1.0, 1.0],
        exposure: 0.98,
        contrast: 1.3,
        saturation: 1.1,
        shadow: [-0.04, 0.03, 0.07],
        highlight: [0.07, 0.03, -0.05],
        res: 1600,
        sharpen: 0.8,
        grain: 0.03,
        vignette: 0.3,
        jpeg: 90,
        ev: -0.3,
      ),
    ],
  ),
  Camera(
    id: 'fuji',
    code: 'FP HC',
    model: 'FUJIFILM FINEPIX 계열',
    tagEn: 'NATURAL\nCLEAR GREEN',
    desc: '청록빛 초록과 맑은 하늘. 차분한 필름색',
    story:
        '필름 회사의 디카답게 초록과 하늘색이 맑고 진해요. 그림자는 청록빛, 밝은 곳은 살짝 자줏빛이 돌아서 '
        '전체가 차분하고 시원해요.',
    best: '공원, 숲, 하늘, 바닷가',
    tip: '나무나 하늘이 같이 나오게 찍으면 색이 제일 예뻐요.',
    color: Color(0xFF2C2C2F),
    body: Body.bridge,
    photo: true,
    credit: 'Kirk · CC BY-SA 3.0 · Wikimedia Commons',
    spec: '사진 Fujifilm FinePix S6500fd · 2006 · SuperCCD HR 1/1.7", 6.3MP',
    films: [
      Film(
        id: 'fuji_finepix',
        code: 'A',
        name: '내추럴 그린',
        mood: '청록 그림자 · 맑은 하늘 · 진한 초록',
        gain: [0.96, 1.03, 1.02],
        exposure: 1.04,
        contrast: 1.12,
        saturation: 1.2,
        mix: [0.98, 0.04, -0.02, -0.06, 1.12, -0.06, -0.02, 0.06, 0.96],
        shadow: [-0.03, 0.04, 0.05],
        highlight: [0.03, 0.0, 0.03],
        res: 1200,
        sharpen: 0.3,
        bloom: 0.1,
        chroma: 0.8,
        grain: 0.04,
        vignette: 0.22,
        jpeg: 72,
      ),
      Film(
        id: 'fuji_chrome',
        code: 'B',
        name: 'F-크롬',
        mood: '채도는 낮게, 그림자는 단단하게',
        gain: [1.0, 1.0, 0.98],
        exposure: 1.0,
        contrast: 1.28,
        saturation: 0.62,
        shadow: [-0.02, 0.02, 0.04],
        highlight: [0.04, 0.03, 0.0],
        roll: 0.3,
        res: 1200,
        sharpen: 0.4,
        grain: 0.05,
        grainSize: 1.3,
        vignette: 0.28,
        jpeg: 72,
      ),
    ],
  ),
  Camera(
    id: 'olympus',
    code: 'AMB 99',
    model: 'OLYMPUS CAMEDIA 계열',
    tagEn: 'AMBIENT\nRAW DEPTH',
    desc: '차분하게 눌린 색과 붉은 번짐. 모노톤도',
    story:
        '두툼한 옛 디카 느낌이에요. 진한 색을 눌러 차분하게 만들고, 그림자는 청록, 밝은 곳은 따뜻하게 갈라져요. '
        '화소가 낮고 렌즈가 부드러워 필름 사진처럼 붉게 번지고 입자가 굵어요.',
    best: '분위기 있는 실내, 흐린 날, 밤 조명',
    tip: '조명이 어두운 곳에서 찍으면 번짐과 입자가 멋스러워요.',
    color: Color(0xFF8E8A84),
    body: Body.compact,
    photo: true,
    credit: 'AlepouTheFox · CC BY-SA 3.0 · Wikimedia Commons',
    spec: '사진 Olympus Camedia C-350 Zoom · 2004 · CCD 1/2.5", 3.2MP',
    films: [
      Film(
        id: 'olympus',
        code: 'A',
        name: '앰비언트',
        mood: '눌린 색 · 붉은 번짐 · 굵은 입자',
        gain: [1.04, 1.0, 0.96],
        exposure: 1.0,
        contrast: 1.08,
        saturation: 0.78,
        shadow: [-0.03, 0.03, 0.05],
        highlight: [0.07, 0.03, -0.03],
        fade: 0.12,
        roll: 0.5,
        res: 860,
        bloom: 0.2,
        halation: 0.35,
        chroma: 1.4,
        grain: 0.1,
        grainSize: 2.2,
        vignette: 0.38,
        jpeg: 62,
        soft: 1.0,
      ),
      Film(
        id: 'olympus_mono',
        code: 'B',
        name: '모노',
        mood: '깊은 흑백 · 굵은 입자',
        exposure: 1.04,
        contrast: 1.45,
        mono: true,
        fade: 0.05,
        res: 860,
        bloom: 0.15,
        grain: 0.12,
        grainSize: 2.2,
        vignette: 0.45,
        jpeg: 62,
        soft: 0.8,
      ),
    ],
  ),
  Camera(
    id: 'coolpix',
    code: 'S3000',
    model: 'NIKON COOLPIX S3000',
    spec: '2010 · CCD 1/2.3", 12MP',
    tagEn: 'SOFT WARM\nNIKON COMPACT',
    desc: '얇고 가벼운 니콘 똑딱이예요',
    story: '얇고 가벼운 니콘 똑딱이예요. 피부가 따뜻하지만 과하지 않게 나오고, 색은 수수하고 무난한 편이에요. 풍경은 살짝 어둡게 찍히는 버릇이 있어요.',
    best: '일상 기록, 친구 사진, 여행 스냅',
    tip: '풍경을 찍을 땐 노출을 조금 올리면 그 시절 니콘 색이 살아요.',
    color: Color(0xFF2B2B2E),
    body: Body.slim,
    photo: true,
    credit: 'Io. · Public domain · Wikimedia Commons',
    films: [
      Film(
        id: 'coolpix_a',
        code: 'A',
        name: '스탠다드 컬러',
        mood: '따뜻한 피부 · 수수한 색 · 살짝 어두운 노출',
        gain: [1.06, 1.0, 0.92],
        exposure: 0.98,
        contrast: 1.12,
        saturation: 1.06,
        mix: [1.04, -0.02, -0.02, -0.02, 1.03, -0.01, -0.01, 0.0, 1.0],
        shadow: [0.0, 0.01, 0.02],
        highlight: [0.03, 0.01, -0.02],
        clip: 0.12,
        res: 1280,
        sharpen: 0.6,
        bloom: 0.12,
        chroma: 1.0,
        grain: 0.045,
        vignette: 0.22,
        jpeg: 76,
      ),
      Film(
        id: 'coolpix_b',
        code: 'B',
        name: '시아노타입',
        mood: '청사진처럼 푸른 단색 (카메라 Color options의 Cyanotype)',
        exposure: 1.02,
        contrast: 1.2,
        saturation: 0.0,
        shadow: [-0.08, 0.02, 0.1],
        highlight: [-0.04, 0.02, 0.06],
        fade: 0.04,
        res: 1280,
        sharpen: 0.5,
        chroma: 0.8,
        grain: 0.05,
        vignette: 0.28,
        jpeg: 76,
      ),
    ],
  ),
  Camera(
    id: 'exilim',
    code: 'EX-Z750',
    model: 'CASIO EXILIM ZOOM EX-Z750 (사진은 같은 계열 EX-Z75)',
    spec: '2005 · CCD 1/1.8", 7.2MP',
    tagEn: 'LOUD COLOR\nCASIO CCD',
    desc: '색이 아주 쨍하고 진하게 나오는 카시오 디카예요',
    story: '색이 아주 쨍하고 진하게 나오는 카시오 디카예요. 리뷰에서도 "요란할 만큼 밝은 색"이라고 할 정도로 채도와 대비가 세고, 피부는 살짝 따뜻하게 나와요.',
    best: '꽃, 간판, 놀이공원, 원색 옷',
    tip: '색이 많은 곳에서 찍을수록 엑실림다운 쨍함이 나와요.',
    color: Color(0xFFC9CBCE),
    body: Body.slim,
    photo: true,
    credit: 'Varzio · CC BY-SA 4.0 · Wikimedia Commons',
    films: [
      Film(
        id: 'exilim_a',
        code: 'A',
        name: '엑실림 비비드',
        mood: '진한 원색 · 센 대비 · 따뜻한 피부',
        gain: [1.06, 1.0, 0.94],
        exposure: 1.04,
        contrast: 1.35,
        saturation: 1.42,
        mix: [1.08, -0.04, -0.04, -0.03, 1.06, -0.03, -0.02, -0.02, 1.04],
        shadow: [0.0, 0.0, 0.02],
        highlight: [0.03, 0.02, -0.02],
        clip: 0.14,
        res: 1200,
        sharpen: 0.9,
        bloom: 0.1,
        chroma: 1.2,
        grain: 0.04,
        vignette: 0.2,
        jpeg: 74,
      ),
      Film(
        id: 'exilim_b',
        code: 'B',
        name: '레트로',
        mood: '낮은 대비 + 세피아 (BEST SHOT "Retro")',
        exposure: 1.06,
        contrast: 0.86,
        saturation: 0.15,
        shadow: [0.05, 0.02, -0.04],
        highlight: [0.08, 0.04, -0.06],
        fade: 0.12,
        roll: 0.4,
        res: 1200,
        sharpen: 0.4,
        bloom: 0.15,
        chroma: 1.0,
        grain: 0.06,
        grainSize: 1.4,
        vignette: 0.35,
        jpeg: 72,
      ),
    ],
  ),
  Camera(
    id: 'samsung',
    code: 'L730',
    model: 'SAMSUNG VLUU L730 (DIGIMAX L730)',
    spec: '2007 · CCD 1/2.5", 7.2MP',
    tagEn: 'CLEAN CRISP\nKOREAN DIGICAM',
    desc: '한국 사람이라면 한 번쯤 써 본 삼성 블루 디카예요',
    story: '한국 사람이라면 한 번쯤 써 본 삼성 블루 디카예요. 선명하게 또렷하고 색은 담백한 편이에요. 어두운 곳에선 노이즈가 좀 끼어요.',
    best: '교복 시절 같은 일상, 교실·학원, 친구들 단체 사진',
    tip: '밝은 낮에 찍으면 또렷하고, 실내에선 노이즈가 그 시절 느낌을 더해 줘요.',
    color: Color(0xFF3A3D44),
    body: Body.slim,
    photo: true,
    credit: 'Bourgeois.A · CC BY-SA 3.0 · Wikimedia Commons',
    films: [
      Film(
        id: 'samsung_a',
        code: 'A',
        name: '담백한 또렷함',
        mood: '깨끗한 흰색 · 담백한 색 · 또렷한 윤곽',
        gain: [0.98, 1.0, 1.04],
        exposure: 1.04,
        contrast: 1.15,
        saturation: 1.0,
        mix: [1.02, 0.0, -0.02, -0.02, 1.03, -0.01, 0.0, 0.0, 1.02],
        shadow: [-0.01, 0.0, 0.03],
        highlight: [0.0, 0.01, 0.02],
        clip: 0.1,
        res: 1200,
        sharpen: 0.8,
        bloom: 0.08,
        chroma: 1.2,
        grain: 0.055,
        vignette: 0.18,
        jpeg: 72,
      ),
      Film(
        id: 'samsung_b',
        code: 'B',
        name: '블루',
        mood: '푸른 톤으로 물든 사진 (카메라 Colour 효과 "Blue")',
        exposure: 1.04,
        contrast: 1.1,
        saturation: 0.3,
        shadow: [-0.05, 0.0, 0.1],
        highlight: [-0.03, 0.01, 0.07],
        fade: 0.05,
        res: 1200,
        sharpen: 0.6,
        chroma: 1.0,
        grain: 0.06,
        vignette: 0.25,
        jpeg: 72,
      ),
    ],
  ),
  Camera(
    id: 'grd',
    code: 'GR DIGITAL IV',
    model: 'RICOH GR DIGITAL IV',
    spec: '2011 · CCD 1/1.7", 10MP (28mm F1.9 단렌즈)',
    tagEn: 'STREET SNAP\nPOSITIVE FILM',
    desc: '거리 사진가들이 주머니에 넣고 다니던 스냅 카메라예요',
    story: '거리 사진가들이 주머니에 넣고 다니던 스냅 카메라예요. "포지티브 필름" 모드는 색이 진하고 살짝 포스터처럼 나오고, 고대비 흑백은 입자가 거칠고 강렬해요.',
    best: '거리 스냅, 골목, 그림자 진 건물',
    tip: '한 걸음 다가가서 그림자를 크게 넣어 찍어 보세요.',
    color: Color(0xFF1E1E20),
    body: Body.compact,
    photo: true,
    credit: 'Toshiyuki IMAI from Kyoto, Japan · CC BY-SA 2.0 · Wikimedia Commons',
    films: [
      Film(
        id: 'grd_a',
        code: 'A',
        name: '포지티브 필름',
        mood: '진한 슬라이드 필름 · 살짝 포스터 같은 색',
        gain: [1.04, 0.99, 0.97],
        exposure: 0.95,
        contrast: 1.32,
        saturation: 1.36,
        mix: [1.08, -0.04, -0.04, -0.04, 1.08, -0.04, -0.03, -0.03, 1.06],
        shadow: [-0.04, 0.01, 0.07],
        highlight: [0.06, 0.02, -0.04],
        res: 1440,
        sharpen: 0.8,
        bloom: 0.05,
        chroma: 0.6,
        grain: 0.035,
        vignette: 0.32,
        jpeg: 86,
        ev: -0.3,
      ),
      Film(
        id: 'grd_b',
        code: 'B',
        name: '하이 콘트라스트 흑백',
        mood: '거친 입자 · 깊은 검정 · 강한 비네팅',
        exposure: 1.04,
        contrast: 1.75,
        mono: true,
        res: 1440,
        sharpen: 0.7,
        grain: 0.15,
        grainSize: 1.6,
        vignette: 0.5,
        jpeg: 84,
        ev: -0.3,
      ),
    ],
  ),
  Camera(
    id: 'g10',
    code: 'G10',
    model: 'CANON POWERSHOT G10',
    spec: '2008 · CCD 1/1.7", 14.7MP',
    tagEn: 'DIAL CLASSIC\nCANON CCD',
    desc: '묵직한 다이얼이 달린 캐논의 고급 똑딱이예요',
    story: '묵직한 다이얼이 달린 캐논의 고급 똑딱이예요. 기본 색은 정확하고 차분한 편이고, "포지티브 필름" 모드로 바꾸면 파랑·초록·빨강이 필름처럼 진해져요.',
    best: '여행 풍경, 하늘과 바다, 꽃밭',
    tip: '맑은 날 하늘을 넉넉히 넣으면 포지티브 필름의 파랑이 예뻐요.',
    color: Color(0xFF242426),
    body: Body.compact,
    photo: true,
    credit: 'Rama · CC BY-SA 2.0 fr · Wikimedia Commons',
    films: [
      Film(
        id: 'g10_a',
        code: 'A',
        name: '마이 컬러 끔',
        mood: '정확하고 차분한 색 · 깨끗한 화질',
        gain: [1.02, 1.0, 0.98],
        exposure: 1.02,
        contrast: 1.05,
        saturation: 1.02,
        shadow: [0.0, 0.0, 0.01],
        highlight: [0.01, 0.01, 0.0],
        clip: 0.06,
        res: 1600,
        sharpen: 0.6,
        bloom: 0.06,
        chroma: 0.6,
        grain: 0.03,
        vignette: 0.15,
        jpeg: 86,
      ),
      Film(
        id: 'g10_b',
        code: 'B',
        name: '포지티브 필름',
        mood: '파랑·초록·빨강을 필름처럼 진하게 (My Colors "Positive Film")',
        gain: [1.0, 1.0, 1.0],
        exposure: 1.0,
        contrast: 1.16,
        saturation: 1.3,
        mix: [1.12, -0.06, -0.06, -0.05, 1.12, -0.07, -0.04, -0.06, 1.12],
        shadow: [0.0, 0.0, 0.03],
        highlight: [0.02, 0.01, -0.01],
        clip: 0.06,
        res: 1600,
        sharpen: 0.6,
        chroma: 0.6,
        grain: 0.035,
        vignette: 0.2,
        jpeg: 86,
      ),
    ],
  ),
  Camera(
    id: 'x100v',
    code: 'X100V',
    model: 'FUJIFILM X100V',
    spec: '2020 · X-Trans CMOS 4, APS-C, 26.1MP',
    tagEn: 'FILM SIMULATION\nCLASSIC NEG',
    desc: '요즘 가장 인기 있는 "필름 감성" 디지털 카메라예요',
    story: '요즘 가장 인기 있는 "필름 감성" 디지털 카메라예요. 클래식 네거티브는 슈페리아 필름처럼 단단한 대비에 그림자는 청록, 밝은 곳은 자줏빛으로 갈라지고, 클래식 크롬은 채도를 눌러 잡지 사진처럼 차분해요.',
    best: '카페, 골목, 여행 일상, 노을',
    tip: '클래식 네거티브는 노출을 살짝 밝게 찍을 때 제일 예뻐요.',
    color: Color(0xFFD4D2CC),
    body: Body.rangefinder,
    photo: true,
    credit: '昼落ち · CC BY-SA 4.0 · Wikimedia Commons',
    films: [
      Film(
        id: 'x100v_a',
        code: 'A',
        name: '클래식 네거티브',
        mood: '단단한 대비 · 청록 그림자 · 자줏빛 하이라이트',
        gain: [1.02, 1.0, 0.97],
        exposure: 1.04,
        contrast: 1.3,
        saturation: 0.85,
        mix: [1.04, -0.02, -0.02, -0.03, 1.05, -0.02, -0.02, 0.05, 0.97],
        shadow: [-0.04, 0.04, 0.04],
        highlight: [0.05, 0.0, 0.03],
        roll: 0.3,
        res: 1600,
        sharpen: 0.4,
        bloom: 0.05,
        grain: 0.035,
        grainSize: 1.2,
        vignette: 0.2,
        jpeg: 94,
        ev: 0.3,
      ),
      Film(
        id: 'x100v_b',
        code: 'B',
        name: '클래식 크롬',
        mood: '눌린 채도 · 차가운 그림자 · 자주색 억제',
        gain: [1.0, 1.0, 0.98],
        exposure: 1.0,
        contrast: 1.25,
        saturation: 0.68,
        mix: [1.0, 0.02, -0.02, -0.02, 1.02, 0.0, 0.0, 0.02, 0.98],
        shadow: [-0.02, 0.01, 0.05],
        highlight: [0.03, 0.03, 0.0],
        roll: 0.35,
        res: 1600,
        sharpen: 0.4,
        grain: 0.035,
        grainSize: 1.2,
        vignette: 0.22,
        jpeg: 94,
      ),
    ],
  ),
  Camera(
    id: 'm9',
    code: 'M9',
    model: 'LEICA M9',
    spec: '2009 · Kodak KAF-18500 CCD, 35mm 풀프레임, 18MP',
    tagEn: 'KODAK CCD\nFULL FRAME',
    desc: '코닥 CCD를 단 마지막 세대 라이카예요',
    story: '코닥 CCD를 단 마지막 세대 라이카예요. 코다크롬 슬라이드를 목표로 만들었다는 이야기가 있을 만큼 빨강은 짙고 살짝 자줏빛, 파랑은 진하고 깊게 나와요. 선이 또렷하면서도 필름처럼 묵직한 맛이 있어요.',
    best: '골목의 빨간 간판, 파란 하늘, 인물 스냅',
    tip: '빨강이나 파랑이 들어간 장면에서 M9 특유의 짙은 색이 살아나요.',
    color: Color(0xFF1F1F21),
    body: Body.rangefinder,
    photo: true,
    credit: 'Julien Min GONG · CC BY 2.0 · Wikimedia Commons',
    films: [
      Film(
        id: 'm9_a',
        code: 'A',
        name: 'M9 CCD 컬러',
        mood: '짙은 자줏빛 빨강 · 깊은 파랑 · 묵직한 대비',
        gain: [1.03, 0.99, 0.98],
        exposure: 0.98,
        contrast: 1.28,
        saturation: 1.16,
        mix: [1.08, -0.06, -0.02, -0.03, 1.04, -0.01, 0.03, -0.05, 1.1],
        shadow: [0.0, -0.01, 0.03],
        highlight: [0.03, 0.02, -0.01],
        roll: 0.2,
        res: 1600,
        sharpen: 0.7,
        chroma: 0.4,
        grain: 0.03,
        vignette: 0.3,
        jpeg: 92,
        ev: -0.3,
      ),
      Film(
        id: 'm9_b',
        code: 'B',
        name: '블랙 앤 화이트',
        mood: '고운 입자의 단단한 흑백 (Color Saturation → B&W)',
        exposure: 1.0,
        contrast: 1.35,
        mono: true,
        roll: 0.2,
        res: 1600,
        sharpen: 0.7,
        grain: 0.05,
        grainSize: 1.1,
        vignette: 0.32,
        jpeg: 92,
      ),
    ],
  ),
  Camera(
    id: 'd200',
    code: 'D200',
    model: 'NIKON D200',
    spec: '2005 · CCD DX (23.6×15.8mm), 10.2MP',
    tagEn: 'CCD KING\nDENSE COLOR',
    desc: '"CCD 색감의 왕"이라고 불리는 니콘 DSLR이에요',
    story: '"CCD 색감의 왕"이라고 불리는 니콘 DSLR이에요. 색이 짙고 덩어리감 있게 나와서 요즘 카메라로는 이 맛을 내기 어렵다는 평이 많아요. "모어 비비드"로 두면 색이 한층 더 튀어요.',
    best: '풍경, 가을 단풍, 자동차·간판 같은 원색',
    tip: '햇빛이 비스듬한 오후에 찍으면 짙은 CCD 색이 잘 살아요.',
    color: Color(0xFF202022),
    body: Body.dslr,
    photo: true,
    credit: 'Jastrow · CC BY 2.5 · Wikimedia Commons',
    films: [
      Film(
        id: 'd200_a',
        code: 'A',
        name: '노멀',
        mood: '짙고 덩어리감 있는 CCD 색 · 단단한 그림자',
        gain: [1.03, 1.01, 0.96],
        exposure: 1.0,
        contrast: 1.2,
        saturation: 1.14,
        mix: [1.06, -0.03, -0.03, -0.03, 1.06, -0.03, -0.01, -0.02, 1.03],
        shadow: [0.0, 0.01, 0.01],
        highlight: [0.02, 0.01, -0.02],
        clip: 0.08,
        res: 1600,
        sharpen: 0.6,
        grain: 0.025,
        vignette: 0.18,
        jpeg: 92,
      ),
      Film(
        id: 'd200_b',
        code: 'B',
        name: '모어 비비드',
        mood: '채도와 대비를 한껏 올린 색 (Optimize Image "More vivid")',
        gain: [1.03, 1.0, 0.96],
        exposure: 1.0,
        contrast: 1.36,
        saturation: 1.4,
        mix: [1.1, -0.05, -0.05, -0.04, 1.1, -0.06, -0.02, -0.04, 1.06],
        shadow: [0.0, 0.0, 0.02],
        highlight: [0.02, 0.01, -0.02],
        clip: 0.1,
        res: 1600,
        sharpen: 0.9,
        grain: 0.025,
        vignette: 0.2,
        jpeg: 92,
      ),
    ],
  ),
  Camera(
    id: 'eos5d2',
    code: '5D MARK II',
    model: 'CANON EOS 5D MARK II',
    spec: '2008 · CMOS 35mm 풀프레임, 21.1MP',
    tagEn: 'WARM SKIN\nFULL FRAME',
    desc: '웨딩·인물 사진가들이 오래 쓴 "오두막"이에요',
    story: '웨딩·인물 사진가들이 오래 쓴 "오두막"이에요. 캐논 색답게 피부가 따뜻하고 발그레하게 나오는 걸로 유명해요. "포트레이트" 스타일은 피부를 붉은 쪽으로 밝게, "페이스풀"은 눈으로 본 색 그대로 담백하게 담아요.',
    best: '인물, 웨딩, 실내 자연광',
    tip: '창가 자연광에서 인물을 찍으면 캐논 피부색이 제일 예뻐요.',
    color: Color(0xFF222224),
    body: Body.dslr,
    photo: true,
    credit: 'Charles Lanteigne; edited by jjron (increased canvas size) · CC BY-SA 3.0 · Wikimedia Commons',
    films: [
      Film(
        id: 'eos5d2_a',
        code: 'A',
        name: '포트레이트',
        mood: '따뜻하고 발그레한 피부 · 부드러운 선명도',
        gain: [1.06, 0.99, 0.95],
        exposure: 1.06,
        contrast: 1.05,
        saturation: 1.06,
        mix: [1.05, -0.01, -0.04, -0.01, 1.02, -0.01, 0.0, -0.01, 1.0],
        shadow: [0.02, 0.0, 0.01],
        highlight: [0.04, 0.01, 0.0],
        roll: 0.35,
        res: 1600,
        sharpen: 0.2,
        bloom: 0.06,
        grain: 0.02,
        vignette: 0.18,
        jpeg: 94,
        soft: 0.2,
      ),
      Film(
        id: 'eos5d2_b',
        code: 'B',
        name: '페이스풀',
        mood: '눈으로 본 그대로 · 담백한 대비 · 샤픈 없음',
        gain: [1.0, 1.0, 1.0],
        exposure: 1.0,
        contrast: 0.95,
        saturation: 0.95,
        roll: 0.3,
        res: 1600,
        sharpen: 0.0,
        grain: 0.02,
        vignette: 0.12,
        jpeg: 94,
      ),
    ],
  ),
  Camera(
    id: 'e500',
    code: 'E-500',
    model: 'OLYMPUS E-500 (EVOLT)',
    spec: '2005 · Kodak 풀프레임 전송 CCD, 포서드(17.3×13mm), 8MP',
    tagEn: 'KODAK CCD\nVIVID DEFAULT',
    desc: '코닥 CCD를 쓴 올림푸스 DSLR이에요',
    story: '코닥 CCD를 쓴 올림푸스 DSLR이에요. 기본값부터 "비비드"라서 색이 밝고 진하게 나오고, 정확한 색보다는 보기 좋은 색 쪽이에요. "뮤티드"로 바꾸면 납작하고 차분한 톤이 돼요.',
    best: '꽃, 하늘, 여행 풍경',
    tip: '파란 하늘이 있는 날 찍으면 코닥 CCD의 맑은 파랑이 살아요.',
    color: Color(0xFF26272A),
    body: Body.dslr,
    photo: true,
    credit: 'Michael Gatchell from Upplands Väsby, Sweden · CC BY 2.0 · Wikimedia Commons',
    films: [
      Film(
        id: 'e500_a',
        code: 'A',
        name: '비비드',
        mood: '밝고 진한 색 · 맑은 파랑 · 보기 좋은 색',
        gain: [1.0, 1.0, 1.03],
        exposure: 1.04,
        contrast: 1.18,
        saturation: 1.28,
        mix: [1.06, -0.03, -0.03, -0.04, 1.06, -0.02, -0.02, -0.03, 1.08],
        shadow: [-0.01, 0.0, 0.03],
        highlight: [0.02, 0.01, 0.0],
        clip: 0.08,
        res: 1600,
        sharpen: 0.6,
        grain: 0.035,
        vignette: 0.2,
        jpeg: 90,
      ),
      Film(
        id: 'e500_b',
        code: 'B',
        name: '뮤티드',
        mood: '납작한 톤 · 눌린 채도 (Picture Mode "Muted")',
        gain: [1.01, 1.0, 1.0],
        exposure: 1.02,
        contrast: 0.86,
        saturation: 0.82,
        shadow: [0.0, 0.01, 0.02],
        highlight: [0.02, 0.01, 0.0],
        fade: 0.05,
        roll: 0.3,
        res: 1600,
        sharpen: 0.4,
        grain: 0.035,
        vignette: 0.18,
        jpeg: 90,
      ),
    ],
  ),
  Camera(
    id: 's5pro',
    code: 'S5 PRO',
    model: 'FUJIFILM FINEPIX S5 PRO',
    spec: '2006 · Super CCD SR Pro, APS-C, 12MP (S+R 화소 각 6.17M)',
    tagEn: 'SUPER CCD\nSOFT HIGHLIGHT',
    desc: '니콘 D200 몸체에 후지 센서를 넣은 카메라예요',
    story: '니콘 D200 몸체에 후지 센서를 넣은 카메라예요. 밝은 곳이 잘 안 날아가고 아주 부드럽게 넘어가서, 피부색이 풍부하고 고운 걸로 유명해요. F1은 네거티브 필름처럼 부드럽고, F2는 슬라이드 필름처럼 진하고 쨍해요.',
    best: '인물, 웨딩, 역광 사진',
    tip: '역광이나 하늘이 밝은 장면에서도 겁내지 말고 찍어 보세요. 밝은 곳이 부드럽게 남아요.',
    color: Color(0xFF1F2022),
    body: Body.dslr,
    photo: true,
    credit: 'Arne List · CC BY-SA 2.0 · Wikimedia Commons',
    films: [
      Film(
        id: 's5pro_a',
        code: 'A',
        name: 'F1 네거티브',
        mood: '고운 피부 · 부드럽게 눌린 밝은 곳 · 넓은 계조',
        gain: [1.04, 1.0, 0.97],
        exposure: 1.04,
        contrast: 0.96,
        saturation: 1.04,
        mix: [1.03, 0.0, -0.03, -0.02, 1.03, -0.01, -0.01, 0.02, 0.99],
        shadow: [0.0, 0.02, 0.02],
        highlight: [0.03, 0.01, 0.0],
        roll: 0.75,
        res: 1600,
        sharpen: 0.4,
        bloom: 0.05,
        grain: 0.025,
        vignette: 0.15,
        jpeg: 92,
      ),
      Film(
        id: 's5pro_b',
        code: 'B',
        name: 'F2 슬라이드',
        mood: '높은 대비 · 높은 채도 (슬라이드 필름)',
        gain: [1.0, 1.0, 1.0],
        exposure: 1.0,
        contrast: 1.35,
        saturation: 1.36,
        mix: [1.06, -0.03, -0.03, -0.04, 1.1, -0.06, -0.02, -0.02, 1.06],
        shadow: [-0.01, 0.01, 0.03],
        highlight: [0.02, 0.01, 0.0],
        roll: 0.4,
        res: 1600,
        sharpen: 0.6,
        grain: 0.025,
        vignette: 0.2,
        jpeg: 92,
      ),
    ],
  ),
  Camera(
    id: 'k10d',
    code: 'K10D',
    model: 'PENTAX K10D',
    spec: '2006 · CCD APS-C (23.5×15.7mm), 10.2MP',
    tagEn: 'BOLD RED GREEN\nPENTAX CCD',
    desc: '튼튼한 방진방적 몸체의 펜탁스 CCD DSLR이에요',
    story: '튼튼한 방진방적 몸체의 펜탁스 CCD DSLR이에요. 빨강과 초록이 살짝 과하게 진하고, 노랑은 초록 쪽으로, 빨강은 주황 쪽으로 기우는 개성이 있어요. "브라이트"는 진하고 또렷하게, "내추럴"은 차분하게 나와요.',
    best: '숲, 들판, 가을 산, 자연 풍경',
    tip: '초록이 많은 곳에서 브라이트로 찍으면 펜탁스 초록이 확 살아요.',
    color: Color(0xFF232325),
    body: Body.dslr,
    photo: true,
    credit: 'Henrik Jönsson · CC BY-SA 3.0 · Wikimedia Commons',
    films: [
      Film(
        id: 'k10d_a',
        code: 'A',
        name: '브라이트',
        mood: '진한 초록 · 주황빛 빨강 · 또렷한 대비',
        gain: [1.03, 1.02, 0.94],
        exposure: 1.02,
        contrast: 1.25,
        saturation: 1.3,
        mix: [1.08, 0.02, -0.1, -0.02, 1.1, -0.08, -0.02, 0.0, 1.02],
        shadow: [-0.01, 0.02, 0.01],
        highlight: [0.03, 0.02, -0.02],
        clip: 0.06,
        res: 1600,
        sharpen: 0.8,
        grain: 0.03,
        vignette: 0.18,
        jpeg: 90,
      ),
      Film(
        id: 'k10d_b',
        code: 'B',
        name: '내추럴',
        mood: '차분한 채도 · 부드러운 대비 (기본값)',
        gain: [1.02, 1.01, 0.97],
        exposure: 1.02,
        contrast: 1.05,
        saturation: 1.04,
        mix: [1.04, 0.01, -0.05, -0.01, 1.05, -0.04, -0.01, 0.0, 1.01],
        shadow: [0.0, 0.01, 0.01],
        highlight: [0.02, 0.01, -0.01],
        res: 1600,
        sharpen: 0.5,
        grain: 0.03,
        vignette: 0.15,
        jpeg: 90,
      ),
    ],
  ),
];

Film filmById(String? id) {
  for (final c in cameras) {
    for (final f in c.films) {
      if (f.id == id) return f;
    }
  }
  return cameras.first.films.first;
}

Camera cameraOf(Film f) => cameras.firstWhere((c) => c.films.any((x) => x.id == f.id));

/// 옛 디카 날짜: '26 12 18
String stampText(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return "'${two(t.year % 100)} ${two(t.month)} ${two(t.day)}";
}

// ---------------- 색 ----------------

double _s(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

/// 톤 곡선: 대비(S자) → 밝은 곳 누르기/날리기 → 검정 들어 올리기.
double _tone(double x, Film f) {
  x = _s(x);
  if (f.contrast != 1) {
    // 가운데(0.5) 기준 S자. contrast>1이면 진하게.
    final k = f.contrast;
    final t = x - 0.5;
    x = 0.5 + t * k / (1 + (k - 1) * 2 * t.abs());
  }
  if (f.clip > 0) x = _s(x * (1 + f.clip));
  if (f.roll > 0 && x > 0.7) x = 0.7 + (x - 0.7) * (1 - f.roll * 0.45);
  if (f.fade > 0) x = f.fade + x * (1 - f.fade);
  return _s(x);
}

/// 한 픽셀(0~1)에 필름 색을 입힌다. out에 0~1로 넣는다(넘쳐서 색이 뒤집히지 않게).
void _color(double r, double g, double b, Film f, bool flash, Float64List out) {
  final e = f.exposure * (flash ? 1.08 : 1.0);
  r *= f.gain[0] * e;
  g *= f.gain[1] * e;
  b *= f.gain[2] * e;
  final m = f.mix;
  var R = m[0] * r + m[1] * g + m[2] * b;
  var G = m[3] * r + m[4] * g + m[5] * b;
  var B = m[6] * r + m[7] * g + m[8] * b;
  final l = 0.2126 * R + 0.7152 * G + 0.0722 * B;
  final sat = f.mono ? 0.0 : f.saturation;
  R = l + (R - l) * sat;
  G = l + (G - l) * sat;
  B = l + (B - l) * sat;
  R = _tone(R, f);
  G = _tone(G, f);
  B = _tone(B, f);
  if (!f.mono) {
    final lum = _s(0.2126 * R + 0.7152 * G + 0.0722 * B);
    final sh = (1 - lum) * (1 - lum), hi = lum * lum;
    R += f.shadow[0] * sh + f.highlight[0] * hi;
    G += f.shadow[1] * sh + f.highlight[1] * hi;
    B += f.shadow[2] * sh + f.highlight[2] * hi;
  }
  out[0] = _s(R);
  out[1] = _s(G);
  out[2] = _s(B);
}

/// develop 색을 5x4 행렬로 근사(최소제곱). 미리보기 화면에 씌운다.
List<double> _fitMatrix(Film f) {
  // 입력 [r,g,b,1] → 출력 c. 정규방정식 (XᵀX) w = Xᵀy 를 채널마다 푼다.
  final xtx = List.generate(4, (_) => List.filled(4, 0.0));
  final xty = List.generate(3, (_) => List.filled(4, 0.0));
  final o = Float64List(3);
  const n = 9;
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < n; j++) {
      for (var k = 0; k < n; k++) {
        final v = [i / (n - 1), j / (n - 1), k / (n - 1), 1.0];
        _color(v[0], v[1], v[2], f, false, o);
        for (var a = 0; a < 4; a++) {
          for (var b = 0; b < 4; b++) {
            xtx[a][b] += v[a] * v[b];
          }
          for (var c = 0; c < 3; c++) {
            xty[c][a] += v[a] * o[c];
          }
        }
      }
    }
  }
  List<double> solve(List<List<double>> a0, List<double> y0) {
    final a = [
      for (final r in a0) [...r],
    ];
    final y = [...y0];
    for (var c = 0; c < 4; c++) {
      var p = c;
      for (var r = c + 1; r < 4; r++) {
        if (a[r][c].abs() > a[p][c].abs()) p = r;
      }
      final t = a[c];
      a[c] = a[p];
      a[p] = t;
      final ty = y[c];
      y[c] = y[p];
      y[p] = ty;
      for (var r = 0; r < 4; r++) {
        if (r == c) continue;
        final k = a[r][c] / a[c][c];
        for (var q = c; q < 4; q++) {
          a[r][q] -= k * a[c][q];
        }
        y[r] -= k * y[c];
      }
    }
    return [for (var c = 0; c < 4; c++) y[c] / a[c][c]];
  }

  final rows = <double>[];
  for (var c = 0; c < 3; c++) {
    final w = solve(xtx, xty[c]);
    rows.addAll([w[0], w[1], w[2], 0, w[3] * 255]);
  }
  return [...rows, 0, 0, 0, 1, 0];
}

// ---------------- 현상 ----------------

class DevelopJob {
  final Uint8List bytes;
  final String filmId;
  final bool stamp;
  final bool flash;
  final DateTime time;

  /// 셀카는 화면에 보이던 대로 좌우를 뒤집는다(거울처럼).
  final bool mirror;

  /// 저장 비율 (가로/세로). 기본 3:4.
  final double aspect;

  /// 얼굴 보정(바로 세운 사진 기준, 뒤집기 전).
  final List<Warp> warps;

  /// 얼굴 필터(초록 마녀).
  final WitchJob? witch;
  const DevelopJob(this.bytes, this.filmId, this.stamp, this.flash, this.time, {this.mirror = false, this.aspect = 3 / 4, this.warps = const [], this.witch});
}

img.Image _cropAspect(img.Image im, double aspect) {
  final targetW = (im.height * aspect).round();
  if (im.width > targetW) return img.copyCrop(im, x: (im.width - targetW) ~/ 2, y: 0, width: targetW, height: im.height);
  final targetH = (im.width / aspect).round();
  if (im.height > targetH) return img.copyCrop(im, x: 0, y: (im.height - targetH) ~/ 2, width: im.width, height: targetH);
  return im;
}

/// 사진 현상: 방향 → 자르기 → 필름 화소 → 색 → 번짐·선명·색수차 → 비네팅·빛샘·플래시 → 입자 → JPEG 뭉개기 → 날짜.
Uint8List develop(DevelopJob j) {
  final f = filmById(j.filmId);
  var im = img.decodeImage(j.bytes)!;
  im = img.bakeOrientation(im);
  if (j.warps.isNotEmpty) im = applyWarps(im, j.warps);
  if (j.witch != null) im = applyWitch(im, j.witch!);
  if (j.mirror) im = img.flipHorizontal(im);
  im = _cropAspect(im, j.aspect);
  if (im.width > f.res) im = img.copyResize(im, width: f.res, interpolation: img.Interpolation.average);
  if (im.numChannels != 3 || im.bitsPerChannel != 8) im = im.convert(format: img.Format.uint8, numChannels: 3);
  final out = finishLook(im, f, flash: j.flash, seed: j.time.millisecondsSinceEpoch);
  if (j.stamp) _drawStamp(out, stampText(j.time));
  return img.encodeJpg(out, quality: 90);
}

/// 색과 질감을 입힌다(움짤 프레임에도 쓴다). im은 8비트 RGB.
img.Image finishLook(img.Image im, Film f, {bool flash = false, int seed = 1, bool light = false}) {
  final w = im.width, h = im.height;
  final src = im.getBytes(order: img.ChannelOrder.rgb);
  final px = Float32List(w * h * 3);
  final o = Float64List(3);
  // 색은 33단계 3D 표를 만들어 두고 찾아 쓴다(빠르게).
  const n = 33;
  final lut = Float32List(n * n * n * 3);
  for (var r = 0; r < n; r++) {
    for (var g = 0; g < n; g++) {
      for (var b = 0; b < n; b++) {
        _color(r / (n - 1), g / (n - 1), b / (n - 1), f, flash, o);
        final i = ((r * n + g) * n + b) * 3;
        lut[i] = o[0];
        lut[i + 1] = o[1];
        lut[i + 2] = o[2];
      }
    }
  }
  const k = (n - 1) / 255.0;
  for (var i = 0, p = 0; p < w * h; p++, i += 3) {
    // 삼선형 보간
    final fr = src[i] * k, fg = src[i + 1] * k, fb = src[i + 2] * k;
    final r0 = fr.floor().clamp(0, n - 2), g0 = fg.floor().clamp(0, n - 2), b0 = fb.floor().clamp(0, n - 2);
    final dr = fr - r0, dg = fg - g0, db = fb - b0;
    for (var c = 0; c < 3; c++) {
      double at(int r, int g, int b) => lut[((r * n + g) * n + b) * 3 + c];
      final c00 = at(r0, g0, b0) * (1 - db) + at(r0, g0, b0 + 1) * db;
      final c01 = at(r0, g0 + 1, b0) * (1 - db) + at(r0, g0 + 1, b0 + 1) * db;
      final c10 = at(r0 + 1, g0, b0) * (1 - db) + at(r0 + 1, g0, b0 + 1) * db;
      final c11 = at(r0 + 1, g0 + 1, b0) * (1 - db) + at(r0 + 1, g0 + 1, b0 + 1) * db;
      final c0 = c00 * (1 - dg) + c01 * dg, c1 = c10 * (1 - dg) + c11 * dg;
      px[i + c] = c0 * (1 - dr) + c1 * dr;
    }
  }

  // 렌즈 흐림 / 선명도
  if (f.soft > 0 || f.sharpen > 0) {
    final blur = _blur(px, w, h, math.max(1, (f.soft > 0 ? f.soft : 0.8) * w / 900).round());
    if (f.soft > 0) {
      final a = (f.soft * 0.6).clamp(0.0, 0.8);
      for (var i = 0; i < px.length; i++) {
        px[i] = px[i] * (1 - a) + blur[i] * a;
      }
    } else {
      for (var i = 0; i < px.length; i++) {
        px[i] = px[i] + (px[i] - blur[i]) * f.sharpen;
      }
    }
  }

  // 밝은 곳 번짐(bloom) · 붉은 번짐(halation)
  if (!light && (f.bloom > 0 || f.halation > 0 || flash)) {
    final glow = Float32List(px.length);
    for (var i = 0; i < px.length; i += 3) {
      final l = 0.2126 * px[i] + 0.7152 * px[i + 1] + 0.0722 * px[i + 2];
      final t = l > 0.62 ? (l - 0.62) / 0.38 : 0.0;
      glow[i] = px[i] * t;
      glow[i + 1] = px[i + 1] * t;
      glow[i + 2] = px[i + 2] * t;
    }
    final g = _blur(glow, w, h, (w / 40).round().clamp(4, 60));
    final bl = f.bloom + (flash ? 0.15 : 0);
    for (var i = 0; i < px.length; i += 3) {
      final hr = f.halation;
      px[i] = 1 - (1 - px[i]) * (1 - g[i] * (bl + hr));
      px[i + 1] = 1 - (1 - px[i + 1]) * (1 - g[i + 1] * (bl + hr * 0.3));
      px[i + 2] = 1 - (1 - px[i + 2]) * (1 - g[i + 2] * (bl + hr * 0.1));
    }
  }

  // 색수차 · 비네팅 · 빛샘 · 플래시 · 입자
  final cx = w / 2, cy = h / 2, maxR = math.sqrt(cx * cx + cy * cy);
  final ca = f.chroma * w / 1000;
  final rnd = math.Random(seed);
  final gs = math.max(1, (f.grainSize * w / 900).round());
  final gw = (w / gs).ceil() + 1, gh = (h / gs).ceil() + 1;
  final grain = Float32List(gw * gh);
  for (var i = 0; i < grain.length; i++) {
    grain[i] = (rnd.nextDouble() + rnd.nextDouble() + rnd.nextDouble() - 1.5) / 1.5;
  }
  final vig = f.vignette + (flash ? 0.35 : 0);
  final res = Uint8List(w * h * 3);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 3;
      var r = px[i], g = px[i + 1], b = px[i + 2];
      final dx = x - cx, dy = y - cy;
      final d = math.sqrt(dx * dx + dy * dy) / maxR;
      if (ca > 0) {
        final s = (ca * d).round();
        if (s > 0) {
          final ux = dx / (d * maxR + 1e-6), uy = dy / (d * maxR + 1e-6);
          final rx = (x + ux * s).round().clamp(0, w - 1), ry = (y + uy * s).round().clamp(0, h - 1);
          final bx = (x - ux * s).round().clamp(0, w - 1), by = (y - uy * s).round().clamp(0, h - 1);
          r = px[(ry * w + rx) * 3];
          b = px[(by * w + bx) * 3 + 2];
        }
      }
      if (flash) {
        // 정면 플래시: 가운데는 밝게, 바깥은 빨리 어둡게, 약간 차갑게
        final c = 1 + 0.18 * (1 - d);
        r *= c;
        g *= c;
        b *= c * 1.03;
      }
      final v = 1 - vig * math.pow(d, 2.2);
      r *= v;
      g *= v;
      b *= v;
      if (f.leak > 0) {
        // 왼쪽 위에서 주황빛이 새어 들어옴
        final lx = x / w, ly = y / h;
        final t = f.leak * math.exp(-((lx * lx) / 0.06 + (ly * ly) / 0.5)) + f.leak * 0.5 * math.exp(-(((1 - lx) * (1 - lx)) / 0.02));
        r = 1 - (1 - r) * (1 - t * 0.95);
        g = 1 - (1 - g) * (1 - t * 0.45);
        b = 1 - (1 - b) * (1 - t * 0.12);
      }
      if (f.grain > 0) {
        final n = grain[(y ~/ gs) * gw + (x ~/ gs)] * f.grain;
        // 어두운 곳에 입자가 더 보이게
        final l = 0.3 * r + 0.6 * g + 0.1 * b;
        final a = n * (1.2 - l * 0.6);
        r += a;
        g += a;
        b += a;
      }
      res[i] = (_s(r) * 255).round();
      res[i + 1] = (_s(g) * 255).round();
      res[i + 2] = (_s(b) * 255).round();
    }
  }
  var out = img.Image.fromBytes(width: w, height: h, bytes: res.buffer, numChannels: 3);
  if (!light && f.jpeg < 100) out = img.decodeJpg(img.encodeJpg(out, quality: f.jpeg))!;
  return out;
}

/// 상자 흐림 3번(가우시안 근사), 채널 3개 섞인 배열.
Float32List _blur(Float32List src, int w, int h, int r) {
  var a = Float32List.fromList(src);
  var b = Float32List(src.length);
  for (var pass = 0; pass < 3; pass++) {
    // 가로
    for (var y = 0; y < h; y++) {
      for (var c = 0; c < 3; c++) {
        var acc = 0.0;
        final row = y * w;
        for (var x = -r; x <= r; x++) {
          acc += a[(row + x.clamp(0, w - 1)) * 3 + c];
        }
        for (var x = 0; x < w; x++) {
          b[(row + x) * 3 + c] = acc / (2 * r + 1);
          acc += a[(row + (x + r + 1).clamp(0, w - 1)) * 3 + c] - a[(row + (x - r).clamp(0, w - 1)) * 3 + c];
        }
      }
    }
    // 세로
    for (var x = 0; x < w; x++) {
      for (var c = 0; c < 3; c++) {
        var acc = 0.0;
        for (var y = -r; y <= r; y++) {
          acc += b[(y.clamp(0, h - 1) * w + x) * 3 + c];
        }
        for (var y = 0; y < h; y++) {
          a[(y * w + x) * 3 + c] = acc / (2 * r + 1);
          acc += b[((y + r + 1).clamp(0, h - 1) * w + x) * 3 + c] - b[((y - r).clamp(0, h - 1) * w + x) * 3 + c];
        }
      }
    }
    if (pass == 0) r = math.max(1, (r * 0.8).round());
  }
  return a;
}

/// 동영상용 색표(.cube, ffmpeg lut3d). 사진 현상과 같은 색 함수로 만든다.
String filmCube(Film f, {int n = 33}) {
  final sb = StringBuffer('LUT_3D_SIZE $n\n');
  final o = Float64List(3);
  for (var b = 0; b < n; b++) {
    for (var g = 0; g < n; g++) {
      for (var r = 0; r < n; r++) {
        _color(r / (n - 1), g / (n - 1), b / (n - 1), f, false, o);
        sb.writeln('${o[0].toStringAsFixed(5)} ${o[1].toStringAsFixed(5)} ${o[2].toStringAsFixed(5)}');
      }
    }
  }
  return sb.toString();
}

/// 동영상 위에 얹을 투명 날짜 그림(PNG).
Uint8List stampPng(int w, int h, String text) {
  final im = img.Image(width: w, height: h, numChannels: 4);
  _drawStamp(im, text);
  return img.encodePng(im);
}

/// 주황 날짜를 작게 그린 뒤 키워서 붙인다(옛 디카처럼 두툼하고 살짝 번지게).
void _drawStamp(img.Image im, String text) {
  final w = text.length * 15 + 16;
  const h = 34;
  final small = img.Image(width: w, height: h, numChannels: 4);
  img.drawString(small, text, font: img.arial24, x: 6, y: 4, color: img.ColorRgba8(255, 138, 42, 255));
  final scale = im.width / 760;
  final big = img.copyResize(small, width: (w * scale).round(), height: (h * scale).round(), interpolation: img.Interpolation.linear);
  final glow = img.gaussianBlur(big.clone(), radius: math.max(1, (3 * scale).round()));
  final x = im.width - big.width - (im.width * 0.04).round();
  final y = im.height - big.height - (im.height * 0.035).round();
  img.compositeImage(im, glow, dstX: x, dstY: y, blend: img.BlendMode.screen);
  img.compositeImage(im, big, dstX: x, dstY: y);
}

/// RGBA 원본(Flutter로 합친 프레임)을 JPEG로.
class EncodeJob {
  final Uint8List rgba;
  final int width;
  final int height;
  const EncodeJob(this.rgba, this.width, this.height);
}

Uint8List encodeRgba(EncodeJob j) {
  final im = img.Image.fromBytes(width: j.width, height: j.height, bytes: j.rgba.buffer, numChannels: 4, order: img.ChannelOrder.rgba);
  return img.encodeJpg(im.convert(numChannels: 3), quality: 92);
}
