import 'stage_catalog.dart';

enum Villain {
  stutter('덜컥이', '첫 애니메이션에 끊김이 발생한 셰이더 컴파일 문제.', 61450),
  loop('루프링', '웹에서 핫 리스타트 후 애니메이션 예외가 반복된 회귀.', 175260),
  overflow('넘침이', '좁은 위젯 미리보기에서 조작 요소가 겹친 문제.', 193445, fix: true),
  cursor('커서탈주', '입력 커서가 텍스트 필드 밖으로 나가던 문제.', 91698, fix: true),
  swap('위치뒤집이', '안드로이드 멀티터치에서 터치 좌표가 뒤섞인 문제.', 191631, fix: true),
  key('키먹보', '입력 초점이 없는 곳에서 키 동작을 가로챈 문제.', 175511),
  residue('잔류꾼', '화면 전환에 쓰이는 Hero 위젯의 메모리 누수.', 147303, fix: true),
  shield('한박자방패', '스크롤 중 클리핑 영역이 한 프레임 뒤처진 문제.', 189946, fix: true),
  ink('잉크 카멜레온', 'Impeller에서 이모지 색상을 깔끔하게 그리지 못한 문제.', 142974),
  blank('빈 화면 유령', 'iOS 15에서 앱이 빈 화면에 멈춘 사례.', 91414),
  cache('캐시 금고', '웹 서비스 워커가 오류 응답을 캐시에 남긴 문제.', 99671),
  fold('접힘대장', '내비게이션 바를 접는 애니메이션이 멈추지 않은 문제.', 170210, fix: true);

  const Villain(this.title, this.history, this.record, {this.fix = false});

  final String title;
  final String history;
  final int record;
  final bool fix;

  Uri get source => Uri.https(
    'github.com',
    '/flutter/flutter/${fix ? 'pull' : 'issues'}/$record',
  );

  static List<Villain> roster(GuardStage stage) => switch (stage) {
    GuardStage.firstRelease ||
    GuardStage.drill ||
    GuardStage.endless => const [stutter, loop, overflow],
    GuardStage.changeRush => const [cursor, swap, key],
    GuardStage.trafficSurge => const [residue, shield, ink],
    GuardStage.securityPatch => const [blank, cache, fold],
  };
}
