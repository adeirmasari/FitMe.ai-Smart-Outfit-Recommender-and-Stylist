import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

const _fitMeUrl = String.fromEnvironment(
  'FITME_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FitMeApp());
}

class FitMeApp extends StatelessWidget {
  const FitMeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'FitMe.ai',
      theme: ThemeData(
        colorSchemeSeed: const Color(0xff7c2a24),
        scaffoldBackgroundColor: const Color(0xfff5f0e8),
      ),
      home: const FitMeWebScreen(),
    );
  }
}

class FitMeWebScreen extends StatefulWidget {
  const FitMeWebScreen({super.key});

  @override
  State<FitMeWebScreen> createState() => _FitMeWebScreenState();
}

class _FitMeWebScreenState extends State<FitMeWebScreen> {
  final _picker = ImagePicker();
  late final Uri _url;
  late final WebViewController _controller;
  bool _ready = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      _url = Uri.parse(_fitMeUrl);
      final localHost = const {'127.0.0.1', '10.0.2.2'}.contains(_url.host);
      if (_url.host.isEmpty ||
          _url.userInfo.isNotEmpty ||
          (!_url.isScheme('https') && !(_url.isScheme('http') && localHost))) {
        throw const FormatException('Alamat server FitMe.ai tidak valid.');
      }

      _controller = WebViewController();
      final android = _controller.platform as AndroidWebViewController;
      await android.setOnShowFileSelector(_chooseImage);
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setBackgroundColor(const Color(0xfff5f0e8));
      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final destination = Uri.tryParse(request.url);
            final sameOrigin =
                destination != null &&
                destination.scheme == _url.scheme &&
                destination.host == _url.host &&
                destination.port == _url.port;
            return sameOrigin
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onPageStarted: (_) => _setPageState(loading: true),
          onPageFinished: (_) {
            if (mounted && _error == null) _setPageState(loading: false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) {
              _setPageState(
                loading: false,
                error: 'Server FitMe.ai tidak dapat dihubungi.',
              );
            }
          },
        ),
      );
      if (!mounted) return;
      setState(() => _ready = true);
      await _openFitMe();
    } on Exception catch (_) {
      _setPageState(loading: false, error: 'FitMe.ai gagal dibuka.');
    }
  }

  void _setPageState({required bool loading, String? error}) {
    if (!mounted) return;
    setState(() {
      _loading = loading;
      _error = error;
    });
  }

  Future<void> _openFitMe() async {
    _setPageState(loading: true);
    try {
      await _controller.loadRequest(_url);
    } on PlatformException {
      _setPageState(
        loading: false,
        error: 'Server FitMe.ai tidak dapat dihubungi.',
      );
    }
  }

  Future<List<String>> _chooseImage(FileSelectorParams request) async {
    try {
      final image = await _picker.pickImage(
        source: request.isCaptureEnabled
            ? ImageSource.camera
            : ImageSource.gallery,
      );
      return image == null ? const [] : [Uri.file(image.path).toString()];
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto tidak dapat dibuka. Coba lagi.')),
        );
      }
      return const [];
    }
  }

  Future<void> _goBack() async {
    if (_ready && await _controller.canGoBack()) {
      await _controller.goBack();
    } else {
      await SystemNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _goBack();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_ready) WebViewWidget(controller: _controller),
              if (_loading)
                const Align(
                  alignment: Alignment.topCenter,
                  child: LinearProgressIndicator(),
                ),
              if (_error case final message?)
                ColoredBox(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(message, textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          const Text(
                            'Periksa apakah Django di laptop masih berjalan dan koneksi Android sudah aktif.',
                            textAlign: TextAlign.center,
                          ),
                          if (_ready) ...[
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _openFitMe,
                              child: const Text('Coba lagi'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
