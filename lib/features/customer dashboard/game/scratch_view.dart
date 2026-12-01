import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'scratch_controller.dart';
import 'game_controller.dart';
import '../navigation/app_bottom_navigation_bar.dart';

class ScratchView extends GetView<ScratchController> {
  const ScratchView({super.key});

  static const _accent = Color(0xFFDA55E9);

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
                  child: Obx(() => _buildCard(context)),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNavigationBar(),
    );
  }

  Widget _buildCard(BuildContext context) {
    final gameController = Get.isRegistered<GameController>()
        ? Get.find<GameController>()
        : null;
    final dailyLimit = gameController?.limitForGame('Scratch Game');
    final isAtLimit =
        dailyLimit != null &&
        (!dailyLimit.enabled || dailyLimit.playsRemaining <= 0) &&
        (controller.gamePlayId.value == 0 || controller.isRevealed.value);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 28),
      decoration: BoxDecoration(
        color: const Color(0xFF111022).withOpacity(0.82),
        borderRadius: BorderRadius.circular(38),
        border: Border.all(color: Colors.white.withOpacity(0.13), width: 1.5),
      ),
      child: Column(
        children: [
          const Text(
            'Scratch & Win',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Scratch the card to reveal your reward.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.58),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 38),
          _scratchTile(context),
          const SizedBox(height: 32),
          if (controller.isLoading.value)
            const CircularProgressIndicator(color: _accent)
          else
            _actionButton(isAtLimit),
          const SizedBox(height: 18),
          if (controller.error.value.isNotEmpty) ...[
            Text(
              controller.error.value,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.redAccent, fontSize: 13),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            dailyLimit == null
                ? 'Daily limit information unavailable'
                : dailyLimit.enabled
                ? 'Daily limit: ${dailyLimit.playsUsed}/${dailyLimit.dailyPlayLimit} plays used · ${dailyLimit.playsRemaining} remaining'
                : 'This game is currently unavailable',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.58),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _scratchTile(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - 100;
    final height = width.clamp(250.0, 390.0);
    final revealed = controller.isRevealed.value;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: revealed
              ? const [Color(0xFFEC4EBB), Color(0xFF9C4BFA)]
              : const [Color(0xFFFFB000), Color(0xFFFF7900)],
        ),
        borderRadius: BorderRadius.circular(54),
        boxShadow: [
          BoxShadow(
            color: (revealed ? _accent : const Color(0xFFFF8A00)).withOpacity(
              0.2,
            ),
            blurRadius: 28,
            spreadRadius: 3,
          ),
        ],
      ),
      child: Center(
        child: revealed
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${controller.coinsWon.value}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 66,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'coins won!',
                    style: TextStyle(color: Colors.white, fontSize: 20),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.auto_awesome, color: Color(0xFF57220B), size: 66),
                  SizedBox(height: 14),
                  Text(
                    'SCRATCH HERE',
                    style: TextStyle(
                      color: Color(0xFF57220B),
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap below to reveal',
                    style: TextStyle(color: Color(0xFF57220B), fontSize: 16),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _actionButton(bool isAtLimit) {
    final isRevealed = controller.isRevealed.value;
    return Container(
      decoration: BoxDecoration(
        gradient: isAtLimit
            ? null
            : const LinearGradient(
                colors: [Color(0xFFEC4EBB), Color(0xFF9C4BFA)],
              ),
        color: isAtLimit ? const Color(0xFF1A1728) : null,
        borderRadius: BorderRadius.circular(40),
        border: isAtLimit
            ? Border.all(color: Colors.white.withOpacity(0.08))
            : null,
      ),
      child: ElevatedButton(
        onPressed: isAtLimit ? null : controller.play,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white60,
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18),
          shape: const StadiumBorder(),
        ),
        child: Text(
          isAtLimit
              ? 'Come back tomorrow'
              : isRevealed
              ? 'Scratch again'
              : controller.gamePlayId.value > 0
              ? 'Reveal again'
              : 'Scratch',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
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
