import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/astronomy.dart';
import '../../../../../domain/models/watch_models.dart';
import '../../../../core/i18n.dart';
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
  _PassportCardFinish _finish = _PassportCardFinish.fume;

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
      final finishTag = _finish == _PassportCardFinish.noir ? '-noir' : '';
      await widget.vm.shareJourneyCardImage(bytes, 'offgrid-passport-$yearTag$finishTag.png');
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
          initialChildSize: 0.91,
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
                    // Fumé / Noir card finish toggle
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: MoserPalette.card2,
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
                    const SizedBox(width: 6),
                    // km / mi segmented toggle
                    Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: MoserPalette.card2,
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
              ),
              // Year filter chips
              SizedBox(
                height: 34,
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
                    // Annual Keepsake Card (RepaintBoundary for 3x PNG share)
                    RepaintBoundary(
                      key: _cardBoundaryKey,
                      child: _AnnualJourneyCard(
                        summary: summary,
                        useMiles: useMiles,
                        finish: _finish,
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
                              backgroundColor: _finish == _PassportCardFinish.noir ? const Color(0xFFD6C29F) : p.accent,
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

  Widget _segPill(String label, bool active, Color activeColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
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
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: MoserPalette.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MoserPalette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Minimal vertical flight connector (departure hollow dot -> hairline -> arrival luminous dot)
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

class _AnnualJourneyCard extends StatelessWidget {
  const _AnnualJourneyCard({
    required this.summary,
    required this.useMiles,
    required this.finish,
    required this.palette,
    required this.strings,
  });

  final TravelJournalSummary summary;
  final bool useMiles;
  final _PassportCardFinish finish;
  final MoserPalette palette;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final isNoir = finish == _PassportCardFinish.noir;
    final accent = isNoir ? const Color(0xFFD6C29F) : palette.accent;
    final accent2 = isNoir ? const Color(0xFFB89B6A) : palette.accent2;
    final hairline = Colors.white.withValues(alpha: isNoir ? 0.12 : 0.11);
    final s = strings;
    final yearHeadline = summary.year != null ? 'CHRONICLE ${summary.year}' : 'ALL-TIME CHRONICLE';
    final homeBaseName = summary.mostVisitedCityIndex != null
        ? (kCityByIndex[summary.mostVisitedCityIndex!]?.name ?? '—')
        : '—';
    final distText = AstronomyInfo.formatDistance(summary.totalDistanceKm, useMiles: useMiles);
    final earthOrbits = summary.totalDistanceKm / 40075.0;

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
                  // Header: Miniature Dial Emblem + Chronicle Title
                  Row(
                    children: [
                      SizedBox(
                        width: 32,
                        height: 32,
                        child: CustomPaint(painter: _MiniFumeEmblemPainter(palette, isNoir: isNoir)),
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
                      Text(
                        'CALIBRE D10',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                          color: MoserPalette.muted.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Centerpiece: Minimalist World Continents + Flight Arc Map
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0.0, -0.1),
                          radius: 1.05,
                          colors: isNoir
                              ? const [Color(0xFF121318), Color(0xFF050608)]
                              : [Color.lerp(const Color(0xFF0A1626), palette.dial1, 0.22)!, const Color(0xFF03060C)],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: accent.withValues(alpha: 0.28), width: 0.85),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13.5),
                        child: CustomPaint(
                          painter: _WorldRouteArcPainter(
                            summary: summary,
                            accent: accent,
                            accent2: accent2,
                            isNoir: isNoir,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Swiss Observatory Ledger: Hero Distance Row (hairline rules, zero dashboard boxes)
                  Container(height: 0.6, color: hairline),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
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
                  // 3-Column Swiss Ledger Secondary Metrics (separated by 0.6px vertical hairlines)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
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
                  const SizedBox(height: 9),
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
                  const SizedBox(height: 6),
                  // Caseback-style micro engraving
                  Text(
                    'CALIBRE D10  ·  RECORDED OFFLINE  ·  OFF-GRID+',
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
    final center = Offset(size.width * 0.86, size.height * 0.08);

    // 1. Delicate radial sunburst flinqué rays
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = accent.withValues(alpha: isNoir ? 0.075 : 0.085);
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

    // 2. Engine-turned concentric guilloché rings (clearly legible on OLED)
    final primaryRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = accent.withValues(alpha: isNoir ? 0.16 : 0.18);
    final fineRing = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.55
      ..color = accent.withValues(alpha: isNoir ? 0.08 : 0.095);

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
  _MiniFumeEmblemPainter(this.p, {this.isNoir = false});
  final MoserPalette p;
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
    final handPaint = Paint()
      ..color = handColor
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4;
    canvas.drawLine(Offset(center.dx - 1.3, 4), Offset(center.dx - 1.3, 7.5), handPaint..strokeWidth = 1.0);
    canvas.drawLine(Offset(center.dx + 1.3, 4), Offset(center.dx + 1.3, 7.5), handPaint);
    canvas.drawLine(center, Offset(center.dx - r * 0.42, center.dy - r * 0.28), handPaint..strokeWidth = 1.5);
    canvas.drawLine(center, Offset(center.dx + r * 0.50, center.dy - r * 0.34), handPaint..strokeWidth = 1.2);
    canvas.drawCircle(center, 1.7, Paint()..color = handColor);
  }

  @override
  bool shouldRepaint(covariant _MiniFumeEmblemPainter oldDelegate) =>
      oldDelegate.p != p || oldDelegate.isNoir != isNoir;
}

class _WorldRouteArcPainter extends CustomPainter {
  _WorldRouteArcPainter({
    required this.summary,
    required this.accent,
    required this.accent2,
    this.isNoir = false,
  });

  final TravelJournalSummary summary;
  final Color accent;
  final Color accent2;
  final bool isNoir;

  // Lightweight offline vector landmass silhouettes (lat, lon) for instant world-map recognition.
  static const List<List<(double, double)>> _landmasses = [
    // North America
    [
      (68, -165), (71, -135), (62, -95), (53, -57), (44, -65), (30, -81),
      (25, -80), (29, -90), (20, -97), (15, -84), (9, -79), (16, -95),
      (23, -106), (32, -117), (49, -125), (60, -148),
    ],
    // Greenland
    [(82, -35), (70, -22), (60, -44), (72, -55)],
    // South America
    [
      (11, -74), (10, -62), (0, -50), (-6, -35), (-22, -41), (-35, -56),
      (-54, -68), (-42, -74), (-18, -71), (-5, -81), (5, -77),
    ],
    // Europe
    [
      (36, -9), (43, -9), (48, -4), (51, 2), (55, 8), (60, 5), (70, 20),
      (70, 32), (60, 30), (50, 38), (44, 29), (38, 24), (40, 18), (44, 12),
      (43, 5), (36, -5),
    ],
    // UK
    [(58, -5), (58, -1), (51, 1), (50, -5)],
    // Africa
    [
      (35, -6), (37, 10), (31, 32), (12, 44), (2, 45), (-10, 40), (-26, 33),
      (-34, 19), (-22, 14), (-5, 12), (5, 9), (5, -8), (15, -17), (28, -13),
    ],
    // Asia
    [
      (70, 35), (73, 85), (72, 135), (66, 172), (55, 160), (42, 132),
      (35, 129), (38, 121), (31, 122), (22, 114), (11, 109), (1, 104),
      (15, 97), (22, 88), (8, 77), (23, 68), (25, 57), (13, 45), (30, 34),
      (37, 27), (41, 29), (47, 40),
    ],
    // Japan
    [(44, 145), (39, 142), (34, 137), (31, 130), (36, 136), (41, 140)],
    // Indonesia / Maritime SE Asia
    [(5, 96), (-6, 106), (-8, 116), (-6, 105), (2, 100)],
    // Australia
    [
      (-12, 131), (-12, 142), (-25, 153), (-37, 150), (-38, 141),
      (-33, 134), (-34, 115), (-22, 114), (-16, 123),
    ],
    // New Zealand
    [(-35, 173), (-41, 176), (-46, 167), (-41, 172)],
  ];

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
    // 1. Subtle horological graticule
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

    // 2. High-contrast minimalist world continent silhouettes (clear on OLED)
    final landFill = Paint()
      ..style = PaintingStyle.fill
      ..color = isNoir
          ? const Color(0xFF2B2823).withValues(alpha: 0.82)
          : Color.lerp(const Color(0xFF1B3149), accent, 0.24)!.withValues(alpha: 0.64);
    final landStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.95
      ..strokeJoin = StrokeJoin.round
      ..color = accent.withValues(alpha: isNoir ? 0.42 : 0.46);

    for (final poly in _landmasses) {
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

    // 3. Ambient dots for all 37 Moser cities
    final ambientDot = Paint()..color = Colors.white.withValues(alpha: 0.13);
    for (final c in kGmtCities) {
      final coord = AstronomyInfo.coordinatesForCity(c.name);
      if (coord == null) continue;
      canvas.drawCircle(_project(coord.lat, coord.lon, size), 1.2, ambientDot);
    }

    // 4. Deduplicate undirected route corridors (A<->B) and weight by frequency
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

    // 5. Highlight visited cities ranked by frequency, with collision-free labels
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

      if (labelsDrawn >= 7) continue;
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
      oldDelegate.summary != summary ||
      oldDelegate.accent != accent ||
      oldDelegate.accent2 != accent2 ||
      oldDelegate.isNoir != isNoir;
}
