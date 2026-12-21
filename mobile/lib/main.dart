import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest.dart' as tzdata;

import 'data/services/local_prefs_service.dart';
import 'data/services/moser_ble_service.dart';
import 'ui/core/theme.dart';
import 'ui/features/home/view_models/watch_view_model.dart';
import 'ui/features/home/views/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  runApp(const MoserOffGridApp());
}

class MoserOffGridApp extends StatefulWidget {
  const MoserOffGridApp({super.key});

  @override
  State<MoserOffGridApp> createState() => _MoserOffGridAppState();
}

class _MoserOffGridAppState extends State<MoserOffGridApp> {
  late final WatchViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = WatchViewModel(
      bleService: MoserBleService(),
      prefsService: LocalPrefsService(),
    )..init();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        return MaterialApp(
          title: 'Moser Off-Grid Setting App',
          debugShowCheckedModeBanner: false,
          theme: buildMoserThemeData(_vm.theme),
          home: HomeScreen(vm: _vm),
        );
      },
    );
  }
}
