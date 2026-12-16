import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'call_controller.dart';

class CallView extends GetView<CallController> {
  const CallView({super.key});

  @override
  Widget build(BuildContext context) {
    final accentColor = const Color(0xFFFF58D6);

    return Obx(
      () => PopScope(
        canPop: controller.allowCallScreenPop.value,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) controller.closeCallScreen();
        },
        child: Scaffold(
          body: Stack(
            children: [
              // Background Gradient with subtle glow
              Container(
                width: double.infinity,
                height: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF1E103E),
                      Color(0xFF0F0821),
                      Color(0xFF0A0517),
                    ],
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    // Header (Call Type Description)
                    Obx(() {
                      final textCallType = controller.callType.value == 'video'
                          ? 'Video call'
                          : 'Voice call';
                      final rateStr = controller.callType.value == 'video'
                          ? (controller.creator['video'] ?? '')
                          : (controller.creator['voice'] ?? '');
                      return Text(
                        rateStr.isEmpty
                            ? textCallType
                            : '$textCallType · $rateStr',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          letterSpacing: 0.5,
                        ),
                      );
                    }),

                    const Spacer(flex: 2),

                    // Creator Avatar with Glow Ring
                    Center(
                      child: Obx(() {
                        final avatarUrl = controller.creator['image'] ?? '';
                        return Container(
                          width: 180,
                          height: 180,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: accentColor, width: 3),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withOpacity(0.35),
                                blurRadius: 30,
                                spreadRadius: 6,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(90),
                            child: avatarUrl.isNotEmpty
                                ? Image.network(avatarUrl, fit: BoxFit.cover)
                                : Container(
                                    color: Colors.grey.shade900,
                                    child: const Icon(
                                      Icons.person,
                                      size: 80,
                                      color: Colors.white24,
                                    ),
                                  ),
                          ),
                        );
                      }),
                    ),

                    const SizedBox(height: 32),

                    Obx(
                      () => controller.peerName.isEmpty
                          ? const SizedBox.shrink()
                          : Text(
                              controller.peerName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),

                    const SizedBox(height: 10),

                    // Connection State
                    Obx(() {
                      final connected = controller.isConnected.value;
                      final hasError = controller.rtcError.value.isNotEmpty;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: connected
                                  ? const Color(0xFF00FF7F)
                                  : hasError
                                  ? Colors.redAccent
                                  : Colors.amber,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            controller.callStatusLabel,
                            style: TextStyle(
                              color: connected
                                  ? const Color(0xFF00FF7F)
                                  : hasError
                                  ? Colors.redAccent
                                  : Colors.amber,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      );
                    }),

                    const SizedBox(height: 24),

                    Obx(() {
                      if (controller.callType.value == 'video' &&
                          !controller.isConnected.value &&
                          controller.callStatus.value.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            'Video calling will be available when the video service is connected.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        );
                      }

                      return Text(
                        controller.callProgressLabel,
                        style: TextStyle(
                          color: accentColor,
                          fontSize: controller.isConnected.value ? 48 : 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.0,
                        ),
                      );
                    }),

                    const SizedBox(height: 12),

                    const Spacer(flex: 3),

                    Padding(
                      padding: const EdgeInsets.only(bottom: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (controller.rtcError.value.isNotEmpty)
                            TextButton.icon(
                              onPressed: controller.retryAudioConnection,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Retry audio'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.white,
                              ),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton.filled(
                                tooltip: controller.isMuted.value
                                    ? 'Unmute microphone'
                                    : 'Mute microphone',
                                onPressed: controller.isConnected.value
                                    ? controller.toggleMute
                                    : null,
                                icon: Icon(
                                  controller.isMuted.value
                                      ? Icons.mic_off_rounded
                                      : Icons.mic_rounded,
                                ),
                                style: IconButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor: const Color(0xFF38224D),
                                  disabledBackgroundColor: const Color(
                                    0xFF241A35,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              OutlinedButton.icon(
                                onPressed: controller.isEndingCall.value
                                    ? null
                                    : controller.endCall,
                                icon: controller.isEndingCall.value
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.call_end_rounded),
                                label: const Text('End call'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  backgroundColor: Colors.redAccent.withOpacity(
                                    0.75,
                                  ),
                                  side: const BorderSide(
                                    color: Colors.redAccent,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 28,
                                    vertical: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
