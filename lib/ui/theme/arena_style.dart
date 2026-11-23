import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import 'guardian_theme.dart';

const laneNames = ['A · 빌드', 'B · 검토', 'C · 실행'];

extension ToolAppearance on GuardTool {
  String get title => switch (this) {
    GuardTool.test => '테스트',
    GuardTool.review => '리뷰',
    GuardTool.sandbox => '샌드박스',
  };
  String get keyName => switch (this) {
    GuardTool.test => 'tool-ci',
    GuardTool.review => 'tool-review',
    GuardTool.sandbox => 'tool-sandbox',
  };
  IconData get icon => switch (this) {
    GuardTool.test => Icons.rule_outlined,
    GuardTool.review => Icons.fact_check_outlined,
    GuardTool.sandbox => Icons.shield_outlined,
  };
  Color get tint => switch (this) {
    GuardTool.test => mint,
    GuardTool.review => Color(0xffbad1ff),
    GuardTool.sandbox => Color(0xffddbdff),
  };
}

extension ThreatAppearance on Threat {
  String get displayName => switch (name) {
    '누락된 회귀 검사' => '회귀 검사 누락',
    '엇갈린 환경 설정' => '환경 설정 충돌',
    '뒤집힌 판단 분기' => '판단 분기 역전',
    '누락된 기본 설정' => '기본 설정 누락',
    '미리보기 설정 충돌' => '미리보기 충돌',
    '겹쳐 들어온 수정' => '수정 충돌',
    '마지막 구성 차이' => '구성 차이',
    _ => name,
  };
  Color get tint => switch (kind) {
    ThreatKind.regression => red,
    ThreatKind.logic => amber,
    ThreatKind.configuration => const Color(0xffff86d0),
  };
  IconData get icon => switch (kind) {
    ThreatKind.regression => Icons.bug_report,
    ThreatKind.logic => Icons.call_split,
    ThreatKind.configuration => Icons.settings,
  };
}
