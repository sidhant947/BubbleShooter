import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bubbleshooter/domain/models/app_skin.dart';
import 'package:bubbleshooter/domain/models/bubble.dart';
import 'package:bubbleshooter/ui/core/services/haptic_service.dart';
import 'package:bubbleshooter/ui/core/widgets/balloon_widget.dart';
import 'package:bubbleshooter/ui/core/widgets/tangible_button.dart';
import 'package:bubbleshooter/ui/providers.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key});

  static const List<Color> _palettePresets = [
    Color(0xFFEF4444),
    Color(0xFFF43F5E),
    Color(0xFFEC4899),
    Color(0xFF9333EA),
    Color(0xFF6366F1),
    Color(0xFF2563EB),
    Color(0xFF06B6D4),
    Color(0xFF14B8A6),
    Color(0xFF16A34A),
    Color(0xFF84CC16),
    Color(0xFFEAB308),
    Color(0xFFF97316),
  ];

  static String _toHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return rgb.toRadixString(16).padLeft(6, '0').toUpperCase();
  }

  void _showColorEditDialog(
    BuildContext context,
    WidgetRef ref,
    BubbleColor bubbleColor,
  ) {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final controller = TextEditingController(text: _toHex(bubbleColor.color));
    Color previewColor = bubbleColor.color;
    String? errorText;

    showDialog(
      context: context,
      builder: (dialogContext) {
        final scheme = Theme.of(dialogContext).colorScheme;
        final textTheme = Theme.of(dialogContext).textTheme;

        return StatefulBuilder(
          builder: (context, setState) {
            void onTextChanged(String text) {
              final clean = text.replaceAll('#', '').trim();
              if (clean.length == 6) {
                final val = int.tryParse(clean, radix: 16);
                if (val != null) {
                  setState(() {
                    previewColor = Color(int.parse('FF$clean', radix: 16));
                    errorText = null;
                  });
                  return;
                }
              }
              setState(() {
                errorText = 'Enter 6 hex digits';
              });
            }

            return Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 24,
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Edit Color', style: textTheme.headlineMedium),
                      const SizedBox(height: 18),
                      BalloonWidget(
                        color: bubbleColor,
                        customColor: previewColor,
                        size: 68,
                      ),
                      const SizedBox(height: 18),
                      TextField(
                        controller: controller,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 6,
                        style: textTheme.titleLarge?.copyWith(
                          letterSpacing: 1.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                        decoration: InputDecoration(
                          prefixText: '# ',
                          prefixStyle: textTheme.titleLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          counterText: '',
                          filled: true,
                          fillColor: scheme.surfaceContainerLow,
                          errorText: errorText,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: scheme.outlineVariant,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: scheme.outlineVariant,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(
                              color: scheme.primary,
                              width: 2,
                            ),
                          ),
                        ),
                        onChanged: onTextChanged,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: _palettePresets.map((preset) {
                          final isSelected =
                              previewColor.toARGB32() == preset.toARGB32();
                          return GestureDetector(
                            onTap: () {
                              HapticService.selectionClick();
                              setState(() {
                                previewColor = preset;
                                controller.text = _toHex(preset);
                                errorText = null;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: preset,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white24,
                                  width: isSelected ? 2.5 : 1.0,
                                ),
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 22),
                      TangibleButton(
                        text: 'Save Color',
                        height: 50,
                        onPressed: errorText == null
                            ? () {
                                HapticService.selectionClick();
                                settingsRepo.updateBubbleColor(
                                  bubbleColor,
                                  previewColor,
                                );
                                Navigator.pop(dialogContext);
                              }
                            : null,
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildToggleRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: scheme.primary, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              const SizedBox(height: 1),
              Text(subtitle, style: textTheme.bodyMedium),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentSkin = ref.watch(currentSkinProvider);
    final settingsRepo = ref.watch(settingsRepositoryProvider);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    ref.watch(colorblindModeProvider);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 1.25,
            colors: currentSkin.bgGradient,
            stops: const [0.0, 0.65, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
                          'Settings',
                          style: textTheme.headlineMedium,
                        ),
                      ),
                    ),
                    const SizedBox(width: 42),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        children: [
                          _buildToggleRow(
                            context,
                            icon: Icons.volume_up_rounded,
                            title: 'Sound Effects',
                            subtitle: 'Synthesized pops, bounces, and chimes',
                            value: ref.watch(soundEnabledProvider),
                            onChanged: (v) => settingsRepo.setSoundEnabled(v),
                          ),
                          const Divider(height: 22),
                          _buildToggleRow(
                            context,
                            icon: Icons.vibration_rounded,
                            title: 'Haptic Feedback',
                            subtitle: 'Vibrate on shots, bounces, and pops',
                            value: ref.watch(hapticsEnabledProvider),
                            onChanged: (v) => settingsRepo.setHapticsEnabled(v),
                          ),
                          const Divider(height: 22),
                          _buildToggleRow(
                            context,
                            icon: Icons.contrast_rounded,
                            title: 'Colorblind Symbols',
                            subtitle: 'Show distinct shapes inside bubbles',
                            value: ref.watch(colorblindModeProvider),
                            onChanged: (v) => settingsRepo.setColorblindMode(v),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Themes',
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleLarge,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: ShapeDecoration(
                                  color: scheme.surfaceContainerHighest,
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  '${AppSkin.allSkins.length} styles',
                                  style: textTheme.labelMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 60,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: AppSkin.allSkins.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                final skin = AppSkin.allSkins[index];
                                final isSelected = skin.id == currentSkin.id;

                                return GestureDetector(
                                  onTap: () {
                                    HapticService.selectionClick();
                                    settingsRepo.setSkin(skin);
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    width: 58,
                                    height: 58,
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        isSelected ? 20 : 29,
                                      ),
                                      border: Border.all(
                                        color: isSelected
                                            ? skin.primaryColor
                                            : scheme.outlineVariant,
                                        width: isSelected ? 2.5 : 1.2,
                                      ),
                                      boxShadow: isSelected
                                          ? [
                                              BoxShadow(
                                                color: skin.glowColor
                                                    .withValues(alpha: 0.45),
                                                blurRadius: 12,
                                                spreadRadius: 1,
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          isSelected ? 16 : 25,
                                        ),
                                        gradient: RadialGradient(
                                          colors: [
                                            skin.previewColor,
                                            skin.accentColor,
                                            skin.bgGradient.first,
                                          ],
                                        ),
                                      ),
                                      child: isSelected
                                          ? Icon(
                                              Icons.check_rounded,
                                              size: 24,
                                              color: skin.headingColor,
                                            )
                                          : null,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            currentSkin.name,
                            style: textTheme.titleMedium?.copyWith(
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentSkin.description,
                            style: textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Bubble Colors',
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.titleLarge,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: ShapeDecoration(
                                  color: scheme.surfaceContainerHighest,
                                  shape: const StadiumBorder(),
                                ),
                                child: Text(
                                  '${BubbleColor.values.length} colors',
                                  style: textTheme.labelMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap any bubble to customize its color',
                            style: textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 14),
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.84,
                            ),
                            itemCount: BubbleColor.values.length,
                            itemBuilder: (context, index) {
                              final bubbleColor = BubbleColor.values[index];
                              final hex = _toHex(bubbleColor.color);

                              return GestureDetector(
                                onTap: () {
                                  HapticService.selectionClick();
                                  _showColorEditDialog(
                                    context,
                                    ref,
                                    bubbleColor,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                    horizontal: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerLow
                                        .withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: scheme.outlineVariant,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      BalloonWidget(
                                        color: bubbleColor,
                                        size: 30,
                                      ),
                                      const SizedBox(height: 4),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '#$hex',
                                          style:
                                              textTheme.labelMedium?.copyWith(
                                            fontSize: 10,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          TangibleButton(
                            text: 'Reset Bubble Colors',
                            icon: Icons.restart_alt_rounded,
                            isSecondary: true,
                            height: 44,
                            onPressed: () {
                              HapticService.lightImpact();
                              settingsRepo.resetBubbleColors();
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
