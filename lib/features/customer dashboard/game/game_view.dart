import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'game_controller.dart';

class GameView extends GetView<GameController> {
  const GameView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Games Zone',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Games available to you',
                          style: TextStyle(color: Colors.white70, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: controller.showDailyLimits,
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: const Text('Daily limits'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1B1632),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Obx(() {
                if (controller.dailyLimitError.value.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          controller.dailyLimitError.value,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: controller.fetchDailyLimits,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }),
              Expanded(
                child: Obx(() {
                  if (controller.isLoadingDailyLimits.value &&
                      controller.dailyLimits.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFFF58D6),
                      ),
                    );
                  }
                  final games = controller.supportedGames;
                  if (games.isEmpty) {
                    return Center(
                      child: Text(
                        controller.dailyLimitError.value.isNotEmpty
                            ? 'Game availability could not be loaded.'
                            : 'No supported games are currently available.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white60),
                      ),
                    );
                  }
                  return ListView.separated(
                    itemCount: games.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 16),
                    itemBuilder: (context, index) =>
                        _gameCard(games[index]),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gameCard(DailyGameLimit game) {
    final isScratch = game.gameName.toLowerCase().contains('scratch');
    final colors = isScratch
        ? const [Color(0xFFFFA600), Color(0xFFFF7A00)]
        : const [Color(0xFFEF6CC7), Color(0xFF7C5BFF)];

    return GestureDetector(
      onTap: () => controller.openGame(game),
      child: Container(
        height: 190,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors,
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.35),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              right: 18,
              top: 18,
              child: isScratch
                  ? Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.auto_awesome,
                        color: Colors.white,
                        size: 24,
                      ),
                    )
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: List.generate(
                        9,
                        (_) => Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.75),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
            ),
            Positioned(
              left: 18,
              right: 18,
              top: 28,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.gameName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    game.enabled
                        ? '${game.playsUsed}/${game.dailyPlayLimit} used · ${game.playsRemaining} remaining'
                        : 'Currently unavailable',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 18,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: game.enabled && game.playsRemaining > 0
                        ? const Color(0xFF0E6238)
                        : Colors.black26,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    game.enabled && game.playsRemaining > 0
                        ? 'Play'
                        : 'Unavailable',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
