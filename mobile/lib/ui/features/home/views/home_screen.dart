import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/services/ai_watch_parser_service.dart';
import '../../../../data/services/moser_ble_service.dart';
import '../../../../data/services/tip_jar_service.dart';
import '../../../../data/services/widget_bridge_service.dart';
import '../../../../domain/models/astronomy.dart';
import '../../../../domain/models/moser_protocol.dart';
import '../../../../domain/models/watch_models.dart';
import '../../../core/fume_dial.dart';
import '../../../core/horological_slider.dart';
import '../../../core/i18n.dart';
import '../../../core/moser_icons.dart';
import '../../../core/solar_horizon.dart';
import '../../../core/theme.dart';
import '../../../core/tide_horizon.dart';
import '../../../core/voice_wave.dart';
import '../../../core/world_time_scrubber.dart';
import '../view_models/watch_view_model.dart';
import 'widgets/chronometer_telemetry_card.dart';
import 'widgets/device_info_card.dart';
import 'widgets/tip_jar_card.dart';
import 'widgets/travel_journal_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.vm});

  final WatchViewModel vm;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _tabIndex = 0;
  bool _gmtEditMode = false;
  int _worldScrubOffsetMin = 0;
  int? _expandedSkySlot;
  bool _heroShowTide = false;
  bool _editingUid = false;
  bool _editingApiKey = false;
  AiProvider _draftAiProvider = AiProvider.none;
  bool _aiDraftLoaded = false;
  final TextEditingController _uidController = TextEditingController();
  final TextEditingController _aiModelController = TextEditingController();
  final TextEditingController _aiKeyController = TextEditingController();
  final TextEditingController _aiBaseUrlController = TextEditingController();
  final List<ScrollController> _scrollControllers = List.generate(5, (_) => ScrollController());
  late final PageController _pageController;
  late final AnimationController _flashController;
  int _lastCelebration = 0;
  int _lastTroubleshoot = 0;
  int _lastWidgetAction = 0;
  bool _onboardingPrompted = false;
  final TipJarService _tipJar = TipJarService();
  List<TipTier> _tipTiers = TipJarService.defaultTiers;
  bool _tipStoreLoaded = false;
  String? _buyingTipId;
  String? _tipStatusMsg;
  bool _tipStatusSuccess = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pageController = PageController(initialPage: _tabIndex);
    _flashController = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _uidController.text = widget.vm.userId.toString();
    widget.vm.addListener(_onVmChanged);
    _loadTipJarProducts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.vm.widgetActionNonce != _lastWidgetAction) {
        _consumeWidgetAction();
      }
      if (mounted && !_onboardingPrompted && widget.vm.needsOnboarding) {
        _onboardingPrompted = true;
        _showOnboardingSheet();
      }
    });
  }

  void _consumeWidgetAction() {
    _lastWidgetAction = widget.vm.widgetActionNonce;
    final action = widget.vm.pendingWidgetAction;
    if (action == null || !mounted) return;
    widget.vm.clearPendingWidgetAction();
    switch (action.kind) {
      case WidgetDeepLinkKind.connect:
        _switchTab(0);
        if (!widget.vm.isConnected) {
          widget.vm.connectAndRead(picker: _pickWatchDialog);
        }
      case WidgetDeepLinkKind.voice:
        if (!widget.vm.isConnected) {
          _switchTab(0);
          widget.vm.connectAndRead(picker: _pickWatchDialog);
          return;
        }
        _switchTab(1);
        Future<void>.delayed(const Duration(milliseconds: 250), () {
          if (mounted && widget.vm.isConnected && !widget.vm.isListening) {
            widget.vm.toggleVoiceListening(picker: _pickWatchDialog);
          }
        });
      case WidgetDeepLinkKind.gmt:
        _switchTab(3);
      case WidgetDeepLinkKind.quick:
        _switchTab(0);
        final mins = action.quickMinutes;
        if (mins != null) {
          widget.vm.setQuickRepeatMode(QuickRepeatMode.once);
          final stepIdx = WatchViewModel.sliderSteps.indexOf(mins);
          if (stepIdx >= 0) {
            widget.vm.setSliderStepIndex(stepIdx);
          }
          widget.vm.setAlarm2InMinutes(
            mins,
            picker: _pickWatchDialog,
            presetLabel: action.presetLabel,
          );
        }
    }
  }

  Future<void> _loadTipJarProducts() async {
    if (!_tipJar.isSupportedPlatform) return;
    final res = await _tipJar.loadTiers();
    if (!mounted) return;
    setState(() {
      _tipTiers = res.tiers;
      _tipStoreLoaded = res.storeLoaded;
    });
  }

  Future<void> _handleTipTap(TipTier tier, AppStrings s) async {
    if (_buyingTipId != null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _buyingTipId = tier.id;
      _tipStatusMsg = null;
    });
    final outcome = await _tipJar.purchase(tier.id);
    if (!mounted) return;
    setState(() {
      _buyingTipId = null;
      switch (outcome) {
        case TipPurchaseOutcome.purchased:
          _tipStatusSuccess = true;
          _tipStatusMsg = s.tipThanks;
          HapticFeedback.mediumImpact();
        case TipPurchaseOutcome.pending:
          _tipStatusSuccess = false;
          _tipStatusMsg = s.tipPending;
        case TipPurchaseOutcome.cancelled:
          _tipStatusMsg = null;
        case TipPurchaseOutcome.notAvailable:
        case TipPurchaseOutcome.error:
          _tipStatusSuccess = false;
          _tipStatusMsg = s.tipUnavailable;
      }
    });
  }

  void _onVmChanged() {
    if (mounted && _uidController.text != widget.vm.userId.toString() && !FocusScope.of(context).hasFocus) {
      _uidController.text = widget.vm.userId.toString();
    }
    if (!_aiDraftLoaded && widget.vm.aiConfig.provider != AiProvider.none) {
      _syncAiDraftFromVm();
    }
    if (widget.vm.celebrationNonce != _lastCelebration) {
      _lastCelebration = widget.vm.celebrationNonce;
      _flashController.forward(from: 0);
    }
    if (widget.vm.widgetActionNonce != _lastWidgetAction) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _consumeWidgetAction();
      });
    }
    if (widget.vm.troubleshootNonce != _lastTroubleshoot) {
      _lastTroubleshoot = widget.vm.troubleshootNonce;
      final kind = widget.vm.troubleshootKind;
      if (kind != null && mounted) {
        widget.vm.clearTroubleshoot();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showTroubleshootSheet(kind);
        });
      }
    }
    if (!_onboardingPrompted && widget.vm.needsOnboarding && mounted) {
      _onboardingPrompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showOnboardingSheet();
      });
    }
  }

  void _syncAiDraftFromVm() {
    final cfg = widget.vm.aiConfig;
    _draftAiProvider = cfg.provider;
    final options = cfg.provider.modelOptions;
    if (options.isNotEmpty) {
      final matched = options.any((o) => o.id == cfg.effectiveModel);
      _aiModelController.text = matched ? cfg.effectiveModel : cfg.provider.defaultModel;
    } else {
      _aiModelController.text = cfg.effectiveModel;
    }
    // Never pre-fill saved API key into the text field (write-only security)
    _aiKeyController.clear();
    _aiBaseUrlController.text = cfg.customBaseUrl;
    _aiDraftLoaded = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      widget.vm.refreshDeviceTimezone();
      if (!widget.vm.needsOnboarding) {
        widget.vm.trySilentAutoConnect();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.vm.removeListener(_onVmChanged);
    _flashController.dispose();
    _uidController.dispose();
    _aiModelController.dispose();
    _aiKeyController.dispose();
    _aiBaseUrlController.dispose();
    _pageController.dispose();
    for (final c in _scrollControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _switchTab(int index) {
    if (_tabIndex == index) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tabIndex = index);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(index);
    }
    final sc = _scrollControllers[index];
    if (sc.hasClients) {
      sc.jumpTo(0);
    }
  }

  Future<DiscoveredWatch?> _pickWatchDialog(List<DiscoveredWatch> watches) async {
    final s = widget.vm.strings;
    final p = MoserPalette.of(widget.vm.theme);
    return showModalBottomSheet<DiscoveredWatch>(
      context: context,
      backgroundColor: MoserPalette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Text(s.pickWatchTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              for (final w in watches)
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  leading: MoserIcon(MoserSvgs.ble, color: p.accent),
                  title: Text(
                    w.displayLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${w.rssi >= -68 ? '${s.nearbyLabel} · ' : ''}${w.rssi} dBm',
                    style: TextStyle(
                      fontSize: 12,
                      color: w.rssi >= -68 ? p.accent : MoserPalette.muted,
                    ),
                  ),
                  onTap: () => Navigator.of(ctx).pop(w),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(s.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showOnboardingSheet() {
    final vm = widget.vm;
    final s = vm.strings;
    final p = MoserPalette.of(vm.theme);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MoserPalette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                children: [
                  MoserIcon(MoserSvgs.ble, size: 18, color: p.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.onboardTitle,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < s.onboardSteps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: p.accentSoft,
                          border: Border.all(color: p.accent.withValues(alpha: 0.5)),
                        ),
                        child: Text(
                          '${i + 1}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: p.accent),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.onboardSteps[i],
                          style: const TextStyle(fontSize: 13, color: MoserPalette.text, height: 1.45),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: p.accent.withValues(alpha: 0.18),
                  foregroundColor: p.accent,
                  side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  vm.completeOnboarding();
                  Navigator.of(ctx).pop();
                  vm.connectAndRead(picker: _pickWatchDialog);
                },
                icon: MoserIcon(MoserSvgs.ble, size: 16, color: p.accent),
                label: Text(s.onboardConnectBtn, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: MoserPalette.card2,
                  foregroundColor: MoserPalette.text,
                  side: const BorderSide(color: MoserPalette.border),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  vm.completeOnboarding();
                  Navigator.of(ctx).pop();
                  vm.startDemoMode();
                },
                child: Text(s.demoModeBtn, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () {
                  vm.completeOnboarding();
                  Navigator.of(ctx).pop();
                },
                child: Text(s.onboardSkipBtn, style: const TextStyle(color: MoserPalette.muted)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPrivacySheet() {
    final isJa = widget.vm.langCode == 'ja';
    final p = MoserPalette.of(widget.vm.theme);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MoserPalette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Text(
                isJa ? 'プライバシー & 免責事項' : 'Privacy & Disclaimer',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(
                isJa
                    ? '• 開発者によるデータ収集・トラッキング・広告は一切ありません。\n'
                        '• 設定・履歴・API キーはすべて端末内（Keychain / Keystore）にのみ保存されます。\n'
                        '• AI アシスタントを有効にした場合、入力した指示テキストのみが選択した AI プロバイダー（OpenAI / Gemini / Claude / Custom）へ直接送信されます。\n'
                        '• 任意のアプリ内 Tip Jar 決済は App Store または Google Play 経由で処理され、開発者が決済情報を受け取ることはありません。\n'
                        '• 本アプリは個人開発の非公式アプリ（AGPL-3.0 ライセンス・無保証）であり、時計メーカーとは一切関係ありません。'
                    : '• Zero developer data collection, analytics, or tracking.\n'
                        '• All preferences and API keys are stored strictly on-device (Keychain / Keystore).\n'
                        '• When BYOK AI is enabled, only your command text is sent directly to your chosen AI provider (OpenAI / Gemini / Claude / Custom).\n'
                        '• Optional In-App Tip Jar payments are processed by the App Store or Google Play; the developer never receives payment details.\n'
                        '• Unofficial personal project under the AGPL-3.0 License (AS IS), unaffiliated with any watch manufacturer.',
                style: const TextStyle(fontSize: 12.5, color: MoserPalette.muted, height: 1.55),
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  backgroundColor: p.accent.withValues(alpha: 0.18),
                  foregroundColor: p.accent,
                  side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(widget.vm.strings.doneBtn, style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTroubleshootSheet(String kind) {
    final vm = widget.vm;
    final s = vm.strings;
    final p = MoserPalette.of(vm.theme);
    final isAuth = kind == 'auth_e1';
    final title = isAuth ? s.troubleAuthTitle : s.troubleNotFoundTitle;
    final steps = isAuth ? s.troubleAuthSteps : s.troubleNotFoundSteps;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MoserPalette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                children: [
                  const MoserIcon(MoserSvgs.warn, size: 18, color: MoserPalette.warn),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              for (var i = 0; i < steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: p.accent)),
                      Expanded(
                        child: Text(steps[i], style: const TextStyle(fontSize: 13, height: 1.45)),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              if (isAuth)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: p.accent.withValues(alpha: 0.18),
                    foregroundColor: p.accent,
                    side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _switchTab(4);
                  },
                  child: Text(s.openSettingsBtn, style: const TextStyle(fontWeight: FontWeight.w800)),
                )
              else ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: p.accent.withValues(alpha: 0.18),
                    foregroundColor: p.accent,
                    side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    vm.connectAndRead(picker: _pickWatchDialog);
                  },
                  icon: MoserIcon(MoserSvgs.refresh, size: 16, color: p.accent),
                  label: Text(s.retryBtn, style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    backgroundColor: MoserPalette.card2,
                    foregroundColor: MoserPalette.text,
                    side: const BorderSide(color: MoserPalette.border),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    vm.startDemoMode();
                  },
                  child: Text(s.demoModeBtn, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _openAlarmEditorSheet(int slot) {
    widget.vm.selectAlarmSlot(slot);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MoserPalette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => ListenableBuilder(
        listenable: widget.vm,
        builder: (_, _) {
          final vm = widget.vm;
          final s = vm.strings;
          final p = MoserPalette.of(vm.theme);
          final editTimeStr = vm.formatTime(vm.editHour, vm.editMinute);

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(s.editSlot(vm.selectedAlarmSlot), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      _buildMoserSwitch(
                        value: vm.editEnabled,
                        accent: p.accent,
                        onChanged: vm.setEditEnabled,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: MoserPalette.bg,
                      side: const BorderSide(color: MoserPalette.border),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay(hour: vm.editHour, minute: vm.editMinute),
                        builder: (context, child) => MediaQuery(
                          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: vm.is24h),
                          child: child!,
                        ),
                      );
                      if (picked != null) vm.setEditTime(picked.hour, picked.minute);
                    },
                    child: Text(editTimeStr, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: MoserPalette.text)),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: List.generate(7, (i) {
                      final active = ((vm.editMask >> i) & 1) != 0;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: GestureDetector(
                            onTap: () => vm.toggleEditDay(i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: active ? p.accentSoft : MoserPalette.card2,
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(color: active ? p.accent : MoserPalette.border),
                              ),
                              child: Text(
                                s.days[i],
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? p.accent : MoserPalette.muted),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _chipBtn(s.everyday, () => vm.setEditDayMask(MoserProtocol.everydayMask))),
                      const SizedBox(width: 6),
                      Expanded(child: _chipBtn(s.weekdays, () => vm.setEditDayMask(MoserProtocol.weekdaysMask))),
                      const SizedBox(width: 6),
                      Expanded(child: _chipBtn(s.weekends, () => vm.setEditDayMask(MoserProtocol.weekendsMask))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: p.accent.withValues(alpha: 0.18),
                      foregroundColor: p.accent,
                      side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () async {
                      Navigator.of(ctx).pop();
                      await vm.saveSelectedAlarm(picker: _pickWatchDialog);
                    },
                    child: Text(s.saveWatch, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.vm,
      builder: (context, _) {
        final vm = widget.vm;
        final s = vm.strings;
        final p = MoserPalette.of(vm.theme);

        final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: Scaffold(
          extendBody: true,
          body: Stack(
            children: [
              // Subtle top ambient fumé glow
              Positioned(
                top: -120,
                left: 0,
                right: 0,
                height: 300,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.topCenter,
                        radius: 1.0,
                        colors: [p.accent.withValues(alpha: 0.06), Colors.transparent],
                      ),
                    ),
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: _buildTopBar(vm, s, p),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        itemCount: 5,
                        onPageChanged: (index) {
                          if (_tabIndex == index) return;
                          FocusManager.instance.primaryFocus?.unfocus();
                          HapticFeedback.selectionClick();
                          setState(() => _tabIndex = index);
                        },
                        itemBuilder: (_, pageIndex) {
                          return SingleChildScrollView(
                            controller: _scrollControllers[pageIndex],
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: EdgeInsets.fromLTRB(16, 4, 16, keyboardOpen ? 24 : 118),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 520),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _buildTravelSuggestionBanner(vm, s, p),
                                    if (pageIndex == 0)
                                      _buildHeroDialCard(vm, s, p)
                                    else
                                      _buildCompactWatchStrip(vm, s, p),
                                    if (vm.watchStatus?.rtcDriftSec != null &&
                                        vm.watchStatus!.rtcDriftSec!.abs() >= 30) ...[
                                      const SizedBox(height: 10),
                                      _buildWarnBanner(s.rtcDriftWarn(vm.watchStatus!.rtcDriftSec!)),
                                    ],
                                    const SizedBox(height: 14),
                                    switch (pageIndex) {
                                      0 => _buildQuickTab(vm, s, p),
                                      1 => _buildAiTab(vm, s, p),
                                      2 => _buildAlarmsTab(vm, s, p),
                                      3 => _buildCitiesTab(vm, s, p),
                                      _ => _buildSettingsTab(vm, s, p),
                                    },
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              // Floating status toast pill (only visible during busy/ok/error)
              Positioned(
                left: 16,
                right: 16,
                bottom: MediaQuery.of(context).padding.bottom + 84,
                child: IgnorePointer(
                  ignoring: !vm.showToast,
                  child: Center(
                    child: AnimatedSlide(
                      offset: vm.showToast ? Offset.zero : const Offset(0, 0.5),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        opacity: vm.showToast ? 1 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: _buildFloatingToast(vm),
                      ),
                    ),
                  ),
                ),
              ),
              // Write-success luminescence flash overlay
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _flashController,
                  builder: (_, _) {
                    final v = _flashController.value;
                    if (v == 0 || v == 1) return const SizedBox.shrink();
                    final opacity = v < 0.3 ? (v / 0.3) * 0.45 : ((1 - v) / 0.7) * 0.45;
                    return Container(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.35),
                          radius: 0.95,
                          colors: [p.accent.withValues(alpha: opacity), Colors.transparent],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          bottomNavigationBar: keyboardOpen ? null : _buildBottomNavBar(vm, s, p),
        ),
        );
      },
    );
  }

  Widget _buildFloatingToast(WatchViewModel vm) {
    final p = MoserPalette.of(vm.theme);
    final (borderColor, textColor, dotColor) = switch (vm.statusKind) {
      StatusKind.ok => (p.accent.withValues(alpha: 0.55), MoserPalette.text, p.accent),
      StatusKind.error => (MoserPalette.danger.withValues(alpha: 0.55), const Color(0xFFFCA5A5), MoserPalette.danger),
      StatusKind.busy => (p.accent.withValues(alpha: 0.65), MoserPalette.text, p.accent),
      StatusKind.idle => (MoserPalette.border, MoserPalette.muted, MoserPalette.muted),
    };
    return GestureDetector(
      onTap: vm.dismissToast,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: const Color(0xF00F1521),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.45), blurRadius: 24, offset: const Offset(0, 8))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor)),
            const SizedBox(width: 9),
            Flexible(
              child: Text(vm.statusMessage, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textColor)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavBar(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final items = [
      (MoserSvgs.quickTab, s.tabQuick),
      (vm.aiConfig.isConfigured ? MoserSvgs.spark : MoserSvgs.mic, vm.aiConfig.isConfigured ? s.tabAi : s.tabVoice),
      (MoserSvgs.alarmTab, s.tabAlarms),
      (MoserSvgs.gmtTab, s.tabCities),
      (MoserSvgs.settingsTab, s.tabSettings),
    ];

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: MoserPalette.bg.withValues(alpha: 0.86),
            border: const Border(top: BorderSide(color: MoserPalette.border, width: 0.8)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Row(
                    children: List.generate(items.length, (i) {
                      final active = _tabIndex == i;
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _switchTab(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? p.accentSoft : Colors.transparent,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MoserIcon(
                                  items[i].$1,
                                  size: 21,
                                  color: active ? p.accent : MoserPalette.muted,
                                  fillColor: active ? p.accent : null,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  items[i].$2,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                    color: active ? p.accent : MoserPalette.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final reconnecting = vm.isAutoConnecting && !vm.isConnected;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'OFF-GRID+',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: 1.4),
            ),
            Text(
              'Calibre D10 Companion',
              style: TextStyle(fontSize: 11, color: MoserPalette.muted, letterSpacing: 0.4),
            ),
          ],
        ),
        Flexible(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            decoration: BoxDecoration(
              color: (vm.isConnected || reconnecting)
                  ? p.accentSoft
                  : MoserPalette.danger.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: (vm.isConnected || reconnecting)
                    ? p.accent.withValues(alpha: reconnecting ? 0.56 : 0.48)
                    : MoserPalette.danger.withValues(alpha: 0.62),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: InkWell(
                    borderRadius: BorderRadius.horizontal(
                      left: const Radius.circular(999),
                      right: Radius.circular(vm.isConnected ? 0 : 999),
                    ),
                    onTap: () => vm.connectAndRead(picker: _pickWatchDialog),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: (vm.isConnected || reconnecting) ? 8 : 6,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (reconnecting) ...[
                            SizedBox(
                              width: 11,
                              height: 11,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.6,
                                color: p.accent,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                s.reconnecting,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                  color: p.accent,
                                ),
                              ),
                            ),
                          ] else ...[
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: vm.isConnected ? p.accent : MoserPalette.danger,
                                boxShadow: [
                                  BoxShadow(
                                    color: (vm.isConnected ? p.accent : MoserPalette.danger).withValues(alpha: 0.75),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            if (vm.isConnected)
                              Flexible(
                                child: Text(
                                  vm.isDemoMode ? 'DEMO' : s.watchConnected,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.6,
                                    color: p.accent,
                                  ),
                                ),
                              )
                            else ...[
                              MoserIcon(
                                MoserSvgs.ble,
                                size: 13.5,
                                color: MoserPalette.danger,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.watchDisconnected,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                        height: 1.05,
                                        color: MoserPalette.danger.withValues(alpha: 0.9),
                                      ),
                                    ),
                                    const SizedBox(height: 1.5),
                                    Text(
                                      s.tapToConnect,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        height: 1.1,
                                        color: MoserPalette.text,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (vm.isConnected) ...[
                  Container(width: 1, height: 16, color: Colors.white12),
                  Tooltip(
                    message: s.disconnect,
                    child: InkWell(
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(999)),
                      onTap: vm.disconnect,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: MoserIcon(MoserSvgs.power, size: 14, color: MoserPalette.muted),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBatteryBadge(int battery, Color accentColor, {double fontSize = 12}) {
    final fillColor = battery <= 20 ? MoserPalette.warn : accentColor;
    final pct = (battery.clamp(0, 100)) / 100.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 11,
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: MoserPalette.muted.withValues(alpha: 0.7), width: 1.2),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: pct,
              child: Container(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(1.5),
                ),
              ),
            ),
          ),
        ),
        Container(
          width: 2,
          height: 5,
          margin: const EdgeInsets.only(right: 4),
          decoration: BoxDecoration(
            color: MoserPalette.muted.withValues(alpha: 0.7),
            borderRadius: const BorderRadius.horizontal(right: Radius.circular(1)),
          ),
        ),
        Text(
          '$battery%',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: MoserPalette.muted,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildCompactWatchStrip(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final dt = vm.currentWatchTime;
    final hhmm = vm.formatTime(dt.hour, dt.minute);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: MoserPalette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MoserPalette.border),
      ),
      child: Row(
        children: [
          FumeDial(time: dt, palette: p, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vm.isDemoMode
                      ? '● DEMO · ${vm.activeCity.name}'
                      : (vm.isConnected ? '● ${vm.activeCity.name}' : s.disconnected),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: vm.isConnected ? p.accent : MoserPalette.muted,
                  ),
                ),
                Row(
                  children: [
                    Text(
                      hhmm,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (vm.battery != null) ...[
                      const SizedBox(width: 8),
                      _buildBatteryBadge(vm.battery!, p.accent, fontSize: 12),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroDialCard(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final dt = vm.currentWatchTime;
    final hhmm = vm.formatTime(dt.hour, dt.minute);
    final a1 = vm.alarms[0];
    final a2 = vm.alarms[1];
    final astro = AstronomyInfo.compute(cityName: vm.activeCity.name, cityLocalTime: dt);
    final tide = TideInfo.compute(
      cityName: vm.activeCity.name,
      cityLocalTime: dt,
      moonPhase: astro.moonPhase,
    );
    final tideCycleText = switch (tide.cycleKind) {
      TideCycleKind.spring => s.tideSpring,
      TideCycleKind.moderate => s.tideModerate,
      TideCycleKind.neap => s.tideNeap,
    };
    final reconnecting = vm.isAutoConnecting && !vm.isConnected;
    final cityLabel = vm.isDemoMode
        ? '● DEMO · ${vm.activeCity.name}'
        : (vm.isConnected
            ? '● ${vm.activeCity.name}'
            : (reconnecting ? s.findingWatch : s.disconnected));

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: p.accent.withValues(alpha: 0.28), width: 1.0),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                MoserPalette.bg.withValues(alpha: 0.68),
                p.dial2.withValues(alpha: 0.76),
                MoserPalette.card.withValues(alpha: 0.64),
              ],
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: RadialGradient(
                center: Alignment.topLeft,
                radius: 1.15,
                colors: [
                  p.accent.withValues(alpha: 0.20),
                  Colors.transparent,
                ],
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _BreathingDialAura(
                active: reconnecting,
                accent: p.accent,
                size: 114,
                child: FumeDial(time: dt, palette: p, size: 114),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: (vm.isConnected || reconnecting) ? p.accentSoft : MoserPalette.card2,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (reconnecting) ...[
                            SizedBox(
                              width: 9,
                              height: 9,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.4,
                                color: p.accent,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Flexible(
                            child: Text(
                              cityLabel,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: (vm.isConnected || reconnecting) ? p.accent : MoserPalette.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hhmm,
                      style: const TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.4,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (vm.battery != null) ...[
                          _buildBatteryBadge(vm.battery!, p.accent, fontSize: 12),
                          const Text('·', style: TextStyle(fontSize: 12, color: MoserPalette.muted)),
                        ],
                        Text(
                          'A1 ${a1.enabled ? a1.formatTime(is24h: vm.is24h) : 'OFF'} · A2 ${a2.enabled ? a2.formatTime(is24h: vm.is24h) : 'OFF'}',
                          style: const TextStyle(fontSize: 12, color: MoserPalette.muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Container(height: 0.5, color: Colors.white.withValues(alpha: 0.08))),
              const SizedBox(width: 8),
              InkWell(
                key: const Key('hero-solar-tide-flip-btn'),
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _heroShowTide = !_heroShowTide);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: MoserPalette.bg.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: (_heroShowTide ? const Color(0xFF38BDF8) : p.accent).withValues(alpha: 0.34),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _heroShowTide ? Icons.waves_rounded : Icons.wb_sunny_outlined,
                        size: 11,
                        color: _heroShowTide ? const Color(0xFF38BDF8) : p.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _heroShowTide ? 'TIDE  ⇄  SOLAR' : 'SOLAR  ⇄  TIDE',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                          color: _heroShowTide ? const Color(0xFF7DD3FC) : MoserPalette.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: Container(height: 0.5, color: Colors.white.withValues(alpha: 0.08))),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _heroShowTide = !_heroShowTide);
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 360),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) {
                final rotate = Tween<double>(begin: math.pi * 0.45, end: 0.0).animate(anim);
                return AnimatedBuilder(
                  animation: rotate,
                  child: child,
                  builder: (_, c) {
                    final m = Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY(rotate.value);
                    return Transform(
                      alignment: Alignment.center,
                      transform: m,
                      child: Opacity(opacity: anim.value, child: c),
                    );
                  },
                );
              },
              child: !_heroShowTide
                  ? Column(
                      key: const ValueKey('hero-solar-face'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SolarHorizonWidget(
                          astro: astro,
                          palette: p,
                          isActive: vm.isConnected,
                          showGoldenHour: true,
                        ),
                        const SizedBox(height: 10),
                        _buildSkyHighlightBanner(
                          astro,
                          s,
                          p,
                          showPhotoMetrics: true,
                          onSetGoldenAlarm: (vm.isConnected && astro.nextGoldenHourLeadMinutes != null)
                              ? () {
                                  HapticFeedback.lightImpact();
                                  vm.setGoldenHourAlarm(picker: _pickWatchDialog);
                                }
                              : null,
                        ),
                      ],
                    )
                  : Column(
                      key: const ValueKey('hero-tide-face'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TideHorizonWidget(
                          tide: tide,
                          palette: p,
                          highLabel: tide.isCoastal ? 'HIGH TIDE' : 'FORCE',
                          lowLabel: tide.isCoastal ? 'LOW TIDE' : 'TREND',
                          cycleLabel: tideCycleText,
                        ),
                        const SizedBox(height: 10),
                        _buildTideHighlightBanner(tide, tideCycleText, s, p),
                      ],
                    ),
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

  Widget _buildWarnBanner(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: MoserPalette.warn.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MoserPalette.warn.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const MoserIcon(MoserSvgs.warn, size: 16, color: MoserPalette.warn),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 12, color: MoserPalette.warn))),
        ],
      ),
    );
  }

  Widget _buildLiveCountdownCard(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final remaining = vm.activeQuickCountdownRemaining;
    if (remaining == null) return const SizedBox.shrink();

    final totalSec = remaining.inSeconds.clamp(0, 86400);
    final hrs = totalSec ~/ 3600;
    final mins = (totalSec % 3600) ~/ 60;
    final secs = totalSec % 60;
    final countdownText = hrs > 0
        ? '$hrs:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}'
        : '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';

    final progress = vm.activeQuickCountdownProgress;
    final alarmTime = vm.activeQuickCountdownTimeText;
    final preset = vm.activeQuickCountdownLabel;
    final minSet = vm.activeQuickCountdownMinutesSet;
    final tagText = (preset != null && preset.isNotEmpty)
        ? '${preset.toUpperCase()}${minSet != null ? ' · +${minSet}m' : ''}'
        : 'ONCE${minSet != null ? ' · +${minSet}m' : ''}';

    final targetDialDt = DateTime(2026, 1, 1, vm.alarms[1].hour, vm.alarms[1].minute);
    final isJa = vm.langCode == 'ja';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              MoserPalette.bg,
              p.dial2.withValues(alpha: 0.92),
              MoserPalette.card,
            ],
          ),
          border: Border.all(color: p.accent.withValues(alpha: 0.45), width: 1.1),
          boxShadow: [
            BoxShadow(
              color: p.accent.withValues(alpha: 0.18),
              blurRadius: 18,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Pure sculptural Fumé dial pointing at alarm target time (no competing ring)
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: p.accent.withValues(alpha: 0.36),
                          blurRadius: 14,
                          spreadRadius: 0,
                        ),
                      ],
                      border: Border.all(
                        color: p.accent.withValues(alpha: 0.38),
                        width: 0.9,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: FumeDial(time: targetDialDt, palette: p, size: 52),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: p.accent,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(color: p.accent.withValues(alpha: 0.85), blurRadius: 5),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'LIVE ALARM 2',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: p.accent,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            vm.activeCity.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: MoserPalette.text,
                            ),
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            MoserIcon(MoserSvgs.alarmTab, size: 11, color: p.accent.withValues(alpha: 0.9)),
                            const SizedBox(width: 4),
                            Text(
                              alarmTime,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: MoserPalette.muted,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: p.accent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: p.accent.withValues(alpha: 0.38), width: 0.7),
                                ),
                                child: Text(
                                  tagText,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                    color: p.accent,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        countdownText,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: p.accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          shadows: [
                            Shadow(color: p.accent.withValues(alpha: 0.45), blurRadius: 10),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () => vm.cancelQuickOnceAlarm(picker: _pickWatchDialog),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: MoserPalette.danger.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: MoserPalette.danger.withValues(alpha: 0.45), width: 0.8),
                          ),
                          child: Text(
                            isJa ? '停止' : 'STOP',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: MoserPalette.danger,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Linear Power Reserve Gauge (matching Lock Screen Live Activity 1:1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(21, (idx) {
                    final isMajor = idx % 5 == 0;
                    final isEndpoint = idx == 0 || idx == 20;
                    return Container(
                      width: isEndpoint ? 1.6 : (isMajor ? 1.3 : 0.8),
                      height: isEndpoint ? 7.0 : (isMajor ? 5.5 : 3.0),
                      decoration: BoxDecoration(
                        color: isEndpoint
                            ? p.accent.withValues(alpha: 0.92)
                            : (isMajor
                                ? p.accent.withValues(alpha: 0.65)
                                : Colors.white.withValues(alpha: 0.22)),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 4.5),
              Container(
                height: 12,
                padding: const EdgeInsets.symmetric(horizontal: 3.5, vertical: 3.0),
                decoration: BoxDecoration(
                  color: const Color(0xFF04070D).withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: p.accent.withValues(alpha: 0.34),
                    width: 0.8,
                  ),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: [p.accent, p.accent2],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: p.accent.withValues(alpha: 0.55),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    Container(
                      width: 4.5,
                      height: 4.5,
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: p.accent.withValues(alpha: 0.95), blurRadius: 4),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    MoserIcon(MoserSvgs.alarmTab, size: 9.5, color: p.accent.withValues(alpha: 0.88)),
                    const SizedBox(width: 3),
                    Text(
                      '0m',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: MoserPalette.text.withValues(alpha: 0.85),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'POWER RESERVE',
                      style: TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                        color: MoserPalette.muted.withValues(alpha: 0.65),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      minSet != null ? '+${minSet}m' : 'MAX',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        color: MoserPalette.muted.withValues(alpha: 0.9),
                        fontFeatures: const [FontFeature.tabularFigures()],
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

  Widget _buildTravelSuggestionBanner(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final suggested = vm.suggestedTravelCity;
    if (suggested == null) return const SizedBox.shrink();

    final fromCity = vm.activeCity.name;
    final toCity = suggested.name;
    final toOffset = suggested.utcOffsetLabel(dstEnabled: vm.isDst);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        key: const ValueKey('travel-suggestion-banner'),
        padding: const EdgeInsets.fromLTRB(15, 13, 12, 13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              p.accent.withValues(alpha: 0.24),
              p.dial2.withValues(alpha: 0.94),
              MoserPalette.card,
            ],
          ),
          border: Border.all(color: p.accent.withValues(alpha: 0.82), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: p.accent.withValues(alpha: 0.28),
              blurRadius: 20,
              spreadRadius: 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: p.accent.withValues(alpha: 0.22),
                    border: Border.all(color: p.accent.withValues(alpha: 0.75), width: 1.0),
                    boxShadow: [
                      BoxShadow(color: p.accent.withValues(alpha: 0.45), blurRadius: 8),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: MoserIcon(MoserSvgs.globe, size: 16, color: p.accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.travelDetectedTag,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: p.accent,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '$fromCity  →  $toCity ($toOffset)',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: MoserPalette.text,
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: const ValueKey('travel-suggestion-dismiss'),
                  onPressed: vm.dismissTravelSuggestion,
                  icon: const Icon(Icons.close, size: 17, color: MoserPalette.muted),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                ),
              ],
            ),
            const SizedBox(height: 11),
            GestureDetector(
              key: const ValueKey('travel-suggestion-apply'),
              onTap: () => vm.applyTravelSuggestion(picker: _pickWatchDialog),
              child: Container(
                height: 38,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [p.accent, p.accent2],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: p.accent.withValues(alpha: 0.38),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  '${s.travelApplyBtn} · $toCity',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: MoserPalette.bg,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickTab(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final now = vm.currentWatchTime;
    final target = vm.sliderTargetTime;
    final nowStr = vm.formatTime(now.hour, now.minute);
    final targetStr = vm.formatTime(target.hour, target.minute);
    final mi = vm.moodIndex;

    return Column(
      children: [
        _buildLiveCountdownCard(vm, s, p),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        s.quickTitle,
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MoserIcon(MoserSvgs.moods[mi], size: 14, color: p.accent, fillColor: p.accent),
                          const SizedBox(width: 5),
                          Text(s.moods[mi], style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.accent)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.fromNow, style: const TextStyle(fontSize: 11, color: MoserPalette.muted)),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '+${vm.sliderMinutes}${s.minUnit}',
                              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: p.accent),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${s.ringAt} (${s.nowLabel} $nowStr)',
                            style: const TextStyle(fontSize: 11, color: MoserPalette.muted),
                            overflow: TextOverflow.ellipsis,
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(targetStr, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                HorologicalGaugeSlider(
                  value: vm.sliderStepIndex,
                  max: WatchViewModel.sliderSteps.length - 1,
                  accentColor: p.accent,
                  onChanged: vm.setSliderStepIndex,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: MoserPalette.card2,
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: MoserPalette.border),
                  ),
                  child: Row(
                    children: [
                      for (final entry in [
                        (QuickRepeatMode.once, s.modeOnce),
                        (QuickRepeatMode.everyday, s.everyday),
                        (QuickRepeatMode.weekdays, s.weekdays),
                      ])
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => vm.setQuickRepeatMode(entry.$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: vm.quickRepeatMode == entry.$1 ? p.accentSoft : Colors.transparent,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Text(
                                entry.$2,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: vm.quickRepeatMode == entry.$1 ? p.accent : MoserPalette.muted,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: p.accent.withValues(alpha: 0.18),
                          foregroundColor: p.accent,
                          side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () => vm.setAlarm2InMinutes(vm.sliderMinutes, picker: _pickWatchDialog),
                        icon: MoserIcon(MoserSvgs.alarmTab, size: 17, color: p.accent, fillColor: p.accent),
                        label: Text(s.setA2, style: const TextStyle(fontWeight: FontWeight.w800)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: MoserPalette.danger.withValues(alpha: 0.14),
                        foregroundColor: MoserPalette.danger,
                        side: BorderSide(color: MoserPalette.danger.withValues(alpha: 0.35)),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => vm.disableAlarm(2, picker: _pickWatchDialog),
                      child: const Text('OFF', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                Text(
                  s.quickRoundingNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: MoserPalette.muted.withValues(alpha: 0.78),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAiTab(WatchViewModel vm, AppStrings s, MoserPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(s.nlTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted)),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PopupMenuButton<String>(
                          tooltip: s.voiceLangHeader,
                          color: MoserPalette.card2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: p.accent.withValues(alpha: 0.35)),
                          ),
                          onSelected: vm.setVoiceLang,
                          itemBuilder: (_) => [
                            PopupMenuItem<String>(
                              enabled: false,
                              height: 28,
                              child: Text(
                                s.voiceLangHeader,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                  color: MoserPalette.muted,
                                ),
                              ),
                            ),
                            for (final code in AppStrings.supportedCodes)
                              PopupMenuItem<String>(
                                value: code,
                                child: Row(
                                  children: [
                                    Text(
                                      code.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: vm.effectiveVoiceLang == code ? p.accent : MoserPalette.text,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      AppStrings.languageLabels[code] ?? code,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: vm.effectiveVoiceLang == code ? p.accent : MoserPalette.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(9, 4, 6, 4),
                            decoration: BoxDecoration(
                              color: vm.isCustomVoiceLang ? p.accentSoft : Colors.white10,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: vm.isCustomVoiceLang ? p.accent.withValues(alpha: 0.45) : MoserPalette.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MoserIcon(
                                  MoserSvgs.mic,
                                  size: 11,
                                  color: vm.isCustomVoiceLang ? p.accent : MoserPalette.muted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  vm.effectiveVoiceLang.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: vm.isCustomVoiceLang ? p.accent : MoserPalette.text,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 13,
                                  color: vm.isCustomVoiceLang ? p.accent : MoserPalette.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => _switchTab(4),
                          child: Container(
                            padding: EdgeInsets.fromLTRB(10, 4, vm.aiConfig.isConfigured ? 10 : 6, 4),
                            decoration: BoxDecoration(
                              color: vm.aiConfig.isConfigured ? p.accentSoft : Colors.white10,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: vm.aiConfig.isConfigured ? p.accent.withValues(alpha: 0.4) : MoserPalette.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                MoserIcon(
                                  vm.aiConfig.isConfigured ? MoserSvgs.spark : MoserSvgs.mic,
                                  size: 11.5,
                                  color: vm.aiConfig.isConfigured ? p.accent : MoserPalette.muted,
                                  fillColor: vm.aiConfig.isConfigured ? p.accent : null,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  vm.aiConfig.isConfigured ? vm.aiConfig.effectiveModel : s.aiLocalBadge,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: vm.aiConfig.isConfigured ? p.accent : MoserPalette.muted,
                                  ),
                                ),
                                if (!vm.aiConfig.isConfigured) ...[
                                  const SizedBox(width: 1),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 13,
                                    color: MoserPalette.muted,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    vm.toggleVoiceListening(picker: _pickWatchDialog);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: vm.isListening
                            ? p.accent.withValues(alpha: 0.55)
                            : p.accent.withValues(alpha: 0.24),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: vm.isListening
                            ? [
                                p.accent.withValues(alpha: 0.16),
                                MoserPalette.bg.withValues(alpha: 0.92),
                              ]
                            : [
                                p.accent.withValues(alpha: 0.08),
                                MoserPalette.bg.withValues(alpha: 0.85),
                              ],
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (vm.isListening) ...[
                          VoiceWaveVisualizer(
                            level: vm.voiceLevel,
                            primaryColor: p.accent,
                            secondaryColor: p.accent2,
                            height: 110,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            vm.liveTranscript.isNotEmpty ? '「${vm.liveTranscript}」' : s.voiceListening,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: vm.liveTranscript.isNotEmpty ? MoserPalette.text : p.accent,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: MoserPalette.danger.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: MoserPalette.danger.withValues(alpha: 0.45)),
                            ),
                            child: Text(
                              s.tapToStop,
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: MoserPalette.danger,
                              ),
                            ),
                          ),
                        ] else ...[
                          Container(
                            width: 74,
                            height: 74,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  p.accent.withValues(alpha: 0.24),
                                  p.accent.withValues(alpha: 0.06),
                                ],
                              ),
                              border: Border.all(color: p.accent.withValues(alpha: 0.48), width: 1.2),
                              boxShadow: [
                                BoxShadow(
                                  color: p.accent.withValues(alpha: 0.18),
                                  blurRadius: 18,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: MoserIcon(
                              MoserSvgs.mic,
                              size: 28,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.tapToSpeak,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                              color: MoserPalette.text,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildVoiceGuideGrid(s, p),
                const SizedBox(height: 10),
                Text(
                  vm.aiConfig.isConfigured ? s.nlGuide : s.nlGuideLocal,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: MoserPalette.muted, height: 1.4),
                ),
              ],
            ),
          ),
        ),
        if (vm.aiHistory.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(s.aiHistoryTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted)),
                      _chipBtn(s.clearBtn, vm.clearAiHistory),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final item in vm.aiHistory)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      decoration: BoxDecoration(
                        color: MoserPalette.card2,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: MoserPalette.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.query, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(
                                  item.result,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: item.isError ? const Color(0xFFFCA5A5) : p.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => vm.executeNaturalLanguage(item.query, picker: _pickWatchDialog),
                            child: Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: p.accentSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: MoserIcon(MoserSvgs.refresh, size: 15, color: p.accent),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildVoiceGuideGrid(AppStrings s, MoserPalette p) {
    const icons = [
      MoserSvgs.clock,
      MoserSvgs.alarmTab,
      MoserSvgs.gmtTab,
      MoserSvgs.settingsTab,
    ];
    final items = s.voiceGuideCards;
    Widget tile(int idx) {
      final (title, example) = items[idx];
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: MoserPalette.border.withValues(alpha: 0.7)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  MoserIcon(icons[idx], size: 12, color: p.accent.withValues(alpha: 0.85)),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: MoserPalette.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                example,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: MoserPalette.text,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(children: [tile(0), const SizedBox(width: 8), tile(1)]),
        const SizedBox(height: 8),
        Row(children: [tile(2), const SizedBox(width: 8), tile(3)]),
      ],
    );
  }

  Widget _buildAlarmsTab(WatchViewModel vm, AppStrings s, MoserPalette p) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(s.alarmsTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(999)),
                  child: Text(s.tapToEdit, style: const TextStyle(fontSize: 11, color: MoserPalette.muted, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < 2; i++) ...[
              if (i == 1) const SizedBox(height: 10),
              GestureDetector(
                onTap: () => _openAlarmEditorSheet(i + 1),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: MoserPalette.card2,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: MoserPalette.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: vm.alarms[i].enabled ? p.accent : const Color(0xFF475569),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  i == 0 ? s.alarm1Label : s.alarm2Label,
                                  style: const TextStyle(fontSize: 12, color: MoserPalette.muted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              vm.alarms[i].formatTime(is24h: vm.is24h),
                              style: const TextStyle(
                                fontSize: 34,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                            Text(
                              s.decodeWeekdays(vm.alarms[i].repeatMask),
                              style: const TextStyle(fontSize: 12, color: MoserPalette.muted),
                            ),
                          ],
                        ),
                      ),
                      _buildMoserSwitch(
                        value: vm.alarms[i].enabled,
                        accent: p.accent,
                        onChanged: (_) => vm.quickToggleAlarm(i + 1, picker: _pickWatchDialog),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chipBtn(String label, VoidCallback onTap) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: MoserPalette.card2,
        foregroundColor: MoserPalette.text,
        side: const BorderSide(color: MoserPalette.border),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
    );
  }

  Widget _buildTideHighlightBanner(
    TideInfo tide,
    String cycleLabel,
    AppStrings s,
    MoserPalette p,
  ) {
    final marine = Color.lerp(const Color(0xFF38BDF8), p.accent, 0.55)!;
    final label = tide.isCoastal
        ? '${tide.isRising ? s.tideRising : s.tideFalling} · $cycleLabel · ${s.tideEstimate}'
        : '${s.tideInland} · ${tide.tidalForcePercent}% · $cycleLabel';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: MoserPalette.bg.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: marine.withValues(alpha: 0.36)),
          ),
          child: Row(
            children: [
              Icon(
                tide.isCoastal
                    ? (tide.isRising ? Icons.north_east_rounded : Icons.south_east_rounded)
                    : Icons.nights_stay_rounded,
                size: 14,
                color: marine,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: tide.isCoastal ? const Color(0xFFBAE6FD) : MoserPalette.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TIDAL FORCE ${tide.tidalForcePercent}%',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  color: MoserPalette.muted.withValues(alpha: 0.9),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                tide.isCoastal
                    ? 'HIGH ${tide.nextHighText} · LOW ${tide.nextLowText}'
                    : s.tideEstimate,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                  color: marine.withValues(alpha: 0.9),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSkyHighlightBanner(
    AstronomyInfo astro,
    AppStrings s,
    MoserPalette p, {
    VoidCallback? onSetGoldenAlarm,
    bool showPhotoMetrics = false,
  }) {
    final phase = astro.solarPhase;
    String fmtWait(int mins) {
      final h = mins ~/ 60;
      final m = mins % 60;
      if (h == 0) return '${m}m';
      if (m == 0) return '${h}h';
      return '${h}h ${m.toString().padLeft(2, '0')}m';
    }

    late final Color borderColor;
    late final Color iconColor;
    late final Color textColor;
    late final IconData icon;
    late final String label;

    switch (phase) {
      case SolarPhaseKind.goldenMorning:
        borderColor = const Color(0xFFF59E0B).withValues(alpha: 0.58);
        iconColor = const Color(0xFFF59E0B);
        textColor = const Color(0xFFFDE68A);
        icon = Icons.wb_twilight_rounded;
        label = '${s.goldenHourNowLbl} · ${astro.goldenMorningRangeText ?? "--"}';
      case SolarPhaseKind.goldenEvening:
        borderColor = const Color(0xFFEA580C).withValues(alpha: 0.62);
        iconColor = const Color(0xFFF59E0B);
        textColor = const Color(0xFFFDE68A);
        icon = Icons.wb_twilight_rounded;
        label = '${s.goldenHourNowLbl} · ${astro.goldenEveningRangeText ?? "--"}';
      case SolarPhaseKind.blueMorning:
        borderColor = const Color(0xFF3B82F6).withValues(alpha: 0.56);
        iconColor = const Color(0xFF60A5FA);
        textColor = const Color(0xFFBFDBFE);
        icon = Icons.nights_stay_rounded;
        label = '${s.blueHourNowLbl} · ${astro.blueMorningRangeText ?? "--"}';
      case SolarPhaseKind.blueEvening:
        borderColor = const Color(0xFF3B82F6).withValues(alpha: 0.56);
        iconColor = const Color(0xFF60A5FA);
        textColor = const Color(0xFFBFDBFE);
        icon = Icons.nights_stay_rounded;
        label = '${s.blueHourNowLbl} · ${astro.blueEveningRangeText ?? "--"}';
      case SolarPhaseKind.day:
        borderColor = const Color(0xFFF59E0B).withValues(alpha: 0.34);
        iconColor = const Color(0xFFF59E0B);
        textColor = const Color(0xFFFCD34D);
        icon = Icons.wb_twilight_rounded;
        final wait = astro.minutesUntilNextGoldenHour;
        final nextRange = astro.goldenEveningRangeText ?? '--';
        label = (wait != null && wait > 0)
            ? '${s.goldenHourInLbl} ${fmtWait(wait)} · $nextRange'
            : '${s.goldenHourLbl} · ${astro.goldenMorningRangeText ?? "--"} / $nextRange';
      case SolarPhaseKind.night:
        borderColor = p.accent.withValues(alpha: 0.28);
        iconColor = p.accent;
        textColor = MoserPalette.text;
        icon = Icons.auto_awesome_rounded;
        label = '${s.skyTonightLbl} · ${astro.constellation.label} · ${astro.moonLabel}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: MoserPalette.bg.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: textColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              if (onSetGoldenAlarm != null) ...[
                const SizedBox(width: 8),
                InkWell(
                  key: const Key('golden-hour-alarm-btn'),
                  borderRadius: BorderRadius.circular(999),
                  onTap: onSetGoldenAlarm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.48)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.notifications_active_outlined, size: 11, color: Color(0xFFFCD34D)),
                        SizedBox(width: 3),
                        Text(
                          '-15m',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFFCD34D),
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showPhotoMetrics) ...[
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    '${s.solarLightLbl} ${astro.solarPositionText}',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                      color: MoserPalette.muted.withValues(alpha: 0.9),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${s.blueHourLbl} ${astro.blueEveningRangeText ?? "--"}',
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3,
                      color: const Color(0xFF93C5FD).withValues(alpha: 0.9),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCitiesTab(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final nowUtc = DateTime.now().toUtc();
    final cities = vm.cityIndices
        .map((idx) => kCityByIndex[idx] ?? kGmtCities[31])
        .toList();
    final cityTimesNow = cities
        .map((c) => c.nowInCity(baseUtc: nowUtc, dstEnabled: vm.isDst))
        .toList();
    final sweetSpot = WorldTimeSweetSpot.compute(cityTimesNow);
    String? sweetSpotLabel;
    if (sweetSpot.hasOverlap && cities.isNotEmpty) {
      final home = cities.first;
      final startDt = home.nowInCity(
        baseUtc: nowUtc,
        addMinutes: sweetSpot.bestStartOffsetMin!,
        dstEnabled: vm.isDst,
      );
      final endDt = home.nowInCity(
        baseUtc: nowUtc,
        addMinutes: sweetSpot.bestEndOffsetMin!,
        dstEnabled: vm.isDst,
      );
      final range = '${vm.formatTime(startDt.hour, startDt.minute)}–${vm.formatTime(endDt.hour, endDt.minute)}';
      sweetSpotLabel = '✦ ${s.worldSweetSpotBest} $range (${sweetSpot.maxMatches}/${sweetSpot.totalCities})';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(s.gmtTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted)),
                ),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(color: p.accentSoft, borderRadius: BorderRadius.circular(999)),
                      child: Text('${s.activeLbl}: ${vm.activeCity.name}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.accent)),
                    ),
                    const SizedBox(width: 6),
                    _chipBtn(_gmtEditMode ? s.doneBtn : s.editBtn, () {
                      setState(() {
                        _gmtEditMode = !_gmtEditMode;
                        if (_gmtEditMode) {
                          _worldScrubOffsetMin = 0;
                          _expandedSkySlot = null;
                        }
                      });
                    }),
                  ],
                ),
              ],
            ),
            if (!_gmtEditMode) ...[
              const SizedBox(height: 12),
              WorldTimeScrubber(
                offsetMinutes: _worldScrubOffsetMin,
                sweetSpot: sweetSpot,
                palette: p,
                title: s.worldScrubberTitle,
                nowLabel: s.worldScrubberNow,
                businessLabel: s.gmtBusinessHours,
                bestLabel: s.worldSweetSpotBest,
                overlapLegendLabel: s.worldLegendOverlap,
                sweetSpotLabel: sweetSpotLabel,
                onChanged: (mins) => setState(() => _worldScrubOffsetMin = mins),
                onResetNow: () => setState(() => _worldScrubOffsetMin = 0),
              ),
            ],
            if (_gmtEditMode) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: p.accentSoft,
                  foregroundColor: p.accent,
                  side: BorderSide(color: p.accent.withValues(alpha: 0.4)),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  vm.setLocalTimezoneAsHomeLocal();
                  await vm.saveCities(picker: _pickWatchDialog);
                },
                icon: MoserIcon(MoserSvgs.pin, size: 15, color: p.accent, fillColor: p.accent),
                label: Text(s.useLocalHome, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
            const SizedBox(height: 12),
            for (var slotIdx = 0; slotIdx < vm.cityIndices.length; slotIdx++)
              _buildCityRow(vm, slotIdx, s, p, baseUtc: nowUtc),
            if (_gmtEditMode) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _chipBtn(s.addCity, vm.addCitySlot),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: p.accent.withValues(alpha: 0.18),
                      foregroundColor: p.accent,
                      side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      await vm.saveCities(picker: _pickWatchDialog);
                      if (mounted) setState(() => _gmtEditMode = false);
                    },
                    child: Text(s.saveWatch, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Text(s.gmtHint, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted, height: 1.5)),
            const SizedBox(height: 14),
            _buildWatchPassportBanner(vm, s, p),
          ],
        ),
      ),
    );
  }

  Widget _buildWatchPassportBanner(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final summary = vm.travelJournalSummary(year: DateTime.now().year);
    final distText = AstronomyInfo.formatDistance(summary.totalDistanceKm, useMiles: vm.useMiles);
    return InkWell(
      key: const Key('watch-passport-open-btn'),
      borderRadius: BorderRadius.circular(16),
      onTap: () => TravelJournalSheet.show(context, vm: vm, strings: s, palette: p),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              p.dial2.withValues(alpha: 0.85),
              MoserPalette.card2,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.accent.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.flight_takeoff_rounded, size: 18, color: p.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.journalTitle, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    summary.tripCount > 0
                        ? '${DateTime.now().year} · ${summary.cityCount} ${s.journalCitiesLbl} · $distText'
                        : s.journalSubtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: MoserPalette.muted,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.accent, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildCityRow(
    WatchViewModel vm,
    int slotIdx,
    AppStrings s,
    MoserPalette p, {
    required DateTime baseUtc,
  }) {
    final cityIdx = vm.cityIndices[slotIdx];
    final info = kCityByIndex[cityIdx] ?? kGmtCities[31];
    final nowDt = info.nowInCity(baseUtc: baseUtc, dstEnabled: vm.isDst);
    final dt = _gmtEditMode
        ? nowDt
        : info.nowInCity(baseUtc: baseUtc, addMinutes: _worldScrubOffsetMin, dstEnabled: vm.isDst);
    final dayDelta = DateTime(dt.year, dt.month, dt.day)
        .difference(DateTime(nowDt.year, nowDt.month, nowDt.day))
        .inDays;
    final hhmm = vm.formatTime(dt.hour, dt.minute);
    final astro = AstronomyInfo.compute(cityName: info.name, cityLocalTime: dt);
    final isDay = astro.isDaytime;
    final isGolden = astro.solarPhase == SolarPhaseKind.goldenMorning ||
        astro.solarPhase == SolarPhaseKind.goldenEvening;
    final isBusinessHours = dt.hour >= 9 && dt.hour < 18;
    final isSkyExpanded = !_gmtEditMode && _expandedSkySlot == slotIdx;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: isSkyExpanded ? p.dial2.withValues(alpha: 0.52) : MoserPalette.card2,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSkyExpanded
              ? p.accent.withValues(alpha: 0.72)
              : (slotIdx == 0 ? p.accent.withValues(alpha: 0.65) : MoserPalette.border),
        ),
      ),
      child: !_gmtEditMode
          ? InkWell(
              key: Key('gmt-city-row-$slotIdx'),
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _expandedSkySlot = isSkyExpanded ? null : slotIdx;
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: slotIdx == 0 ? p.accentSoft : Colors.white10,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      slotIdx == 0 ? 'Home' : 'GMT $slotIdx',
                                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: slotIdx == 0 ? p.accent : MoserPalette.muted),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      info.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  MoserIcon(
                                    isDay ? MoserSvgs.sun : MoserSvgs.moon,
                                    size: 14,
                                    color: isGolden
                                        ? const Color(0xFFF59E0B)
                                        : (isDay ? MoserPalette.warn : const Color(0xFF93C5FD)),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(info.utcOffsetLabel(dstEnabled: vm.isDst), style: const TextStyle(fontSize: 12, color: MoserPalette.muted)),
                                  if (dayDelta != 0) ...[
                                    const SizedBox(width: 6),
                                    Text(
                                      dayDelta > 0 ? '+${dayDelta}d' : '${dayDelta}d',
                                      style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.accent),
                                    ),
                                  ],
                                  if (isBusinessHours) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: MoserPalette.emerald,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      s.gmtBusinessHours,
                                      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: MoserPalette.emerald),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              hhmm,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: p.accent,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              isSkyExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: isSkyExpanded ? p.accent : MoserPalette.muted.withValues(alpha: 0.7),
                            ),
                          ],
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: isSkyExpanded
                          ? Padding(
                              key: Key('gmt-city-sky-$slotIdx'),
                              padding: const EdgeInsets.only(top: 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Divider(color: Colors.white.withValues(alpha: 0.08), height: 1),
                                  const SizedBox(height: 12),
                                  SolarHorizonWidget(
                                    astro: astro,
                                    palette: p,
                                    isActive: true,
                                    showGoldenHour: true,
                                  ),
                                  const SizedBox(height: 10),
                                  _buildSkyHighlightBanner(
                                    astro,
                                    s,
                                    p,
                                    showPhotoMetrics: true,
                                  ),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: slotIdx == 0 ? p.accentSoft : Colors.white10,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            slotIdx == 0 ? 'Home' : 'GMT $slotIdx',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: slotIdx == 0 ? p.accent : MoserPalette.muted),
                          ),
                        ),
                        const SizedBox(width: 8),
                        MoserIcon(isDay ? MoserSvgs.sun : MoserSvgs.moon, size: 15, color: isDay ? MoserPalette.warn : const Color(0xFF93C5FD)),
                        const SizedBox(width: 4),
                        Text(info.utcOffsetLabel(dstEnabled: vm.isDst), style: const TextStyle(fontSize: 12, color: MoserPalette.muted)),
                      ],
                    ),
                    Text(hhmm, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.accent)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: cityIdx,
                        dropdownColor: MoserPalette.card2,
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: MoserPalette.bg,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: MoserPalette.border)),
                        ),
                        items: kGmtCities
                            .map((c) => DropdownMenuItem(value: c.index, child: Text('${c.name} (${c.utcOffsetLabel(dstEnabled: vm.isDst)})', style: const TextStyle(fontSize: 13))))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) vm.changeCitySlot(slotIdx, v);
                        },
                      ),
                    ),
                    if (slotIdx > 0) ...[
                      const SizedBox(width: 6),
                      _chipBtn('↑Home', () => vm.makeHome(slotIdx, picker: _pickWatchDialog)),
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: () => vm.removeCitySlot(slotIdx),
                        icon: const Icon(Icons.close, size: 16, color: MoserPalette.danger),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            ),
    );
  }

  Widget _buildSettingsTab(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final drift = vm.watchStatus?.rtcDriftSec;
    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.dialThemeTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final t in MoserFumeTheme.values) ...[
                      if (t != MoserFumeTheme.values.first) const SizedBox(width: 8),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => vm.setTheme(t),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: vm.theme == t ? p.accentSoft : MoserPalette.card2,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: vm.theme == t ? p.accent : MoserPalette.border),
                            ),
                            child: Column(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [MoserPalette.of(t).dial0, MoserPalette.of(t).dial1, const Color(0xFF04070C)],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(t.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: vm.theme == t ? p.accent : MoserPalette.muted)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.prefsTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted)),
                const SizedBox(height: 6),
                _prefRow(
                  icon: MoserSvgs.clock,
                  title: s.pref24h,
                  subtitle: s.pref24hSub,
                  p: p,
                  trailing: Opacity(
                    opacity: vm.isConnected ? 1.0 : 0.35,
                    child: IgnorePointer(
                      ignoring: !vm.isConnected,
                      child: _buildMoserSwitch(
                        key: const ValueKey('pref-24h-switch'),
                        value: vm.is24h,
                        accent: p.accent,
                        onChanged: (v) => vm.togglePref(is24hPref: true, targetValue: v, picker: _pickWatchDialog),
                      ),
                    ),
                  ),
                ),
                const Divider(color: MoserPalette.border),
                _prefRow(
                  icon: MoserSvgs.sun,
                  title: s.prefDst,
                  subtitle: s.prefDstSub,
                  p: p,
                  trailing: Opacity(
                    opacity: vm.isConnected ? 1.0 : 0.35,
                    child: IgnorePointer(
                      ignoring: !vm.isConnected,
                      child: _buildMoserSwitch(
                        key: const ValueKey('pref-dst-switch'),
                        value: vm.isDst,
                        accent: p.accent,
                        onChanged: (v) => vm.togglePref(is24hPref: false, targetValue: v, picker: _pickWatchDialog),
                      ),
                    ),
                  ),
                ),
                const Divider(color: MoserPalette.border),
                _prefRow(
                  icon: MoserSvgs.sound,
                  title: s.prefSound,
                  subtitle: s.prefSoundSub,
                  p: p,
                  trailing: _buildMoserSwitch(
                    key: const ValueKey('pref-sound-switch'),
                    value: vm.soundEnabled,
                    accent: p.accent,
                    onChanged: vm.setSoundEnabled,
                  ),
                ),
                if (!kIsWeb &&
                    (defaultTargetPlatform == TargetPlatform.iOS ||
                        defaultTargetPlatform == TargetPlatform.android)) ...[
                  const Divider(color: MoserPalette.border),
                  _prefRow(
                    icon: MoserSvgs.alarmTab,
                    title: s.prefPhoneNotify,
                    subtitle: s.prefPhoneNotifySub,
                    p: p,
                    trailing: _buildMoserSwitch(
                      key: const ValueKey('pref-phone-notify-switch'),
                      value: vm.phoneAlarmNotify,
                      accent: p.accent,
                      onChanged: (v) => vm.setPhoneAlarmNotify(v),
                    ),
                  ),
                ],
                const Divider(color: MoserPalette.border),
                _prefRow(
                  icon: MoserSvgs.globe,
                  title: s.prefLang,
                  subtitle: s.prefLangSub,
                  p: p,
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                    decoration: BoxDecoration(
                      color: MoserPalette.card2,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: MoserPalette.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: vm.langCode,
                        isDense: true,
                        dropdownColor: MoserPalette.card2,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: MoserPalette.text),
                        items: const [
                          DropdownMenuItem(value: 'ja', child: Text('日本語 (JA)')),
                          DropdownMenuItem(value: 'en', child: Text('English (EN)')),
                          DropdownMenuItem(value: 'fr', child: Text('Français (FR)')),
                          DropdownMenuItem(value: 'de', child: Text('Deutsch (DE)')),
                          DropdownMenuItem(value: 'it', child: Text('Italiano (IT)')),
                          DropdownMenuItem(value: 'es', child: Text('Español (ES)')),
                        ],
                        onChanged: (v) {
                          if (v != null) vm.setLang(v);
                        },
                      ),
                    ),
                  ),
                ),
                const Divider(color: MoserPalette.border),
                _prefRow(
                  icon: MoserSvgs.refresh,
                  title: s.prefRtc,
                  subtitle: drift != null ? s.rtcDrift(drift) : s.prefRtcSub,
                  p: p,
                  trailing: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: p.accentSoft,
                      foregroundColor: p.accent,
                      side: BorderSide(color: p.accent.withValues(alpha: 0.4)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () => vm.syncRtc(picker: _pickWatchDialog),
                    child: Text(s.syncNow, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  ),
                ),
                const Divider(color: MoserPalette.border),
                _prefRow(
                  icon: MoserSvgs.clock,
                  title: s.prefAutoRtc,
                  subtitle: s.prefAutoRtcSub,
                  p: p,
                  trailing: _buildMoserSwitch(
                    key: const ValueKey('pref-auto-rtc-switch'),
                    value: vm.autoRtcSync,
                    accent: p.accent,
                    onChanged: (v) => vm.setAutoRtcSync(v, picker: _pickWatchDialog),
                  ),
                ),
                const Divider(color: MoserPalette.border),
                _prefRow(
                  icon: MoserSvgs.ble,
                  title: s.prefAutoConnect,
                  subtitle: s.prefAutoConnectSub,
                  p: p,
                  trailing: _buildMoserSwitch(
                    key: const ValueKey('pref-auto-connect-switch'),
                    value: vm.autoConnect,
                    accent: p.accent,
                    onChanged: (v) => vm.setAutoConnect(v),
                  ),
                ),
                const Divider(color: MoserPalette.border),
                _prefRow(
                  icon: MoserSvgs.globe,
                  title: s.prefTravelNotify,
                  subtitle: s.prefTravelNotifySub,
                  p: p,
                  trailing: _buildMoserSwitch(
                    key: const ValueKey('pref-travel-notify-switch'),
                    value: vm.travelNotify,
                    accent: p.accent,
                    onChanged: (v) => vm.setTravelNotify(v),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _buildAiSettingsCard(vm, s, p),
        const SizedBox(height: 12),
        ChronometerTelemetryCard(
          summary: vm.telemetrySummary,
          strings: s,
          palette: p,
          onClear: vm.clearTelemetry,
        ),
        const SizedBox(height: 12),
        DeviceInfoCard(info: vm.deviceInfo, strings: s, palette: p),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Row(
                        children: [
                          MoserIcon(MoserSvgs.key, size: 15, color: p.accent, fillColor: p.accent),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              s.authTitle,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    _chipBtn(
                      _editingUid ? s.cancel : s.editBtn,
                      () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        setState(() {
                          _editingUid = !_editingUid;
                          _uidController.text = vm.userId.toString();
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (!_editingUid)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
                    decoration: BoxDecoration(
                      color: MoserPalette.bg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: MoserPalette.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          vm.userId > 0 ? Icons.verified_user_rounded : Icons.person_outline_rounded,
                          size: 16,
                          color: vm.userId > 0 ? p.accent : MoserPalette.muted,
                        ),
                        const SizedBox(width: 9),
                        const Text(
                          'm1_user_id',
                          style: TextStyle(fontSize: 12.5, color: MoserPalette.muted),
                        ),
                        const Spacer(),
                        Text(
                          vm.userId <= 0
                              ? 'Guest (0)'
                              : () {
                                  final raw = vm.userId.toString();
                                  return raw.length > 2
                                      ? '••••${raw.substring(raw.length - 2)}'
                                      : '••••';
                                }(),
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  TextField(
                    controller: _uidController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'm1_user_id (0 = Guest)',
                      filled: true,
                      fillColor: MoserPalette.bg,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MoserPalette.border)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: p.accent.withValues(alpha: 0.18),
                      foregroundColor: p.accent,
                      side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      vm.saveUserId(int.tryParse(_uidController.text.trim()) ?? 0);
                      setState(() => _editingUid = false);
                    },
                    child: Text(s.saveUid, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
                const SizedBox(height: 10),
                Text(s.authHint, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted, height: 1.5)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _chipBtn(s.setupGuideBtn, _showOnboardingSheet),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _chipBtn(
                        vm.isDemoMode ? s.demoExitBtn : s.demoModeBtn,
                        () => vm.isDemoMode ? vm.disconnect() : vm.startDemoMode(),
                      ),
                    ),
                  ],
                ),
                if (vm.lastWatchId != null) ...[
                  const SizedBox(height: 8),
                  _chipBtn(s.switchWatchBtn, () async {
                    await vm.forgetSavedWatch();
                    await vm.connectAndRead(picker: _pickWatchDialog);
                  }),
                ],
              ],
            ),
          ),
        ),
        TipJarCard(
          supportedPlatform: _tipJar.isSupportedPlatform,
          storeLoaded: _tipStoreLoaded,
          tiers: _tipTiers,
          buyingTipId: _buyingTipId,
          statusMsg: _tipStatusMsg,
          statusSuccess: _tipStatusSuccess,
          strings: s,
          palette: p,
          onSelectTier: (tier) => _handleTipTap(tier, s),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Off-Grid+ (Mobile) · v1.2.0',
              style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
            const Text(' · ', style: TextStyle(fontSize: 11, color: Color(0xFF64748B))),
            GestureDetector(
              onTap: _showPrivacySheet,
              child: Text(
                vm.langCode == 'ja' ? 'プライバシー・免責事項' : 'Privacy & Disclaimer',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: p.accent.withValues(alpha: 0.85),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAiSettingsCard(WatchViewModel vm, AppStrings s, MoserPalette p) {
    final hasSavedKeyForProvider =
        vm.aiConfig.apiKey.isNotEmpty && vm.aiConfig.provider == _draftAiProvider;
    final modelOptions = _draftAiProvider.modelOptions;
    final selectedDropdownModel = modelOptions.isNotEmpty
        ? (modelOptions.any((o) => o.id == _aiModelController.text.trim())
            ? _aiModelController.text.trim()
            : _draftAiProvider.defaultModel)
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                MoserIcon(MoserSvgs.spark, size: 15, color: p.accent, fillColor: p.accent),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(s.aiTitle, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: MoserPalette.muted)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(s.aiProviderLbl, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted)),
            const SizedBox(height: 6),
            DropdownButtonFormField<AiProvider>(
              initialValue: _draftAiProvider,
              dropdownColor: MoserPalette.card2,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: MoserPalette.bg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MoserPalette.border)),
              ),
              items: AiProvider.values
                  .map((pr) => DropdownMenuItem(value: pr, child: Text(pr.label, style: const TextStyle(fontSize: 13.5))))
                  .toList(),
              onChanged: (v) {
                if (v == null) return;
                setState(() {
                  _draftAiProvider = v;
                  _aiModelController.text = v.defaultModel;
                  _aiKeyController.clear();
                  _editingApiKey = false;
                });
              },
            ),
            if (_draftAiProvider != AiProvider.none) ...[
              const SizedBox(height: 12),
              Text(s.aiModelLbl, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted)),
              const SizedBox(height: 6),
              if (modelOptions.isNotEmpty)
                DropdownButtonFormField<String>(
                  key: ValueKey('model-${_draftAiProvider.id}-$selectedDropdownModel'),
                  initialValue: selectedDropdownModel,
                  isExpanded: true,
                  dropdownColor: MoserPalette.card2,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    fillColor: MoserPalette.bg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MoserPalette.border)),
                  ),
                  items: modelOptions
                      .map(
                        (opt) => DropdownMenuItem<String>(
                          value: opt.id,
                          child: Text(
                            opt.label,
                            style: const TextStyle(fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _aiModelController.text = v);
                  },
                )
              else
                TextField(
                  controller: _aiModelController,
                  decoration: InputDecoration(
                    hintText: _draftAiProvider.defaultModel,
                    filled: true,
                    fillColor: MoserPalette.bg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MoserPalette.border)),
                  ),
                ),
              if (_draftAiProvider == AiProvider.custom) ...[
                const SizedBox(height: 12),
                Text(s.aiBaseUrlLbl, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted)),
                const SizedBox(height: 6),
                TextField(
                  controller: _aiBaseUrlController,
                  decoration: InputDecoration(
                    hintText: 'https://openrouter.ai/api/v1',
                    filled: true,
                    fillColor: MoserPalette.bg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MoserPalette.border)),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(s.aiApiKeyLbl, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted)),
                  if (hasSavedKeyForProvider && _editingApiKey)
                    GestureDetector(
                      onTap: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        _aiKeyController.clear();
                        setState(() => _editingApiKey = false);
                      },
                      child: Text(
                        s.cancel,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: MoserPalette.muted),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (hasSavedKeyForProvider && !_editingApiKey)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  decoration: BoxDecoration(
                    color: MoserPalette.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.accent.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lock_rounded, size: 15, color: p.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '••••••••••••••••',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 1.2),
                            ),
                            Text(
                              s.aiKeySavedBadge,
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: p.accent),
                            ),
                          ],
                        ),
                      ),
                      _chipBtn(
                        s.editBtn,
                        () => setState(() {
                          _aiKeyController.clear();
                          _editingApiKey = true;
                        }),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          _aiKeyController.clear();
                          setState(() => _editingApiKey = false);
                          vm.saveAiConfig(
                            AiConfig(
                              provider: _draftAiProvider,
                              apiKey: '',
                              model: selectedDropdownModel ?? _aiModelController.text.trim(),
                              customBaseUrl: _aiBaseUrlController.text.trim(),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                          decoration: BoxDecoration(
                            color: MoserPalette.danger.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: MoserPalette.danger.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            s.clearBtn,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: MoserPalette.danger),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                TextField(
                  controller: _aiKeyController,
                  obscureText: true,
                  enableSuggestions: false,
                  autocorrect: false,
                  decoration: InputDecoration(
                    hintText: hasSavedKeyForProvider ? s.aiKeyReplaceHint : 'sk-... / AIza... / sk-ant-...',
                    hintStyle: const TextStyle(fontSize: 12.5, color: MoserPalette.muted),
                    filled: true,
                    fillColor: MoserPalette.bg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: MoserPalette.border)),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: p.accent.withValues(alpha: 0.18),
                foregroundColor: p.accent,
                side: BorderSide(color: p.accent.withValues(alpha: 0.55), width: 1.2),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                final enteredKey = _aiKeyController.text.trim();
                final effectiveKey = enteredKey.isNotEmpty
                    ? enteredKey
                    : (hasSavedKeyForProvider ? vm.aiConfig.apiKey : '');
                final effectiveModel = selectedDropdownModel ?? _aiModelController.text.trim();
                vm.saveAiConfig(
                  AiConfig(
                    provider: _draftAiProvider,
                    apiKey: effectiveKey,
                    model: effectiveModel,
                    customBaseUrl: _aiBaseUrlController.text.trim(),
                  ),
                );
                // Immediately wipe key input from UI memory and lock view after saving
                _aiKeyController.clear();
                setState(() => _editingApiKey = false);
              },
              icon: MoserIcon(MoserSvgs.spark, size: 16, color: p.accent, fillColor: p.accent),
              label: Text(s.aiSaveBtn, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 10),
            Text(s.aiHint, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted, height: 1.5)),
          ],
        ),
      ),
    );
  }

  Widget _buildMoserSwitch({
    Key? key,
    required bool value,
    required Color accent,
    required ValueChanged<bool> onChanged,
  }) {
    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: 50,
          height: 30,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            color: value ? accent.withValues(alpha: 0.20) : MoserPalette.bg,
            border: Border.all(
              color: value ? accent.withValues(alpha: 0.62) : Colors.white.withValues(alpha: 0.14),
              width: 1.2,
            ),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? accent : const Color(0xFF64748B),
                boxShadow: value
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.50),
                          blurRadius: 8,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _prefRow({
    required String icon,
    required String title,
    required String subtitle,
    required MoserPalette p,
    required Widget trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.accent.withValues(alpha: 0.25)),
            ),
            child: MoserIcon(icon, size: 17, color: p.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                Text(subtitle, style: const TextStyle(fontSize: 11.5, color: MoserPalette.muted)),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
}

class _BreathingDialAura extends StatefulWidget {
  const _BreathingDialAura({
    required this.active,
    required this.accent,
    required this.size,
    required this.child,
  });

  final bool active;
  final Color accent;
  final double size;
  final Widget child;

  @override
  State<_BreathingDialAura> createState() => _BreathingDialAuraState();
}

class _BreathingDialAuraState extends State<_BreathingDialAura>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.active) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _BreathingDialAura oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.active && _ctrl.isAnimating) {
      _ctrl.stop();
      _ctrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final t = Curves.easeInOut.transform(_ctrl.value);
        return Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.accent.withValues(alpha: 0.14 + 0.28 * t),
                blurRadius: 16 + 14 * t,
                spreadRadius: 1 + 4 * t,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
