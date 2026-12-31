import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'state/air5_controller.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.black,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const Air5App());
}

class Air5App extends StatefulWidget {
  const Air5App({super.key});

  @override
  State<Air5App> createState() => _Air5AppState();
}

class _Air5AppState extends State<Air5App> with WidgetsBindingObserver {
  final Air5Controller _ctrl = Air5Controller();
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ctrl.onToast = (msg) {
      final m = _messengerKey.currentState;
      if (m == null) return;
      m.hideCurrentSnackBar();
      m.showSnackBar(
        SnackBar(
          content: Text(
            msg,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1C1F26),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          duration: const Duration(milliseconds: 2400),
        ),
      );
    };
    _ctrl.init();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _ctrl.setForeground(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Air 5 X',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      scaffoldMessengerKey: _messengerKey,
      home: HomeScreen(ctrl: _ctrl),
    );
  }
}
