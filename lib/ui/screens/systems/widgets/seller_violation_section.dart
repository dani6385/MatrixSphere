import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

class SellerViolationSection extends StatelessWidget {
  final List<SellerViolationItem> violations;
  final Future<void> Function(String violationId)? onResolveViolation;

  const SellerViolationSection({
    super.key,
    required this.violations,
    this.onResolveViolation,
  });

  @override
  Widget build(BuildContext context) {
    if (violations.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('Tidak ada laporan pelanggaran seller.'),
      );
    }

    return Column(
      children: violations.map((v) {
        final severityColor = v.severity == 'berat'
            ? Colors.red
            : v.severity == 'sedang'
                ? Colors.orange
                : Colors.amber.shade800;

        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: CircleAvatar(
              backgroundColor: severityColor.withValues(alpha: 0.15),
              child: Icon(Icons.warning_amber_rounded, color: severityColor),
            ),
            title: Text(
              v.sellerName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(v.violationType),
                const SizedBox(height: 6),
                Text(
                  'Tingkat: ${v.severity.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: severityColor,
                  ),
                ),
              ],
            ),
            trailing: v.isResolved
                ? const Icon(Icons.check_circle, color: Colors.green)
                : TextButton(
                    onPressed: () async {
                      await onResolveViolation?.call(v.id);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Pelanggaran ${v.sellerName} selesai.'),
                        ),
                      );
                    },
                    child: const Text('Tandai Selesai'),
                  ),
          ),
        );
      }).toList(),
    );
  }
}