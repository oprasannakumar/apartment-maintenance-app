import 'package:flutter/material.dart';

class FlatTileWidget extends StatelessWidget {
  final String flatNumber;
  final bool isPaid;
  final String? subtitle;
  final String? rateLabel;
  final bool isVacantRate;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const FlatTileWidget({
    super.key,
    required this.flatNumber,
    required this.isPaid,
    this.subtitle,
    this.rateLabel,
    this.isVacantRate = false,
    required this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isPaid ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2);
    final borderColor =
        isPaid ? const Color(0xFF86EFAC) : const Color(0xFFFECACA);
    final textColor =
        isPaid ? const Color(0xFF15803D) : const Color(0xFFDC2626);
    final badgeColor =
        isPaid ? const Color(0xFF15803D) : const Color(0xFFDC2626);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1.1),
          ),
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isPaid) ...[
                    Icon(Icons.check_circle, size: 11, color: textColor),
                    const SizedBox(width: 2),
                  ],
                  Text(
                    flatNumber,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ],
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 8.5,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
              if (rateLabel != null && rateLabel!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: isVacantRate
                        ? const Color(0xFFF3E8FF)
                        : const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    rateLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: isVacantRate
                          ? const Color(0xFF7E22CE)
                          : const Color(0xFF1D4ED8),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 3),
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                padding: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(5),
                ),
                alignment: Alignment.center,
                child: Text(
                  isPaid ? 'PAID' : 'PENDING',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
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
