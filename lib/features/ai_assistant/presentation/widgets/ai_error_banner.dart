import 'package:flutter/material.dart';

class AiErrorBanner extends StatelessWidget {
  const AiErrorBanner({
    super.key,
    required this.onRetry,
    this.onDismiss,
  });

  final VoidCallback onRetry;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Colors.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Xatolik yuz berdi. Qayta urinib ko\'ring.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.red.shade700,
                height: 1.3,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Qayta',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              onPressed: onDismiss,
              icon: const Icon(Icons.close_rounded, size: 18),
              color: Colors.red.shade700,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
        ],
      ),
    );
  }
}
