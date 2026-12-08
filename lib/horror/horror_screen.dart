import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// ليالي الرصاص | نوتشى سفينتسا — the offline three.js horror game.
///
/// The whole game ships in `assets/horror/` and is served from the app bundle by a
/// local HTTP server (ES modules, fetch() and audio decoding need http://, not file://).
/// No network, no Firebase reads/writes, nothing paid.
///
/// The page calls `window.flutter_inappwebview.callHandler('gameResult', {result, reachedTime})`
/// with result = 'win' | 'lose' | 'quit'; we then pop back to the leaderboard.
class HorrorScreen extends StatefulWidget {
  const HorrorScreen({super.key});

  @override
  State<HorrorScreen> createState() => _HorrorScreenState();
}

/// One server for the whole app run; started lazily, reused on every visit.
final InAppLocalhostServer _server = InAppLocalhostServer(documentRoot: 'assets/horror', port: _port);
const int _port = 8471;

class _HorrorScreenState extends State<HorrorScreen> {
  bool _ready = false;
  bool _closing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WakelockPlus.enable();
    _start();
  }

  Future<void> _start() async {
    try {
      if (!_server.isRunning()) await _server.start();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    // give the rotation back to the app's normal settings shortly after we are gone
    Future<void>.delayed(const Duration(milliseconds: 900), () => SystemChrome.setPreferredOrientations(const []));
    super.dispose();
  }

  void _finish(String result) {
    if (_closing || !mounted) return;
    _closing = true;
    Navigator.of(context).popUntil((route) => route.settings.name == '/home' || route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: _error != null
            ? _Failure(message: _error!, onBack: () => Navigator.of(context).maybePop())
            : !_ready
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF2A2A)))
                : InAppWebView(
                    initialUrlRequest: URLRequest(url: WebUri('http://localhost:$_port/index.html')),
                    initialSettings: InAppWebViewSettings(
                      javaScriptEnabled: true,
                      mediaPlaybackRequiresUserGesture: false,
                      allowsInlineMediaPlayback: true,
                      transparentBackground: false,
                      supportZoom: false,
                      disableContextMenu: true,
                      disableLongPressContextMenuOnLinks: true,
                      allowsLinkPreview: false,
                      disallowOverScroll: true,
                      verticalScrollBarEnabled: false,
                      horizontalScrollBarEnabled: false,
                      useHybridComposition: true,
                      hardwareAcceleration: true,
                      isInspectable: kDebugMode,
                    ),
                    onWebViewCreated: (controller) {
                      controller.addJavaScriptHandler(
                        handlerName: 'gameResult',
                        callback: (args) {
                          var result = 'quit';
                          if (args.isNotEmpty && args.first is Map) {
                            result = '${(args.first as Map)['result'] ?? 'quit'}';
                          }
                          // let the page finish its last frame / fade before we leave
                          Future<void>.delayed(const Duration(milliseconds: 250), () => _finish(result));
                          return true;
                        },
                      );
                    },
                    onReceivedError: (controller, request, error) {
                      if (request.isForMainFrame ?? false) {
                        if (mounted) setState(() => _error = error.description);
                      }
                    },
                  ),
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.message, required this.onBack});

  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('تعذّر تشغيل اللعبة', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 16),
          TextButton(onPressed: onBack, child: const Text('رجوع', style: TextStyle(color: Color(0xFFFF2A2A)))),
        ],
      ),
    );
  }
}
