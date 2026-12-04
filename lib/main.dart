
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.purple,
      systemNavigationBarColor: Colors.purple,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  if (kDebugMode) {
    AndroidWebViewController.enableDebugging(true);
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: WebViewScreen(),
    );
  }
}

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController controller;

  bool isLoading = true;
  bool hasError = false;
  String errorMessage = 'Unable to load the page.';

  final String initialUrl =
      'https://jyeshthabuddy.com/serviceseeker/mobile-app-process';

  @override
  void initState() {
    super.initState();

    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            debugPrint('========== NAVIGATION ==========');
            debugPrint('URL: ${request.url}');
            debugPrint('Navigation: ${request.isMainFrame}');
            debugPrint('================================');

            return NavigationDecision.navigate;
          },
          onPageStarted: (String url) {
            debugPrint('Page Started: $url');

            if (mounted) {
              setState(() {
                isLoading = true;
                hasError = false;
              });
            }
          },

          onPageFinished: (String url) async {
            debugPrint('Page Finished: $url');

            try {
              final result = await controller.runJavaScriptReturningResult(
                'JSON.stringify({'
                    'title: document.title,'
                    'url: window.location.href,'
                    'readyState: document.readyState'
                    '})',
              );

              debugPrint('PAGE DETAILS: $result');
            } catch (e) {
              debugPrint('Page diagnostic error: $e');
            }

            if (mounted) {
              setState(() {
                isLoading = false;
                hasError = false;
              });
            }
          },

          // WebView errors
          onWebResourceError: (error) {
            debugPrint('WebView Error: ${error.description}');
            debugPrint('Error Code: ${error.errorCode}');
            debugPrint('Error Type: ${error.errorType}');
            debugPrint('Failed URL: ${error.url}');
            debugPrint('Main Frame: ${error.isForMainFrame}');

            // Display an error only if the main page failed.
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                isLoading = false;
                hasError = true;
                errorMessage = error.description;
              });
            }
          },

          // HTTP errors
          onHttpError: (HttpResponseError error) {
            debugPrint('========== HTTP ERROR ==========');
            debugPrint('Status: ${error.response?.statusCode}');
            debugPrint('URL: ${error.request?.uri}');
            debugPrint('Method: ${error.request?.uri}');
            debugPrint('================================');
          },
        ),
      )
      ..loadRequest(Uri.parse(initialUrl));
  }

  // Retry loading the page.
  Future<void> retryPage() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        hasError = false;
      });
    }

    await controller.reload();
  }

  // Handle back navigation.
  Future<void> handleBack() async {
    if (await controller.canGoBack()) {
      await controller.goBack();
    } else {
      showExitDialog();
    }
  }

  // Exit confirmation dialog.
  void showExitDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Exit App?'),
          content: const Text(
            'Are you sure you want to exit Jyeshtha Buddy?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.purple),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                SystemNavigator.pop();
              },
              child: const Text(
                'Exit',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        await handleBack();
        return false;
      },
      child: Scaffold(
        body: Column(
          children: [
            // TOP PURPLE NAVIGATION BAR
            Container(
              height: 100,
              width: double.infinity,
              color: Colors.purple,
              child: SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: handleBack,
                    ),
                    const Expanded(
                      child: Text(
                        'Jyeshtha Buddy',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // WEBVIEW
            Expanded(
              child: Stack(
                children: [
                  WebViewWidget(
                    controller: controller,
                  ),

                  // LOADING INDICATOR
                  if (isLoading)
                    const Center(
                      child: CircularProgressIndicator(
                        color: Colors.purple,
                      ),
                    ),

                  // ERROR SCREEN
                  if (hasError)
                    Container(
                      width: double.infinity,
                      color: Colors.white,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.wifi_off,
                                size: 60,
                                color: Colors.purple,
                              ),

                              const SizedBox(height: 20),

                              const Text(
                                'Unable to load the page',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),

                              const SizedBox(height: 12),

                              Text(
                                errorMessage,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),

                              const SizedBox(height: 24),

                              ElevatedButton.icon(
                                onPressed: retryPage,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Retry'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.purple,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // BOTTOM PURPLE BAR
            Container(
              height: 80,
              width: double.infinity,
              color: Colors.purple,
            ),
          ],
        ),
      ),
    );
  }
}
