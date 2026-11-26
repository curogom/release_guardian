# 에셋 출처와 라이선스

- **전장 베이스 맵, 3D 토이 포탑·코어·12종 빌런 스프라이트, 콘셉트 아트**는 릴리스 가디언을 위해 이미지 생성 도구로 제작 후 투명 WebP로 추출했다. 배포용 이미지는 [WebP 에셋](../assets/art/)과 [스프라이트](../assets/art/sprites/)에 있고, 기지와 빌런의 원본은 [콘셉트 아트](concept-art/)에 있다.
- **전투 효과(투사체·명중·파괴·배치·누출) 및 경로 하이라이트**는 릴리스 가디언용 Flutter Canvas 벡터 효과다. 원본은 [전장 맵](../lib/ui/widgets/launch_map.dart), [전투 효과](../lib/ui/widgets/combat_fx.dart)에 있다.
- **배경음과 효과음**은 게임용으로 합성한 원본이다. `python3 scripts/generate_game_audio.py`로 30초 캠퍼스 배경음 루프(`uplink.m4a`, 64kbps AAC)와 효과음 WAV 13개를 재생성할 수 있다. [합성 스크립트](../scripts/generate_game_audio.py)
- **Guardian KR Regular/Bold**는 Noto Sans KR의 앱용 서브셋이다. 화면 문구와 기본 라틴 문자·한글 자모를 추려 두 굵기로 고정하고 패밀리 이름을 바꿨다. 원본 글꼴과 재배포본은 SIL Open Font License 1.1을 따른다. [고정한 원본 폰트](https://github.com/google/fonts/blob/4efc2774c63917927efe769ca845def6bd6debae/ofl/notosanskr/NotoSansKR%5Bwght%5D.ttf) · [동봉 라이선스](../assets/fonts/OFL.txt)
- **Material Icons**는 Flutter SDK의 기본 아이콘 번들을 사용한다. [Material Icons 라이선스](https://github.com/google/material-design-icons/blob/master/LICENSE)

글꼴을 재생성하려면 `fonttools`가 설치된 Python 환경에서 원본 TTF를 인수로 넘긴다. [서브셋 스크립트](../scripts/subset_guardian_font.py)

```sh
python3 scripts/subset_guardian_font.py /path/to/NotoSansKR.ttf
```
