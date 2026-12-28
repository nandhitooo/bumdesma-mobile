import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Label field wajib untuk [InputDecoration.label]: teks label diikuti
/// tanda "*" merah.
class RequiredLabel extends StatelessWidget {
  final String text;

  const RequiredLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: text),
            const TextSpan(
              text: ' *',
              style: TextStyle(color: AppColors.danger),
            ),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }
}

/// Tanda "*" merah untuk label field wajib di luar [InputDecoration].
class RequiredAsterisk extends StatelessWidget {
  const RequiredAsterisk({super.key});

  @override
  Widget build(BuildContext context) {
    return const Text(
      '*',
      style: TextStyle(
        color: AppColors.danger,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
