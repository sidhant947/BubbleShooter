import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bubbleshooter/ui/core/services/haptic_service.dart';
import 'package:bubbleshooter/ui/core/widgets/tangible_button.dart';
import 'package:bubbleshooter/ui/features/game/views/game_view.dart';
import 'package:bubbleshooter/ui/providers.dart';

class LevelSelectView extends ConsumerStatefulWidget {
  const LevelSelectView({super.key});

  @override
  ConsumerState<LevelSelectView> createState() => _LevelSelectViewState();
}

class _LevelSelectViewState extends ConsumerState<LevelSelectView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(homeViewModelProvider.notifier).loadProgress(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeViewModelProvider);
    final skin = ref.watch(currentSkinProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final highestCompleted = state.progress?.highestLevelCompleted ?? 0;
    final currentLevel = state.progress?.currentLevel ?? 1;
    final int totalLevelsToShow = currentLevel + 10;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 1.25,
            colors: skin.bgGradient,
            stops: const [0.0, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    ExpressiveIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Levels',
                          style: textTheme.headlineMedium,
                        ),
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          Icons.emoji_events_rounded,
                          color: scheme.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$highestCompleted Completed',
                              style: textTheme.titleMedium,
                            ),
                            Text(
                              'Next up: Level $currentLevel',
                              style: textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: ShapeDecoration(
                          color: scheme.primary,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          'LVL $currentLevel',
                          style: textTheme.labelMedium?.copyWith(
                            color: scheme.onPrimary,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.96,
                  ),
                  itemCount: totalLevelsToShow,
                  itemBuilder: (context, index) {
                    final levelNumber = index + 1;
                    final isCompleted = levelNumber <= highestCompleted;
                    final isCurrent = levelNumber == currentLevel;
                    final isLocked = levelNumber > currentLevel;

                    return _buildLevelCard(
                      context,
                      levelNumber: levelNumber,
                      isCompleted: isCompleted,
                      isCurrent: isCurrent,
                      isLocked: isLocked,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLevelCard(
    BuildContext context, {
    required int levelNumber,
    required bool isCompleted,
    required bool isCurrent,
    required bool isLocked,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final isGodBoss = levelNumber % 10 == 0;
    final isMiniBoss = !isGodBoss && levelNumber % 5 == 0;

    final Color bossColor = isGodBoss
        ? const Color(0xFFEF4444)
        : const Color(0xFFF59E0B);

    Color cardBg;
    Color borderColor;
    double borderRadius = 20;
    Widget content;

    if (isCompleted) {
      cardBg = scheme.surfaceContainerHighest;
      borderColor = (isGodBoss || isMiniBoss)
          ? bossColor.withValues(alpha: 0.7)
          : scheme.primary.withValues(alpha: 0.45);
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$levelNumber',
            style: textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 4),
          Icon(
            isGodBoss
                ? Icons.workspace_premium_rounded
                : (isMiniBoss
                    ? Icons.military_tech_rounded
                    : Icons.check_circle_rounded),
            size: 16,
            color: (isGodBoss || isMiniBoss) ? bossColor : scheme.primary,
          ),
        ],
      );
    } else if (isCurrent) {
      cardBg = scheme.primary;
      borderColor = (isGodBoss || isMiniBoss) ? bossColor : scheme.primary;
      borderRadius = 24;
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$levelNumber',
            style: textTheme.titleMedium?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Icon(
            isGodBoss
                ? Icons.local_fire_department_rounded
                : (isMiniBoss
                    ? Icons.star_rate_rounded
                    : Icons.play_arrow_rounded),
            size: 16,
            color: scheme.onPrimary,
          ),
        ],
      );
    } else {
      cardBg = scheme.surfaceContainerLow.withValues(alpha: 0.65);
      borderColor = (isGodBoss || isMiniBoss)
          ? bossColor.withValues(alpha: 0.4)
          : scheme.outlineVariant;
      borderRadius = 18;
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isGodBoss
                ? Icons.local_fire_department_outlined
                : (isMiniBoss
                    ? Icons.shield_outlined
                    : Icons.lock_outline_rounded),
            size: 16,
            color: (isGodBoss || isMiniBoss)
                ? bossColor.withValues(alpha: 0.8)
                : scheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 3),
          Text(
            '$levelNumber',
            style: textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: !isLocked
          ? () async {
              HapticService.selectionClick();
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => GameView(levelNumber: levelNumber),
                ),
              );
              ref.read(homeViewModelProvider.notifier).loadProgress();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(borderRadius),
          border: Border.all(
            color: borderColor,
            width: isCurrent || isGodBoss || isMiniBoss ? 2.0 : 1.0,
          ),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: 0.35),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: content,
      ),
    );
  }
}
