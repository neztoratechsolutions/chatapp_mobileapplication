import 'dart:ui';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'call_controller.dart';

class VideoCallView extends GetView<CallController> {
  const VideoCallView({super.key});

  @override
  Widget build(BuildContext context) {
    return _WhatsAppVideoCallBody(controller: controller);
  }
}

class _WhatsAppVideoCallBody extends StatefulWidget {
  const _WhatsAppVideoCallBody({required this.controller});

  final CallController controller;

  @override
  State<_WhatsAppVideoCallBody> createState() => _WhatsAppVideoCallBodyState();
}

class _WhatsAppVideoCallBodyState extends State<_WhatsAppVideoCallBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  Offset? _pipOffset;

  CallController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenSize = media.size;
    const pipWidth = 108.0;
    const pipHeight = 156.0;
    final defaultOffset = Offset(
      screenSize.width - pipWidth - 16,
      media.padding.top + 86,
    );
    final currentPip = _pipOffset ?? defaultOffset;

    return Obx(() {
      final controlsVisible =
          controller.showControls.value || !controller.isConnected.value;

      return PopScope(
        canPop: controller.allowCallScreenPop.value,
        onPopInvokedWithResult: (didPop, result) {
          if (!didPop) controller.closeCallScreen();
        },
        child: Scaffold(
          backgroundColor: const Color(0xFF0B141A),
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (controller.isConnected.value) {
                controller.toggleControlsVisibility();
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 1. Remote video or blurred WhatsApp-style backdrop
                _buildRemoteStage(),

                // 2. Top & bottom dark gradient scrims
                IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withOpacity(0.62),
                          Colors.transparent,
                          Colors.transparent,
                          Colors.black.withOpacity(0.75),
                        ],
                        stops: const [0, 0.25, 0.62, 1],
                      ),
                    ),
                  ),
                ),

                // 3. Center peer avatar + status when remote video stream is not active
                _buildCenterPeerOverlay(),

                // 4. Top header bar (WhatsApp style)
                SafeArea(
                  child: Column(
                    children: [
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        opacity: controlsVisible ? 1.0 : 0.0,
                        child: IgnorePointer(
                          ignoring: !controlsVisible,
                          child: _buildTopBar(),
                        ),
                      ),
                      const Spacer(),
                      if (controller.rtcError.value.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextButton.icon(
                            onPressed: controller.retryVideoConnection,
                            icon: const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(controller.rtcError.value),
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor: Colors.black54,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ),
                      // 5. WhatsApp floating bottom action bar
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 220),
                        opacity: controlsVisible ? 1.0 : 0.0,
                        child: IgnorePointer(
                          ignoring: !controlsVisible,
                          child: _buildWhatsAppBottomDock(),
                        ),
                      ),
                    ],
                  ),
                ),

                // 6. Draggable floating Picture-in-Picture (PiP) local preview
                Positioned(
                  left: currentPip.dx,
                  top: currentPip.dy,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        final base = _pipOffset ?? defaultOffset;
                        final nextX = (base.dx + details.delta.dx).clamp(
                          12.0,
                          screenSize.width - pipWidth - 12.0,
                        );
                        final nextY = (base.dy + details.delta.dy).clamp(
                          media.padding.top + 68.0,
                          screenSize.height -
                              media.padding.bottom -
                              pipHeight -
                              116.0,
                        );
                        _pipOffset = Offset(nextX, nextY);
                      });
                    },
                    onTap: controller.switchCamera,
                    child: _buildLocalPreview(pipWidth, pipHeight),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildRemoteStage() {
    return Obx(() {
      final engine = controller.rtcEngine;
      final uid = controller.remoteUserUid.value;
      final isInitializing = controller.isRtcInitializing.value;

      if (engine != null && uid != null && !isInitializing) {
        return AgoraVideoView(
          key: ValueKey('remote-video-$uid'),
          controller: VideoViewController.remote(
            rtcEngine: engine,
            canvas: VideoCanvas(uid: uid),
            connection: RtcConnection(channelId: controller.rtcChannelId),
          ),
        );
      }

      final photo = controller.peerPhoto;
      return Stack(
        fit: StackFit.expand,
        children: [
          if (photo.isNotEmpty)
            Image.network(
              photo,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _whatsappWallpaperBackdrop(),
            )
          else
            _whatsappWallpaperBackdrop(),
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              color: const Color(0xFF0B141A).withOpacity(0.66),
            ),
          ),
        ],
      );
    });
  }

  Widget _whatsappWallpaperBackdrop() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0B141A),
            Color(0xFF13242C),
            Color(0xFF0D1B22),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Obx(() {
      final pricing = controller.pricingLabel;
      final isConnected = controller.isConnected.value;

      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Row(
          children: [
            IconButton(
              tooltip: 'End video call',
              onPressed: controller.isEndingCall.value
                  ? null
                  : controller.endCall,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: Colors.white,
                size: 32,
              ),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    controller.peerName.isEmpty
                        ? 'Video Call'
                        : controller.peerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isConnected) ...[
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF25D366),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          controller.formattedDuration,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ] else ...[
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 12,
                          color: Colors.white60,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          controller.callStatusLabel,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      if (pricing.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: controller.isFreeCall
                                ? const Color(0xFF25D366).withOpacity(0.22)
                                : Colors.amber.withOpacity(0.22),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            pricing,
                            style: TextStyle(
                              color: controller.isFreeCall
                                  ? const Color(0xFF55E6A5)
                                  : Colors.amberAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Switch camera',
              onPressed: controller.switchCamera,
              icon: const Icon(
                Icons.flip_camera_ios_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildCenterPeerOverlay() {
    return Obx(() {
      final uid = controller.remoteUserUid.value;
      if (uid != null && controller.rtcEngine != null) {
        return const SizedBox.shrink();
      }

      final photo = controller.peerPhoto;
      final connected = controller.isConnected.value;
      final peerName = controller.peerName.isEmpty
          ? 'Video Call'
          : controller.peerName;
      final initial = peerName[0].toUpperCase();

      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  final scale = connected
                      ? 1.0
                      : 1.0 + (_pulseController.value * 0.08);
                  return Transform.scale(
                    scale: scale,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: connected
                              ? const Color(0xFF25D366)
                              : Colors.white38,
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (connected
                                    ? const Color(0xFF25D366)
                                    : Colors.white24)
                                .withOpacity(0.32),
                            blurRadius: 24,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: child,
                    ),
                  );
                },
                child: CircleAvatar(
                  radius: 58,
                  backgroundColor: const Color(0xFF1F2C34),
                  backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                  child: photo.isEmpty
                      ? Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                peerName,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                connected
                    ? controller.formattedDuration
                    : controller.callProgressLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: connected ? const Color(0xFF55E6A5) : Colors.white70,
                  fontSize: connected ? 18 : 15,
                  fontWeight: connected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              if (!connected) ...[
                const SizedBox(height: 10),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.videocam_rounded,
                      size: 15,
                      color: Color(0xFF25D366),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'WhatsApp-style Video Call',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _buildWhatsAppBottomDock() {
    return Obx(() {
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1F2C34).withOpacity(0.92),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: Colors.white12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.45),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _DockActionButton(
              icon: controller.isSpeakerOn.value
                  ? Icons.volume_up_rounded
                  : Icons.volume_off_rounded,
              isHighlighted: !controller.isSpeakerOn.value,
              tooltip: controller.isSpeakerOn.value
                  ? 'Speaker on'
                  : 'Speaker off',
              onPressed: controller.toggleSpeaker,
            ),
            _DockActionButton(
              icon: controller.isCameraOff.value
                  ? Icons.videocam_off_rounded
                  : Icons.videocam_rounded,
              isHighlighted: controller.isCameraOff.value,
              tooltip: controller.isCameraOff.value
                  ? 'Turn camera on'
                  : 'Turn camera off',
              onPressed: controller.toggleCamera,
            ),
            _DockActionButton(
              icon: Icons.flip_camera_ios_rounded,
              isHighlighted: controller.isBackCamera.value,
              tooltip: 'Switch camera',
              onPressed: controller.switchCamera,
            ),
            _DockActionButton(
              icon: controller.isMuted.value
                  ? Icons.mic_off_rounded
                  : Icons.mic_rounded,
              isHighlighted: controller.isMuted.value,
              tooltip: controller.isMuted.value ? 'Unmute' : 'Mute',
              onPressed: controller.toggleMute,
            ),
            SizedBox(
              width: 56,
              height: 56,
              child: IconButton(
                tooltip: 'End call',
                onPressed: controller.isEndingCall.value
                    ? null
                    : controller.endCall,
                icon: controller.isEndingCall.value
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.call_end_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFF3B30),
                  shape: const CircleBorder(),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildLocalPreview(double width, double height) {
    return Obx(() {
      final engine = controller.rtcEngine;
      final isInitializing = controller.isRtcInitializing.value;
      final cameraOff = controller.isCameraOff.value;
      final muted = controller.isMuted.value;

      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFF1F2C34),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white24, width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (engine != null && !isInitializing && !cameraOff)
                AgoraVideoView(
                  controller: VideoViewController(
                    rtcEngine: engine,
                    canvas: const VideoCanvas(uid: 0),
                  ),
                )
              else
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF27343E), Color(0xFF172128)],
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        cameraOff
                            ? Icons.videocam_off_rounded
                            : Icons.person_rounded,
                        color: Colors.white70,
                        size: 34,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        cameraOff
                            ? 'Camera off'
                            : (controller.isBackCamera.value
                                  ? 'Back cam'
                                  : 'You'),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              if (muted)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.65),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mic_off_rounded,
                      color: Colors.redAccent,
                      size: 14,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    });
  }
}

class _DockActionButton extends StatelessWidget {
  const _DockActionButton({
    required this.icon,
    required this.isHighlighted,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final bool isHighlighted;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(
          icon,
          color: isHighlighted ? const Color(0xFF0B141A) : Colors.white,
          size: 24,
        ),
        style: IconButton.styleFrom(
          backgroundColor: isHighlighted
              ? Colors.white
              : Colors.white.withOpacity(0.14),
          shape: const CircleBorder(),
        ),
      ),
    );
  }
}
