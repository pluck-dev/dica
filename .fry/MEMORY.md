# 배포: 안드로이드 Firebase, iOS는 공개 저장소 Actions (2026-12-18)
- 안드로이드: 이 PC에서 `flutter build apk --release --build-number=N` → $TEMP/dist-dica.mjs(App Distribution REST, dist.json은 깃 밖).
- iOS: pluck-dev 계정 결제가 실패해 비공개 저장소 Actions는 안 돈다 → 저장소 pluck-dev/dica를 **공개**로 만들어 macOS 러너를 돌린다(공개는 돌아감 확인). `gh workflow run ios-testflight.yml -R pluck-dev/dica`.
- 서명: 번들 kr.pluck.dica(bundleId H2DABNT8PL), 프로필 "Dica App Store"(M5BP2JWJD4), 퐁돌과 같은 배포 인증서·API 키(PP5Y833KK3)를 저장소 시크릿에 넣음. Release만 수동 서명.
- 함정: App Store Connect 앱 레코드는 API로 못 만든다(apps CREATE 403) → 웹에서 Apple 로그인 후 '새로운 앱'. 레코드가 없으면 업로드 단계에서 "Unable to find App Store Connect app".
- 2026-12-18 완료: 앱 레코드 "DICA 디카 필름"(6848988243) 웹에서 생성, 내부 그룹 "내부 테스터"(a571d716…) + admin·oyoujin97 INVITED. 업로드 전에 betaAppLocalizations(ko, 설명·피드백 메일)가 있어야 업로드 액션이 거부하지 않는다. 테스터는 빌드 VALID 뒤 POST /v1/betaTesterInvitations로 초대가 나간다. 빌드 번호 = 10 + run 번호.

# 2.0 구조: 모드 분리 · 색/질감 엔진 · 움짤 (2026-12-18)
- 홈에서 모드(디카 촬영 / 네컷 사진관)를 먼저 고르고 카메라를 고른다. 두 흐름은 화면이 완전히 따로(camera_screen.dart / booth.dart). 디자인은 전부 종이색 키오스크 한 가지(ui.dart 토큰) — 어두운 화면을 섞지 말 것(사용자가 "메인이랑 세부 디자인이 다르다"고 지적).
- 사용자 지적 "디카마다 차이가 없다" → look.dart는 색(WB·채널 섞기·S곡선·갈라 물들이기)만이 아니라 질감(처리 화소 res, bloom/halation, 색수차, 입자 크기, 비네팅, JPEG 뭉개기, 빛샘, 렌즈 흐림)까지 필름마다 다르게. 테스트 "카메라마다 색이 눈에 띄게 다르다"가 평균색 차이로 지킨다. 비교 시트: DICA_SAMPLE=<사진> flutter test test/look_sheet_test.dart.
- 미리보기 색은 develop 색을 5x4 행렬로 최소제곱 근사(Film.previewMatrix) + FilmLook 위젯(흐림·비네팅·빛샘·움직이는 입자). 색 값을 바꾸면 미리보기도 저절로 따라간다.
- 네컷 움짤 = 촬영 과정 빨리감기: 촬영 중 startImageStream으로 0.3초마다 작게 떠 두고(timelapse.dart, 센서 방향 회전·셀카 뒤집기), 카운트다운 숫자·셔터 흰 화면·컷 번호를 그려 GIF로, 끝에 완성 프레임. 그래서 CameraController는 Android yuv420 / iOS bgra8888 형식으로 연다(사진은 takePicture JPEG 그대로). 실기기 검증 전.

# 네컷 칸 비율 = 촬영 화면 비율 (얼굴 잘림, 2026-12-18)
- 칸은 레이아웃마다 비율이 다르다(strip4·pair 1.39 가로, two 1.36, grid6 1.1, grid4 0.78). 예전엔 촬영 화면·현상이 3:4 세로라 합칠 때 cover로 위아래가 크게 잘려 얼굴이 잘렸다(사용자 실기기 지적).
- 지금: Layout.cellAspect 하나로 촬영 화면 AspectRatio, DevelopJob(aspect), 고르기 화면 칸을 모두 맞춘다. 칸 크기를 바꾸면 자동으로 따라감 — 3:4를 다시 하드코딩하지 말 것.

# 디카 화면: 전체 화면·동영상·0.5x (2026-12-18)
- 디카 촬영은 기본 전체 화면(검정 바탕 위에 조작을 겹침), 비율 버튼으로 전체/3:4/1:1. 저장 비율 = 보이는 비율(전체면 화면 가로/세로) — 보이는 것과 저장이 다르면 사용자가 바로 지적한다.
- 동영상: CameraController.startVideoRecording → video.dart가 ffmpeg(ffmpeg_kit_flutter_new_min_gpl, libx264)로 같은 필름 색(filmCube = 사진 _color로 만든 33단계 .cube → lut3d)·흐림·비네팅·입자·날짜 PNG overlay를 입혀 갤러리 "디카"에 저장. 실패하면 원본 저장. 최대 60초, 가로 최대 720. 그래서 APK가 56→121MB(ABI 분리 안 함).
- 마이크: Rig(audio: true)는 디카 화면만. 권한 거부로 열기 실패하면 소리 없이 다시 연다. 네컷은 audio false 그대로.
- 0.5x: CameraX 최소 줌이 1 미만이면 그 값으로 줌, 아니면 초광각 렌즈로 전환(iOS lensType ultraWide, 안드로이드는 뒤 카메라가 하나 더 있으면 초광각으로 추정 — 망원이면 틀릴 수 있음, 실기기 확인 전).
