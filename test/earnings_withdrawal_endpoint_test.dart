import 'package:flutter_test/flutter_test.dart';
import 'package:untitled/core/api_endpoints.dart';

void main() {
  test('builds the withdrawal endpoint with the amount query parameter', () {
    expect(
      ApiEndpoints.earningsWithdrawalUrl(28, 1000),
      'http://62.72.31.253:8002/earnings/28/withdraw?amount=1000',
    );
  });
}
