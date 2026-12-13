import 'package:material_ui/material_ui.dart';

import '../../engine/guard_game.dart';
import '../../l10n/app_strings.dart';

const laneNames = ['A · 빌드', 'B · 검토', 'C · 실행'];

extension StageAppearance on GuardStage {
  Color get accent => switch (this) {
    GuardStage.firstRelease => const Color(0xff167b62),
    GuardStage.changeRush => const Color(0xff986014),
    GuardStage.trafficSurge => const Color(0xffa44437),
    GuardStage.securityPatch => const Color(0xffa83165),
    GuardStage.endless => const Color(0xffb05039),
    GuardStage.drill => const Color(0xff216f9c),
  };
}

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
    GuardTool.test => Color(0xff08705a),
    GuardTool.review => Color(0xff185ea0),
    GuardTool.sandbox => Color(0xff783b93),
  };
}

extension ThreatName on ThreatSnapshot {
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
}

extension ThreatAppearance on ThreatKind {
  String get title => switch (this) {
    ThreatKind.regression => '회귀 오류',
    ThreatKind.logic => '판단 오류',
    ThreatKind.configuration => '환경 오류',
  };
  Color get tint => AppStrings.counterTool(this).tint;
  IconData get counterIcon => AppStrings.counterTool(this).icon;
}
