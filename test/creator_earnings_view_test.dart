import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:untitled/features/creator_dashboard/creator_earnings/creator_earnings_controller.dart';
import 'package:untitled/features/creator_dashboard/creator_earnings/creator_earnings_view.dart';

void main() {
  setUp(() {
    Get.testMode = true;
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets('shows earnings data and submits the entered withdrawal amount', (
    tester,
  ) async {
    final controller = _FakeCreatorEarningsController()
      ..hasLoaded.value = true
      ..totalEarned.value = 7154.08
      ..giftEarnings.value = 400
      ..withdrawalAmount.value = 0
      ..availablePayout.value = 7154.08
      ..withdrawalHistory.assignAll([
        {
          'withdrawal_id': 12,
          'amount': 250,
          'status': 'pending',
          'created_at': '2026-12-14',
        },
      ]);
    Get.put<CreatorEarningsController>(controller);

    await tester.pumpWidget(const GetMaterialApp(home: CreatorEarningsView()));

    expect(find.text('₹7,154.08'), findsNWidgets(2));
    expect(find.text('₹400.00'), findsOneWidget);
    expect(find.text('Withdrawal #12'), findsOneWidget);
    expect(find.textContaining('pending'), findsOneWidget);
    expect(find.text('Last 7 days'), findsNothing);

    await tester.tap(find.text('Request withdrawal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '120.50');
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(controller.requestedAmount, 120.5);
  });
}

class _FakeCreatorEarningsController extends CreatorEarningsController {
  double? requestedAmount;

  @override
  Future<void> fetchEarnings() async {}

  @override
  Future<void> withdrawPayout(double amount) async {
    requestedAmount = amount;
  }
}
