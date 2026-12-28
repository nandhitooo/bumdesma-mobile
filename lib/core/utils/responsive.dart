import 'package:material_ui/material_ui.dart';

/// Breakpoint lebar layar untuk tata letak tablet.
const double kWideLayoutBreakpoint = 600;

/// Lebar maksimum konten pada layar tablet.
const double kMaxContentWidth = 560;

/// True jika lebar layar mencapai breakpoint tablet.
bool isWideScreen(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= kWideLayoutBreakpoint;

/// Faktor skala font sistem.
double textScaleOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1);

/// True jika skala font sistem cukup besar sehingga baris sempit perlu
/// ditumpuk agar teks tidak terpotong.
bool hasLargeText(BuildContext context) => textScaleOf(context) > 1.15;

/// Membatasi lebar [child] ke [maxWidth] dan menaruhnya di tengah layar.
///
/// Pada layar HP, lebar tetap penuh. Pada tablet (600+ dp), konten dibatasi
/// sekitar 560 dp dan ditengahkan.
class ResponsiveContent extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ResponsiveContent({
    super.key,
    required this.child,
    this.maxWidth = kMaxContentWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}
