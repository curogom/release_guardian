# 릴리스 빌드와 배포

## 웹

```sh
fvm flutter pub get --enforce-lockfile
fvm flutter analyze --no-pub
fvm flutter test --no-pub
fvm flutter build web --release --no-web-resources-cdn --no-pub
python3 scripts/verify_web_release.py build/web /
python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

로컬 검수 주소는 `http://127.0.0.1:8080/`이다. 하위 경로 호스팅에는 앞뒤에 슬래시가 있는 `--base-href /release_guardian/`을 전달한다. 릴리스 번호를 바꿀 때 `pubspec.yaml`과 `lib/ui/widgets/player_settings.dart`의 기본 버전을 함께 갱신한다. 빌드 시 `--dart-define=APP_VERSION=...`으로 표시 버전을 지정할 수 있다.

GitHub Actions는 PR과 `main`에서 분석, 테스트, 릴리스 빌드를 실행하고 **release-guardian-web-preview** 아티팩트를 남긴다. 내려받은 아티팩트를 HTTP로 서빙해 프리뷰를 확인한다. 운영 호스팅은 GitHub Pages의 소스를 **GitHub Actions**에 연결하고 저장소 변수 `PAGES_ENABLED=true`를 설정한 뒤 `main`에 반영하면 시작된다. 워크플로는 Pages가 돌려준 경로와 URL로 빌드하고 공개 주소를 배포 결과에 표시한다. GitHub 원격과 Pages 주소는 출시 전에 정한다. [GitHub Pages 워크플로](https://docs.github.com/en/pages/getting-started-with-github-pages/using-custom-workflows-with-github-pages) · [Flutter 웹 초기화](https://docs.flutter.dev/platform-integration/web/initialization)

## iOS·Android

[모바일 릴리스 안내](MOBILE_RELEASE.md)에 네이티브 빌드·서명 방법, 한·영 스토어 문안, 심사 자료와 검수 기준을 정리했다.

## macOS

```sh
fvm flutter build macos --release --no-pub
plutil -p build/macos/Build/Products/Release/release_guardian.app/Contents/Info.plist
codesign --verify --deep --strict build/macos/Build/Products/Release/release_guardian.app
```

현재 번들 ID는 `dev.curogom.releaseguardian`이다. 공개 배포용은 Apple Developer 계정의 **Developer ID Application** 인증서와 배포 팀을 Runner의 Release 설정에 지정하고 Hardened Runtime을 켜서 보관한다. Xcode Organizer에서 Developer ID로 배포하고 Apple 공증에 제출하거나, 서명한 앱을 ZIP으로 묶어 다음과 같이 공증한다.

```sh
app='build/macos/Build/Products/Release/release_guardian.app'
ditto -c -k --keepParent "$app" release_guardian.zip
xcrun notarytool submit release_guardian.zip --keychain-profile GUARDIAN_NOTARY --wait
xcrun stapler staple "$app"
xcrun stapler validate "$app"
spctl --assess --type execute --verbose "$app"
ditto -c -k --keepParent "$app" release_guardian-notarized.zip
```

`GUARDIAN_NOTARY`는 배포 담당자가 자신의 키체인에 만든 notarytool 프로필이다. 팀·인증서·키체인 프로필은 저장소 밖에서 관리한다. 최종 ZIP은 다른 Mac에서 실행해 Gatekeeper와 앱 초기화를 확인한다. [Apple 공증 문서](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)

## 아이콘과 에셋

웹·macOS·모바일의 아이콘과 iOS 시작 이미지는 [원본 벡터](../assets/branding/guardian-icon.svg)에서 생성한다. macOS에서 ImageMagick의 `magick`과 시스템의 `sips`를 사용할 수 있으면 `bash scripts/generate_guardian_icons.sh`로 재생성한다. [에셋 출처와 라이선스](ASSET_LICENSES.md)
