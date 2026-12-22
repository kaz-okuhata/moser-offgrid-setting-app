import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/watch_models.dart';
import '../../../../core/i18n.dart';
import '../../../../core/moser_icons.dart';
import '../../../../core/theme.dart';

class DeviceInfoCard extends StatelessWidget {
  const DeviceInfoCard({
    super.key,
    required this.info,
    required this.strings,
    required this.palette,
  });

  final WatchDeviceInfo? info;
  final AppStrings strings;
  final MoserPalette palette;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      if (info?.manufacturer != null && info!.manufacturer!.isNotEmpty) ('Manufacturer', info!.manufacturer!),
      if (info?.model != null && info!.model!.isNotEmpty) ('Model', info!.model!),
      if (info?.firmware != null && info!.firmware!.isNotEmpty) ('Firmware', info!.firmware!),
      if (info?.hardware != null && info!.hardware!.isNotEmpty) ('Hardware', info!.hardware!),
      if (info?.software != null && info!.software!.isNotEmpty) ('Software', info!.software!),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                MoserIcon(MoserSvgs.clock, size: 15, color: palette.accent),
                const SizedBox(width: 6),
                Text(strings.devInfoTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted)),
              ],
            ),
            const SizedBox(height: 10),
            if (rows.isEmpty)
              Text(
                strings.devConnectHint,
                style: const TextStyle(fontSize: 12, color: MoserPalette.muted, height: 1.45),
              )
            else
              for (var i = 0; i < rows.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(rows[i].$1, style: const TextStyle(fontSize: 12.5, color: MoserPalette.muted)),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          rows[i].$2,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < rows.length - 1) const Divider(height: 1, color: MoserPalette.border),
              ],
          ],
        ),
      ),
    );
  }
}
