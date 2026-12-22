import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:bubbleshooter/domain/models/app_skin.dart';
import 'package:bubbleshooter/domain/models/bubble.dart';
import 'package:bubbleshooter/ui/core/widgets/balloon_widget.dart';
import 'package:bubbleshooter/ui/core/widgets/tangible_button.dart';
import 'package:bubbleshooter/ui/features/game/views/game_view.dart';
import 'package:bubbleshooter/ui/features/level_select/views/level_select_view.dart';
import 'package:bubbleshooter/ui/features/settings/views/settings_view.dart';
import 'package:bubbleshooter/ui/providers.dart';

class HomeView extends ConsumerStatefulWidget {
  const HomeView({super.key});

  @override
  ConsumerState<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends ConsumerState<HomeView>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(homeViewModelProvider.notifier).loadProgress();
    });

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 10.0, end: 26.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  Widget _buildBubbleTrio(AppSkin skin, double size) {
    return SizedBox(
      width: size * 1.65,
      height: size * 1.35,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          AnimatedBuilder(
            animation: _glowAnimation,
            builder: (context, child) {
              return Container(
                width: size * 1.15,
                height: size * 1.15,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: skin.glowColor.withValues(alpha: 0.42),
                      blurRadius: _glowAnimation.value * 1.8,
                      spreadRadius: _glowAnimation.value * 0.55,
                    ),
                  ],
                ),
              );
            },
          ),
          Positioned(
            left: 0,
            bottom: 0,
            child: BalloonWidget(
              color: BubbleColor.blue,
              size: size * 0.72,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: BalloonWidget(
              color: BubbleColor.yellow,
              size: size * 0.72,
            ),
          ),
          Positioned(
            top: 0,
            child: BalloonWidget(
              color: BubbleColor.red,
              size: size * 0.9,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeViewModelProvider);
    final skin = ref.watch(currentSkinProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ExpressiveIconButton(
                      icon: Icons.star_rounded,
                      tooltip: 'Star on GitHub',
                      onTap: () => _launchUrl(
                        'https://github.com/sidhant947/BubbleShooter',
                      ),
                    ),
                    if (state.progress != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: ShapeDecoration(
                          color: scheme.surfaceContainerHigh,
                          shape: StadiumBorder(
                            side: BorderSide(color: scheme.outlineVariant),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.bolt_rounded,
                              size: 16,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'LEVEL ${state.progress!.currentLevel}',
                              style: textTheme.labelLarge?.copyWith(
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    ExpressiveIconButton(
                      icon: Icons.favorite_rounded,
                      tooltip: 'Support',
                      onTap: () => _launchUrl('https://ko-fi.com/sidhant947'),
                    ),
                  ],
                ),
                const Spacer(flex: 3),
                _buildBubbleTrio(skin, 78),
                const SizedBox(height: 22),
                Text(
                  'Bubble Shooter',
                  textAlign: TextAlign.center,
                  style: textTheme.displayLarge,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: ShapeDecoration(
                    color: scheme.surfaceContainerHigh.withValues(alpha: 0.85),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'POPPING PUZZLE',
                    style: textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const Spacer(flex: 4),
                TangibleButton(
                  text: 'Play',
                  icon: Icons.play_arrow_rounded,
                  height: 52,
                  onPressed: state.isLoading
                      ? null
                      : () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => GameView(
                                levelNumber:
                                    state.progress?.currentLevel ?? 1,
                              ),
                            ),
                          );
                          ref
                              .read(homeViewModelProvider.notifier)
                              .loadProgress();
                        },
                ),
                const SizedBox(height: 12),
                TangibleButton(
                  text: 'Levels',
                  icon: Icons.grid_view_rounded,
                  isSecondary: true,
                  height: 46,
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LevelSelectView(),
                      ),
                    );
                    ref.read(homeViewModelProvider.notifier).loadProgress();
                  },
                ),
                const SizedBox(height: 12),
                TangibleButton(
                  text: 'Zen Mode',
                  icon: Icons.spa_rounded,
                  isSecondary: true,
                  height: 46,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const GameView(isZenMode: true),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TangibleButton(
                  text: 'Settings',
                  icon: Icons.tune_rounded,
                  isSecondary: true,
                  height: 46,
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const SettingsView(),
                    ),
                  ),
                ),
                const Spacer(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
