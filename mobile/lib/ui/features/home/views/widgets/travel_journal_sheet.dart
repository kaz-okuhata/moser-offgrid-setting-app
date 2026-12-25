import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/astronomy.dart';
import '../../../../../domain/models/watch_models.dart';
import '../../../../core/i18n.dart';
import '../../../../core/solar_horizon.dart';
import '../../../../core/theme.dart';
import '../../view_models/watch_view_model.dart';

enum _PassportCardFinish { fume, noir }

class TravelJournalSheet extends StatefulWidget {
  const TravelJournalSheet({
    super.key,
    required this.vm,
    required this.strings,
    required this.palette,
  });

  final WatchViewModel vm;
  final AppStrings strings;
  final MoserPalette palette;

  static Future<void> show(
    BuildContext context, {
    required WatchViewModel vm,
    required AppStrings strings,
    required MoserPalette palette,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: MoserPalette.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TravelJournalSheet(vm: vm, strings: strings, palette: palette),
    );
  }

  @override
  State<TravelJournalSheet> createState() => _TravelJournalSheetState();
}

class _TravelJournalSheetState extends State<TravelJournalSheet> with SingleTickerProviderStateMixin {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  int? _selectedYear;
  bool _sharing = false;
  bool _capturing = false;
  bool _is3D = true;
  _PassportCardFinish _finish = _PassportCardFinish.fume;

  // 3D Globe camera rotation in radians (lon, lat), zoom scale & smooth inertia
  double _rotLon = 103.8 * math.pi / 180.0;
  double _rotLat = 18.0 * math.pi / 180.0;
  double _globeScale = 1.0;
  double _baseGlobeScale = 1.0;
  Offset? _lastFocalPoint;
  double _velLon = 0.0;
  double _velLat = 0.0;
  Ticker? _inertiaTicker;
  Duration? _lastTick;

  // 2D Map zoom & pan
  double _mapScale = 1.0;
  double _baseMapScale = 1.0;
  Offset _mapPan = Offset.zero;

  // Lock parent scroll while finger(s) touch the globe/map so gestures never fight.
  int _mapPointerCount = 0;

  void _onMapPointerDelta(int delta) {
    final next = (_mapPointerCount + delta).clamp(0, 10);
    if (next != _mapPointerCount) {
      setState(() => _mapPointerCount = next);
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedYear = DateTime.now().year;
    _centerGlobeOnHome(animate: false);
  }

  @override
  void dispose() {
    _inertiaTicker?.dispose();
    super.dispose();
  }

  void _centerGlobeOnHome({bool animate = true}) {
    final summary = widget.vm.travelJournalSummary(year: _selectedYear);
    final focusIdx = summary.mostVisitedCityIndex ?? widget.vm.activeCity.index;
    final city = kCityByIndex[focusIdx] ?? widget.vm.activeCity;
    final coord = AstronomyInfo.coordinatesForCity(city.name);
    final targetLon = (coord?.lon ?? 103.8) * math.pi / 180.0;
    final targetLat = ((coord?.lat ?? 15.0).clamp(-45.0, 45.0)) * math.pi / 180.0;
    _stopInertia();
    if (!animate) {
      _rotLon = targetLon;
      _rotLat = targetLat;
      _globeScale = 1.0;
      _mapScale = 1.0;
      _mapPan = Offset.zero;
    } else {
      setState(() {
        _rotLon = targetLon;
        _rotLat = targetLat;
        _globeScale = 1.0;
        _mapScale = 1.0;
        _mapPan = Offset.zero;
      });
    }
  }

  void _stepZoom(double factor) {
    _stopInertia();
    setState(() {
      if (_is3D) {
        _globeScale = (_globeScale * factor).clamp(0.85, 3.2);
      } else {
        _mapScale = (_mapScale * factor).clamp(1.0, 3.5);
        if (_mapScale <= 1.01) _mapPan = Offset.zero;
      }
    });
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _stopInertia();
    _lastFocalPoint = details.localFocalPoint;
    _baseGlobeScale = _globeScale;
    _baseMapScale = _mapScale;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    final prev = _lastFocalPoint ?? details.localFocalPoint;
    final delta = details.localFocalPoint - prev;
    _lastFocalPoint = details.localFocalPoint;

    setState(() {
      if (_is3D) {
        if (details.pointerCount >= 2 || (details.scale - 1.0).abs() > 0.005) {
          _globeScale = (_baseGlobeScale * details.scale).clamp(0.85, 3.2);
        }
        final sensitivity = 0.0085 / _globeScale.clamp(0.85, 3.2);
        _rotLon = (_rotLon - delta.dx * sensitivity) % (math.pi * 2);
        _rotLat = (_rotLat + delta.dy * sensitivity * 0.88).clamp(-0.96, 0.96);
      } else {
        if (details.pointerCount >= 2 || (details.scale - 1.0).abs() > 0.005) {
          _mapScale = (_baseMapScale * details.scale).clamp(1.0, 3.5);
        }
        if (_mapScale > 1.01) {
          final maxPan = 130.0 * (_mapScale - 1.0);
          _mapPan = Offset(
            (_mapPan.dx + delta.dx).clamp(-maxPan, maxPan),
            (_mapPan.dy + delta.dy).clamp(-maxPan * 0.7, maxPan * 0.7),
          );
        } else {
          _mapPan = Offset.zero;
        }
      }
    });
  }

  void _handleScaleEnd(ScaleEndDetails details) {
    _lastFocalPoint = null;
    if (_is3D && details.pointerCount == 0) {
      final v = details.velocity.pixelsPerSecond;
      final invScale = 1.0 / _globeScale.clamp(0.85, 3.2);
      _startInertia(v.dx * 0.0065 * invScale, v.dy * 0.0055 * invScale);
    }
  }

  void _stopInertia() {
    _inertiaTicker?.stop();
    _velLon = 0;
    _velLat = 0;
    _lastTick = null;
  }

  void _startInertia(double vx, double vy) {
    _velLon = vx;
    _velLat = vy;
    _lastTick = null;
    _inertiaTicker ??= createTicker((elapsed) {
      final dt = _lastTick == null ? 0.016 : (elapsed - _lastTick!).inMicroseconds / 1e6;
      _lastTick = elapsed;
      if (dt <= 0) return;
      final decay = math.pow(0.08, dt).toDouble();
      _velLon *= decay;
      _velLat *= decay;
      if (_velLon.abs() < 0.015 && _velLat.abs() < 0.015) {
        _stopInertia();
        return;
      }
      setState(() {
        _rotLon = (_rotLon - _velLon * dt) % (math.pi * 2);
        _rotLat = (_rotLat + _velLat * dt).clamp(-0.96, 0.96);
      });
    });
    if (!_inertiaTicker!.isActive) {
      _inertiaTicker!.start();
    }
  }

  Future<void> _shareJourneyCard(TravelJournalSummary summary) async {
    if (_sharing) return;
    _stopInertia();
    setState(() {
      _sharing = true;
      _capturing = true;
    });
    try {
      // Wait one frame so overlay buttons hide cleanly before PNG capture.
      await SchedulerBinding.instance.endOfFrame;
      final boundary = _cardBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final yearTag = summary.year?.toString() ?? 'all';
      final finishTag = _finish == _PassportCardFinish.noir ? '-noir' : '';
      await widget.vm.shareJourneyCardImage(bytes, 'offgrid-passport-$yearTag$finishTag.png');
    } finally {
      if (mounted) {
        setState(() {
          _sharing = false;
          _capturing = false;
        });
      }
    }
  }

  Future<void> _openYearJumpMenu(List<int> years) async {
    final s = widget.strings;
    final p = widget.palette;
    final picked = await showModalBottomSheet<int?>(
      context: context,
      backgroundColor: MoserPalette.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(999))),
            const SizedBox(height: 10),
            ListTile(
              title: Text(s.journalAllYears, style: TextStyle(fontWeight: FontWeight.w800, color: _selectedYear == null ? p.accent : MoserPalette.text)),
              trailing: _selectedYear == null ? Icon(Icons.check_rounded, color: p.accent) : null,
              onTap: () => Navigator.of(ctx).pop(-1),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final y in years)
                    ListTile(
                      title: Text('$y', style: TextStyle(fontWeight: FontWeight.w800, color: _selectedYear == y ? p.accent : MoserPalette.text)),
                      trailing: _selectedYear == y ? Icon(Icons.check_rounded, color: p.accent) : null,
                      onTap: () => Navigator.of(ctx).pop(y),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (picked == -1) {
      setState(() => _selectedYear = null);
    } else if (picked != null) {
      setState(() => _selectedYear = picked);
    }
  }

  Future<void> _openAddTripDialog() async {
    final fromIdx = widget.vm.activeCity.index;
    final schaffhausenIdx =
        kGmtCities.firstWhere((c) => c.name == 'SCHAFFHAUSEN', orElse: () => kGmtCities[14]).index;
    final tokyoIdx =
        kGmtCities.firstWhere((c) => c.name == 'TOKYO', orElse: () => kGmtCities[31]).index;
    final toIdx = fromIdx != schaffhausenIdx
        ? schaffhausenIdx
        : widget.vm.cityIndices.firstWhere((i) => i != schaffhausenIdx, orElse: () => tokyoIdx);

    final draft = await showDialog<_AddTripDraft>(
      context: context,
      builder: (ctx) => _AddTripDialog(
        strings: widget.strings,
        palette: widget.palette,
        initialFromIdx: fromIdx,
        initialToIdx: toIdx,
      ),
    );
    if (draft == null || draft.fromIdx == draft.toIdx) return;

    await widget.vm.addManualTravelEntry(
      fromCityIndex: draft.fromIdx,
      toCityIndex: draft.toIdx,
      date: draft.date,
      note: draft.note,
    );
    if (mounted && _selectedYear != null && _selectedYear != draft.date.year) {
      setState(() => _selectedYear = draft.date.year);
    }
  }

  Future<void> _editEntryNote(TravelJournalEntry entry) async {
    final note = await showDialog<String>(
      context: context,
      builder: (ctx) => _EditTripNoteDialog(
        strings: widget.strings,
        palette: widget.palette,
        initialNote: entry.note,
      ),
    );
    if (note != null) {
      await widget.vm.updateTravelEntryNote(entry.id, note);
    }
  }

  Future<void> _confirmDeleteEntry(TravelJournalEntry entry) async {
    final s = widget.strings;
    final fromName = kCityByIndex[entry.fromCityIndex]?.name ?? '---';
    final toName = kCityByIndex[entry.toCityIndex]?.name ?? '---';
    final dt = entry.dateTime;
    final dateStr =
        '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MoserPalette.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: MoserPalette.danger.withValues(alpha: 0.35)),
        ),
        title: Text(s.journalDeleteTitle, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: Text(
          '$dateStr  ·  $fromName → $toName',
          style: const TextStyle(fontSize: 13, color: MoserPalette.muted, fontWeight: FontWeight.w600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel, style: const TextStyle(color: MoserPalette.muted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: MoserPalette.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.journalDeleteBtn, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.vm.deleteTravelEntry(entry.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final p = widget.palette;

    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final years = widget.vm.travelJournalYears;
        final summary = widget.vm.travelJournalSummary(year: _selectedYear);
        final useMiles = widget.vm.useMiles;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.92,
          minChildSize: 0.62,
          maxChildSize: 0.96,
          builder: (_, scrollCtrl) => Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.journalTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.2)),
                          const SizedBox(height: 2),
                          Text(s.journalSubtitle, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted)),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20, color: MoserPalette.muted),
                    ),
                  ],
                ),
              ),
              // 10-Year-Ready Year Bar: [All-Time] pinned left | newest years descending + jump picker when 5+ years
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  height: 34,
                  child: Row(
                    children: [
                      _yearChip(s.journalAllYears, _selectedYear == null, p, () => setState(() => _selectedYear = null)),
                      Container(
                        width: 1,
                        height: 16,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        color: Colors.white12,
                      ),
                      Expanded(
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final y in years)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: _yearChip('$y', _selectedYear == y, p, () => setState(() => _selectedYear = y)),
                              ),
                          ],
                        ),
                      ),
                      if (years.length >= 5) ...[
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () => _openYearJumpMenu(years),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            decoration: BoxDecoration(
                              color: MoserPalette.card2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: MoserPalette.border),
                            ),
                            child: const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: MoserPalette.muted),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  key: const Key('watch-passport-scroll'),
                  controller: scrollCtrl,
                  physics: _mapPointerCount > 0 ? const NeverScrollableScrollPhysics() : null,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  children: [
                    // Annual Keepsake Card (RepaintBoundary for 3x PNG share at the user's exact 3D globe angle!)
                    RepaintBoundary(
                      key: _cardBoundaryKey,
                      child: _AnnualJourneyCard(
                        summary: summary,
                        useMiles: useMiles,
                        finish: _finish,
                        is3D: _is3D,
                        capturing: _capturing,
                        rotLon: _rotLon,
                        rotLat: _rotLat,
                        globeScale: _globeScale,
                        mapScale: _mapScale,
                        mapPan: _mapPan,
                        watchTime: widget.vm.currentWatchTime,
                        todayAstro: AstronomyInfo.compute(
                          cityName: widget.vm.activeCity.name,
                          cityLocalTime: widget.vm.currentWatchTime,
                        ),
                        palette: p,
                        strings: s,
                        onToggle3D: () => setState(() => _is3D = !_is3D),
                        onZoomIn: () => _stepZoom(1.35),
                        onZoomOut: () => _stepZoom(1 / 1.35),
                        onMapPointerDelta: _onMapPointerDelta,
                        onScaleStart: _handleScaleStart,
                        onScaleUpdate: _handleScaleUpdate,
                        onScaleEnd: _handleScaleEnd,
                        onGlobeDoubleTap: () => _centerGlobeOnHome(animate: true),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Calm dark-glass control bar: Card Finish (Fumé / Noir) & Distance Unit (km / mi)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: MoserPalette.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: MoserPalette.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _segPill('Fumé', _finish == _PassportCardFinish.fume, p.accent, () => setState(() => _finish = _PassportCardFinish.fume)),
                              _segPill('Noir', _finish == _PassportCardFinish.noir, const Color(0xFFD6C29F), () => setState(() => _finish = _PassportCardFinish.noir)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: MoserPalette.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: MoserPalette.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _segPill('km', !useMiles, p.accent, () => widget.vm.setUseMiles(false)),
                              _segPill('mi', useMiles, p.accent, () => widget.vm.setUseMiles(true)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: (_finish == _PassportCardFinish.noir ? const Color(0xFFD6C29F) : p.accent).withValues(alpha: 0.16),
                              foregroundColor: _finish == _PassportCardFinish.noir ? const Color(0xFFE7D6B8) : p.accent,
                              side: BorderSide(
                                color: (_finish == _PassportCardFinish.noir ? const Color(0xFFD6C29F) : p.accent).withValues(alpha: 0.50),
                                width: 1.1,
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            key: const Key('watch-passport-share'),
                            onPressed: _sharing ? null : () => _shareJourneyCard(summary),
                            icon: _sharing
                                ? SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _finish == _PassportCardFinish.noir ? const Color(0xFFE7D6B8) : p.accent,
                                    ),
                                  )
                                : const Icon(Icons.ios_share_rounded, size: 16),
                            label: Text(s.journalShareCard, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          key: const Key('watch-passport-add-trip'),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: MoserPalette.card,
                            foregroundColor: MoserPalette.text,
                            side: const BorderSide(color: MoserPalette.border, width: 1.0),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _openAddTripDialog,
                          child: Text(s.journalAddTrip, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (summary.entries.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: MoserPalette.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: MoserPalette.border),
                        ),
                        child: Text(
                          s.journalEmptyHint,
                          style: const TextStyle(fontSize: 12, color: MoserPalette.muted, height: 1.5),
                        ),
                      )
                    else
                      for (final entry in summary.entries.reversed) _buildEntryTile(entry, useMiles, p),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _segPill(String label, bool active, Color activeColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: active ? activeColor.withValues(alpha: 0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? activeColor.withValues(alpha: 0.50) : Colors.transparent,
            width: 0.85,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? activeColor : MoserPalette.muted,
          ),
        ),
      ),
    );
  }

  Widget _yearChip(String label, bool active, MoserPalette p, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6.5),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : MoserPalette.card2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accent.withValues(alpha: 0.6) : MoserPalette.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: active ? p.accent : MoserPalette.muted,
          ),
        ),
      ),
    );
  }

  Widget _buildEntryTile(TravelJournalEntry entry, bool useMiles, MoserPalette p) {
    final fromName = kCityByIndex[entry.fromCityIndex]?.name ?? '---';
    final toName = kCityByIndex[entry.toCityIndex]?.name ?? '---';
    final dt = entry.dateTime;
    final dateStr =
        '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')}';
    final distStr = AstronomyInfo.formatDistance(entry.distanceKm, useMiles: useMiles);
    final tripAstro = AstronomyInfo.compute(cityName: toName, cityLocalTime: dt);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: MoserPalette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MoserPalette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 14,
            height: 34,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: MoserPalette.muted, width: 1.2),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: 1,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: p.accent.withValues(alpha: 0.35),
                  ),
                ),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.accent,
                    boxShadow: [BoxShadow(color: p.accent.withValues(alpha: 0.45), blurRadius: 4)],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => _editEntryNote(entry),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        dateStr,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: MoserPalette.muted,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        distStr,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: p.accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // That trip's exact historical moon phase
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CustomPaint(
                          painter: AntiqueMoonFacePainter(
                            phase: tripAstro.moonPhase,
                            accent: p.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$fromName  →  $toName',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: 12,
                        color: entry.note.isNotEmpty
                            ? p.accent.withValues(alpha: 0.8)
                            : MoserPalette.muted.withValues(alpha: 0.5),
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          entry.note.isNotEmpty ? entry.note : widget.strings.journalNoteHint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: entry.note.isNotEmpty
                                ? MoserPalette.muted
                                : MoserPalette.muted.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => _confirmDeleteEntry(entry),
            icon: const Icon(Icons.close_rounded, size: 17, color: MoserPalette.muted),
          ),
        ],
      ),
    );
  }
}

class _AddTripDraft {
  const _AddTripDraft({
    required this.fromIdx,
    required this.toIdx,
    required this.date,
    required this.note,
  });

  final int fromIdx;
  final int toIdx;
  final DateTime date;
  final String note;
}

class _AddTripDialog extends StatefulWidget {
  const _AddTripDialog({
    required this.strings,
    required this.palette,
    required this.initialFromIdx,
    required this.initialToIdx,
  });

  final AppStrings strings;
  final MoserPalette palette;
  final int initialFromIdx;
  final int initialToIdx;

  @override
  State<_AddTripDialog> createState() => _AddTripDialogState();
}

class _AddTripDialogState extends State<_AddTripDialog> {
  late int _fromIdx = widget.initialFromIdx;
  late int _toIdx = widget.initialToIdx;
  DateTime _pickedDate = DateTime.now();
  final TextEditingController _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final p = widget.palette;
    return AlertDialog(
      backgroundColor: MoserPalette.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.accent.withValues(alpha: 0.35)),
      ),
      title: Text(s.journalAddTrip, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(s.journalFromCity, style: const TextStyle(fontSize: 11, color: MoserPalette.muted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              initialValue: _fromIdx,
              dropdownColor: MoserPalette.card2,
              decoration: InputDecoration(
                filled: true,
                fillColor: MoserPalette.card2,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
              items: [
                for (final c in kGmtCities)
                  DropdownMenuItem(value: c.index, child: Text('${c.name} (${c.utcOffsetLabel()})', style: const TextStyle(fontSize: 13))),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _fromIdx = v);
              },
            ),
            const SizedBox(height: 12),
            Text(s.journalToCity, style: const TextStyle(fontSize: 11, color: MoserPalette.muted, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            DropdownButtonFormField<int>(
              initialValue: _toIdx,
              dropdownColor: MoserPalette.card2,
              decoration: InputDecoration(
                filled: true,
                fillColor: MoserPalette.card2,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
              items: [
                for (final c in kGmtCities)
                  DropdownMenuItem(value: c.index, child: Text('${c.name} (${c.utcOffsetLabel()})', style: const TextStyle(fontSize: 13))),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _toIdx = v);
              },
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: MoserPalette.text,
                side: const BorderSide(color: MoserPalette.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _pickedDate,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                );
                if (d != null) setState(() => _pickedDate = d);
              },
              child: Text(
                '${_pickedDate.year}-${_pickedDate.month.toString().padLeft(2, '0')}-${_pickedDate.day.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteCtrl,
              maxLength: 36,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: s.journalNoteHint,
                hintStyle: const TextStyle(fontSize: 12, color: MoserPalette.muted),
                filled: true,
                fillColor: MoserPalette.card2,
                counterText: '',
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel, style: const TextStyle(color: MoserPalette.muted)),
        ),
        FilledButton(
          key: const Key('watch-passport-save-trip'),
          style: FilledButton.styleFrom(backgroundColor: p.accent, foregroundColor: const Color(0xFF04101B)),
          onPressed: _fromIdx == _toIdx
              ? null
              : () => Navigator.of(context).pop(
                    _AddTripDraft(
                      fromIdx: _fromIdx,
                      toIdx: _toIdx,
                      date: _pickedDate,
                      note: _noteCtrl.text,
                    ),
                  ),
          child: Text(s.journalSaveTrip, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

class _EditTripNoteDialog extends StatefulWidget {
  const _EditTripNoteDialog({
    required this.strings,
    required this.palette,
    required this.initialNote,
  });

  final AppStrings strings;
  final MoserPalette palette;
  final String initialNote;

  @override
  State<_EditTripNoteDialog> createState() => _EditTripNoteDialogState();
}

class _EditTripNoteDialogState extends State<_EditTripNoteDialog> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.initialNote);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final p = widget.palette;
    return AlertDialog(
      backgroundColor: MoserPalette.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(s.journalNoteHint, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLength: 36,
        decoration: InputDecoration(
          filled: true,
          fillColor: MoserPalette.card2,
          counterText: '',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(s.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: p.accent, foregroundColor: const Color(0xFF04101B)),
          onPressed: () => Navigator.of(context).pop(_ctrl.text),
          child: Text(s.doneBtn, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    );
  }
}

class _AnnualJourneyCard extends StatelessWidget {
  const _AnnualJourneyCard({
    required this.summary,
    required this.useMiles,
    required this.finish,
    required this.is3D,
    required this.capturing,
    required this.rotLon,
    required this.rotLat,
    required this.globeScale,
    required this.mapScale,
    required this.mapPan,
    required this.watchTime,
    required this.todayAstro,
    required this.palette,
    required this.strings,
    required this.onToggle3D,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onMapPointerDelta,
    required this.onScaleStart,
    required this.onScaleUpdate,
    required this.onScaleEnd,
    required this.onGlobeDoubleTap,
  });

  final TravelJournalSummary summary;
  final bool useMiles;
  final _PassportCardFinish finish;
  final bool is3D;
  final bool capturing;
  final double rotLon;
  final double rotLat;
  final double globeScale;
  final double mapScale;
  final Offset mapPan;
  final DateTime watchTime;
  final AstronomyInfo todayAstro;
  final MoserPalette palette;
  final AppStrings strings;
  final VoidCallback onToggle3D;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final void Function(int delta) onMapPointerDelta;
  final GestureScaleStartCallback onScaleStart;
  final GestureScaleUpdateCallback onScaleUpdate;
  final GestureScaleEndCallback onScaleEnd;
  final VoidCallback onGlobeDoubleTap;

  String _computeHeadline() {
    if (summary.year != null) return 'CHRONICLE ${summary.year}';
    if (summary.entries.isEmpty) return 'ALL-TIME CHRONICLE';
    final minY = summary.entries.first.year;
    final maxY = summary.entries.last.year;
    return minY == maxY ? 'CHRONICLE $minY' : 'CHRONICLE $minY–$maxY';
  }

  @override
  Widget build(BuildContext context) {
    final isNoir = finish == _PassportCardFinish.noir;
    final accent = isNoir ? const Color(0xFFD6C29F) : palette.accent;
    final accent2 = isNoir ? const Color(0xFFB89B6A) : palette.accent2;
    final hairline = Colors.white.withValues(alpha: isNoir ? 0.12 : 0.11);
    final s = strings;
    final yearHeadline = _computeHeadline();
    final homeBaseName = summary.mostVisitedCityIndex != null
        ? (kCityByIndex[summary.mostVisitedCityIndex!]?.name ?? '—')
        : '—';
    final distText = AstronomyInfo.formatDistance(summary.totalDistanceKm, useMiles: useMiles);
    final earthOrbits = summary.totalDistanceKm / 40075.0;

    final visitCounts = <int, int>{};
    for (final e in summary.entries) {
      visitCounts[e.fromCityIndex] = (visitCounts[e.fromCityIndex] ?? 0) + 1;
      visitCounts[e.toCityIndex] = (visitCounts[e.toCityIndex] ?? 0) + 1;
    }
    final rankedCityIndices = List<int>.from(summary.uniqueCityIndices)
      ..sort((a, b) => (visitCounts[b] ?? 0).compareTo(visitCounts[a] ?? 0));

    const maxStampCities = 4;
    final topStamps = rankedCityIndices
        .take(maxStampCities)
        .map((idx) => kCityByIndex[idx]?.name)
        .whereType<String>()
        .toList();
    final extraCities = rankedCityIndices.length - topStamps.length;
    final stampFooter = topStamps.isEmpty
        ? 'SCHAFFHAUSEN  ·  CALIBRE D10'
        : extraCities > 0
            ? '${topStamps.join('  ·  ')}  ·  ${s.journalMoreCities(extraCities)}'
            : topStamps.join('  ·  ');

    return AspectRatio(
      aspectRatio: 4 / 5,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isNoir
                ? const [Color(0xFF101116), Color(0xFF07080B), Color(0xFF040507)]
                : [palette.dial2, const Color(0xFF070B14), const Color(0xFF04060C)],
          ),
          border: Border.all(color: accent.withValues(alpha: isNoir ? 0.36 : 0.42), width: 1.1),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: isNoir ? 0.08 : 0.14),
              blurRadius: 24,
              spreadRadius: 1,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: CustomPaint(
            painter: _SubtleGuillochePainter(accent: accent, isNoir: isNoir),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Row(
                    children: [
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: CustomPaint(
                          painter: _MiniFumeEmblemPainter(
                            palette,
                            watchTime: watchTime,
                            isNoir: isNoir,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TIMEPIECE PASSPORT',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                                color: accent,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              yearHeadline,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                                color: MoserPalette.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Right: Today's Antique Horological Moon Face (symmetrical pair with the live watch dial)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'LUNAR',
                                style: TextStyle(
                                  fontSize: 7,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: MoserPalette.muted.withValues(alpha: 0.72),
                                ),
                              ),
                              Text(
                                todayAstro.moonLabel,
                                style: TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.5,
                                  color: MoserPalette.text.withValues(alpha: 0.88),
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 7),
                          SizedBox(
                            width: 30,
                            height: 30,
                            child: CustomPaint(
                              painter: AntiqueMoonFacePainter(
                                phase: todayAstro.moonPhase,
                                accent: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  // Centerpiece: Interactive 3D Antique Celestial Globe (matching Solar Horizon obsidian dome)
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.0, -0.1),
                          radius: 1.05,
                          colors: isNoir
                              ? const [Color(0xFF0C0D11), Color(0xFF03050A)]
                              : const [Color(0xFF0A101B), Color(0xFF03050A)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.11), width: 0.8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13.5),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Listener(
                              onPointerDown: (_) => onMapPointerDelta(1),
                              onPointerUp: (_) => onMapPointerDelta(-1),
                              onPointerCancel: (_) => onMapPointerDelta(-1),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onScaleStart: onScaleStart,
                                onScaleUpdate: onScaleUpdate,
                                onScaleEnd: onScaleEnd,
                                onDoubleTap: onGlobeDoubleTap,
                                child: is3D
                                    ? CustomPaint(
                                        painter: _HorologicalGlobePainter(
                                          summary: summary,
                                          rotLon: rotLon,
                                          rotLat: rotLat,
                                          globeScale: globeScale,
                                          accent: accent,
                                          accent2: accent2,
                                          isNoir: isNoir,
                                          nowUtc: DateTime.now().toUtc(),
                                          constellation: todayAstro.constellation,
                                        ),
                                      )
                                    : Transform.translate(
                                        offset: mapPan,
                                        child: Transform.scale(
                                          scale: mapScale,
                                          child: CustomPaint(
                                            painter: _WorldRouteArcPainter(
                                              summary: summary,
                                              accent: accent,
                                              accent2: accent2,
                                              isNoir: isNoir,
                                              maxLabels: mapScale > 1.35 ? 12 : 7,
                                              nowUtc: DateTime.now().toUtc(),
                                            ),
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            if (!capturing)
                              Positioned(
                                top: 8,
                                right: 8,
                                child: GestureDetector(
                                  onTap: onToggle3D,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xCC060910),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: accent.withValues(alpha: 0.45), width: 0.8),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          is3D ? Icons.public_rounded : Icons.map_outlined,
                                          size: 11,
                                          color: accent,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          is3D ? '3D' : '2D',
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w800,
                                            color: accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (!capturing)
                              Positioned(
                                bottom: 8,
                                right: 8,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xCC060910),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: accent.withValues(alpha: 0.35), width: 0.8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      GestureDetector(
                                        onTap: onZoomOut,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          child: Icon(Icons.remove_rounded, size: 13, color: accent),
                                        ),
                                      ),
                                      Container(width: 0.6, height: 12, color: accent.withValues(alpha: 0.25)),
                                      GestureDetector(
                                        onTap: onZoomIn,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          child: Icon(Icons.add_rounded, size: 13, color: accent),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 11),
                  // Swiss Observatory Ledger: Hero Distance Row
                  Container(height: 0.6, color: hairline),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.journalDistanceLbl,
                                style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                  color: MoserPalette.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                distText,
                                style: TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                  height: 1.05,
                                  color: isNoir ? const Color(0xFFF5EFE4) : accent,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (summary.totalDistanceKm > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              border: Border.all(color: accent.withValues(alpha: 0.35), width: 0.7),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              s.journalEarthOrbits(earthOrbits),
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.9,
                                color: accent,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(height: 0.6, color: hairline),
                  // 3-Column Swiss Ledger Secondary Metrics
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.5),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(child: _ledgerCol(s.journalCitiesLbl, '${summary.cityCount}', MoserPalette.text)),
                          Container(width: 0.6, color: hairline),
                          Expanded(child: _ledgerCol(s.journalFlightsLbl, '${summary.tripCount}', MoserPalette.text, centered: true)),
                          Container(width: 0.6, color: hairline),
                          Expanded(child: _ledgerCol(s.journalHomeBaseLbl, homeBaseName, accent, alignEnd: true)),
                        ],
                      ),
                    ),
                  ),
                  Container(height: 0.6, color: hairline),
                  const SizedBox(height: 8),
                  // Visited Cities Passport Stamp Row
                  Text(
                    stampFooter,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: MoserPalette.text.withValues(alpha: 0.80),
                    ),
                  ),
                  const SizedBox(height: 5),
                  // Caseback-style micro engraving with live lunar stamp
                  Text(
                    'CALIBRE D10  ·  ${todayAstro.moonLabel}  ·  OFF-GRID+',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 7.2,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.6,
                      color: MoserPalette.muted.withValues(alpha: 0.52),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ledgerCol(
    String label,
    String value,
    Color valueColor, {
    bool centered = false,
    bool alignEnd = false,
  }) {
    final align = alignEnd
        ? CrossAxisAlignment.end
        : (centered ? CrossAxisAlignment.center : CrossAxisAlignment.start);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: align,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: MoserPalette.muted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubtleGuillochePainter extends CustomPainter {
  const _SubtleGuillochePainter({required this.accent, required this.isNoir});
  final Color accent;
  final bool isNoir;

  @override
  void paint(Canvas canvas, Size size) {
    // Silvered platinum / champagne guilloché engraving (harmonizes with Antique Moon Face, never neon)
    final center = Offset(size.width * 0.86, size.height * 0.08);
    final metal = isNoir ? const Color(0xFFD6C29F) : const Color(0xFFE2E8F0);
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = metal.withValues(alpha: 0.045);
    final maxR = size.longestSide * 1.25;
    const rayCount = 28;
    for (var i = 0; i < rayCount; i++) {
      final angle = (i / rayCount) * math.pi * 2;
      canvas.drawLine(
        center + Offset(math.cos(angle) * 20, math.sin(angle) * 20),
        center + Offset(math.cos(angle) * maxR, math.sin(angle) * maxR),
        rayPaint,
      );
    }

    final primaryRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75
      ..color = metal.withValues(alpha: 0.095);
    final fineRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = metal.withValues(alpha: 0.045);

    var idx = 0;
    for (var r = 24.0; r < maxR; r += 13.0) {
      canvas.drawCircle(center, r, idx.isEven ? primaryRing : fineRing);
      idx++;
    }
  }

  @override
  bool shouldRepaint(covariant _SubtleGuillochePainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.isNoir != isNoir;
}

class _MiniFumeEmblemPainter extends CustomPainter {
  _MiniFumeEmblemPainter(this.p, {required this.watchTime, this.isNoir = false});
  final MoserPalette p;
  final DateTime watchTime;
  final bool isNoir;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final dialPaint = Paint()
      ..shader = RadialGradient(
        colors: isNoir
            ? const [Color(0xFF2B2A28), Color(0xFF131315), Color(0xFF060608)]
            : [p.dial0, p.dial1, p.dial2],
      ).createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, dialPaint);
    canvas.drawCircle(
      center,
      r - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = (isNoir ? const Color(0xFFD6C29F) : p.accent).withValues(alpha: 0.6),
    );
    final handColor = isNoir ? const Color(0xFFF3E7D3) : Colors.white;
    final indexPaint = Paint()
      ..color = handColor.withValues(alpha: 0.85)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.0;
    // Double 12 o'clock baton
    canvas.drawLine(Offset(center.dx - 1.3, 3.8), Offset(center.dx - 1.3, 7.2), indexPaint);
    canvas.drawLine(Offset(center.dx + 1.3, 3.8), Offset(center.dx + 1.3, 7.2), indexPaint);

    // Live watch time hands (hour + minute)
    final hourAngle = (((watchTime.hour % 12) + watchTime.minute / 60.0) / 12.0) * 2 * math.pi - math.pi / 2;
    final minAngle = (watchTime.minute / 60.0) * 2 * math.pi - math.pi / 2;
    final hourEnd = Offset(center.dx + math.cos(hourAngle) * r * 0.48, center.dy + math.sin(hourAngle) * r * 0.48);
    final minEnd = Offset(center.dx + math.cos(minAngle) * r * 0.72, center.dy + math.sin(minAngle) * r * 0.72);

    canvas.drawLine(
      center,
      hourEnd,
      Paint()
        ..color = handColor
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.6,
    );
    canvas.drawLine(
      center,
      minEnd,
      Paint()
        ..color = handColor
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(center, 1.7, Paint()..color = handColor);
  }

  @override
  bool shouldRepaint(covariant _MiniFumeEmblemPainter oldDelegate) =>
      oldDelegate.p != p ||
      oldDelegate.isNoir != isNoir ||
      oldDelegate.watchTime.hour != watchTime.hour ||
      oldDelegate.watchTime.minute != watchTime.minute;
}

/// Refined offline vector world landmass silhouettes (lat, lon) for crisp cartographic recognition.
const List<List<(double, double)>> _kWorldLandmasses = [
  // North America
  [
    (68, -166), (71, -156), (70, -135), (68, -110), (63, -92), (59, -78),
    (53, -56), (47, -60), (44, -66), (41, -70), (35, -75), (30, -81),
    (25, -80), (26, -82), (30, -88), (28, -96), (21, -97), (21, -87),
    (16, -84), (10, -83), (8, -79), (14, -92), (19, -104), (24, -108),
    (31, -114), (23, -110), (32, -117), (38, -123), (48, -125), (56, -133),
    (60, -148), (58, -158), (64, -166),
  ],
  // Greenland
  [(82, -35), (78, -18), (70, -22), (60, -44), (66, -54), (76, -68), (82, -52)],
  // South America
  [
    (11, -75), (11, -68), (10, -61), (5, -52), (0, -50), (-6, -35),
    (-14, -39), (-23, -43), (-34, -53), (-42, -64), (-54, -68), (-53, -74),
    (-41, -74), (-23, -70), (-18, -71), (-5, -81), (4, -77), (8, -78),
  ],
  // Europe (Iberia, France, Italy, Balkans, Scandinavia)
  [
    (36, -9), (43, -9), (44, -2), (48, -5), (51, 2), (54, 8), (57, 10),
    (55, 13), (60, 5), (65, 11), (70, 20), (70, 30), (66, 26), (60, 22),
    (59, 28), (55, 21), (54, 14), (50, 36), (46, 38), (45, 29), (41, 29),
    (38, 24), (37, 22), (40, 20), (45, 14), (41, 17), (38, 15), (41, 13),
    (44, 9), (43, 4), (39, 0), (36, -5),
  ],
  // Great Britain & Ireland
  [(58, -5), (57, -2), (53, 0), (51, 1), (50, -5), (53, -4), (55, -5)],
  [(55, -8), (54, -6), (52, -7), (52, -10), (54, -10)],
  // Africa
  [
    (35, -6), (37, 10), (33, 12), (31, 20), (31, 32), (24, 35), (12, 44),
    (11, 51), (2, 45), (-5, 39), (-15, 40), (-26, 33), (-34, 25), (-34, 18),
    (-26, 15), (-16, 12), (-5, 12), (4, 9), (5, 2), (5, -8), (11, -16),
    (15, -17), (22, -16), (30, -10),
  ],
  // Madagascar
  [(-12, 49), (-18, 49), (-25, 47), (-25, 44), (-16, 44)],
  // Asia (Arabia, India, SE Asia, China, Korea, Russia/Kamchatka)
  [
    (70, 35), (72, 68), (74, 104), (72, 140), (66, 172), (60, 166),
    (52, 156), (60, 150), (54, 138), (43, 132), (39, 128), (35, 129),
    (35, 126), (39, 125), (40, 121), (37, 122), (31, 122), (24, 118),
    (22, 114), (20, 106), (12, 109), (9, 105), (13, 101), (7, 101),
    (1, 104), (5, 100), (16, 97), (22, 91), (21, 87), (16, 81), (8, 77),
    (16, 73), (23, 68), (25, 62), (26, 56), (30, 48), (24, 52), (22, 59),
    (13, 45), (22, 39), (30, 34), (36, 36), (37, 27), (41, 29), (42, 41),
    (46, 48), (52, 44), (60, 32),
  ],
  // Sri Lanka
  [(9, 80), (7, 82), (6, 80), (8, 79)],
  // Taiwan
  [(25, 121.5), (23.5, 121.5), (22, 120.8), (24, 120.4)],
  // Japan (Hokkaido + Honshu/Kyushu)
  [(45, 142), (43, 145), (42, 141), (43, 140)],
  [(41, 141), (38, 141), (35, 140), (34, 136), (33, 131), (31, 130), (34, 131), (36, 136), (38, 139)],
  // Philippines
  [(18, 121), (14, 123), (8, 126), (7, 123), (12, 121), (16, 120)],
  // Sumatra & Java
  [(5, 95), (1, 103), (-6, 106), (-8, 114), (-8, 106), (-2, 100)],
  // Borneo
  [(6, 117), (1, 119), (-3, 116), (-3, 110), (2, 110), (5, 115)],
  // Australia
  [
    (-12, 131), (-15, 136), (-11, 142), (-19, 147), (-28, 153), (-37, 150),
    (-38, 141), (-34, 135), (-32, 128), (-35, 116), (-27, 114), (-21, 115),
    (-16, 123),
  ],
  // New Zealand
  [(-35, 173), (-38, 178), (-41, 175), (-46, 167), (-43, 170), (-39, 174)],
];

/// Interactive 3D Orthographic Horological Globe with real-time solar terminator & elevated 3D great-circle arcs.
class _HorologicalGlobePainter extends CustomPainter {
  const _HorologicalGlobePainter({
    required this.summary,
    required this.rotLon,
    required this.rotLat,
    required this.globeScale,
    required this.accent,
    required this.accent2,
    required this.isNoir,
    required this.nowUtc,
    required this.constellation,
  });

  final TravelJournalSummary summary;
  final double rotLon;
  final double rotLat;
  final double globeScale;
  final Color accent;
  final Color accent2;
  final bool isNoir;
  final DateTime nowUtc;
  final SeasonalConstellation constellation;

  static const List<(double, double, double)> _stars = [
    (0.08, 0.14, 1.1), (0.17, 0.28, 0.8), (0.24, 0.10, 1.3), (0.86, 0.16, 1.0),
    (0.92, 0.34, 0.9), (0.11, 0.78, 1.2), (0.19, 0.88, 0.8), (0.88, 0.82, 1.1),
    (0.79, 0.90, 0.9), (0.94, 0.64, 0.8), (0.06, 0.48, 0.9), (0.74, 0.08, 1.0),
  ];

  ({double x, double y, double z}) _latLonToUnit(double latDeg, double lonDeg) {
    final lat = latDeg * math.pi / 180.0;
    final lon = lonDeg * math.pi / 180.0;
    return (
      x: math.cos(lat) * math.sin(lon),
      y: math.sin(lat),
      z: math.cos(lat) * math.cos(lon),
    );
  }

  /// Rotates a world-space 3D vector into camera space (camera sits on +Z looking at origin).
  ({double x, double y, double z}) _toCamera(({double x, double y, double z}) v) {
    final cosLon = math.cos(-rotLon);
    final sinLon = math.sin(-rotLon);
    final x1 = v.x * cosLon + v.z * sinLon;
    final z1 = -v.x * sinLon + v.z * cosLon;
    final y1 = v.y;

    final cosLat = math.cos(rotLat);
    final sinLat = math.sin(rotLat);
    final y2 = y1 * cosLat - z1 * sinLat;
    final z2 = y1 * sinLat + z1 * cosLat;
    return (x: x1, y: y2, z: z2);
  }

  /// Offline subsolar unit vector from current UTC time for real-time day/night terminator.
  ({double x, double y, double z}) _subsolarVector() {
    final startOfYear = DateTime.utc(nowUtc.year, 1, 1);
    final dayOfYear = nowUtc.difference(startOfYear).inDays + 1;
    final declDeg = 23.44 * math.sin((2 * math.pi / 365.0) * (dayOfYear - 81));
    final utcHours = nowUtc.hour + nowUtc.minute / 60.0;
    final sunLonDeg = (12.0 - utcHours) * 15.0;
    return _latLonToUnit(declDeg, sunLonDeg);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.43 * globeScale;

    // 1. Subtle deep-space starfield + current seasonal constellation engraved in upper-left corner
    for (final st in _stars) {
      final pt = Offset(st.$1 * size.width, st.$2 * size.height);
      if ((pt - center).distance > radius * 1.04) {
        canvas.drawCircle(pt, st.$3, Paint()..color = Colors.white.withValues(alpha: 0.30));
      }
    }
    _paintCornerConstellation(canvas, size, center, radius);

    // 2. Luminous atmospheric rim halo
    canvas.drawCircle(
      center,
      radius * 1.10,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: isNoir ? 0.16 : 0.24),
            accent.withValues(alpha: 0.0),
          ],
          stops: const [0.76, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.10)),
    );

    // 3. Clip inside the 3D sphere for ocean, graticule, continents, and solar terminator
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: radius)));

    // 3D antique enamel ocean shading (matches #03050A Solar Horizon obsidian dome)
    final sunWorld = _subsolarVector();
    final sunCam = _toCamera(sunWorld);
    final lightAlign = Alignment(
      (sunCam.x * 0.65).clamp(-0.85, 0.85),
      (-sunCam.y * 0.65).clamp(-0.85, 0.85),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: lightAlign,
          radius: 1.25,
          colors: isNoir
              ? const [Color(0xFF21201E), Color(0xFF101114), Color(0xFF040507)]
              : const [Color(0xFF182232), Color(0xFF0B111C), Color(0xFF03050A)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Curved 3D graticule (parallels & meridians)
    final gratPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.65
      ..color = Colors.white.withValues(alpha: 0.11);
    for (final lat in const [-60.0, -30.0, 0.0, 30.0, 60.0]) {
      final path = Path();
      var drawing = false;
      for (var lon = -180.0; lon <= 180.0; lon += 8.0) {
        final c = _toCamera(_latLonToUnit(lat, lon));
        if (c.z >= 0) {
          final p = Offset(center.dx + c.x * radius, center.dy - c.y * radius);
          if (!drawing) {
            path.moveTo(p.dx, p.dy);
            drawing = true;
          } else {
            path.lineTo(p.dx, p.dy);
          }
        } else {
          drawing = false;
        }
      }
      canvas.drawPath(
        path,
        gratPaint..color = Colors.white.withValues(alpha: lat == 0 ? 0.18 : 0.09),
      );
    }
    for (var lon = -150.0; lon <= 180.0; lon += 30.0) {
      final path = Path();
      var drawing = false;
      for (var lat = -80.0; lat <= 80.0; lat += 6.0) {
        final c = _toCamera(_latLonToUnit(lat, lon));
        if (c.z >= 0) {
          final p = Offset(center.dx + c.x * radius, center.dy - c.y * radius);
          if (!drawing) {
            path.moveTo(p.dx, p.dy);
            drawing = true;
          } else {
            path.lineTo(p.dx, p.dy);
          }
        } else {
          drawing = false;
        }
      }
      canvas.drawPath(path, gratPaint..color = Colors.white.withValues(alpha: 0.085));
    }

    // 3D Projected 6 Continents: antique smoked pewter + delicate ivory coastline (zero neon radar feel)
    final landFill = Paint()
      ..style = PaintingStyle.fill
      ..color = isNoir
          ? const Color(0xFF36312A).withValues(alpha: 0.88)
          : const Color(0xFF2C3442).withValues(alpha: 0.86);
    final landStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..strokeJoin = StrokeJoin.round
      ..color = (isNoir ? const Color(0xFFE5D4B3) : const Color(0xFFE2E8F0)).withValues(alpha: 0.36);

    for (final poly in _kWorldLandmasses) {
      final pts = <Offset>[];
      var anyVisible = false;
      for (var i = 0; i < poly.length; i++) {
        final a = poly[i];
        final b = poly[(i + 1) % poly.length];
        const steps = 4;
        for (var s = 0; s < steps; s++) {
          final t = s / steps;
          final lat = a.$1 + (b.$1 - a.$1) * t;
          final lon = a.$2 + (b.$2 - a.$2) * t;
          final c = _toCamera(_latLonToUnit(lat, lon));
          if (c.z >= 0) {
            anyVisible = true;
            pts.add(Offset(center.dx + c.x * radius, center.dy - c.y * radius));
          } else {
            // Project onto the horizon limb so partially visible continents clip smoothly.
            final mag = math.sqrt(c.x * c.x + c.y * c.y);
            if (mag > 0.001) {
              pts.add(Offset(center.dx + (c.x / mag) * radius, center.dy - (c.y / mag) * radius));
            }
          }
        }
      }
      if (!anyVisible || pts.length < 3) continue;
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      path.close();
      canvas.drawPath(path, landFill);
      canvas.drawPath(path, landStroke);
    }

    // Exact 3D Astronomical Solar Day/Night Terminator & Night Hemisphere Shadow
    _paintSolarTerminator3D(canvas, center, radius, sunWorld, sunCam);

    // Ambient 37 Moser cities: warm golden city lights on the night side, subtle silver dots on the day side
    for (final c in kGmtCities) {
      final coord = AstronomyInfo.coordinatesForCity(c.name);
      if (coord == null) continue;
      final world = _latLonToUnit(coord.lat, coord.lon);
      final cam = _toCamera(world);
      if (cam.z > 0.05) {
        final pt = Offset(center.dx + cam.x * radius, center.dy - cam.y * radius);
        final isNightCity = (world.x * sunWorld.x + world.y * sunWorld.y + world.z * sunWorld.z) < 0;
        if (isNightCity) {
          canvas.drawCircle(pt, 3.0, Paint()..color = const Color(0xFFFBBF24).withValues(alpha: 0.22));
          canvas.drawCircle(pt, 1.35, Paint()..color = const Color(0xFFFDE68A).withValues(alpha: 0.85));
        } else {
          canvas.drawCircle(pt, 1.15, Paint()..color = Colors.white.withValues(alpha: 0.22));
        }
      }
    }

    canvas.restore();

    // Crisp outer horizon bezel rim
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = accent.withValues(alpha: 0.42),
    );

    // 4. Elevated 3D Spherical Great-Circle Flight Arcs (lifted off the sphere surface!)
    final corridorCounts = <String, ({int a, int b, int count})>{};
    final cityVisitCounts = <int, int>{};
    for (final entry in summary.entries) {
      final low = math.min(entry.fromCityIndex, entry.toCityIndex);
      final high = math.max(entry.fromCityIndex, entry.toCityIndex);
      final key = '$low-$high';
      final prev = corridorCounts[key];
      corridorCounts[key] = (a: low, b: high, count: (prev?.count ?? 0) + 1);
      cityVisitCounts[entry.fromCityIndex] = (cityVisitCounts[entry.fromCityIndex] ?? 0) + 1;
      cityVisitCounts[entry.toCityIndex] = (cityVisitCounts[entry.toCityIndex] ?? 0) + 1;
    }

    final corridors = corridorCounts.values.toList()..sort((x, y) => x.count.compareTo(y.count));
    for (final c in corridors) {
      final fromCity = kCityByIndex[c.a];
      final toCity = kCityByIndex[c.b];
      if (fromCity == null || toCity == null) continue;
      final aCoord = AstronomyInfo.coordinatesForCity(fromCity.name);
      final bCoord = AstronomyInfo.coordinatesForCity(toCity.name);
      if (aCoord == null || bCoord == null) continue;

      final v1 = _latLonToUnit(aCoord.lat, aCoord.lon);
      final v2 = _latLonToUnit(bCoord.lat, bCoord.lon);
      final dot = (v1.x * v2.x + v1.y * v2.y + v1.z * v2.z).clamp(-1.0, 1.0);
      final omega = math.acos(dot);
      final sinOmega = math.sin(omega);
      final maxLift = (0.06 + (omega / math.pi) * 0.22).clamp(0.06, 0.26);

      const segs = 28;
      final path = Path();
      var drawing = false;
      for (var i = 0; i <= segs; i++) {
        final t = i / segs;
        double wx, wy, wz;
        if (sinOmega < 0.001) {
          wx = v1.x;
          wy = v1.y;
          wz = v1.z;
        } else {
          final w1 = math.sin((1 - t) * omega) / sinOmega;
          final w2 = math.sin(t * omega) / sinOmega;
          wx = v1.x * w1 + v2.x * w2;
          wy = v1.y * w1 + v2.y * w2;
          wz = v1.z * w1 + v2.z * w2;
        }
        final alt = 1.0 + math.sin(math.pi * t) * maxLift;
        final cam = _toCamera((x: wx * alt, y: wy * alt, z: wz * alt));
        // Visible if in front of the globe OR elevated past the limb silhouette
        final radial2D = math.sqrt(cam.x * cam.x + cam.y * cam.y);
        final visible = cam.z >= 0 || radial2D > 1.0;
        if (visible) {
          final pt = Offset(center.dx + cam.x * radius, center.dy - cam.y * radius);
          if (!drawing) {
            path.moveTo(pt.dx, pt.dy);
            drawing = true;
          } else {
            path.lineTo(pt.dx, pt.dy);
          }
        } else {
          drawing = false;
        }
      }

      final isFrequent = c.count >= 3;
      final isRegular = c.count == 2;
      final strokeW = isFrequent ? 2.0 : (isRegular ? 1.5 : 1.15);
      final alpha = isFrequent ? 0.96 : (isRegular ? 0.82 : 0.62);

      if (isFrequent || corridors.length <= 8) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW + 2.4
            ..strokeCap = StrokeCap.round
            ..color = accent.withValues(alpha: isFrequent ? 0.28 : 0.16),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              accent.withValues(alpha: alpha * 0.7),
              accent.withValues(alpha: alpha),
              accent2.withValues(alpha: alpha),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    // 5. Luminous Super-LumiNova Visited City Pins + Collision-Free Labels (Front Hemisphere)
    final rankedCities = List<int>.from(summary.uniqueCityIndices)
      ..sort((a, b) => (cityVisitCounts[b] ?? 0).compareTo(cityVisitCounts[a] ?? 0));

    final placedLabelRects = <Rect>[];
    var labelsDrawn = 0;

    for (final cityIdx in rankedCities) {
      final city = kCityByIndex[cityIdx];
      if (city == null) continue;
      final coord = AstronomyInfo.coordinatesForCity(city.name);
      if (coord == null) continue;
      final world = _latLonToUnit(coord.lat, coord.lon);
      final cam = _toCamera(world);
      if (cam.z < 0.06) continue;

      final pt = Offset(center.dx + cam.x * radius, center.dy - cam.y * radius);
      final visits = cityVisitCounts[cityIdx] ?? 1;
      final isHub = visits >= 3 || cityIdx == summary.mostVisitedCityIndex;
      final sunDot = world.x * sunWorld.x + world.y * sunWorld.y + world.z * sunWorld.z;
      final isNight = sunDot < 0;

      canvas.drawCircle(
        pt,
        isHub ? 6.5 : 4.6,
        Paint()..color = accent.withValues(alpha: isNight ? 0.40 : (isHub ? 0.28 : 0.18)),
      );
      canvas.drawCircle(pt, isHub ? 3.1 : 2.3, Paint()..color = accent);
      canvas.drawCircle(pt, isHub ? 1.3 : 1.0, Paint()..color = Colors.white);

      final maxLabels = globeScale > 1.35 ? 12 : 7;
      if (labelsDrawn >= maxLabels || cam.z < 0.16) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: city.name,
          style: TextStyle(
            color: Colors.white.withValues(alpha: isHub ? 0.95 : 0.82),
            fontSize: 7.8,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.45,
            shadows: const [Shadow(color: Color(0xCC000000), blurRadius: 4)],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final dx = (pt.dx - tp.width / 2).clamp(6.0, size.width - tp.width - 6.0);
      final candidates = <double>[
        if (pt.dy + 6.5 + tp.height <= size.height - 4) pt.dy + 6.5,
        if (pt.dy - 6.5 - tp.height >= 4) pt.dy - 6.5 - tp.height,
      ];
      for (final dy in candidates) {
        final rect = Rect.fromLTWH(dx - 3, dy - 2, tp.width + 6, tp.height + 4);
        if (!placedLabelRects.any((r) => r.overlaps(rect))) {
          tp.paint(canvas, Offset(dx, dy));
          placedLabelRects.add(rect);
          labelsDrawn++;
          break;
        }
      }
    }
  }

  /// Draws the current season's constellation delicately in the starry upper-left deep space.
  void _paintCornerConstellation(Canvas canvas, Size size, Offset center, double radius) {
    final spec = seasonalConstellationSpec(constellation);
    final boxW = math.min(72.0, size.width * 0.25);
    final boxH = math.min(54.0, size.height * 0.25);
    const origin = Offset(8, 8);

    final pts = <Offset>[
      for (final st in spec.stars)
        Offset(origin.dx + st.$1 * boxW, origin.dy + (1.0 - st.$2) * boxH),
    ];

    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = Colors.white.withValues(alpha: 0.16);
    for (final e in spec.edges) {
      if (e.$1 < pts.length && e.$2 < pts.length) {
        final a = pts[e.$1];
        final b = pts[e.$2];
        if ((a - center).distance > radius * 1.02 && (b - center).distance > radius * 1.02) {
          canvas.drawLine(a, b, edgePaint);
        }
      }
    }
    for (var i = 0; i < spec.stars.length; i++) {
      final pt = pts[i];
      if ((pt - center).distance <= radius * 1.02) continue;
      final bright = spec.stars[i].$3;
      if (bright) {
        canvas.drawCircle(pt, 2.6, Paint()..color = accent.withValues(alpha: 0.20));
      }
      canvas.drawCircle(
        pt,
        bright ? 1.3 : 0.85,
        Paint()..color = Colors.white.withValues(alpha: bright ? 0.85 : 0.50),
      );
    }

    final tp = TextPainter(
      text: TextSpan(
        text: constellation.label,
        style: TextStyle(
          fontSize: 6.2,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          color: Colors.white.withValues(alpha: 0.34),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelPt = Offset(origin.dx + 4, origin.dy + boxH + 2);
    if ((labelPt - center).distance > radius * 1.02) {
      tp.paint(canvas, labelPt);
    }
  }

  /// Computes and renders a soft, atmospheric 3D solar twilight penumbra & night hemisphere.
  void _paintSolarTerminator3D(
    Canvas canvas,
    Offset center,
    double radius,
    ({double x, double y, double z}) sunWorld,
    ({double x, double y, double z}) sunCam,
  ) {
    final softSigma = (radius * 0.13).clamp(6.0, 26.0);
    final nightFill = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color(0xFF010309).withValues(alpha: 0.72)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, softSigma);

    final ref = sunCam.y.abs() < 0.9 ? (x: 0.0, y: 1.0, z: 0.0) : (x: 1.0, y: 0.0, z: 0.0);
    final ux = ref.y * sunCam.z - ref.z * sunCam.y;
    final uy = ref.z * sunCam.x - ref.x * sunCam.z;
    final uz = ref.x * sunCam.y - ref.y * sunCam.x;
    final uLen = math.sqrt(ux * ux + uy * uy + uz * uz);
    if (uLen < 1e-6) return;
    final u = (x: ux / uLen, y: uy / uLen, z: uz / uLen);
    final v = (
      x: sunCam.y * u.z - sunCam.z * u.y,
      y: sunCam.z * u.x - sunCam.x * u.z,
      z: sunCam.x * u.y - sunCam.y * u.x,
    );

    final zAmp = math.sqrt(u.z * u.z + v.z * v.z);
    if (zAmp < 0.01) {
      if (sunCam.z < 0) {
        canvas.drawCircle(
          center,
          radius,
          Paint()..color = const Color(0xFF010309).withValues(alpha: 0.70),
        );
      }
      return;
    }

    final thetaPeak = math.atan2(v.z, u.z);
    const steps = 64;
    final arcPts = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final th = (thetaPeak - math.pi / 2) + (math.pi * i / steps);
      final c = math.cos(th);
      final s = math.sin(th);
      final px = u.x * c + v.x * s;
      final py = u.y * c + v.y * s;
      arcPts.add(Offset(center.dx + px * radius, center.dy - py * radius));
    }

    final aStart = math.atan2(arcPts.first.dy - center.dy, arcPts.first.dx - center.dx);
    final aEnd = math.atan2(arcPts.last.dy - center.dy, arcPts.last.dx - center.dx);

    var cwSweep = (aStart - aEnd) % (2 * math.pi);
    if (cwSweep < 0) cwSweep += 2 * math.pi;
    final midAngle = aEnd + cwSweep / 2;
    final midDotSun = math.cos(midAngle) * sunCam.x + (-math.sin(midAngle)) * sunCam.y;
    final useCw = midDotSun < 0;
    final sweep = useCw ? cwSweep : (cwSweep - 2 * math.pi);

    // Extend outer limb beyond the sphere radius so Gaussian blur stays dense at the night edge
    // while feathering silkily across the twilight terminator inside the clipped globe.
    final outerR = radius + softSigma * 2.2;
    final nightPath = Path()..moveTo(arcPts.first.dx, arcPts.first.dy);
    for (var i = 1; i < arcPts.length; i++) {
      nightPath.lineTo(arcPts[i].dx, arcPts[i].dy);
    }
    const limbSteps = 36;
    for (var i = 0; i <= limbSteps; i++) {
      final a = aEnd + sweep * (i / limbSteps);
      nightPath.lineTo(center.dx + math.cos(a) * outerR, center.dy + math.sin(a) * outerR);
    }
    nightPath.close();
    canvas.drawPath(nightPath, nightFill);

    // Subtle atmospheric dusk warmth along the twilight zone (no hard line)
    final termPath = Path()..moveTo(arcPts.first.dx, arcPts.first.dy);
    for (var i = 1; i < arcPts.length; i++) {
      termPath.lineTo(arcPts[i].dx, arcPts[i].dy);
    }
    canvas.drawPath(
      termPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (radius * 0.08).clamp(5.0, 14.0)
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.085)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, softSigma * 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant _HorologicalGlobePainter oldDelegate) =>
      oldDelegate.summary != summary ||
      oldDelegate.rotLon != rotLon ||
      oldDelegate.rotLat != rotLat ||
      oldDelegate.globeScale != globeScale ||
      oldDelegate.accent != accent ||
      oldDelegate.isNoir != isNoir ||
      oldDelegate.constellation != constellation;
}

class _WorldRouteArcPainter extends CustomPainter {
  _WorldRouteArcPainter({
    required this.summary,
    required this.accent,
    required this.accent2,
    this.isNoir = false,
    this.maxLabels = 7,
    required this.nowUtc,
  });

  final TravelJournalSummary summary;
  final Color accent;
  final Color accent2;
  final bool isNoir;
  final int maxLabels;
  final DateTime nowUtc;

  Offset _project(double lat, double lon, Size size) {
    final padX = size.width * 0.04;
    final padY = size.height * 0.10;
    final w = size.width - padX * 2;
    final h = size.height - padY * 2;
    final x = padX + ((lon + 180.0) / 360.0) * w;
    final y = padY + ((90.0 - lat) / 180.0) * h;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final lat in const [-45.0, 0.0, 45.0]) {
      canvas.drawLine(
        _project(lat, -180, size),
        _project(lat, 180, size),
        Paint()
          ..color = Colors.white.withValues(alpha: lat == 0 ? 0.16 : 0.08)
          ..strokeWidth = lat == 0 ? 0.75 : 0.6,
      );
    }
    for (final lon in const [-120.0, -60.0, 0.0, 60.0, 120.0]) {
      canvas.drawLine(
        _project(78, lon, size),
        _project(-62, lon, size),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.075)
          ..strokeWidth = 0.6,
      );
    }

    final landFill = Paint()
      ..style = PaintingStyle.fill
      ..color = isNoir
          ? const Color(0xFF342F28).withValues(alpha: 0.86)
          : const Color(0xFF2B3341).withValues(alpha: 0.84);
    final landStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..strokeJoin = StrokeJoin.round
      ..color = (isNoir ? const Color(0xFFE5D4B3) : const Color(0xFFE2E8F0)).withValues(alpha: 0.36);

    for (final poly in _kWorldLandmasses) {
      final path = Path();
      for (var i = 0; i < poly.length; i++) {
        final pt = _project(poly[i].$1, poly[i].$2, size);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, landFill);
      canvas.drawPath(path, landStroke);
    }

    // 2D Astronomical Solar Day/Night Terminator wave
    _paintSolarTerminator2D(canvas, size);

    final ambientDot = Paint()..color = Colors.white.withValues(alpha: 0.16);
    for (final c in kGmtCities) {
      final coord = AstronomyInfo.coordinatesForCity(c.name);
      if (coord == null) continue;
      canvas.drawCircle(_project(coord.lat, coord.lon, size), 1.2, ambientDot);
    }

    final corridorCounts = <String, ({int a, int b, int count})>{};
    final cityVisitCounts = <int, int>{};
    for (final entry in summary.entries) {
      final low = math.min(entry.fromCityIndex, entry.toCityIndex);
      final high = math.max(entry.fromCityIndex, entry.toCityIndex);
      final key = '$low-$high';
      final prev = corridorCounts[key];
      corridorCounts[key] = (a: low, b: high, count: (prev?.count ?? 0) + 1);
      cityVisitCounts[entry.fromCityIndex] = (cityVisitCounts[entry.fromCityIndex] ?? 0) + 1;
      cityVisitCounts[entry.toCityIndex] = (cityVisitCounts[entry.toCityIndex] ?? 0) + 1;
    }

    final corridors = corridorCounts.values.toList()..sort((x, y) => x.count.compareTo(y.count));
    for (final c in corridors) {
      final fromCity = kCityByIndex[c.a];
      final toCity = kCityByIndex[c.b];
      if (fromCity == null || toCity == null) continue;
      final aCoord = AstronomyInfo.coordinatesForCity(fromCity.name);
      final bCoord = AstronomyInfo.coordinatesForCity(toCity.name);
      if (aCoord == null || bCoord == null) continue;
      final p1 = _project(aCoord.lat, aCoord.lon, size);
      final p2 = _project(bCoord.lat, bCoord.lon, size);
      final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2);
      final dist = (p2 - p1).distance;
      final lift = math.min(size.height * 0.24, dist * 0.22 + 9.0);
      final ctrl = Offset(mid.dx, (mid.dy - lift).clamp(8.0, size.height - 8.0));

      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, p2.dx, p2.dy);

      final isFrequent = c.count >= 3;
      final isRegular = c.count == 2;
      final strokeW = isFrequent ? 1.85 : (isRegular ? 1.45 : 1.1);
      final alpha = isFrequent ? 0.96 : (isRegular ? 0.80 : 0.58);

      if (isFrequent || corridors.length <= 8) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW + 2.0
            ..strokeCap = StrokeCap.round
            ..color = accent.withValues(alpha: isFrequent ? 0.22 : 0.13),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              accent.withValues(alpha: alpha * 0.65),
              accent.withValues(alpha: alpha),
              accent2.withValues(alpha: alpha),
            ],
          ).createShader(Offset.zero & size),
      );
    }

    final rankedCities = List<int>.from(summary.uniqueCityIndices)
      ..sort((a, b) => (cityVisitCounts[b] ?? 0).compareTo(cityVisitCounts[a] ?? 0));

    final placedLabelRects = <Rect>[];
    var labelsDrawn = 0;

    for (final cityIdx in rankedCities) {
      final city = kCityByIndex[cityIdx];
      if (city == null) continue;
      final coord = AstronomyInfo.coordinatesForCity(city.name);
      if (coord == null) continue;
      final pt = _project(coord.lat, coord.lon, size);
      final visits = cityVisitCounts[cityIdx] ?? 1;
      final isHub = visits >= 3 || cityIdx == summary.mostVisitedCityIndex;

      canvas.drawCircle(pt, isHub ? 6.0 : 4.3, Paint()..color = accent.withValues(alpha: isHub ? 0.28 : 0.18));
      canvas.drawCircle(pt, isHub ? 3.0 : 2.2, Paint()..color = accent);
      canvas.drawCircle(pt, isHub ? 1.25 : 0.95, Paint()..color = Colors.white);

      if (labelsDrawn >= maxLabels) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: city.name,
          style: TextStyle(
            color: Colors.white.withValues(alpha: isHub ? 0.92 : 0.78),
            fontSize: 7.4,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.45,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final dx = (pt.dx - tp.width / 2).clamp(6.0, size.width - tp.width - 6.0);
      final candidates = <double>[
        if (pt.dy + 6.5 + tp.height <= size.height - 4) pt.dy + 6.5,
        if (pt.dy - 6.5 - tp.height >= 4) pt.dy - 6.5 - tp.height,
      ];
      for (final dy in candidates) {
        final rect = Rect.fromLTWH(dx - 3, dy - 2, tp.width + 6, tp.height + 4);
        if (!placedLabelRects.any((r) => r.overlaps(rect))) {
          tp.paint(canvas, Offset(dx, dy));
          placedLabelRects.add(rect);
          labelsDrawn++;
          break;
        }
      }
    }
  }

  void _paintSolarTerminator2D(Canvas canvas, Size size) {
    final startOfYear = DateTime.utc(nowUtc.year, 1, 1);
    final dayOfYear = nowUtc.difference(startOfYear).inDays + 1;
    final declDeg = 23.44 * math.sin((2 * math.pi / 365.0) * (dayOfYear - 81));
    final declRad = declDeg * math.pi / 180.0;
    final tanDecl = math.tan(declRad);
    final sunLonDeg = (12.0 - (nowUtc.hour + nowUtc.minute / 60.0)) * 15.0;

    final termPts = <Offset>[];
    for (var lon = -180.0; lon <= 180.0; lon += 4.0) {
      final dLonRad = (lon - sunLonDeg) * math.pi / 180.0;
      double latDeg;
      if (tanDecl.abs() < 0.005) {
        latDeg = math.cos(dLonRad) >= 0 ? -85.0 : 85.0;
      } else {
        latDeg = (math.atan(-math.cos(dLonRad) / tanDecl) * 180.0 / math.pi).clamp(-85.0, 85.0);
      }
      termPts.add(_project(latDeg, lon, size));
    }
    if (termPts.length < 2) return;

    final padBlur = (size.height * 0.08).clamp(8.0, 20.0);
    final nightY = declDeg < 0 ? -padBlur * 2 : size.height + padBlur * 2;
    final nightPath = Path()..moveTo(-padBlur * 2, nightY);
    nightPath.lineTo(-padBlur * 2, termPts.first.dy);
    for (final pt in termPts) {
      nightPath.lineTo(pt.dx, pt.dy);
    }
    nightPath
      ..lineTo(size.width + padBlur * 2, termPts.last.dy)
      ..lineTo(size.width + padBlur * 2, nightY)
      ..close();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(
      nightPath,
      Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0xFF010309).withValues(alpha: 0.66)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, padBlur),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _WorldRouteArcPainter oldDelegate) =>
      oldDelegate.summary != summary ||
      oldDelegate.accent != accent ||
      oldDelegate.accent2 != accent2 ||
      oldDelegate.isNoir != isNoir;
}
