import 'package:material_ui/material_ui.dart';

import 'services/app_controller.dart';
import 'services/cpu_direct_reader.dart';
import 'services/root_backend.dart';
import 'theme.dart';
import 'ui/pages/root_gate.dart';

/// CoreLens application root. A controller can be injected for tests or previews.
class CoreLensApp extends StatefulWidget {
  const CoreLensApp({super.key, this.controller});

  final AppController? controller;

  @override
  State<CoreLensApp> createState() => _CoreLensAppState();
}

class _CoreLensAppState extends State<CoreLensApp> {
  late final AppController _controller =
      widget.controller ??
      AppController(
        backend: const RealRootBackend(),
        cpuReader: const FileCpuReader(),
      );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CoreLens',
      debugShowCheckedModeBanner: false,
      theme: CoreTheme.light(),
      darkTheme: CoreTheme.dark(),
      themeMode: ThemeMode.system,
      home: RootGate(controller: _controller),
    );
  }
}
