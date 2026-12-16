import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'creator_call_history_controller.dart';

class CreatorCallHistoryView extends GetView<CreatorCallHistoryController> {
  const CreatorCallHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0B21),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 20,
          ),
        ),
        title: const Text(
          'Call History',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          Obx(
            () => IconButton(
              tooltip: 'Refresh call history',
              onPressed: controller.isLoading.value
                  ? null
                  : controller.fetchHistory,
              icon: const Icon(
                Icons.refresh_rounded,
                color: Color(0xFFFF58D6),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.entries.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFFFF58D6),
                strokeWidth: 3,
              ),
            );
          }

          if (controller.error.value.isNotEmpty && controller.entries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.white38,
                      size: 44,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      controller.error.value,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton(
                      onPressed: controller.fetchHistory,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF58D6),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final items = controller.filteredEntries;

          return Column(
            children: [
              _buildFilterBar(),
              Expanded(
                child: RefreshIndicator(
                  color: const Color(0xFFFF58D6),
                  backgroundColor: const Color(0xFF17132F),
                  onRefresh: controller.fetchHistory,
                  child: items.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 150),
                            const Icon(
                              Icons.call_received_rounded,
                              color: Colors.white24,
                              size: 48,
                            ),
                            const SizedBox(height: 12),
                            Center(
                              child: Text(
                                controller.entries.isEmpty
                                    ? 'No customer calls yet'
                                    : 'No ${controller.selectedFilter.value} calls found',
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) =>
                              _buildCallCard(context, items[index]),
                        ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildFilterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          _buildFilterChip(
            keyName: 'all',
            label: 'All (${controller.entries.length})',
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            keyName: 'video',
            label: 'Video (${controller.videoCallCount})',
          ),
          const SizedBox(width: 8),
          _buildFilterChip(
            keyName: 'voice',
            label: 'Voice (${controller.voiceCallCount})',
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({required String keyName, required String label}) {
    final isSelected = controller.selectedFilter.value == keyName;
    return GestureDetector(
      onTap: () => controller.setFilter(keyName),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: isSelected
              ? const LinearGradient(
                  colors: [Color(0xFFFF58D6), Color(0xFF8D32F0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected ? null : const Color(0xFF17132F),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : Colors.white.withOpacity(0.1),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildCallCard(BuildContext context, CreatorCallHistoryItem item) {
    final statusColor = item.isMissed
        ? Colors.redAccent
        : item.isVideoCall
        ? const Color(0xFFFF58D6)
        : const Color(0xFF69B8FF);
    final callTypeIcon = item.isVideoCall
        ? Icons.videocam_rounded
        : Icons.call_rounded;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => _showCallDetailsSheet(context, item),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF17132F),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            _buildCustomerAvatar(item),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Icon(callTypeIcon, size: 15, color: statusColor),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: item.isMissed
                                ? Colors.redAccent
                                : Colors.white60,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _formatDate(item.createdAt),
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white30,
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerAvatar(CreatorCallHistoryItem item) {
    final initial = item.customerName.isNotEmpty
        ? item.customerName[0].toUpperCase()
        : 'C';
    if (item.customerPhoto.isEmpty) {
      return CircleAvatar(
        radius: 25,
        backgroundColor: const Color(0xFF29213D),
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      );
    }
    return ClipOval(
      child: Image.network(
        item.customerPhoto,
        width: 50,
        height: 50,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => CircleAvatar(
          radius: 25,
          backgroundColor: const Color(0xFF29213D),
          child: Text(
            initial,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ),
      ),
    );
  }

  void _showCallDetailsSheet(
    BuildContext context,
    CreatorCallHistoryItem item,
  ) {
    controller.loadCallDetail(item);
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: const BoxDecoration(
          color: Color(0xFF17132F),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Obx(() {
            final detail = controller.selectedDetail.value ?? item;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _buildCustomerAvatar(detail),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            detail.customerName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            detail.isVideoCall ? 'Video Call' : 'Voice Call',
                            style: const TextStyle(
                              color: Color(0xFFFF58D6),
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (controller.isLoadingDetail.value)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFFF58D6),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                const Divider(color: Colors.white10),
                const SizedBox(height: 12),
                _detailRow('Status', detail.statusLabel),
                _detailRow(
                  'Duration',
                  detail.durationSeconds > 0
                      ? CreatorCallHistoryItem.formatDuration(
                          detail.durationSeconds,
                        )
                      : '—',
                ),
                _detailRow(
                  'Date & Time',
                  _formatFullDate(detail.createdAt),
                ),
                if (detail.customerId > 0)
                  _detailRow('Customer ID', '#${detail.customerId}'),
                if (detail.callId.isNotEmpty)
                  _detailRow('Call ID', detail.callId),
                if (detail.coins != null)
                  _detailRow('Coins', detail.coins.toString()),
                if (detail.revenue != null)
                  _detailRow('Earnings', detail.revenue.toString()),
                if (controller.detailError.value.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    controller.detailError.value,
                    style: const TextStyle(
                      color: Colors.orangeAccent,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            );
          }),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 14),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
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

  String _formatFullDate(DateTime? value) {
    if (value == null) return '—';
    final date = value.toLocal();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final amPm = date.hour >= 12 ? 'PM' : 'AM';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} · $hour:$minute $amPm';
  }
}
