import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'creator_earnings_controller.dart';

class CreatorEarningsView extends GetView<CreatorEarningsController> {
  const CreatorEarningsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0B21),
      body: SafeArea(
        child: RefreshIndicator(
          color: const Color(0xFFFF58D6),
          backgroundColor: const Color(0xFF17132F),
          onRefresh: controller.fetchEarnings,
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
                      'Earnings',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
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
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (controller.errorMessage.value.isNotEmpty)
                        _buildInlineError(controller.errorMessage.value),
                      _buildMetrics(),
                      const SizedBox(height: 24),
                      _buildWithdrawButton(),
                      const SizedBox(height: 28),
                      _buildWithdrawalHistory(),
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
                  ? 'Unable to load earnings. Please try again.'
                  : message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: controller.fetchEarnings,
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
      margin: const EdgeInsets.only(bottom: 16),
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
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                label: 'Total earned',
                value: controller.formatCurrency(controller.totalEarned.value),
                valueColor: const Color(0xFFFF58D6),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryCard(
                label: 'Available payout',
                value: controller.formatCurrency(
                  controller.availablePayout.value,
                ),
                valueColor: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildSummaryCard(
                label: 'Gift earnings',
                value: controller.formatCurrency(controller.giftEarnings.value),
                valueColor: Colors.white,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildSummaryCard(
                label: 'Withdrawn',
                value: controller.formatCurrency(
                  controller.withdrawalAmount.value,
                ),
                valueColor: Colors.white,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String label,
    required String value,
    required Color valueColor,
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
          Text(
            label,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWithdrawButton() {
    return Obx(() {
      final available = controller.availablePayout.value;
      final canWithdraw =
          available > 0 &&
          !controller.isWithdrawing.value &&
          !controller.isLoading.value;

      return SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: canWithdraw ? _showWithdrawalDialog : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFF58D6),
            disabledBackgroundColor: const Color(0xFF221F35),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
          child: controller.isWithdrawing.value
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Request withdrawal',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
        ),
      );
    });
  }

  Future<void> _showWithdrawalDialog() async {
    final amount = await Get.dialog<double>(
      _WithdrawalAmountDialog(
        available: controller.availablePayout.value,
        formatCurrency: controller.formatCurrency,
      ),
      barrierDismissible: false,
    );

    if (amount != null) await controller.withdrawPayout(amount);
  }

  Widget _buildWithdrawalHistory() {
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
            'Withdrawal history',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          if (controller.withdrawalHistory.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(
                child: Text(
                  'No withdrawals yet.',
                  style: TextStyle(color: Colors.white54),
                ),
              ),
            )
          else
            ...controller.withdrawalHistory.map(_buildWithdrawalItem),
        ],
      ),
    );
  }

  Widget _buildWithdrawalItem(Map<String, dynamic> item) {
    final id = item['withdrawal_id'] ?? item['id'];
    final rawAmount = item['amount'] ?? item['withdrawal_amount'];
    final amount = rawAmount is num
        ? controller.formatCurrency(rawAmount)
        : rawAmount?.toString() ?? '—';
    final status = item['status']?.toString() ?? '—';
    final date =
        item['created_at'] ?? item['requested_at'] ?? item['date'] ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: Color(0xFFFF58D6),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  id == null ? 'Withdrawal' : 'Withdrawal #$id',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  date.toString().isEmpty
                      ? status
                      : '$status · ${date.toString()}',
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            amount,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _WithdrawalAmountDialog extends StatefulWidget {
  const _WithdrawalAmountDialog({
    required this.available,
    required this.formatCurrency,
  });

  final double available;
  final String Function(num amount) formatCurrency;

  @override
  State<_WithdrawalAmountDialog> createState() =>
      _WithdrawalAmountDialogState();
}

class _WithdrawalAmountDialogState extends State<_WithdrawalAmountDialog> {
  final _amountController = TextEditingController();
  String? _validationMessage;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _submit() {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _validationMessage = 'Enter a valid amount.');
      return;
    }
    if (amount > widget.available) {
      setState(
        () => _validationMessage = 'Amount exceeds your available payout.',
      );
      return;
    }
    Get.back<double>(result: amount);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF17132F),
      title: const Text(
        'Request withdrawal',
        style: TextStyle(color: Colors.white),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Available: ${widget.formatCurrency(widget.available)}',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amountController,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '₹ ',
              labelStyle: const TextStyle(color: Colors.white60),
              prefixStyle: const TextStyle(color: Colors.white),
              errorText: _validationMessage,
              enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.white24),
              ),
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFFFF58D6)),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Get.back(),
          child: const Text('Cancel', style: TextStyle(color: Colors.white60)),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text(
            'Submit',
            style: TextStyle(color: Color(0xFFFF58D6)),
          ),
        ),
      ],
    );
  }
}
