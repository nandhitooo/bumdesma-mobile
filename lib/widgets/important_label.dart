import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

/// Badge kecil "Important" untuk menandai field wajib pada formulir.
class ImportantLabel extends StatelessWidget {
  const ImportantLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.warningSurface,
        borderRadius: BorderRadius.circular(AppRadius.round),
        border: Border.all(color: AppColors.warningBorder),
      ),
      child: const Text(
        'Important',
        style: TextStyle(
          color: AppColors.warning,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
