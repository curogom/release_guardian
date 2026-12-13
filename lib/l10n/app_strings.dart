import 'package:material_ui/material_ui.dart';

import '../engine/guard_game.dart';

enum AppLocale {
  ko('ko', '한국어'),
  en('en', 'English');

  const AppLocale(this.code, this.label);

  final String code;
  final String label;

  static AppLocale fromCode(Object? raw) =>
      raw == 'en' ? AppLocale.en : AppLocale.ko;
}

class GuardianLocale extends InheritedWidget {
  const GuardianLocale({
    super.key,
    required this.strings,
    required super.child,
  });

  final AppStrings strings;

  static AppStrings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GuardianLocale>()?.strings ??
      const AppStrings(AppLocale.ko);

  @override
  bool updateShouldNotify(GuardianLocale oldWidget) =>
      oldWidget.strings.locale != strings.locale;
}

class AppStrings {
  const AppStrings(this.locale);

  final AppLocale locale;
  bool get en => locale == AppLocale.en;

  // App / Title
  String get appTitle => en ? 'Release Guardian' : '릴리스 가디언';
  String get titleTagline =>
      en ? 'Tower Defense built with Flutter' : 'Flutter로 만든 타워 디펜스';
  String get titleSubtitle => en
      ? 'Stop incoming bugs from six portals and protect the release core.'
      : '여섯 진입구에서 몰려오는 버그를 막고 배포를 지켜요.';
  String titleProgress(int cleared, int total, int sRanks) => en
      ? 'Cleared $cleared/$total · S-Rank $sRanks'
      : '작전 완료 $cleared/$total · S등급 $sRanks';
  String get sortieStart => en ? 'Play Now' : '출격하기';
  String sortieContinue(String stage) =>
      en ? 'Continue · $stage' : '이어하기 · $stage';
  String get stageMap => en ? 'Stages' : '작전 맵';
  String get bugCodex => en ? 'Bug Codex' : '버그 도감';
  String get settings => en ? 'Settings' : '설정';
  String get language => en ? 'Language' : '언어';

  // Stages & Difficulty
  String get stageSelectTitle => en ? 'Select Stage' : '스테이지 선택';
  String get campaignPipeline => en ? 'Campaign Pipeline' : '작전 파이프라인';
  String briefingHeader(String diff) =>
      en ? 'Mission Briefing · $diff' : '작전 브리핑 · $diff';
  String difficultyLabel(GuardDifficulty d) => switch (d) {
    GuardDifficulty.casual => en ? 'Casual' : '입문',
    GuardDifficulty.standard => en ? 'Standard' : '표준',
    GuardDifficulty.hardcore => en ? 'Hardcore' : '하드코어',
  };
  String difficultyDescription(GuardDifficulty difficulty) =>
      switch (difficulty) {
        GuardDifficulty.casual => en
            ? 'Slower, weaker bugs. Each breach costs 1 integrity.'
            : '적이 느리고 체력이 낮아요. 침입 한 번에 무결성 1 감소.',
        GuardDifficulty.standard => en
            ? 'Match incoming bugs and upgrade as routes start to overlap.'
            : '적의 상성을 맞추고 여러 길의 방어를 강화하세요.',
        GuardDifficulty.hardcore => en
            ? 'Faster bugs with +2 HP. Each breach costs 2 integrity.'
            : '적이 빠르고 체력이 2 높아요. 침입 한 번에 무결성 2 감소.',
      };
  String stageTitle(GuardStage stage) => switch (stage) {
    GuardStage.firstRelease => en ? 'First Release' : '첫 배포',
    GuardStage.changeRush => en ? 'Last-Minute Rush' : '막판 수정 러시',
    GuardStage.trafficSurge => en ? 'Traffic Surge' : '트래픽 폭주',
    GuardStage.securityPatch => en ? 'Urgent Security Patch' : '긴급 보안 패치',
    GuardStage.drill => en ? 'Quick Drill' : '빠른 훈련',
  };
  String stageDescription(GuardStage stage) => switch (stage) {
    GuardStage.firstRelease =>
      en
          ? 'Starts on Lane A, then mixes bug types across all three lanes.'
          : 'A 길에서 시작해 후반에 세 길의 오류가 섞입니다.',
    GuardStage.changeRush =>
      en
          ? 'Incoming pressure shifts rapidly across routes every wave.'
          : '공격 대열마다 오류가 몰리는 길이 바뀝니다.',
    GuardStage.trafficSurge =>
      en
          ? 'Tighter spawn cadence and tougher armor across all lanes.'
          : '세 길의 공격 간격이 짧고 갑옷이 두껍습니다.',
    GuardStage.securityPatch =>
      en
          ? 'Strong mixed threats alternate down the same approach.'
          : '같은 길에 다른 유형의 강한 적이 번갈아 옵니다.',
    GuardStage.drill =>
      en
          ? 'Three short waves to practice placement and counters.'
          : '짧은 세 웨이브로 기본 배치와 상성을 연습합니다.',
  };
  String waveInfo(int waves, int core) =>
      en ? '$waves Waves · Core $core' : '웨이브 $waves · 코어 $core';
  String unlockRequirement(String prevStage) =>
      en ? 'Clear $prevStage to unlock' : '$prevStage 성공 후 해금';
  String get noRecord => en ? 'No record yet' : '기록 없음';
  String bestRecord(int score, String? grade) => en
      ? 'Best $score pts${grade == null ? '' : ' · Rank $grade'}'
      : '최고 $score점${grade == null ? '' : ' · $grade'}';
  String get startMission => en ? 'Start Mission' : '작전 개시';
  String get lockedMission => en ? 'Locked' : '잠긴 작전';

  // Lanes, Tools, Threats
  String laneName(int lane) => switch (lane) {
    0 => en ? 'A · Build' : 'A · 빌드',
    1 => en ? 'B · Review' : 'B · 검토',
    _ => en ? 'C · Runtime' : 'C · 실행',
  };
  String laneSlowedName(int lane) =>
      en ? '${laneName(lane)} · Hotfix' : '${laneName(lane)} · 핫픽스';
  String toolTitle(GuardTool tool) => switch (tool) {
    GuardTool.test => en ? 'Test' : '테스트',
    GuardTool.review => en ? 'Review' : '리뷰',
    GuardTool.sandbox => en ? 'Sandbox' : '샌드박스',
  };
  String threatTitle(ThreatKind kind) => switch (kind) {
    ThreatKind.regression => en ? 'Regression' : '회귀 오류',
    ThreatKind.logic => en ? 'Logic Bug' : '판단 오류',
    ThreatKind.configuration => en ? 'Config Bug' : '환경 오류',
  };
  String toolTooltip(GuardTool tool) => en
      ? '${toolTitle(tool)} · ${tool.cost} cr · Strong vs ${threatTitle(counterTarget(tool))}'
      : '${toolTitle(tool)} · ${tool.cost} 크레딧 · ${threatTitle(counterTarget(tool))}에 강함';

  static ThreatKind counterTarget(GuardTool tool) => switch (tool) {
    GuardTool.test => ThreatKind.regression,
    GuardTool.review => ThreatKind.logic,
    GuardTool.sandbox => ThreatKind.configuration,
  };

  static GuardTool counterTool(ThreatKind kind) => switch (kind) {
    ThreatKind.regression => GuardTool.test,
    ThreatKind.logic => GuardTool.review,
    ThreatKind.configuration => GuardTool.sandbox,
  };

  // Wave titles & stories
  String waveTitle(String raw) => !en
      ? raw
      : switch (raw) {
          '초록불의 함정' => 'Green-Check Trap',
          '막판 수정 러시' => 'Last-Minute Rush',
          '릴리스 직전 과부하' => 'Pre-Release Overload',
          '수정 대기열' => 'Patch Queue',
          '충돌의 연쇄' => 'Conflict Cascade',
          '마지막 변경 묶음' => 'Final Change Batch',
          '동시 접속 증가' => 'Traffic Spike',
          '포화 구간' => 'Saturation Zone',
          '피크 트래픽' => 'Peak Traffic',
          '긴급 패치 도착' => 'Emergency Patch',
          '예외 경로' => 'Edge-Case Path',
          '격리 실패' => 'Isolation Failure',
          _ => raw,
        };

  String waveStory(String raw) => !en
      ? raw
      : switch (raw) {
          '성공 로그만 믿지 마세요.' => 'Never trust a green log blindly.',
          '작은 수정에도 빠진 조건이 있습니다.' =>
            'Even tiny hotfixes hide missing edge cases.',
          '실패 하나가 전체로 번지지 않게.' => 'Contain faults before one failure cascades.',
          '수정 요청이 동시에 도착합니다.' => 'Pull requests are piling up at once.',
          '앞선 수정이 다른 경로의 가정을 깨뜨렸습니다.' =>
            'Earlier fixes broke assumptions on other routes.',
          '들어오는 오류를 보고 방어를 재배치하세요.' =>
            'Watch incoming icons and adapt your turrets.',
          '세 경로의 대기열이 빠르게 차오릅니다.' => 'All three lanes are filling fast.',
          '테스트가 밀리면 판단과 환경 오류가 뒤따릅니다.' =>
            'Logic and config bugs follow closely behind regressions.',
          '길 하나만 비어도 본부까지 밀려듭니다.' =>
            'Leave one lane unguarded and the core will fall.',
          '패치가 의도한 취약점만 고쳤는지 먼저 확인합니다.' =>
            'Verify the patch fixed the target without regressions.',
          '정상 경로를 통과한 변경이 예외 처리에서 깨집니다.' =>
            'Happy paths pass while error handlers fail.',
          '마지막 변경을 격리해 기존 방어선을 지키세요.' =>
            'Isolate the final change to hold the release line.',
          _ => raw,
        };

  // Battle HUD & Controls
  String get backToStages => en ? 'Back to stages' : '스테이지 목록으로';
  String get waveLabel => en ? 'Wave' : '웨이브';
  String get coreLabel => en ? 'Core' : '코어';
  String get coreIntegrityLabel => en ? 'Core Integrity' : '코어 무결성';
  String get creditsLabel => en ? 'Credits' : '크레딧';
  String get battleSpeed => en ? 'Battle Speed' : '전투 배속';
  String get pauseLabel => en ? 'Pause' : '일시정지';
  String get resumeLabel => en ? 'Resume' : '계속';
  String get startLabel => en ? 'Start' : '시작';
  String get retryLabel => en ? 'Retry' : '다시 도전';
  String get restartTooltip => en ? 'Restart' : '다시 시작';
  String get muteLabel => en ? 'Mute' : '음소거';
  String get unmuteLabel => en ? 'Unmute' : '소리 켜기';
  String get reduceMotion => en ? 'Reduce Motion' : '모션 줄이기';
  String get deployHere => en ? 'Deploy' : '배치';
  String get recommendedTag => en ? 'MATCH ✓' : '추천 ✓';
  String threatCount(int n) =>
      en ? (n == 0 ? 'CLEAR' : '$n BUG${n > 1 ? 'S' : ''}') : '위협 $n';
  String get hotfixLabel => en ? 'Hotfix' : '핫픽스';
  String hotfixCharging(int sec) => en ? 'Hotfix ${sec}s' : '핫픽스 충전 $sec초';
  String get hotfixPrompt =>
      en ? 'Hotfix · Tap a glowing lane to slow bugs' : '핫픽스 · 빛나는 경로를 선택하세요';
  String hotfixTooltip(bool tactical) => tactical
      ? (en ? 'Hotfix · Pick a lane to slow' : '핫픽스 · 경로 선택')
      : (en ? 'Available in campaign missions.' : '핫픽스는 캠페인 작전에서 사용합니다.');
  String pauseBanner(
    bool intermission,
    int wave,
    GuardStage stage,
    GuardDifficulty difficulty,
  ) {
    if (!intermission) {
      return en
          ? 'Paused · Deploy or upgrade turrets, then Resume'
          : '일시정지 · 포탑 배치 또는 강화 후 계속';
    }
    if (stage == GuardStage.firstRelease) {
      if (wave == 2) {
        return en
            ? 'Wave 2 · Match colors on B and C, then Resume'
            : '2웨이브 준비 · B·C에 예고와 같은 색 포탑 배치';
      }
      if (difficulty == GuardDifficulty.hardcore) {
        return en
            ? 'Wave 3 · Upgrade all three turrets to Lv.3'
            : '3웨이브 준비 · 세 포탑을 Lv.3까지 강화';
      }
      return en
          ? 'Wave 3 · Mixed bugs incoming. Upgrade weaker lanes.'
          : '3웨이브 준비 · 여러 오류가 섞여 와요. 약한 길을 강화하세요.';
    }
    return en
        ? 'Wave $wave Ready · Deploy matching turrets, then Resume'
        : '$wave웨이브 준비 · 같은 색 포탑 배치 후 계속';
  }

  String damagePopup(int dmg, bool matched) =>
      '-$dmg ${matched ? (en ? 'WEAK' : '약점') : (en ? 'RESIST' : '저항')}';
  String incomingTooltip(ThreatKind kind) => en
      ? 'Incoming ${threatTitle(kind)} → Use ${toolTitle(counterTool(kind))}'
      : '진입 예고 · ${threatTitle(kind)} → ${toolTitle(counterTool(kind))} 추천';

  // Turret Popover
  String get upgradeLabel => en ? 'Upgrade' : '강화';
  String get maxLevelLabel => en ? 'MAX' : '최대 강화';
  String get retireLabel => en ? 'Sell' : '철거';
  String swapLabel(GuardTool tool, int net) => net > 0
      ? '${toolTitle(tool)} -$net'
      : net < 0
      ? '${toolTitle(tool)} +${-net}'
      : '${toolTitle(tool)} 0';
  String get closeLabel => en ? 'Close' : '닫기';

  // Friendly Interactive Tutorial
  String tutorialStepTitle(int stepIndex, {bool drill = false}) =>
      switch (stepIndex) {
        0 => en ? '1/4 · Defend the Core' : '1/4 · 경로 확인',
        1 when drill => en ? '1/4 · Place Test' : '1/4 · 테스트 배치',
        1 => en ? '2/4 · Place Test Turret' : '2/4 · 테스트 배치',
        2 => en ? '3/4 · Launch Wave 1' : '3/4 · 첫 웨이브',
        3 => en ? '4/4 · Upgrade a Turret' : '4/4 · 포탑 강화',
        4 => en ? '2/4 · Place Review' : '2/4 · 리뷰 배치',
        _ => en ? '4/4 · Place Sandbox' : '4/4 · 샌드박스 배치',
      };
  String tutorialStepGuide(int stepIndex) => switch (stepIndex) {
    0 =>
      en
          ? 'Bugs enter from 6 portals and march to the center rocket core. Check the mini bug icon under each portal!'
          : '여섯 진입구의 버그가 중앙 로켓 본부로 몰려옵니다. 포털 아래 미니 버그 아이콘으로 다가올 적을 미리 보세요!',
    1 =>
      en
          ? 'Match the green Regression badge. Pick Test, then tap A.'
          : '초록 회귀 오류에는 테스트. 테스트를 골라 A에 놓으세요.',
    2 =>
      en
          ? 'Great! Now press Start below to watch your Test turret counter the first wave.'
          : '잘했어요! 이제 아래 [시작] 버튼을 눌러 테스트 포탑이 회귀 버그를 막는 모습을 확인하세요.',
    3 =>
      en
          ? 'Tap the A turret and choose Upgrade to reach Lv.2.'
          : 'A 포탑을 누르고 [강화]를 눌러 Lv.2로 올리세요.',
    4 =>
      en
          ? 'Match the blue Logic Bug badge. Pick Review, then tap B.'
          : '파란 판단 오류에는 리뷰. 리뷰를 골라 B에 놓으세요.',
    _ =>
      en
          ? 'Match the purple Config Bug badge. Pick Sandbox, then tap C.'
          : '보라 환경 오류에는 샌드박스. 골라서 C에 놓으세요.',
  };
  String tutorialStatusHint(int stepIndex) => switch (stepIndex) {
    0 =>
      en
          ? 'Follow the 3 approaches from the 6 portals to the central Release Core.'
          : '여섯 진입구에서 중앙 릴리스 본부로 이어지는 세 경로를 확인하세요.',
    1 =>
      en
          ? 'Select the Test turret and tap Socket A.'
          : '테스트 포탑을 고르고 A 길 배치 칸을 누르세요.',
    2 =>
      en
          ? 'Start Wave 1 to watch the Test turret counter Regression bugs.'
          : '첫 웨이브를 시작해 테스트 포탑이 회귀 오류를 막는 모습을 보세요.',
    3 =>
      en
          ? 'Upgrades raise damage, even against other bug types.'
          : '강화하면 다른 유형의 오류에도 피해량이 올라가요.',
    _ => tutorialStepGuide(stepIndex),
  };
  String tutorialPointerDeploy(GuardTool tool) =>
      en ? 'Place ${toolTitle(tool)} here' : '여기에 ${toolTitle(tool)} 배치';
  String get tutorialUpgrade => en ? 'Upgrade A' : 'A 포탑 강화';
  String tutorialWaitDeploy(int lane) =>
      en ? 'Place on ${"ABC"[lane]}' : '${"ABC"[lane]} 길에 배치';
  String get tutorialSkip => en ? 'Skip' : '건너뛰기';
  String get tutorialNextRoute => en ? 'Next →' : '경로 확인';

  // Status ticker
  String statusReady() => en
      ? 'Check portal bug icons, pick a matching turret, and tap a glowing socket.'
      : '포털 예고 버그를 보고 상성에 맞는 포탑을 추천 소켓에 배치하세요.';
  String statusPaused(bool compact) => compact
      ? (en ? 'Press Resume to continue.' : '계속을 누르면 방어가 재개됩니다.')
      : (en
            ? 'Deploy or upgrade turrets, then press Resume.'
            : '포탑을 배치할 수 있어요. 계속을 누르면 방어가 재개됩니다.');
  String get statusApproaching =>
      en ? 'A bug is approaching the core gate!' : '몬스터가 본부 문에 접근하고 있어요.';
  String statusDeployed(int lane, GuardTool tool) => en
      ? 'Placed ${toolTitle(tool)} on ${laneName(lane)}'
      : '${laneName(lane)} 경로에 ${toolTitle(tool)} 배치';
  String statusReleaseReady(String msg) => en
      ? 'Release Ready · ${translateEngineMessage(msg)}'
      : '릴리스 준비 완료 · $msg';
  String statusReleaseHold(String msg) =>
      en ? 'Release Hold · ${translateEngineMessage(msg)}' : '릴리스 보류 · $msg';

  String translateEngineMessage(String raw) {
    if (!en) return raw;
    if (raw.startsWith('도구를 배치하고')) {
      return 'Deploy turrets and prepare for the first wave.';
    }
    if (raw.startsWith('크레딧이 부족해요')) return 'Not enough credits.';
    if (raw.startsWith('강화할 크레딧이 부족해요')) {
      return 'Not enough credits to upgrade.';
    }
    if (raw.startsWith('이미 같은 도구가')) {
      return 'Same turret is already placed here.';
    }
    if (raw.startsWith('테스트를 고르고 A 길에')) {
      return 'Select Test and tap Socket A.';
    }
    if (raw.startsWith('1단계 시작: ')) {
      return 'Wave 1: ${waveTitle(raw.substring('1단계 시작: '.length))}';
    }
    final wavePrep = RegExp(r'^(\d+)웨이브 준비').firstMatch(raw);
    if (wavePrep != null) {
      return 'Wave ${wavePrep.group(1)} Ready: place turrets and press Resume.';
    }
    final stagePrep = RegExp(r'^(\d+)단계 준비: (.+) \(\+2 크레딧\)$').firstMatch(raw);
    if (stagePrep != null) {
      return 'Wave ${stagePrep.group(1)} Ready: ${waveTitle(stagePrep.group(2)!)} (+2 cr)';
    }
    final blocked = RegExp(r'^위협 (\d+)건을 막았어요\. \+(\d+) 크레딧$').firstMatch(raw);
    if (blocked != null) {
      return 'Blocked ${blocked.group(1)} bug(s) (+${blocked.group(2)} cr)';
    }
    final leaked = RegExp(r'^위협 (\d+)건이 통과했어요\. 무결성 -(\d+)$').firstMatch(raw);
    if (leaked != null) {
      return '${leaked.group(1)} bug(s) breached the core (-${leaked.group(2)} HP)';
    }
    final upg = RegExp(r'^(\d+)번 포탑 Lv\.(\d+) 강화 · (\d+) 크레딧 사용$')
        .firstMatch(raw);
    if (upg != null) {
      return 'Lane ${upg.group(1)} upgraded to Lv.${upg.group(2)} (-${upg.group(3)} cr)';
    }
    final swap = RegExp(r'^(\d+)번 포탑 교체 · (\d+) 크레딧 환불$').firstMatch(raw);
    if (swap != null) {
      return 'Swapped turret on Lane ${swap.group(1)} (+${swap.group(2)} refund)';
    }
    final ret = RegExp(r'^(\d+)번 포탑 철거 · (\d+) 크레딧 환불$').firstMatch(raw);
    if (ret != null) {
      return 'Sold turret on Lane ${ret.group(1)} (+${ret.group(2)} cr)';
    }
    final hotfix = RegExp(r'^(\d+)번 길 핫픽스').firstMatch(raw);
    if (hotfix != null) {
      return 'Hotfix active on Lane ${hotfix.group(1)} · 50% slow!';
    }
    if (raw.startsWith('릴리스를 지켰어요!')) {
      return 'Release protected! Core intact.';
    }
    if (raw.startsWith('릴리스가 중단됐어요')) {
      return 'Release halted. Adjust your turret matchups and retry.';
    }
    return raw;
  }

  // Result Screen
  String get resultTitle => en ? 'Mission Result' : '전투 결과';
  String get victoryHeadline => en ? 'Release Ready' : '배포 성공';
  String get defeatHeadline => en ? 'Defense Breached' : '방어선 붕괴';
  String get releaseReadyBadge => en ? 'Release Ready' : '릴리스 준비 완료';
  String get releaseHoldBadge => en ? 'Release Hold' : '릴리스 보류';
  String get viewResultAgain => en ? 'View Result' : '결과 다시 보기';
  String scoreText(int score) => en ? '$score pts' : '$score점';
  String get statBlocked => en ? 'Bugs Blocked' : '차단 위협';
  String get statCore => en ? 'Core Integrity' : '코어 무결성';
  String get statSpent => en ? 'Credits Spent' : '소비 크레딧';
  String gradeBadge(String grade) => en ? 'Rank $grade' : '$grade 등급';
  String lastBreach(String details) =>
      en ? 'Final Breach · $details' : '마지막 침입 · $details';
  String get resultRetry => en ? 'Retry' : '재도전';
  String nextMission(String stage) => en ? 'Next · $stage' : '다음 · $stage';
  String get mainMenu => en ? 'Home' : '메인';

  // Codex & Settings
  String codexEncountered(int count, int total) =>
      en ? 'Discovered $count/$total' : '조우 기록 $count/$total';
  String get codexMatchupsTab => en ? 'Counters & Keys' : '상성과 조작';
  String get codexIntro => en
      ? 'Encounter bugs to reveal names; defeat them to unlock real Flutter issues.'
      : '처음 만나면 이름이, 차단하면 실제 Flutter 이슈가 열립니다.';
  String get undiscovered => en ? 'Undiscovered' : '미조우';
  String get defeatToUnlock => en
      ? 'Defeat this bug in battle to unlock its story.'
      : '전투에서 이 빌런을 차단해 기록을 여세요.';
  String get meetToUnlock =>
      en ? 'Encounter this bug in a mission.' : '작전에서 이 빌런을 만나보세요.';
  String flutterIssueLink(int number) =>
      en ? 'Flutter Record #$number ↗' : 'Flutter 기록 #$number ↗';
  String damageAmount(int dmg) => en ? '$dmg DMG' : '$dmg 피해';
  String get nonMatchNote =>
      en ? 'Non-matching types deal 1 base damage.' : '다른 유형에는 기본 피해 1을 줍니다.';
  String get keyboardControlsTitle => en ? 'Keyboard Controls' : '키보드 조작';
  String get keySelectTurret => en ? 'Select Turret' : '포탑 선택';
  String get keyDeployLane => en ? 'Deploy / Manage' : '배치·관리';
  String get keyStartPause => en ? 'Start · Pause · Resume' : '시작·일시정지·계속';
  String get keyRestart => en ? 'Restart' : '재시작';
  String get keyMute => en ? 'Mute' : '음소거';
  String get keySpeed => en ? 'Speed' : '배속';

  String musicVolume(int pct) => en ? 'Music $pct%' : '배경 음악 $pct%';
  String sfxVolume(int pct) => en ? 'SFX $pct%' : '효과음 $pct%';
  String get resetTutorial => en ? 'Replay Tutorial' : '튜토리얼 초기화';
  String get tutorialArmed =>
      en ? 'Tutorial enabled on next First Release' : '다음 첫 배포에서 튜토리얼 시작';
  String versionFooter(String version) => en
      ? 'v$version · Progress and settings are stored locally on this device.'
      : '버전 $version · 게임 기록과 설정은 이 기기에 저장합니다.';
  String get privacyPolicy => en ? 'Privacy Policy' : '개인정보 처리방침';
  String get privacyDetails => en
      ? 'The game has no account, ads, or analytics, and does not collect or '
            'send personal data. Scores, progress, and settings are saved on '
            'your device. To remove them, clear the app’s data or delete the '
            'app. Your device’s backup settings may retain copies.\n\n'
            'Opening an issue from the Bug Codex takes you to GitHub in your '
            'browser, where GitHub’s privacy policy applies.'
      : '게임은 계정, 광고 또는 분석 도구를 사용하지 않으며 개인정보를 수집하거나 전송하지 않습니다. '
            '점수, 진행 기록과 설정은 기기에 저장됩니다. 앱 데이터를 지우거나 앱을 삭제하면 기기에서 '
            '지울 수 있습니다. 기기 백업 설정에 따라 복사본이 남을 수 있습니다.\n\n'
            '버그 도감에서 이슈를 열면 브라우저에서 GitHub로 이동하며, 해당 사이트의 개인정보 처리방침이 적용됩니다.';
  String get storageError =>
      en ? 'Local storage is unavailable.' : '로컬 저장소에 접근할 수 없어요.';
  String get openSourceLicenses => en ? 'Open Source Licenses' : '오픈소스 라이선스';

  // 12 Flutter Villains (KO & EN)
  String villainTitle(Villain v) => !en
      ? v.title
      : switch (v) {
          Villain.stutter => 'Jank Hopper',
          Villain.loop => 'Loop Ring',
          Villain.overflow => 'Overflow Bumper',
          Villain.cursor => 'Runaway Cursor',
          Villain.swap => 'Touch Swapper',
          Villain.key => 'Key Eater',
          Villain.residue => 'Hero Residue',
          Villain.shield => 'Lagging Clip',
          Villain.ink => 'Ink Chameleon',
          Villain.blank => 'Blank Ghost',
          Villain.cache => 'Stale Cache Vault',
          Villain.fold => 'Fold Captain',
        };

  String villainHistory(Villain v) => !en
      ? v.history
      : switch (v) {
          Villain.stutter =>
            'First-run shader compilation jank that caused animation stutters.',
          Villain.loop => 'Regression causing repeated animation exceptions after web hot restart.',
          Villain.overflow =>
            'Controls overlapping inside narrow widget previews.',
          Villain.cursor =>
            'Text input cursor escaping outside its text field bounds.',
          Villain.swap =>
            'Android multi-touch coordinates swapping between pointers.',
          Villain.key =>
            'Keyboard events intercepted where no focus was active.',
          Villain.residue =>
            'Memory leak left behind by Hero transition widgets.',
          Villain.shield =>
            'Clip region lagging one frame behind during scrolling.',
          Villain.ink => 'Impeller rendering emoji colors inaccurately.',
          Villain.blank => 'App freezing on a blank screen on iOS 15.',
          Villain.cache => 'Web service worker caching error responses.',
          Villain.fold =>
            'Navigation bar collapse animation failing to finish.',
        };
}
