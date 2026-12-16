import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:untitled/features/creator_dashboard/creator_profile/creator_call_history_controller.dart';
import 'package:untitled/features/creator_dashboard/creator_profile/creator_call_history_view.dart';
import 'package:untitled/features/customer dashboard/call/call_controller.dart';
import 'package:untitled/features/customer dashboard/call/video_call_view.dart';

void main() {
  group('CreatorCallHistoryItem.tryFromJson', () {
    test('parses customer call with nested customer info and duration', () {
      final item = CreatorCallHistoryItem.tryFromJson(
        {
          'call_id': 'vc_101',
          'customer_id': 42,
          'creator_id': 24,
          'status': 'ended',
          'duration': 125,
          'created_at': '2026-12-09T06:00:00Z',
          'coins': 200,
          'revenue': 140,
          'customer': {
            'display_name': 'Arun Kumar',
            'profile_photo': 'uploads/arun.jpg',
          },
        },
        creatorId: 24,
        cachedProfiles: const {},
        isVideoCall: true,
      );

      expect(item, isNotNull);
      expect(item!.callId, 'vc_101');
      expect(item.customerId, 42);
      expect(item.customerName, 'Arun Kumar');
      expect(item.customerPhoto, 'http://62.72.31.253:8002/uploads/arun.jpg');
      expect(item.isVideoCall, isTrue);
      expect(item.statusLabel, 'Completed');
      expect(item.subtitle, 'Video call · Completed · 02:05');
      expect(item.coins, 200);
      expect(item.revenue, 140);
    });

    test('filters out calls not belonging to creator', () {
      final item = CreatorCallHistoryItem.tryFromJson(
        {
          'call_id': 'vc_102',
          'caller_id': 42,
          'receiver_id': 99,
          'status': 'completed',
        },
        creatorId: 24,
        cachedProfiles: const {},
        isVideoCall: false,
      );

      expect(item, isNull);
    });

    test('falls back to cached customer profile when payload omits name', () {
      final item = CreatorCallHistoryItem.tryFromJson(
        {
          'call_id': 'vc_103',
          'caller_id': 55,
          'receiver_id': 24,
          'status': 'missed',
        },
        creatorId: 24,
        cachedProfiles: const {
          55: {
            'display_name': 'Priya',
            'profile_photo': 'https://example.com/priya.png',
          },
        },
        isVideoCall: true,
      );

      expect(item, isNotNull);
      expect(item!.customerName, 'Priya');
      expect(item.customerPhoto, 'https://example.com/priya.png');
      expect(item.isMissed, isTrue);
      expect(item.statusLabel, 'Missed');
    });
  });

  group('CreatorCallHistoryView', () {
    setUp(() {
      Get.testMode = true;
    });

    tearDown(() {
      Get.reset();
    });

    testWidgets('displays customer calls and filters video vs voice', (
      tester,
    ) async {
      final controller = _FakeCreatorCallHistoryController();
      controller.entries.assignAll([
        const CreatorCallHistoryItem(
          callId: 'v1',
          customerId: 10,
          customerName: 'Karthik',
          customerPhoto: '',
          isVideoCall: true,
          status: 'ended',
          durationSeconds: 65,
          createdAt: null,
        ),
        const CreatorCallHistoryItem(
          callId: 'a1',
          customerId: 11,
          customerName: 'Meena',
          customerPhoto: '',
          isVideoCall: false,
          status: 'missed',
          durationSeconds: 0,
          createdAt: null,
        ),
      ]);
      Get.put<CreatorCallHistoryController>(controller);

      await tester.pumpWidget(
        const GetMaterialApp(home: CreatorCallHistoryView()),
      );

      expect(find.text('Call History'), findsOneWidget);
      expect(find.text('Karthik'), findsOneWidget);
      expect(find.text('Meena'), findsOneWidget);

      await tester.tap(find.text('Video (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Karthik'), findsOneWidget);
      expect(find.text('Meena'), findsNothing);

      await tester.tap(find.text('Voice (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Karthik'), findsNothing);
      expect(find.text('Meena'), findsOneWidget);
    });
  });

  group('WhatsApp VideoCallView & CallController', () {
    setUp(() {
      Get.testMode = true;
    });

    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'transitions from ringing to ongoing with Free Call badge and WhatsApp controls',
      (tester) async {
        final controller = _FakeVideoCallController();
        controller.creator.addAll({
          'name': 'Priya Creator',
          'image': '',
          'video': '15',
        });
        controller.callType.value = 'video';
        controller.callRole.value = 'caller';
        controller.callStatus.value = 'ringing';
        controller.callDetails.addAll({
          'call_id': 'VC-CC29BB6EE05F45DAB658',
          'video_call_id': 'VC-CC29BB6EE05F45DAB658',
          'customer_id': 19,
          'creator_id': 28,
          'status': 'ringing',
          'is_free_call': true,
        });
        Get.put<CallController>(controller);

        await tester.pumpWidget(const GetMaterialApp(home: VideoCallView()));
        await tester.pump();

        expect(find.text('Priya Creator'), findsNWidgets(2));
        expect(find.text('Free Call'), findsOneWidget);
        expect(find.byIcon(Icons.call_end_rounded), findsOneWidget);

        // Simulate /video-calls/{call_id}/accept response
        controller.callDetails.addAll({
          'status': 'ongoing',
          'video_call_amount': 15,
          'price_type': 'per_minute',
        });
        controller.callStatus.value = 'ongoing';
        controller.isConnected.value = true;
        await tester.pump();

        expect(find.text('00:00'), findsNWidgets(2));

        // Test interactive mute/camera/speaker controls
        await tester.tap(find.byIcon(Icons.mic_rounded));
        await tester.pump();
        expect(controller.isMuted.value, isTrue);

        await tester.tap(find.byIcon(Icons.videocam_rounded));
        await tester.pump();
        expect(controller.isCameraOff.value, isTrue);
      },
    );
  });
}

class _FakeCreatorCallHistoryController extends CreatorCallHistoryController {
  @override
  Future<void> fetchHistory() async {}
}

class _FakeVideoCallController extends CallController {
  @override
  void onInit() {}
}
