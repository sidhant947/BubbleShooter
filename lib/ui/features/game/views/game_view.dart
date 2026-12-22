import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bubbleshooter/ui/core/services/haptic_service.dart';
import 'package:bubbleshooter/ui/core/widgets/tangible_button.dart';
import 'package:bubbleshooter/ui/features/game/flame/bubble_shooter_game.dart';
import 'package:bubbleshooter/ui/features/game/view_models/game_view_model.dart';
import 'package:bubbleshooter/ui/providers.dart';

class GameView extends ConsumerStatefulWidget {
  const GameView({
    super.key,
    this.levelNumber = 1,
    this.isZenMode = false,
  });

  final int levelNumber;
  final bool isZenMode;

  @override
  ConsumerState<GameView> createState() => _GameViewState();
}

class _GameViewState extends ConsumerState<GameView> {
  BubbleShooterFlameGame? _flameGame;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (widget.isZenMode) {
        ref.read(gameViewModelProvider.notifier).loadZenMode();
      } else {
        ref.read(gameViewModelProvider.notifier).loadLevel(widget.levelNumber);
      }
      _initGame();
    });
  }

  void _initGame() {
    final skin = ref.read(currentSkinProvider);
    final vm = ref.read(gameViewModelProvider.notifier);

    _flameGame = BubbleShooterFlameGame(
      levelNumber: widget.levelNumber,
      skin: skin,
      isZenMode: widget.isZenMode,
      onShotsChanged: (shots) {
        if (!mounted) return;
        vm.updateShots(shots, canUndo: _flameGame?.canUndo() ?? false);
      },
      onLevelCleared: () {
        if (!mounted) return;
        vm.onLevelCompleted();
      },
      onGameOver: (reason) {
        if (!mounted) return;
        vm.onGameOver(reason);
      },
      onHapticShoot: () => HapticService.selectionClick(),
      onHapticPop: () => HapticService.heavyImpact(),
      onHapticBounce: () => HapticService.lightImpact(),
    );
    setState(() {});
  }

  void _onLevelComplete(GameViewModelState state) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        final textTheme = Theme.of(dialogContext).textTheme;

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    size: 44,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 18),
                Text('Level Cleared!', style: textTheme.headlineLarge),
                const SizedBox(height: 6),
                Text(
                  'Great shot. Ready for the next challenge?',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                TangibleButton(
                  text: 'Next Level',
                  icon: Icons.arrow_forward_rounded,
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    final nextLvl = state.levelNumber + 1;
                    ref.read(gameViewModelProvider.notifier).loadLevel(nextLvl);
                    _flameGame?.startLevel(nextLvl);
                  },
                ),
                const SizedBox(height: 10),
                TangibleButton(
                  text: 'Home',
                  icon: Icons.home_rounded,
                  isSecondary: true,
                  height: 50,
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
                const SizedBox(height: 10),
                TangibleButton(
                  text: 'Buy Me a Coffee',
                  icon: Icons.coffee_rounded,
                  isSecondary: true,
                  height: 50,
                  onPressed: () {
                    final uri = Uri.parse('https://ko-fi.com/sidhant947');
                    launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showGameOverDialog(String reason) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        final textTheme = Theme.of(dialogContext).textTheme;

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Icon(
                    Icons.highlight_off_rounded,
                    size: 44,
                    color: scheme.onErrorContainer,
                  ),
                ),
                const SizedBox(height: 18),
                Text('Game Over', style: textTheme.headlineLarge),
                const SizedBox(height: 8),
                Text(
                  reason,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                TangibleButton(
                  text: 'Retry',
                  icon: Icons.refresh_rounded,
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    final state = ref.read(gameViewModelProvider);
                    if (widget.isZenMode || state.isZenMode) {
                      ref.read(gameViewModelProvider.notifier).loadZenMode();
                      _flameGame?.startLevel(0);
                    } else {
                      final lvl = state.levelNumber;
                      ref.read(gameViewModelProvider.notifier).loadLevel(lvl);
                      _flameGame?.startLevel(lvl);
                    }
                  },
                ),
                const SizedBox(height: 10),
                TangibleButton(
                  text: 'Home',
                  icon: Icons.home_rounded,
                  isSecondary: true,
                  height: 50,
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showPauseDialog(GameViewModelState state) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        final textTheme = Theme.of(dialogContext).textTheme;

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.pause_rounded,
                    size: 36,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Text('Paused', style: textTheme.headlineLarge),
                const SizedBox(height: 4),
                Text(
                  state.isZenMode
                      ? 'Zen Mode'
                      : 'Level ${state.levelNumber}',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 22),
                TangibleButton(
                  text: 'Resume',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => Navigator.pop(dialogContext),
                ),
                const SizedBox(height: 10),
                TangibleButton(
                  text: 'Restart',
                  icon: Icons.refresh_rounded,
                  isSecondary: true,
                  height: 46,
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    if (state.isZenMode) {
                      ref.read(gameViewModelProvider.notifier).loadZenMode();
                      _flameGame?.startLevel(0);
                    } else {
                      ref
                          .read(gameViewModelProvider.notifier)
                          .loadLevel(state.levelNumber);
                      _flameGame?.startLevel(state.levelNumber);
                    }
                  },
                ),
                const SizedBox(height: 10),
                TangibleButton(
                  text: 'Home',
                  icon: Icons.home_rounded,
                  isSecondary: true,
                  height: 46,
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(gameViewModelProvider);
    final skin = ref.watch(currentSkinProvider);
    final scheme = Theme.of(context).colorScheme;

    if (_flameGame != null && _flameGame!.skin != skin) {
      _flameGame!.updateSkin(skin);
    }

    ref.listen<GameViewModelState>(gameViewModelProvider, (prev, next) {
      if (next.isComplete && !(prev?.isComplete ?? false)) {
        Future.delayed(const Duration(milliseconds: 300), () {
          if (mounted) {
            _onLevelComplete(next);
          }
        });
      }

      if (next.isGameOver && !(prev?.isGameOver ?? false)) {
        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted) {
            _showGameOverDialog(next.gameOverReason ?? 'Level Failed');
          }
        });
      }
    });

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
          child: Stack(
            children: [
              Positioned.fill(
                child: _flameGame == null
                    ? const Center(child: CircularProgressIndicator())
                    : ClipRect(
                        child: GameWidget(game: _flameGame!),
                      ),
              ),
              Positioned(
                bottom: 8,
                left: 10,
                child: ExpressiveIconButton(
                  icon: Icons.pause_rounded,
                  size: 36,
                  iconSize: 18,
                  tooltip: 'Pause',
                  backgroundColor:
                      scheme.surfaceContainerHigh.withValues(alpha: 0.85),
                  onTap: () => _showPauseDialog(state),
                ),
              ),
              Positioned(
                bottom: 8,
                right: 10,
                child: ExpressiveIconButton(
                  icon: Icons.undo_rounded,
                  size: 36,
                  iconSize: 18,
                  tooltip: 'Undo',
                  enabled: state.canUndo,
                  backgroundColor:
                      scheme.surfaceContainerHigh.withValues(alpha: 0.85),
                  onTap: () => _flameGame?.undo(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
