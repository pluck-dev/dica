# 배포: 안드로이드 Firebase, iOS는 공개 저장소 Actions (2026-12-18)
- 안드로이드: 이 PC에서 `flutter build apk --release --build-number=N` → $TEMP/dist-dica.mjs(App Distribution REST, dist.json은 깃 밖).
- iOS: pluck-dev 계정 결제가 실패해 비공개 저장소 Actions는 안 돈다 → 저장소 pluck-dev/dica를 **공개**로 만들어 macOS 러너를 돌린다(공개는 돌아감 확인). `gh workflow run ios-testflight.yml -R pluck-dev/dica`.
- 서명: 번들 kr.pluck.dica(bundleId H2DABNT8PL), 프로필 "Dica App Store"(M5BP2JWJD4), 퐁돌과 같은 배포 인증서·API 키(PP5Y833KK3)를 저장소 시크릿에 넣음. Release만 수동 서명.
- 함정: App Store Connect 앱 레코드는 API로 못 만든다(apps CREATE 403) → 웹에서 Apple 로그인 후 '새로운 앱'. 레코드가 없으면 업로드 단계에서 "Unable to find App Store Connect app".
- 2026-12-18 완료: 앱 레코드 "DICA 디카 필름"(6848988243) 웹에서 생성, 내부 그룹 "내부 테스터"(a571d716…) + admin·oyoujin97 INVITED. 업로드 전에 betaAppLocalizations(ko, 설명·피드백 메일)가 있어야 업로드 액션이 거부하지 않는다. 테스터는 빌드 VALID 뒤 POST /v1/betaTesterInvitations로 초대가 나간다. 빌드 번호 = 10 + run 번호.
- 외부 테스터(2026-12-25): 팀원이 아닌 사람은 내부 그룹에 못 넣음 → 외부 그룹 "외부 테스터"(ea04bcdf…) 만들고 빌드 14를 애플 베타 심사에 제출(심사 연락처는 반죽 요리단 앱 것을 복사). 심사 통과 전엔 초대 메일이 안 감. 다음 빌드부터는 보통 바로 통과. ASC API 키 issuer는 07093b99-…(키 파일 ~/.appstore/AuthKey_PP5Y833KK3.p8).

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

# 얼굴 필터 모드: 손 쓸기 캐릭터 변신 (facefx.dart, witch_mesh.dart, Mode.face)
## WHY: 사용자가 준 릴스 분석 결과 "포털"은 손 사이 잘라내기가 아니라 손 쓸기 컷 전환
- 레퍼런스 릴스(research/portal_ref/, ux_han 2026-12-10): 얼굴 앞으로 손을 쓸 때마다 AI(Seedance)로 다시 그린 캐릭터 영상으로 하드컷, 손이 컷을 가림. 사용자는 이걸 **촬영 화면에서 바로** 보이길 원함.
- 그래서: 손(포즈 모델 손목·검지·새끼·엄지 평균)이 얼굴 안쪽 영역(가로 양끝 12% 뺀 얼굴 박스)에 들어오는 순간 다음 캐릭터(원본→마녀→광대→해골→사이보그→원본). 덮는 동안은 손이 지나간 쪽만 새 얼굴, 손 폭(얼굴폭 20%)은 비워 손이 보이게, 1.2초 넘게 대고 있으면 전체 전환. `Swipe` 클래스, 테스트 있음.
- 처음 만든 직접 그린 만화 마녀(타원 눈·입)는 사용자가 거절 → AI 캐릭터 얼굴 텍스처를 얼굴 메시에 입히는 방식.
## 캐릭터 텍스처 파이프라인
- 로컬 ComfyUI: Z-Image로 정면 인물(research/witch/base_src.png) → Qwen-Image-Edit로 분장(fx_<이름>.png) → `research/witch/gen.py`(venv D:\dev\tools\cutout-venv, mediapipe tasks + face_landmarker.task[gitignore, storage.googleapis.com에서 받음]) → `assets/fx/<이름>.webp`(눈 안·입 안 투명, 가장자리 페더) + `lib/witch_mesh.dart`(이름별 UV + 삼각형). 손으로 고치지 말 것. 분장이 진해 랜드마크를 못 찾으면(해골) base_src 점을 씀(같은 구도라서).
- 캐릭터 추가 = fx_<이름>.png 만들고 gen.py의 NAMES와 facefx.dart `fxChars`에 추가.
- 런타임: ML Kit face mesh 468점(**Android만**) → 미리보기 `drawVertices`+ImageShader, 사진은 isolate 삼각형 래스터(`_paintMesh`).
- ML Kit 메시 번호 = MediaPipe 번호: 에뮬레이터 integration_test(integration_test/mesh_order_test.dart)로 확인, 평균 3.8/6.6px. 다시 돌릴 땐 pubspec assets에 `integration_test/assets/` 를 임시로 넣고 `flutter test integration_test/mesh_order_test.dart -d emulator-5554`(릴리스 APK가 깔려 있으면 먼저 uninstall).
## 함정: R8(minify)을 켜면 앱이 켜지자마자 죽는다
- face mesh(mediapipe)가 시작 시 WorkManager DB를 만드는데 R8이 Room 구현을 지워 `Failed to create an instance of androidx.work.impl.WorkDatabase`로 즉사(빌드 10·11 배포본). keep 규칙만 넣으면 시작은 되지만 InputImage 변환이 NPE로 계속 실패. → release에서 `isMinifyEnabled=false`(android/app/build.gradle.kts). 켜려면 에뮬레이터에서 시작+얼굴필터 화면 logcat 확인 필수.
- 에뮬레이터: Medium_Phone_API_35, adb는 %LOCALAPPDATA%\Android\Sdk\platform-tools.
## 주의
- 동영상에는 캐릭터·보정 효과 없음(녹화 시작 전 스트림 중지).
- universal APK 196MB. ABI split 고려.
- iOS: 메시 없음(초록 톤 대체), ML Kit 설정(-ObjC, 리소스 번들)도 아직.

# 네컷 움짤 색 = 현상본에 맞춤 (2026-12-26)
- 사용자 지적 "움짤은 고른 필터가 아닌 것 같다": 같은 필름을 입혀도 미리보기 영상(startImageStream)이 폰이 다듬은 JPEG보다 어둡고 차가워서 느낌이 달랐다.
- 그래서 timelapse.dart matchToShots: 셔터 프레임(flash=true, shot 번호)과 그 컷 현상본을 짝지어 채널별 분포 맞춤 표(256x3)를 만들고 모든 프레임에 적용. 그래서 BoothResultScreen/finishBooth에 고르기 전 **전체 컷**(all)을 넘긴다. 테스트 test/gif_match_test.dart.
