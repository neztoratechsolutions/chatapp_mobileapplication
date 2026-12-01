import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'color_connect_controller.dart';
import '../navigation/app_bottom_navigation_bar.dart';

class ColorConnectView extends GetView<ColorConnectController> {
  const ColorConnectView({super.key});

  static const _accent = Color(0xFFDA55E9);
  static const _cardColor = Color(0xFF111022);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF17102F), Color(0xFF0F0B21), Color(0xFF090815)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                  child: _backButton(),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Obx(() => _buildGameCard(context)),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavigationBar(),
    );
  }

  Widget _buildGameCard(BuildContext context) {
    final hasBoard = controller.dots.isNotEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
      decoration: BoxDecoration(
        color: _cardColor.withOpacity(0.82),
        borderRadius: BorderRadius.circular(38),
        border: Border.all(color: Colors.white.withOpacity(0.13), width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            'Color Connect',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Connect three dots of the same color to make a match.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withOpacity(0.58), fontSize: 15),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: _stat('Matches', '${controller.matches.value}'),
              ),
              if (controller.walletBalance.value != null)
                Expanded(
                  child: _stat(
                    'Wallet',
                    '${controller.walletBalance.value}',
                    showCoin: true,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (hasBoard) _buildBoard(context),
          if (controller.isLoading.value || controller.isMatching.value)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: CircularProgressIndicator(color: _accent),
            ),
          if (controller.error.value.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              controller.error.value,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
            ),
          ],
          if (!hasBoard || controller.isComplete.value) ...[
            const SizedBox(height: 22),
            _gradientButton(
              label: controller.isComplete.value
                  ? 'Play Again'
                  : controller.gamePlayId.value > 0
                  ? 'Complete Game'
                  : 'Play Game',
              icon: Icons.play_arrow_rounded,
              onPressed: controller.isLoading.value
                  ? null
                  : controller.isComplete.value
                  ? controller.playAgain
                  : controller.gamePlayId.value > 0
                  ? controller.retryComplete
                  : controller.startGame,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBoard(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - 100;
    final dotSize = ((width - 5 * 12) / 6).clamp(28.0, 62.0);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: controller.dots.map((dot) {
        final selected = controller.selectedDotIds.contains(dot.id);
        return GestureDetector(
          onTap: () => controller.selectDot(dot),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: dotSize,
            height: dotSize,
            decoration: BoxDecoration(
              color: dot.color,
              shape: BoxShape.circle,
              border: selected ? Border.all(color: Colors.white, width: 3) : null,
              boxShadow: selected
                  ? [BoxShadow(color: dot.color.withOpacity(0.6), blurRadius: 12)]
                  : null,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _stat(String label, String value, {bool showCoin = false}) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: Colors.white.withOpacity(0.58), fontSize: 15)),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showCoin) ...[
              const Icon(Icons.monetization_on_outlined, color: Colors.white, size: 20),
              const SizedBox(width: 4),
            ],
            Text(
              value,
              style: const TextStyle(
                color: _accent,
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _gradientButton({
    required String label,
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFEC4EBB), Color(0xFF9C4BFA)],
        ),
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(color: _accent.withOpacity(0.25), blurRadius: 24, spreadRadius: 2),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 22),
        label: Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
          shape: const StadiumBorder(),
        ),
      ),
    );
  }

  Widget _backButton() {
    return Material(
      color: Colors.white.withOpacity(0.06),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: Get.back,
        child: const SizedBox(
          width: 54,
          height: 54,
          child: Icon(Icons.arrow_back, color: Colors.white, size: 24),
        ),
      ),
    );
  }

}
