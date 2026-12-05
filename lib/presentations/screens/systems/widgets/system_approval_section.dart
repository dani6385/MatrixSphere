import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

class SystemApprovalSection extends StatelessWidget {
  final List<ApprovalItem> approvals;
  final Future<void> Function(String approvalId, bool isApproved)?
  onProcessApproval;

  const SystemApprovalSection({
    super.key,
    required this.approvals,
    this.onProcessApproval,
  });

  @override
  Widget build(BuildContext context) {
    if (approvals.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text('Tidak ada antrean approval.'),
      );
    }

    return Column(
      children: approvals.map((item) {
        return Card(
          elevation: 1,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text(
                        item.category,
                        style: const TextStyle(fontSize: 11),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    const Spacer(),
                    Text(
                      item.status.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text('Pemohon: ${item.requesterName}'),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () async {
                        await onProcessApproval?.call(item.id, false);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Menolak: ${item.title}')),
                        );
                      },
                      child: const Text('Tolak'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        await onProcessApproval?.call(item.id, true);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Menyetujui: ${item.title}')),
                        );
                      },
                      child: const Text('Setujui'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}