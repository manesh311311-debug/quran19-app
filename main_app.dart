import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

// اگر پوشهٔ audio را هم داخل assets/www گذاشتید (و در pubspec معرفی کردید)، این را true کنید.
const bool kBundledAudio = false;

// هش SHA-256 فایل‌های HTML؛ هنگام ساخت (GitHub Actions) با --dart-define پر می‌شود.
// اگر خالی باشد (ساخت محلی)، بررسی انجام نمی‌شود.
const String kIndexSha = String.fromEnvironment('INDEX_SHA256');
const String kCardsSha = String.fromEnvironment('CARDS_SHA256');

// بستن بالاترین پنجرهٔ باز اپ (با دکمهٔ برگشت گوشی)
const String kCloseTopJs = r"""
(function(){
  var ids=['q19sks','q19fns','q19endh','q19mnx','q19aux','q19ckx','q19ovx','q19clx','q19c1x','q19ptx','q19mmx','q19mxx','q19jx','nkx'];
  for(var i=0;i<ids.length;i++){
    var e=document.getElementById(ids[i]);
    if(e && e.offsetParent!==null){ e.click(); return 'closed'; }
  }
  return 'none';
})()
""";

/// نام فایلی که هشش با مقدار مورد انتظار نمی‌خواند؛ اگر همه سالم بود null.
Future<String?> verifyAssets() async {
  if (kIndexSha.isEmpty) return null;
  final checks = <String, String>{'assets/www/index.html': kIndexSha};
  if (kCardsSha.isNotEmpty) {
    checks['assets/www/cards.html'] = kCardsSha;
  }
  for (final e in checks.entries) {
    final d = await rootBundle.load(e.key);
    final bytes = d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    final h = sha256.convert(bytes).toString();
    if (h != e.value.toLowerCase()) {
      return e.key;
    }
  }
  return null;
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(const Quran19App());
}

class Quran19App extends StatelessWidget {
  const Quran19App({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'قرآن کریپتوگرافی ۱۹',
      theme: ThemeData.dark(useMaterial3: true),
      home: const Viewer(),
    );
  }
}

class Viewer extends StatefulWidget {
  const Viewer({super.key});
  @override
  State<Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<Viewer> {
  late final WebViewController c;
  String? _bad;

  @override
  void initState() {
    super.initState();
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF05020F))
      ..setNavigationDelegate(NavigationDelegate(
        // آفلاین: لینک‌های بیرونی باز نمی‌شوند
        onNavigationRequest: (r) {
          final u = r.url;
          if (u.startsWith('file:') ||
              u.startsWith('about:') ||
              u.startsWith('blob:') ||
              u.startsWith('data:')) {
            return NavigationDecision.navigate;
          }
          return NavigationDecision.prevent;
        },
        onPageFinished: (_) {
          if (kBundledAudio) {
            c.runJavaScript('window.Q19FILES=true;');
          }
        },
      ));

    final p = c.platform;
    if (p is AndroidWebViewController) {
      p.setMediaPlaybackRequiresUserGesture(false);
      // نادیده گرفتن بزرگی فونت سیستم (اگر در این نسخه نبود، خطا نمی‌دهد)
      try {
        (p as dynamic).setTextZoom(100);
      } catch (_) {}
    }
    _start();
  }

  Future<void> _start() async {
    final bad = await verifyAssets();
    if (!mounted) return;
    if (bad != null) {
      setState(() {
        _bad = bad;
      });
      return;
    }
    await c.loadFlutterAsset('assets/www/index.html');
  }

  Future<void> _onBack() async {
    try {
      final r = await c.runJavaScriptReturningResult(kCloseTopJs);
      if (r.toString().contains('closed')) return;
    } catch (_) {}
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_bad != null) {
      return Scaffold(
        backgroundColor: const Color(0xFF05020F),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'فایل برنامه دستکاری یا ناقص شده است ($_bad).\nلطفاً برنامه را از منبع معتبر دوباره نصب کنید.',
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(fontSize: 16, height: 1.9),
              ),
            ),
          ),
        ),
      );
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF05020F),
        body: SafeArea(child: WebViewWidget(controller: c)),
      ),
    );
  }
}
