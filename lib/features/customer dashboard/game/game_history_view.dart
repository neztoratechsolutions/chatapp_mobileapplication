import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'game_history_controller.dart';

class GameHistoryView extends GetView<GameHistoryController> {
  const GameHistoryView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F0B21),
        foregroundColor: Colors.white,
        title: const Text('Game History'),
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
        if (controller.entries.isEmpty) {
          return RefreshIndicator(
            color: const Color(0xFFFF58D6),
            onRefresh: controller.fetchHistory,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 180),
                Center(
                  child: Text(
                    'No games played yet.',
                    style: TextStyle(color: Colors.white60, fontSize: 16),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          color: const Color(0xFFFF58D6),
          onRefresh: controller.fetchHistory,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: controller.entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _historyCard(controller.entries[index]),
          ),
        );
      }),
    );
  }

  Widget _historyCard(GameHistoryEntry entry) {
    final status = entry.status.toLowerCase();
    final statusColor = status == 'won'
        ? Colors.greenAccent
        : status == 'lost'
        ? Colors.redAccent
        : const Color(0xFFFF58D6);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF17132F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  entry.gameName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  entry.status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: [
              _detail('Entry', '${entry.entryFee} coins'),
              _detail('Reward', '${entry.rewardAmount} coins'),
              _detail('Prize', '${entry.prizeCoins} coins'),
              _detail('Matches', '${entry.matchesCompleted}'),
              _detail('Play ID', '${entry.gamePlayId}'),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Started: ${_formatDate(entry.startedAt)}',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            'Completed: ${_formatDate(entry.completedAt)}',
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return '—';
    final date = value.toLocal();
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }
}
