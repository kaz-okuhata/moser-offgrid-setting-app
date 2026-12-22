import 'package:material_ui/material_ui.dart';

import '../../../../../data/services/tip_jar_service.dart';
import '../../../../core/i18n.dart';
import '../../../../core/moser_icons.dart';
import '../../../../core/theme.dart';

class TipJarCard extends StatelessWidget {
  const TipJarCard({
    super.key,
    required this.supportedPlatform,
    required this.storeLoaded,
    required this.loading,
    required this.tiers,
    required this.buyingTipId,
    required this.statusMsg,
    required this.statusSuccess,
    required this.strings,
    required this.palette,
    required this.onReload,
    required this.onSelectTier,
  });

  final bool supportedPlatform;
  final bool storeLoaded;
  final bool loading;
  final List<TipTier> tiers;
  final String? buyingTipId;
  final String? statusMsg;
  final bool statusSuccess;
  final AppStrings strings;
  final MoserPalette palette;
  final VoidCallback onReload;
  final ValueChanged<TipTier> onSelectTier;

  @override
  Widget build(BuildContext context) {
    if (!supportedPlatform) return const SizedBox.shrink();

    String labelFor(String id) {
      return switch (id) {
        TipJarService.coffeeId => strings.tipCoffee,
        TipJarService.lunchId => strings.tipLunch,
        _ => strings.tipPatron,
      };
    }

    final availableTiers = tiers.where((t) => t.storePrice != null).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                MoserIcon(MoserSvgs.heart, size: 15, color: palette.accent),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    strings.tipTitle,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              strings.tipDesc,
              style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted, height: 1.45),
            ),
            const SizedBox(height: 12),
            if (storeLoaded && availableTiers.isNotEmpty)
              Row(
                children: [
                  for (int i = 0; i < availableTiers.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: buyingTipId != null ? null : () => onSelectTier(availableTiers[i]),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                palette.accent.withValues(alpha: i == 1 ? 0.16 : 0.08),
                                MoserPalette.card2,
                              ],
                            ),
                            border: Border.all(
                              color: palette.accent.withValues(alpha: i == 1 ? 0.55 : 0.28),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                labelFor(availableTiers[i].id),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: MoserPalette.muted,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              if (buyingTipId == availableTiers[i].id)
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: palette.accent,
                                  ),
                                )
                              else
                                Text(
                                  availableTiers[i].storePrice!,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: palette.accent,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              )
            else
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.accent,
                  side: BorderSide(color: palette.accent.withValues(alpha: 0.35)),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: loading ? null : onReload,
                icon: loading
                    ? SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 2, color: palette.accent),
                      )
                    : MoserIcon(MoserSvgs.refresh, size: 14, color: palette.accent),
                label: Text(
                  loading ? '...' : strings.retryBtn,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            if (statusMsg != null) ...[
              const SizedBox(height: 10),
              Text(
                statusMsg!,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: statusSuccess ? palette.accent : MoserPalette.muted,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
