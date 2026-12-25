import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/astronomy.dart';
import '../../../../../domain/models/watch_models.dart';
import '../../../../core/i18n.dart';
import '../../../../core/theme.dart';
import '../../view_models/watch_view_model.dart';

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

class _TravelJournalSheetState extends State<TravelJournalSheet> {
  final GlobalKey _cardBoundaryKey = GlobalKey();
  int? _selectedYear;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _selectedYear = DateTime.now().year;
  }

  Future<void> _shareJourneyCard(TravelJournalSummary summary) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final boundary = _cardBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final yearTag = summary.year?.toString() ?? 'all';
      await widget.vm.shareJourneyCardImage(bytes, 'offgrid-journey-$yearTag.png');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _openAddTripDialog() async {
    final s = widget.strings;
    final p = widget.palette;
    var fromIdx = widget.vm.activeCity.index;
    var toIdx = kGmtCities.firstWhere((c) => c.index != fromIdx, orElse: () => kGmtCities[14]).index;
    var pickedDate = DateTime.now();
    final noteCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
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
                  initialValue: fromIdx,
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
                    if (v != null) setLocal(() => fromIdx = v);
                  },
                ),
                const SizedBox(height: 12),
                Text(s.journalToCity, style: const TextStyle(fontSize: 11, color: MoserPalette.muted, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                DropdownButtonFormField<int>(
                  initialValue: toIdx,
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
                    if (v != null) setLocal(() => toIdx = v);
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
                      context: ctx,
                      initialDate: pickedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 1)),
                    );
                    if (d != null) setLocal(() => pickedDate = d);
                  },
                  child: Text(
                    '${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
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
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(s.cancel, style: const TextStyle(color: MoserPalette.muted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: p.accent, foregroundColor: const Color(0xFF04101B)),
              onPressed: fromIdx == toIdx ? null : () => Navigator.of(ctx).pop(true),
              child: Text(s.journalSaveTrip, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );

    if (saved == true && fromIdx != toIdx) {
      await widget.vm.addManualTravelEntry(
        fromCityIndex: fromIdx,
        toCityIndex: toIdx,
        date: pickedDate,
        note: noteCtrl.text,
      );
      if (mounted && _selectedYear != null && _selectedYear != pickedDate.year) {
        setState(() => _selectedYear = pickedDate.year);
      }
    }
    noteCtrl.dispose();
  }

  Future<void> _editEntryNote(TravelJournalEntry entry) async {
    final s = widget.strings;
    final p = widget.palette;
    final ctrl = TextEditingController(text: entry.note);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MoserPalette.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(s.journalNoteHint, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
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
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(s.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: p.accent, foregroundColor: const Color(0xFF04101B)),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.doneBtn, style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.vm.updateTravelEntryNote(entry.id, ctrl.text);
    }
    ctrl.dispose();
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
          initialChildSize: 0.90,
          minChildSize: 0.60,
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
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.journalTitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(s.journalSubtitle, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted)),
                        ],
                      ),
                    ),
                    // km / mi segmented toggle
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: MoserPalette.card2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: MoserPalette.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _unitPill('km', !useMiles, p, () => widget.vm.setUseMiles(false)),
                          _unitPill('mi', useMiles, p, () => widget.vm.setUseMiles(true)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Year filter chips
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final y in years)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: _yearChip('$y', _selectedYear == y, p, () => setState(() => _selectedYear = y)),
                      ),
                    _yearChip(s.journalAllYears, _selectedYear == null, p, () => setState(() => _selectedYear = null)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  children: [
                    // Annual Keepsake Card (RepaintBoundary for high-res PNG share)
                    RepaintBoundary(
                      key: _cardBoundaryKey,
                      child: _AnnualJourneyCard(
                        summary: summary,
                        useMiles: useMiles,
                        palette: p,
                        strings: s,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: p.accent,
                              foregroundColor: const Color(0xFF04101B),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                            onPressed: _sharing ? null : () => _shareJourneyCard(summary),
                            icon: _sharing
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF04101B)),
                                  )
                                : const Icon(Icons.ios_share_rounded, size: 17),
                            label: Text(s.journalShareCard, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: p.accent,
                            side: BorderSide(color: p.accent.withValues(alpha: 0.45)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          onPressed: _openAddTripDialog,
                          child: Text(s.journalAddTrip, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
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

  Widget _unitPill(String label, bool active, MoserPalette p, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? p.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: active ? const Color(0xFF04101B) : MoserPalette.muted,
          ),
        ),
      ),
    );
  }

  Widget _yearChip(String label, bool active, MoserPalette p, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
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

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: MoserPalette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MoserPalette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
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
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: p.accentSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          distStr,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: p.accent,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$fromName  →  $toName',
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                  if (entry.note.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      entry.note,
                      style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted),
                    ),
                  ],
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

class _AnnualJourneyCard extends StatelessWidget {
  const _AnnualJourneyCard({
    required this.summary,
    required this.useMiles,
    required this.palette,
    required this.strings,
  });

  final TravelJournalSummary summary;
  final bool useMiles;
  final MoserPalette palette;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final s = strings;
    final yearHeadline = summary.year != null ? '${summary.year} JOURNEY' : 'ALL-TIME JOURNEY';
    final homeBaseName = summary.mostVisitedCityIndex != null
        ? (kCityByIndex[summary.mostVisitedCityIndex!]?.name ?? '—')
        : '—';
    final distText = AstronomyInfo.formatDistance(summary.totalDistanceKm, useMiles: useMiles);

    // Rank visited cities by frequency so the passport stamp footer highlights key hubs cleanly.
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
        ? 'SCHAFFHAUSEN · CALIBRE D10'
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
            colors: [
              p.dial2,
              const Color(0xFF070B14),
              const Color(0xFF05070D),
            ],
          ),
          border: Border.all(color: p.accent.withValues(alpha: 0.42), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: p.accent.withValues(alpha: 0.14),
              blurRadius: 24,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: Miniature Fumé Dial + Title
              Row(
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: CustomPaint(painter: _MiniFumeEmblemPainter(p)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'OFF-GRID+ · CALIBRE D10',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            color: p.accent,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          yearHeadline,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: MoserPalette.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                    ),
                    child: const Text(
                      'PASSPORT',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: MoserPalette.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Centerpiece: Minimalist World Flight Arc Map
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF04070E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: CustomPaint(
                      painter: _WorldRouteArcPainter(
                        summary: summary,
                        accent: p.accent,
                        accent2: p.accent2,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // 2x2 Horological Stats Grid
              Row(
                children: [
                  Expanded(child: _statCell(s.journalCitiesLbl, '${summary.cityCount}', p.accent)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCell(s.journalFlightsLbl, '${summary.tripCount}', MoserPalette.text)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _statCell(s.journalDistanceLbl, distText, p.accent)),
                  const SizedBox(width: 8),
                  Expanded(child: _statCell(s.journalHomeBaseLbl, homeBaseName, MoserPalette.text)),
                ],
              ),
              const SizedBox(height: 10),
              // Visited Cities Passport Stamp Footer (never truncates mid-word)
              Text(
                stampFooter,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                  color: MoserPalette.muted.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCell(String label, String value, Color valueColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: MoserPalette.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniFumeEmblemPainter extends CustomPainter {
  _MiniFumeEmblemPainter(this.p);
  final MoserPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    final dialPaint = Paint()
      ..shader = RadialGradient(colors: [p.dial0, p.dial1, p.dial2])
          .createShader(Rect.fromCircle(center: center, radius: r));
    canvas.drawCircle(center, r, dialPaint);
    canvas.drawCircle(
      center,
      r - 0.6,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = p.accent.withValues(alpha: 0.55),
    );
    // Double 12 o'clock baton + 10:10 hands
    final handPaint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(center.dx - 1.3, 4), Offset(center.dx - 1.3, 7.5), handPaint..strokeWidth = 1.0);
    canvas.drawLine(Offset(center.dx + 1.3, 4), Offset(center.dx + 1.3, 7.5), handPaint);
    canvas.drawLine(center, Offset(center.dx - r * 0.42, center.dy - r * 0.28), handPaint..strokeWidth = 1.6);
    canvas.drawLine(center, Offset(center.dx + r * 0.50, center.dy - r * 0.34), handPaint..strokeWidth = 1.3);
    canvas.drawCircle(center, 1.8, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _MiniFumeEmblemPainter oldDelegate) => oldDelegate.p != p;
}

class _WorldRouteArcPainter extends CustomPainter {
  _WorldRouteArcPainter({
    required this.summary,
    required this.accent,
    required this.accent2,
  });

  final TravelJournalSummary summary;
  final Color accent;
  final Color accent2;

  Offset _project(double lat, double lon, Size size) {
    final padX = size.width * 0.06;
    final padY = size.height * 0.12;
    final w = size.width - padX * 2;
    final h = size.height - padY * 2;
    final x = padX + ((lon + 180.0) / 360.0) * w;
    final y = padY + ((90.0 - lat) / 180.0) * h;
    return Offset(x, y);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle horological graticule (equator, tropics, meridians)
    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 0.7;
    for (final lat in const [-45.0, 0.0, 45.0]) {
      final p1 = _project(lat, -180, size);
      final p2 = _project(lat, 180, size);
      canvas.drawLine(p1, p2, gridPaint..color = Colors.white.withValues(alpha: lat == 0 ? 0.11 : 0.05));
    }
    for (final lon in const [-120.0, -60.0, 0.0, 60.0, 120.0]) {
      final p1 = _project(78, lon, size);
      final p2 = _project(-65, lon, size);
      canvas.drawLine(p1, p2, gridPaint..color = Colors.white.withValues(alpha: 0.05));
    }

    // Ambient dots for all 37 Moser cities
    final ambientDot = Paint()..color = Colors.white.withValues(alpha: 0.14);
    for (final c in kGmtCities) {
      final coord = AstronomyInfo.coordinatesForCity(c.name);
      if (coord == null) continue;
      canvas.drawCircle(_project(coord.lat, coord.lon, size), 1.4, ambientDot);
    }

    // Deduplicate undirected route corridors (A<->B) and count frequency so 24–100+ flights stay crisp.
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

    // Draw unique corridors once, weighted by frequency (frequent trunks glow brighter; occasional routes stay delicate).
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
      final strokeW = isFrequent ? 1.9 : (isRegular ? 1.45 : 1.1);
      final alpha = isFrequent ? 0.95 : (isRegular ? 0.78 : 0.56);

      if (isFrequent || corridors.length <= 8) {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW + 2.0
            ..strokeCap = StrokeCap.round
            ..color = accent.withValues(alpha: isFrequent ? 0.24 : 0.14),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [accent.withValues(alpha: alpha * 0.65), accent.withValues(alpha: alpha), accent2.withValues(alpha: alpha)],
          ).createShader(Offset.zero & size),
      );
    }

    // Highlight visited cities ranked by frequency, with bounding-box collision avoidance for labels.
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

      canvas.drawCircle(pt, isHub ? 6.2 : 4.5, Paint()..color = accent.withValues(alpha: isHub ? 0.30 : 0.20));
      canvas.drawCircle(pt, isHub ? 3.1 : 2.3, Paint()..color = accent);
      canvas.drawCircle(pt, isHub ? 1.3 : 1.0, Paint()..color = Colors.white);

      if (labelsDrawn >= 7) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: city.name,
          style: TextStyle(
            color: Colors.white.withValues(alpha: isHub ? 0.92 : 0.78),
            fontSize: 7.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.45,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      // Try placing label below the pin first, then above if below collides.
      final dx = (pt.dx - tp.width / 2).clamp(6.0, size.width - tp.width - 6.0);
      final candidates = <double>[
        if (pt.dy + 6.5 + tp.height <= size.height - 4) pt.dy + 6.5,
        if (pt.dy - 6.5 - tp.height >= 4) pt.dy - 6.5 - tp.height,
      ];
      for (final dy in candidates) {
        final rect = Rect.fromLTWH(dx - 3, dy - 2, tp.width + 6, tp.height + 4);
        final collides = placedLabelRects.any((r) => r.overlaps(rect));
        if (!collides) {
          tp.paint(canvas, Offset(dx, dy));
          placedLabelRects.add(rect);
          labelsDrawn++;
          break;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WorldRouteArcPainter oldDelegate) =>
      oldDelegate.summary != summary || oldDelegate.accent != accent;
}
