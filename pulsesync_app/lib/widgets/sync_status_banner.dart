import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class SyncStatusBanner extends StatelessWidget {
  final bool isOnline;
  final bool isSyncing;
  final int pendingCount;
  final VoidCallback onSyncPressed;

  const SyncStatusBanner({
    super.key,
    required this.isOnline,
    required this.isSyncing,
    required this.pendingCount,
    required this.onSyncPressed,
  });

  @override
  Widget build(BuildContext context) {
    final Color statusColor;
    final IconData statusIcon;
    final String statusText;

    if (!isOnline) {
      statusColor = AppTheme.warningAmber;
      statusIcon = Icons.cloud_off_rounded;
      statusText = pendingCount > 0
          ? 'Offline Mode • $pendingCount change(s) queued'
          : 'Offline Mode • Reading cached data';
    } else if (pendingCount > 0) {
      statusColor = AppTheme.accentCoral;
      statusIcon = Icons.sync_problem_rounded;
      statusText = 'Online • $pendingCount pending sync';
    } else {
      statusColor = AppTheme.successGreen;
      statusIcon = Icons.cloud_done_rounded;
      statusText = 'Online • All data synced';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusText,
              style: TextStyle(
                color: statusColor,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          if (isSyncing)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: statusColor,
              ),
            )
          else if (isOnline)
            TextButton(
              onPressed: onSyncPressed,
              style: TextButton.styleFrom(
                foregroundColor: statusColor,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Sync Now',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}