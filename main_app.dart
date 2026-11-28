import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

// اگر پوشهٔ audio را هم داخل assets/www گذاشتید (و در pubspec معرفی کردید)، این را true کنید.
const bool kBundledAudio = false;

// بستن بالاترین پنجرهٔ باز اپ (با دکمهٔ برگشت گوشی)
const String kCloseTopJs = r"""
(function(){
  var ids=['q19aux','q19ckx','q19dlx','q19ovx','q19clx','q19ptx','q19mmx','q19mxx','q19jx','nkx'];
  for(var i=0;i<ids.length;i++){
    var e=document.getElementById(ids[i]);
    if(e && e.offsetParent!==null){ e.click(); return 'closed'; }
  }
  return 'none';
})()
""";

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
      ))
      ..loadFlutterAsset('assets/www/index.html');

    final p = c.platform;
    if (p is AndroidWebViewController) {
      p.setMediaPlaybackRequiresUserGesture(false);
      // نادیده گرفتن بزرگی فونت سیستم (اگر در این نسخه نبود، خطا نمی‌دهد)
      try {
        (p as dynamic).setTextZoom(100);
      } catch (_) {}
    }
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
