# 배포: 안드로이드 Firebase, iOS는 공개 저장소 Actions (2026-12-18)
- 안드로이드: 이 PC에서 `flutter build apk --release --build-number=N` → $TEMP/dist-dica.mjs(App Distribution REST, dist.json은 깃 밖).
- iOS: pluck-dev 계정 결제가 실패해 비공개 저장소 Actions는 안 돈다 → 저장소 pluck-dev/dica를 **공개**로 만들어 macOS 러너를 돌린다(공개는 돌아감 확인). `gh workflow run ios-testflight.yml -R pluck-dev/dica`.
- 서명: 번들 kr.pluck.dica(bundleId H2DABNT8PL), 프로필 "Dica App Store"(M5BP2JWJD4), 퐁돌과 같은 배포 인증서·API 키(PP5Y833KK3)를 저장소 시크릿에 넣음. Release만 수동 서명.
- 함정: App Store Connect 앱 레코드는 API로 못 만든다(apps CREATE 403) → 웹에서 Apple 로그인 후 '새로운 앱'. 레코드가 없으면 업로드 단계에서 "Unable to find App Store Connect app".
- 2026-12-18 완료: 앱 레코드 "DICA 디카 필름"(6848988243) 웹에서 생성, 내부 그룹 "내부 테스터"(a571d716…) + admin·oyoujin97 INVITED. 업로드 전에 betaAppLocalizations(ko, 설명·피드백 메일)가 있어야 업로드 액션이 거부하지 않는다. 테스터는 빌드 VALID 뒤 POST /v1/betaTesterInvitations로 초대가 나간다. 빌드 번호 = 10 + run 번호.
