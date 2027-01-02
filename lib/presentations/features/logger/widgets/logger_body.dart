import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/presentations/features/chats/widgets/contact_picker_sheet.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/shop_id_approval_detail_screen.dart';
import 'package:shared_core/shared_core.dart';

import '../data/logger_service.dart';

enum _LoggerViewMode { byUid, timeline }

class LoggerBody extends StatefulWidget {
  final LoggerScope scope;
  final LoggerLoadResult? data;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;

  const LoggerBody({
    super.key,
    this.scope = LoggerScope.matrix,
    required this.data,
    required this.isLoading,
    this.errorMessage,
    required this.onRefresh,
  });

  @override
  State<LoggerBody> createState() => _LoggerBodyState();
}

class _LoggerBodyState extends State<LoggerBody> {
  final TextEditingController _searchCtrl = TextEditingController();
  _LoggerViewMode _viewMode = _LoggerViewMode.byUid;
  LoggerCategory? _selectedCategory;
  bool _onlyUnassignedOrders = false;
  String _searchQuery = '';

  List<LoggerCategory> get _availableCategories =>
      widget.scope == LoggerScope.seller
      ? const [
          LoggerCategory.orderHandled,
          LoggerCategory.unhandledComplaint,
        ]
      : const [
          LoggerCategory.approval,
          LoggerCategory.violation,
          LoggerCategory.unhandledComplaint,
          LoggerCategory.topup,
        ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _matchesQuery(LoggerEntry entry, String q) {
    if (q.isEmpty) return true;
    return entry.actorName.toLowerCase().contains(q) ||
        (entry.actorUsername ?? '').toLowerCase().contains(q) ||
        entry.actorUid.toLowerCase().contains(q) ||
        (entry.actorEmail ?? '').toLowerCase().contains(q) ||
        entry.shopName.toLowerCase().contains(q) ||
        (entry.shopId ?? '').toLowerCase().contains(q) ||
        entry.summary.toLowerCase().contains(q) ||
        (entry.note ?? '').toLowerCase().contains(q);
  }

  void _startChat(String peerUid, String peerName) {
    final user = FirebaseAuth.instance.currentUser;
    final myUid = user?.uid.trim() ?? '';
    if (myUid.isEmpty || peerUid == 'unassigned' || peerUid == myUid) return;
    final myName = (user?.displayName?.trim().isNotEmpty == true)
        ? user!.displayName!.trim()
        : (user?.email?.trim() ?? 'Pengguna');
    unawaited(
      openDirectChat(
        context,
        currentUserId: myUid,
        currentUserName: myName,
        peerId: peerUid,
        peerName: peerName,
      ),
    );
  }

  void _openShopDetail(LoggerEntry entry) {
    if (widget.scope != LoggerScope.matrix) return;
    final shopId = entry.shopId;
    if (shopId == null || shopId.isEmpty) return;
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => ShopIdApprovalDetailScreen(
            shopId: shopId,
            initialShopName: entry.shopName,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading && widget.data == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final scheme = Theme.of(context).colorScheme;
    final data = widget.data;
    final q = _searchQuery.trim().toLowerCase();

    final filteredEntries = (data?.entries ?? const <LoggerEntry>[]).where((e) {
      if (_onlyUnassignedOrders &&
          !(e.category == LoggerCategory.orderHandled &&
              e.actorUid == 'unassigned')) {
        return false;
      }
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      return _matchesQuery(e, q);
    }).toList();

    final filteredSummaries =
        (data?.summaries ?? const <LoggerUidSummary>[]).where((s) {
          if (_onlyUnassignedOrders && s.uid != 'unassigned') return false;
          if (_selectedCategory == LoggerCategory.approval &&
              s.approvalCount == 0) {
            return false;
          }
          if (_selectedCategory == LoggerCategory.violation &&
              s.violationCount == 0) {
            return false;
          }
          if (_selectedCategory == LoggerCategory.orderHandled &&
              s.orderCount == 0) {
            return false;
          }
          if (_selectedCategory == LoggerCategory.topup && s.topupCount == 0) {
            return false;
          }
          if (_selectedCategory == LoggerCategory.unhandledComplaint &&
              s.unhandledComplaintCount == 0) {
            return false;
          }
          if (q.isEmpty) return true;
          return s.name.toLowerCase().contains(q) ||
              (s.username ?? '').toLowerCase().contains(q) ||
              s.uid.toLowerCase().contains(q) ||
              (s.email ?? '').toLowerCase().contains(q) ||
              s.entries.any((e) => _matchesQuery(e, q));
        }).toList();

    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          12,
          12,
          12,
          MediaQuery.viewPaddingOf(context).bottom + 28,
        ),
        children: [
          if (widget.errorMessage != null)
            Card(
              color: scheme.errorContainer,
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  widget.errorMessage!,
                  style: TextStyle(color: scheme.onErrorContainer),
                ),
              ),
            ),

          // Ringkasan 3 kategori utama sesuai mode (Matrix / Seller)
          if (widget.scope == LoggerScope.seller)
            Row(
              children: [
                _SummaryCard(
                  label: 'Order',
                  value: '${data?.orderTotal ?? 0}',
                  color: LoggerCategory.orderHandled.color,
                  icon: LoggerCategory.orderHandled.icon,
                  selected:
                      !_onlyUnassignedOrders &&
                      _selectedCategory == LoggerCategory.orderHandled,
                  onTap: () => setState(() {
                    _onlyUnassignedOrders = false;
                    _selectedCategory =
                        _selectedCategory == LoggerCategory.orderHandled
                        ? null
                        : LoggerCategory.orderHandled;
                  }),
                ),
                const SizedBox(width: 8),
                _SummaryCard(
                  label: 'Belum Diambil',
                  value: '${data?.unassignedOrderTotal ?? 0}',
                  color: Colors.deepOrange,
                  icon: Icons.person_off_outlined,
                  selected: _onlyUnassignedOrders,
                  onTap: () => setState(() {
                    _selectedCategory = null;
                    _onlyUnassignedOrders = !_onlyUnassignedOrders;
                  }),
                ),
                const SizedBox(width: 8),
                _SummaryCard(
                  label: 'Komplain',
                  value: '${data?.unhandledComplaintTotal ?? 0}',
                  color: LoggerCategory.unhandledComplaint.color,
                  icon: LoggerCategory.unhandledComplaint.icon,
                  selected:
                      !_onlyUnassignedOrders &&
                      _selectedCategory == LoggerCategory.unhandledComplaint,
                  onTap: () => setState(() {
                    _onlyUnassignedOrders = false;
                    _selectedCategory =
                        _selectedCategory == LoggerCategory.unhandledComplaint
                        ? null
                        : LoggerCategory.unhandledComplaint;
                  }),
                ),
              ],
            )
          else
            Row(
              children: [
                _SummaryCard(
                  label: 'Approval',
                  value: '${data?.approvalTotal ?? 0}',
                  color: LoggerCategory.approval.color,
                  icon: LoggerCategory.approval.icon,
                  selected: _selectedCategory == LoggerCategory.approval,
                  onTap: () => setState(() {
                    _selectedCategory =
                        _selectedCategory == LoggerCategory.approval
                        ? null
                        : LoggerCategory.approval;
                  }),
                ),
                const SizedBox(width: 8),
                _SummaryCard(
                  label: 'Pelanggaran',
                  value: '${data?.violationTotal ?? 0}',
                  color: LoggerCategory.violation.color,
                  icon: LoggerCategory.violation.icon,
                  selected: _selectedCategory == LoggerCategory.violation,
                  onTap: () => setState(() {
                    _selectedCategory =
                        _selectedCategory == LoggerCategory.violation
                        ? null
                        : LoggerCategory.violation;
                  }),
                ),
                const SizedBox(width: 8),
                _SummaryCard(
                  label: 'Komplain',
                  value: '${data?.unhandledComplaintTotal ?? 0}',
                  color: LoggerCategory.unhandledComplaint.color,
                  icon: LoggerCategory.unhandledComplaint.icon,
                  selected:
                      _selectedCategory == LoggerCategory.unhandledComplaint,
                  onTap: () => setState(() {
                    _selectedCategory =
                        _selectedCategory == LoggerCategory.unhandledComplaint
                        ? null
                        : LoggerCategory.unhandledComplaint;
                  }),
                ),
              ],
            ),
          const SizedBox(height: 12),

          // Pencarian
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: 'Cari nama, @username, toko / shopId, alasan...',
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.clear_rounded),
                    ),
            ),
            onChanged: (value) => setState(() => _searchQuery = value),
          ),
          const SizedBox(height: 10),

          // Mode tampilan & filter kategori
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  avatar: const Icon(Icons.people_outline_rounded, size: 16),
                  label: const Text('Per Pekerja'),
                  selected: _viewMode == _LoggerViewMode.byUid,
                  onSelected: (_) =>
                      setState(() => _viewMode = _LoggerViewMode.byUid),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  avatar: const Icon(Icons.list_alt_rounded, size: 16),
                  label: const Text('Semua Log'),
                  selected: _viewMode == _LoggerViewMode.timeline,
                  onSelected: (_) =>
                      setState(() => _viewMode = _LoggerViewMode.timeline),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('Semua'),
                  selected: _selectedCategory == null && !_onlyUnassignedOrders,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => setState(() {
                    _selectedCategory = null;
                    _onlyUnassignedOrders = false;
                  }),
                ),
                for (final cat in _availableCategories) ...[
                  const SizedBox(width: 6),
                  FilterChip(
                    label: Text(cat.label),
                    selected:
                        !_onlyUnassignedOrders && _selectedCategory == cat,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() {
                      _onlyUnassignedOrders = false;
                      _selectedCategory = cat;
                    }),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (_viewMode == _LoggerViewMode.byUid) ...[
            if (filteredSummaries.isEmpty)
              const _EmptyState(
                message: 'Belum ada aktivitas pekerja untuk filter ini.',
              )
            else
              ...filteredSummaries.map(
                (summary) => _buildUidCard(context, summary),
              ),
          ] else ...[
            if (filteredEntries.isEmpty)
              const _EmptyState(
                message: 'Belum ada catatan log untuk filter ini.',
              )
            else
              ...filteredEntries.map(
                (entry) => _buildEntryCard(context, entry),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildUidCard(BuildContext context, LoggerUidSummary summary) {
    final scheme = Theme.of(context).colorScheme;
    final divText = summary.divisions.isEmpty
        ? '-'
        : summary.divisions.join(', ');
    final visibleEntries = summary.entries.where((e) {
      if (_selectedCategory != null && e.category != _selectedCategory) {
        return false;
      }
      return _matchesQuery(e, _searchQuery.trim().toLowerCase());
    }).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: summary.unhandledComplaintCount > 0
              ? Colors.orange.withValues(alpha: 0.16)
              : scheme.primaryContainer,
          backgroundImage: summary.photoUrl != null
              ? NetworkImage(summary.photoUrl!)
              : null,
          child: summary.photoUrl != null
              ? null
              : Text(
                  StringHelper.initials(summary.name),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: summary.unhandledComplaintCount > 0
                        ? Colors.orange.shade900
                        : scheme.onPrimaryContainer,
                  ),
                ),
        ),
        title: Text(
          summary.name,
          style: const TextStyle(fontWeight: FontWeight.w700),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    summary.handle,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (summary.uid != 'unassigned' &&
                    summary.uid !=
                        FirebaseAuth.instance.currentUser?.uid.trim())
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Chat ${summary.name}',
                    icon: Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 16,
                      color: scheme.primary,
                    ),
                    onPressed: () => _startChat(summary.uid, summary.name),
                  ),
              ],
            ),
            if (summary.email != null && summary.username != null)
              Text(
                summary.email!,
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (summary.divisions.isNotEmpty)
                  _Tag(label: 'Div [$divText]', color: scheme.primary),
                if (summary.orderCount > 0)
                  _Tag(
                    label: '${summary.orderCount} order',
                    color: LoggerCategory.orderHandled.color,
                  ),
                if (summary.topupCount > 0)
                  _Tag(
                    label: '${summary.topupCount} top up',
                    color: LoggerCategory.topup.color,
                  ),
                if (summary.approvalCount > 0)
                  _Tag(
                    label: '${summary.approvalCount} approval',
                    color: LoggerCategory.approval.color,
                  ),
                if (summary.violationCount > 0)
                  _Tag(
                    label: '${summary.violationCount} pelanggaran',
                    color: LoggerCategory.violation.color,
                  ),
                if (summary.unhandledComplaintCount > 0)
                  _Tag(
                    label:
                        '${summary.unhandledComplaintCount} komplain tak ditindak',
                    color: LoggerCategory.unhandledComplaint.color,
                  ),
              ],
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${summary.totalCount}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const Text('log', style: TextStyle(fontSize: 10)),
          ],
        ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          const Divider(height: 1),
          const SizedBox(height: 6),
          ...visibleEntries.map((entry) {
            return ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 6),
              leading: Icon(
                entry.category.icon,
                color: entry.category.color,
                size: 20,
              ),
              title: Text(
                '${entry.summary} • ${entry.shopName}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                '${entry.status.toUpperCase()} • ${entry.timeLabel}'
                '${entry.note != null ? '\n${entry.note}' : ''}',
                style: const TextStyle(fontSize: 11),
              ),
              trailing: (widget.scope == LoggerScope.matrix &&
                      entry.shopId != null)
                  ? const Icon(Icons.chevron_right_rounded, size: 18)
                  : null,
              onTap: (widget.scope == LoggerScope.matrix &&
                      entry.shopId != null)
                  ? () => _openShopDetail(entry)
                  : null,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildEntryCard(BuildContext context, LoggerEntry entry) {
    final scheme = Theme.of(context).colorScheme;
    final color = entry.category.color;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: (widget.scope == LoggerScope.matrix && entry.shopId != null)
            ? () => _openShopDetail(entry)
            : null,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _Tag(label: entry.category.label, color: color),
                  const SizedBox(width: 6),
                  if (entry.isUnhandled)
                    const _Tag(
                      label: 'BELUM DITINDAK',
                      color: Colors.deepOrange,
                    ),
                  const Spacer(),
                  Text(
                    entry.relativeTimeLabel,
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                entry.summary,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Toko: ${entry.shopName}'
                '${entry.shopId != null ? ' (${entry.shopId})' : ''}',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      entry.actorUid == 'unassigned'
                          ? entry.actorName
                          : '${entry.actorName}'
                                '${entry.actorUsername != null ? ' (@${entry.actorUsername})' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (entry.actorUid != 'unassigned' &&
                      entry.actorUid !=
                          FirebaseAuth.instance.currentUser?.uid.trim())
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      onPressed: () =>
                          _startChat(entry.actorUid, entry.actorName),
                      icon: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 14,
                      ),
                      label: const Text('Chat', style: TextStyle(fontSize: 11)),
                    ),
                ],
              ),
              if (entry.note != null) ...[
                const SizedBox(height: 4),
                Text(
                  entry.note!,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: selected ? 0.18 : 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withValues(alpha: selected ? 0.85 : 0.35),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;

  const _EmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
