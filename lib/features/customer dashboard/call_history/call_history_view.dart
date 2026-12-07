import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'call_history_controller.dart';

class CallHistoryView extends GetView<CallHistoryController> {
  const CallHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0B21),
        foregroundColor: Colors.white,
        title: const Text('Call history'),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'Refresh call history',
              onPressed: controller.isLoading.value
                  ? null
                  : controller.fetchHistory,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.entries.isEmpty) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFFFF58D6)),
          );
        }
        if (controller.error.value.isNotEmpty && controller.entries.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.error.value,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: controller.fetchHistory,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          color: const Color(0xFFFF58D6),
          onRefresh: controller.fetchHistory,
          child: controller.entries.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(height: 180),
                    Icon(
                      Icons.call_outlined,
                      color: Colors.white38,
                      size: 44,
                    ),
                    SizedBox(height: 12),
                    Center(
                      child: Text(
                        'No calls yet',
                        style: TextStyle(color: Colors.white60, fontSize: 16),
                      ),
                    ),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: controller.entries.length,
                  separatorBuilder: (_, __) => const Divider(
                    height: 1,
                    indent: 80,
                    color: Colors.white10,
                  ),
                  itemBuilder: (context, index) =>
                      _callTile(controller.entries[index]),
                ),
        );
      }),
    );
  }

  Widget _callTile(CallHistoryEntry entry) {
    final iconColor = entry.isMissed
        ? Colors.redAccent
        : entry.isOutgoing
        ? const Color(0xFF54D18A)
        : const Color(0xFF69B8FF);
    final directionIcon = entry.isOutgoing
        ? Icons.call_made_rounded
        : Icons.call_received_rounded;
    final timestamp = _formatDate(entry.createdAt);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      leading: CircleAvatar(
        radius: 26,
        backgroundColor: const Color(0xFF29213D),
        backgroundImage: entry.peerPhoto.isNotEmpty
            ? NetworkImage(entry.peerPhoto)
            : null,
        child: entry.peerPhoto.isEmpty
            ? const Icon(Icons.person, color: Colors.white70)
            : null,
      ),
      title: Text(
        entry.peerName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Row(
          children: [
            Icon(directionIcon, size: 16, color: iconColor),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                entry.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: entry.isMissed ? Colors.redAccent : Colors.white60,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
      trailing: Text(
        timestamp,
        style: const TextStyle(color: Colors.white54, fontSize: 12),
      ),
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return '';
    final date = value.toLocal();
    final now = DateTime.now();
    final isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    if (isToday) {
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      return '$hour:$minute ${date.hour >= 12 ? 'PM' : 'AM'}';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (date.year == yesterday.year &&
        date.month == yesterday.month &&
        date.day == yesterday.day) {
      return 'Yesterday';
    }
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
