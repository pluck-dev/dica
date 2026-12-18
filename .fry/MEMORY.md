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

# 카메라 18대 · 실제 제품 사진 누끼 (2026-12-18)
- 사용자 요구: 그린 카메라 말고 "실제 카메라 사진 누끼". 사진은 Wikimedia Commons(CC BY/BY-SA/PD)만 쓴다 → 저작자·라이선스를 Camera.credit으로 설명 화면에 꼭 표시(BY-SA는 누끼도 같은 라이선스). 브랜드 로고가 보여 스토어 정식 출시 땐 상표 검토 필요.
- 흐름: research/cameras.json(조사: 기종·근거 출처·필름값·사진 URL) → D:\dev\tools\cutout.py(cutout-venv, rembg birefnet-general; Commons 원본은 429라 /thumb/1280px- 주소로) → assets/cams/{id}.webp(560px) → research/_gen/to_dart.py가 look.dart 카메라 블록 생성. 기존 6대는 계열 대표 모델 사진(spec에 "사진 DSC-W170 …").
- 필름 모드 이름은 그 카메라에 실제 있던 모드만(예: FinePix에 '클래식 크롬'은 2014년 이후라 'F-크롬'으로 고침). 새 기종 수치는 리뷰 경향을 과장한 추정값. res 상한 1600.
- 테스트 "카메라마다 색이 눈에 띄게 다르다"는 이제 너무 비슷한 쌍을 한꺼번에 보여 준다(grd-lumix가 걸려 GR 포지티브를 조정함).
- 이 PC의 anaconda pip가 깨져 있음 → 파이썬 도구는 uv venv --python-preference only-managed로.

# 얼굴 보정: 브이라인·코 (2026-12-19)
- 흐름: 디카 화면에서 보정을 켜면 startImageStream(안드로이드 nv21로 열기 — ML Kit가 nv21만 받음) → 80ms마다 ML Kit 얼굴 윤곽(google_mlkit_face_detection, fast) → beauty.dart warpForFace가 턱 4점 안쪽 밀기 + 턱끝 내리기 + 코 가로 좁히기(Warp, 정규화 좌표) → 미리보기는 shaders/beauty.frag를 ImageFilter.shader(Impeller 전용)로 Viewfinder에 씌움(FittedBox clipBehavior hardEdge 필수: 필터 상자 = 뷰파인더). 사진은 찍은 JPEG를 파일로 써서 accurate 모드로 다시 찾고 develop에서 bakeOrientation 뒤·뒤집기 전에 applyWarps.
- 녹화 중엔 영상 흐름을 멈춘다(녹화와 동시 실행 보장 안 됨) → 동영상엔 보정 없음.
- 세기 확인: test/beauty_test.dart가 가짜 타원 얼굴로 test/shots/beauty.png(끔·약·중·강)를 만든다. 강에서 볼이 꺾이지 않게 반지름을 넓게 둠.
- iOS: ML Kit는 iOS 15.0+(pbxproj 올림), 그리고 아직 안 한 것 — Runner OTHER_LDFLAGS에 -ObjC, GoogleMVFaceDetectorResources.bundle을 Copy Bundle Resources에(d-date/google-mlkit-swiftpm 9.0.3). 안 하면 iOS에서 얼굴 찾기가 안 될 수 있음.
- 함정: 파이썬 텍스트 모드로 읽고 '\n'→'\r\n' 바꿔 쓰면 \r\r\n이 된다(camera_screen.dart가 한 번 그렇게 됨). 바이너리로 읽고 쓸 것.

# 얼굴 필터 모드: 손 포털 초록 마녀 (facefx.dart, witch_mesh.dart, Mode.face)
## WHY: 그림(타원 눈·입) 방식은 사용자가 거절 → AI 마녀 얼굴 텍스처를 얼굴 메시에 입힘
- 사용자 피드백(2026-12-19): 직접 그린 만화식 마녀는 안 됨, "AI로 만든 모델 이미지로" 바꿔 보여줘야 함.
- 텍스처 = 로컬 ComfyUI(Z-Image로 정면 인물 → Qwen-Image-Edit로 초록 마녀 분장) → MediaPipe 랜드마크 → `research/witch/gen.py` 가 `assets/fx/witch.webp`(눈 안·입 안은 투명 구멍, 가장자리 페더)와 `lib/witch_mesh.dart`(468점 UV + canonical_face_model.obj 삼각형 898개) 생성. 손으로 고치지 말고 gen.py 다시 돌릴 것(venv: D:\dev\tools\cutout-venv, mediapipe tasks + face_landmarker.task).
- 런타임: ML Kit face mesh(google_mlkit_face_mesh_detection, **Android만**) 468점 → 미리보기는 `drawVertices`+ImageShader, 사진은 isolate에서 삼각형 소프트웨어 래스터(`_paintMesh`, 피부 밝기 30% 반영). ML Kit 메시 번호 = MediaPipe 번호라는 가정 위에 서 있음 — 실기기에서 얼굴이 뒤틀리면 여기부터 의심.
- iOS/메시 실패 시: 윤곽 기반 반투명 초록 톤으로 대체.
## 흐름
- 홈 3번째 탭 FACE → `CameraScreen(face: true)`: 전면 카메라, 보정 패널 열림, `_witch` 기본 on.
- 프레임마다: 메시(마녀) + 포즈(손 포털) + (보정 켜졌을 때만) 윤곽 얼굴검출.
- 포털 = 양손 손목·검지·새끼·엄지 점으로 만든 사각형(양손 다 보여야, 간격 ≥ 0.12w, 위로 손길이 0.55배 확장). 손가락 끝 정밀도 아님(포즈 모델 한계). hand_detection 패키지는 opencv_dart를 끌고 와서 버림.
- Sweep: 포털 중심이 눈 위 → 턱 아래로 지나가면 `locked` 토글. `바로 변신` 칩으로도 토글.
- 사진: `photoFaces(shapes: true)` → 파일로 메시 재검출 → `applyWitch`(워프 다음·미러 전). 잠금 아니면 포털 rect로 클립.
- 테스트: test/beauty_test.dart 가 AI 모델 사진 2장(research/witch/demo*.png + test/witch_demo_landmarks.json)에 실제 사진 경로를 돌려 test/shots/witch.png 생성.
## 주의
- 동영상에는 마녀·보정 효과 없음(녹화 시작 전 스트림 중지).
- universal APK 191MB(pose+mesh 모델). ABI split 고려.
- iOS: ML Kit 설정(-ObjC, 리소스 번들) 아직 안 함.
