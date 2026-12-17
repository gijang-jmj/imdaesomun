import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:imdaesomun/src/core/services/bmc_viewer.dart';
import 'package:imdaesomun/src/data/models/file.dart';
import 'package:imdaesomun/src/ui/widgets/app_bar/app_app_bar.dart';
import 'package:imdaesomun/src/ui/widgets/error/default_error.dart';
import 'package:webview_flutter/webview_flutter.dart';

class DocumentViewer extends StatefulWidget {
  final File file;

  const DocumentViewer({super.key, required this.file});

  @override
  State<DocumentViewer> createState() => _DocumentViewerState();
}

class _DocumentViewerState extends State<DocumentViewer> {
  final _controller = WebViewController();
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  void _finish({bool failed = false}) {
    if (!mounted || _failed) return;
    setState(() {
      _loading = false;
      _failed = failed;
    });
  }

  Future<void> _open() async {
    try {
      final uri = await resolveDocumentUri(Uri.parse(widget.file.fileLink));
      if (!mounted) return;
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => _finish(),
          onWebResourceError: (error) {
            if (error.isForMainFrame == true) _finish(failed: true);
          },
        ),
      );
      if (Platform.isAndroid && !isBmcUri(uri)) {
        await _controller.setUserAgent(
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/138.0.0.0 Safari/537.36',
        );
      }
      if (!mounted) return;
      final fileId = widget.file.fileId;
      if (fileId != null && fileId.isNotEmpty) {
        await _controller.loadRequest(
          uri,
          method: LoadRequestMethod.post,
          headers: const {'Content-Type': 'application/x-www-form-urlencoded'},
          body: utf8.encode(Uri(queryParameters: {'attachNo': fileId}).query),
        );
      } else {
        await _controller.loadRequest(uri);
      }
    } catch (_) {
      _finish(failed: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppAppBar(title: const Text('문서 뷰어')),
      body: SafeArea(
        child:
            _failed
                ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const DefaultError(message: '문서를 불러오지 못했어요'),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _failed = false;
                            _loading = true;
                          });
                          _open();
                        },
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
                )
                : Stack(
                  fit: StackFit.expand,
                  children: [
                    WebViewWidget(controller: _controller),
                    if (_loading)
                      const Center(child: CircularProgressIndicator()),
                  ],
                ),
      ),
    );
  }
}
