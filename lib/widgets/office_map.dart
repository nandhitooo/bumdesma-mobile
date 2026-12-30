import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/theme/app_theme.dart';

/// Pratinjau peta lokasi kantor memakai Google Maps embed di dalam WebView.
///
/// Peta hanya tampilan (bukan untuk interaksi) supaya gestur scroll sheet
/// tidak bentrok dengan peta. Koordinat berasal dari WorkSchedule
/// (officeLatitude/officeLongitude).
class OfficeMap extends StatefulWidget {
  final double? latitude;
  final double? longitude;

  const OfficeMap({super.key, required this.latitude, required this.longitude});

  @override
  State<OfficeMap> createState() => _OfficeMapState();
}

class _OfficeMapState extends State<OfficeMap> {
  late final WebViewController _controller;
  late final bool _hasCoordinates;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _hasCoordinates = _isValidCoordinate(widget.latitude, widget.longitude);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(AppColors.surfaceAlt)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _loading = true;
              _failed = false;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == false) return;
            if (!mounted) return;
            setState(() {
              _loading = false;
              _failed = true;
            });
          },
        ),
      );

    if (_hasCoordinates) {
      _loadMap();
    } else {
      _loading = false;
      _failed = true;
    }
  }

  static bool _isValidCoordinate(double? latitude, double? longitude) {
    return latitude != null &&
        longitude != null &&
        latitude.isFinite &&
        longitude.isFinite;
  }

  Future<void> _loadMap() async {
    final latitude = widget.latitude!.toStringAsFixed(6);
    final longitude = widget.longitude!.toStringAsFixed(6);
    final src =
        'https://maps.google.com/maps?q=$latitude,$longitude'
        '&z=17&hl=id&output=embed';

    final html =
        '''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<style>
html, body {
  margin: 0;
  padding: 0;
  width: 100%;
  height: 100%;
  overflow: hidden;
  background: #F5F7F6;
}
iframe {
  display: block;
  width: 100%;
  height: 100%;
  border: 0;
  margin: 0;
  padding: 0;
}
</style>
</head>
<body>
<iframe src="$src" allowfullscreen></iframe>
</body>
</html>
''';

    try {
      await _controller.loadHtmlString(
        html,
        baseUrl: 'https://maps.google.com/',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: double.infinity,
        height: 180,
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (!_hasCoordinates || _failed) {
      return Container(
        color: AppColors.surfaceAlt,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        child: const Text(
          'Peta tidak dapat dimuat',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(child: WebViewWidget(controller: _controller)),
        if (_loading)
          Container(
            color: AppColors.surfaceAlt,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      ],
    );
  }
}
