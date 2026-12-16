import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'gifts_received_controller.dart';

class GiftsReceivedView extends GetView<GiftsReceivedController> {
  const GiftsReceivedView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF58D6),
          backgroundColor: const Color(0xFF17132F),
          onRefresh: controller.fetchGiftSummary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => Get.back(),
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Gifts Received',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Obx(
                  () => Text(
                    'Your share: ${controller.sharePercentage.value}% of every gift',
                    style: const TextStyle(color: Colors.white60, fontSize: 15),
                  ),
                ),
                const SizedBox(height: 24),
                Obx(() {
                  if (!controller.hasLoaded.value) {
                    if (controller.isLoading.value) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 80),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFFFF58D6),
                          ),
                        ),
                      );
                    }

                    return _buildLoadError(controller.errorMessage.value);
                  }

                  return Column(
                    children: [
                      if (controller.errorMessage.value.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _buildInlineError(
                            controller.errorMessage.value,
                          ),
                        ),
                      _buildMetrics(),
                      const SizedBox(height: 24),
                      _buildBreakdown(),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadError(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.isEmpty
                  ? 'Unable to load gift earnings. Please try again.'
                  : message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: controller.fetchGiftSummary,
              child: const Text(
                'Retry',
                style: TextStyle(color: Color(0xFFFF58D6)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineError(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF3B151E),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Colors.white70, fontSize: 13),
      ),
    );
  }

  Widget _buildMetrics() {
    return Obx(
      () => Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  icon: Icons.card_giftcard_rounded,
                  value: '${controller.totalGifts.value}',
                  label: 'Total gifts',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricCard(
                  icon: Icons.monetization_on_outlined,
                  value: '${controller.giftCoins.value}',
                  label: 'Gift coins',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  icon: Icons.trending_up_rounded,
                  value: controller.yourEarnings.value,
                  label: 'Your earnings',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildMetricCard(
                  icon: Icons.emoji_events_outlined,
                  value: controller.topSupporter.value,
                  label: 'Top supporter',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdown() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF17132F),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gift breakdown',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 32),
          Obx(() {
            if (controller.breakdownItems.isEmpty) {
              return const SizedBox(
                height: 200,
                child: Center(
                  child: Text(
                    'No gifts received yet.',
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              );
            }

            final showIndex = controller.showTooltipIndex.value;
            return SizedBox(
              height: 200,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(controller.breakdownItems.length, (
                  index,
                ) {
                  final item = controller.breakdownItems[index];
                  final hasValue = item.coins > 0;

                  return Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.bottomCenter,
                            children: [
                              if (hasValue)
                                FractionallySizedBox(
                                  heightFactor: item.heightFraction,
                                  alignment: Alignment.bottomCenter,
                                  child: GestureDetector(
                                    onTap: () => controller.selectBar(index),
                                    child: Container(
                                      width: 24,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFF58D6),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                )
                              else
                                const SizedBox(width: 24, height: 1),
                              if (showIndex == index && hasValue)
                                Positioned(
                                  bottom: (item.heightFraction * 140) / 2 + 10,
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      maxWidth: 140,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0F0B21),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: Colors.white10),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          item.giftName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'coins: ${item.coins}',
                                          style: const TextStyle(
                                            color: Color(0xFFFF58D6),
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(height: 1.5, color: Colors.white10),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: () => controller.selectBar(index),
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: item.imageUrl.isEmpty
                                ? const Icon(
                                    Icons.card_giftcard_rounded,
                                    color: Colors.white70,
                                    size: 20,
                                  )
                                : Image.network(
                                    item.imageUrl,
                                    fit: BoxFit.contain,
                                    errorBuilder:
                                        (context, error, stackTrace) =>
                                            const Icon(
                                              Icons.card_giftcard_rounded,
                                              color: Colors.white70,
                                              size: 20,
                                            ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF17132F),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFFF58D6), size: 24),
          const SizedBox(height: 14),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
