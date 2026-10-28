import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    this.icon,
  });

  factory StatusBadge.stockStatus({
    required int stock,
    required int minStock,
  }) {
    if (stock <= 0) {
      return const StatusBadge(
        label: 'HABIS',
        backgroundColor: AppColors.dangerBg,
        textColor: AppColors.dangerText,
        icon: Icons.cancel_outlined,
      );
    } else if (stock <= minStock) {
      return const StatusBadge(
        label: 'MENIPIS',
        backgroundColor: AppColors.warningBg,
        textColor: AppColors.warningText,
        icon: Icons.warning_amber_rounded,
      );
    } else {
      return const StatusBadge(
        label: 'AMAN',
        backgroundColor: AppColors.successBg,
        textColor: AppColors.successText,
        icon: Icons.check_circle_outline,
      );
    }
  }

  factory StatusBadge.transaksi({required String jenis, required int jumlah, String satuan = ''}) {
    final isMasuk = jenis.toUpperCase() == 'MASUK';
    return StatusBadge(
      label: isMasuk ? '+$jumlah $satuan' : '-$jumlah $satuan',
      backgroundColor: isMasuk ? AppColors.successBg : AppColors.dangerBg,
      textColor: isMasuk ? AppColors.successText : AppColors.dangerText,
      icon: isMasuk ? Icons.arrow_downward : Icons.arrow_upward,
    );
  }

  factory StatusBadge.role({required String role}) {
    final isAdmin = role.toUpperCase() == 'ADMIN';
    return StatusBadge(
      label: role.toUpperCase(),
      backgroundColor: isAdmin ? AppColors.accentBg : AppColors.surfaceVariant,
      textColor: isAdmin ? AppColors.primary : AppColors.textSecondary,
      icon: isAdmin ? Icons.admin_panel_settings : Icons.badge_outlined,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
