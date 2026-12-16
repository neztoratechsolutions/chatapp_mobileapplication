import 'base_url.dart';

class ApiEndpoints {
  static const String states = 'states/';
  static const String users = 'users/';
  static const String customers = 'customers/';
  static const String login = 'auth/login';
  static const String forgotPassword = 'auth/forgot-password';
  static const String verifyOtp = 'auth/verify-otp';
  static const String resetPassword = 'auth/reset-password';
  static const String logout = 'auth/logout';
  static const String userStatus = 'user-status/';
  static const String creatorKycBank = 'creator-kyc/bank';
  static const String creatorKyc = 'creator-kyc/';
  static const String creatorVerificationSelfie = 'creator-verification/selfie';
  static const String creatorVerificationVoice = 'creator-verification/voice';
  static const String gallery = 'gallery/';
  static const String gifts = 'gifts/';
  static const String giftDetails = 'gift-details/';
  static const String pricingDetails = 'pricing-details/';
  static const String onlineUsers = 'user-status/online-users';
  static const String usersFilter = 'users/filter';
  static const String followDetails = 'follow-details/';
  static const String favorites = 'favorites/';
  static const String creators = 'creators/';
  static const String quickPacks = 'quick-packs/';
  static const String appSettings = 'app-settings/';
  static const String customerSettings = 'Customer-settings/';
  static const String customerNotifications = 'notifications/customer/';
  static const String rewards = 'rewards/';
  static const String colorConnectStart = 'games/color-connect/start';
  static const String colorConnectMatch = 'games/color-connect/match';
  static const String colorConnectComplete = 'games/color-connect/complete';
  static const String scratchStart = 'games/scratch/start';
  static const String scratchReveal = 'games/scratch/reveal';
  static const String gameDailyLimit = 'games/daily-limit/';
  static const String gameHistory = 'games/history/';
  static const String gameWallet = 'games/wallet/';
  static const String termsAndConditions = 'terms-and-conditions/';
  static const String faqs = 'faqs/';
  static const String privacyPolicy = 'privacy-policy/';
  static const String tags = 'tags/';

  static String get statesUrl => '${BaseUrl.baseUrl}$states';
  static String get creatorsUrl => '${BaseUrl.baseUrl}$creators';
  static String get usersUrl => '${BaseUrl.baseUrl}$users';
  static String get customersUrl => '${BaseUrl.baseUrl}$customers';
  static String get creatorsListUrl => '${BaseUrl.baseUrl}$users?role=creator';
  static String get registerUrl => '${BaseUrl.baseUrl}$users';
  static String get loginUrl => '${BaseUrl.baseUrl}$login';
  static String get forgotPasswordUrl => '${BaseUrl.baseUrl}$forgotPassword';
  static String get verifyOtpUrl => '${BaseUrl.baseUrl}$verifyOtp';
  static String get resetPasswordUrl => '${BaseUrl.baseUrl}$resetPassword';
  static String get logoutUrl => '${BaseUrl.baseUrl}$logout';
  static String get userStatusUrl => '${BaseUrl.baseUrl}$userStatus';
  static String userProfileUrl(dynamic id) => '${BaseUrl.baseUrl}$users$id';
  static String get creatorKycBankUrl => '${BaseUrl.baseUrl}$creatorKycBank';
  static String creatorKycUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}creator-kyc/$userId';
  static String creatorVerificationUrl(dynamic creatorId) =>
      '${BaseUrl.baseUrl}creator-verification/$creatorId';
  static String get creatorVerificationSelfieUrl =>
      '${BaseUrl.baseUrl}$creatorVerificationSelfie';
  static String get creatorVerificationVoiceUrl =>
      '${BaseUrl.baseUrl}$creatorVerificationVoice';
  static String get galleryUrl => '${BaseUrl.baseUrl}$gallery';
  static String get giftsUrl => '${BaseUrl.baseUrl}$gifts';
  static String get giftDetailsUrl => '${BaseUrl.baseUrl}$giftDetails';
  static String giftEarningsUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}${giftDetails}user/$userId/earnings';
  static String giftReceivedSummaryUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}${giftDetails}user/$userId/received-summary';
  static String creatorEarningsUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}earnings/$userId';
  static String earningsWithdrawalUrl(dynamic userId, num amount) {
    final endpoint = Uri.parse(
      '${BaseUrl.baseUrl}earnings/${Uri.encodeComponent(userId.toString())}/withdraw',
    );
    return endpoint
        .replace(queryParameters: {'amount': amount.toString()})
        .toString();
  }
  static String approveEarningsWithdrawalUrl(dynamic withdrawalId) =>
      '${BaseUrl.baseUrl}earnings/withdrawals/${Uri.encodeComponent(withdrawalId.toString())}/approve';
  static String rejectEarningsWithdrawalUrl(dynamic withdrawalId) =>
      '${BaseUrl.baseUrl}earnings/withdrawals/${Uri.encodeComponent(withdrawalId.toString())}/reject';
  static String userGalleryUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}gallery/user/$userId';
  static String deleteGalleryUrl(dynamic userId, dynamic galleryId) =>
      '${BaseUrl.baseUrl}gallery/user/$userId/$galleryId';
  static String get pricingDetailsUrl => '${BaseUrl.baseUrl}$pricingDetails';
  static String get followDetailsUrl => '${BaseUrl.baseUrl}$followDetails';
  static String followDetailUrl(dynamic followId) =>
      '${BaseUrl.baseUrl}follow-details/$followId';
  static String chatWithUrl({
    required dynamic otherUserId,
    required dynamic userId,
  }) => '${BaseUrl.baseUrl}chats/with/$otherUserId?user_id=$userId';
  static String chatMessagesUrl({
    required dynamic chatId,
    required dynamic userId,
  }) => '${BaseUrl.baseUrl}chats/$chatId/messages?user_id=$userId';
  static String sendChatImageUrl(dynamic chatId) =>
      '${BaseUrl.baseUrl}$chatId/send-image';
  static String chatMessageUrl({
    required dynamic chatId,
    required dynamic messageId,
    required dynamic userId,
  }) => '${BaseUrl.baseUrl}chats/$chatId/messages/$messageId?user_id=$userId';
  static String get voiceCallInitiateUrl =>
      '${BaseUrl.baseUrl}voice-calls/initiate';
  static String get videoCallInitiateUrl =>
      '${BaseUrl.baseUrl}video-calls/initiate';
  static String videoCallsForCustomerUrl(dynamic customerId) =>
      '${BaseUrl.baseUrl}video-calls/customer/$customerId';
  static String videoCallsForCreatorUrl(dynamic creatorId) =>
      '${BaseUrl.baseUrl}video-calls/creator/$creatorId';
  static String videoCallAcceptUrl(String callId) =>
      '${BaseUrl.baseUrl}video-calls/${Uri.encodeComponent(callId)}/accept';
  static String videoCallRejectUrl(String callId) =>
      '${BaseUrl.baseUrl}video-calls/${Uri.encodeComponent(callId)}/reject';
  static String videoCallEndUrl(String callId) =>
      '${BaseUrl.baseUrl}video-calls/${Uri.encodeComponent(callId)}/end';
  static String videoCallDetailsUrl(String callId) =>
      '${BaseUrl.baseUrl}video-calls/${Uri.encodeComponent(callId)}';
  static String get voiceCallCreateUrl => '${BaseUrl.baseUrl}voice-calls/';
  static String get voiceCallsUrl => '${BaseUrl.baseUrl}voice-calls/';
  static String voiceCallAcceptUrl(String callId) =>
      '${BaseUrl.baseUrl}voice-calls/${Uri.encodeComponent(callId)}/accept';
  static String voiceCallRejectUrl(String callId) =>
      '${BaseUrl.baseUrl}voice-calls/${Uri.encodeComponent(callId)}/reject';
  static String voiceCallEndUrl(String callId) =>
      '${BaseUrl.baseUrl}voice-calls/${Uri.encodeComponent(callId)}/end';
  static String voiceCallDetailsUrl(String callId) =>
      '${BaseUrl.baseUrl}voice-calls/${Uri.encodeComponent(callId)}';
  static String voiceCallUpdateUrl(String callId) =>
      '${BaseUrl.baseUrl}voice-calls/${Uri.encodeComponent(callId)}';
  static String voiceCallDeleteUrl(String callId) =>
      '${BaseUrl.baseUrl}voice-calls/${Uri.encodeComponent(callId)}';
  static String followStatusUrl({
    required dynamic followerId,
    required dynamic followingId,
  }) =>
      '${BaseUrl.baseUrl}follow-details/status?follower_id=$followerId&following_id=$followingId';
  static String userFollowDetailsUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}follow-details/user/$userId';
  static String get favoritesUrl => '${BaseUrl.baseUrl}$favorites';
  static String get quickPacksUrl => '${BaseUrl.baseUrl}$quickPacks';
  static String get appSettingsUrl => '${BaseUrl.baseUrl}$appSettings';
  static String get customerSettingsUrl =>
      '${BaseUrl.baseUrl}$customerSettings';
  static String customerSettingUrl(dynamic customerId) =>
      '${BaseUrl.baseUrl}$customerSettings$customerId';
  static String customerNotificationsUrl(dynamic customerId) =>
      '${BaseUrl.baseUrl}$customerNotifications$customerId';
  static String rewardsUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}$rewards$userId';
  static String get colorConnectStartUrl =>
      '${BaseUrl.baseUrl}$colorConnectStart';
  static String get colorConnectMatchUrl =>
      '${BaseUrl.baseUrl}$colorConnectMatch';
  static String get colorConnectCompleteUrl =>
      '${BaseUrl.baseUrl}$colorConnectComplete';
  static String get scratchStartUrl => '${BaseUrl.baseUrl}$scratchStart';
  static String get scratchRevealUrl => '${BaseUrl.baseUrl}$scratchReveal';
  static String gameDailyLimitUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}$gameDailyLimit$userId';
  static String gameHistoryUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}$gameHistory$userId';
  static String gameWalletUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}$gameWallet$userId';
  static String get termsAndConditionsUrl =>
      '${BaseUrl.baseUrl}$termsAndConditions';
  static String get faqsUrl => '${BaseUrl.baseUrl}$faqs';
  static String get privacyPolicyUrl => '${BaseUrl.baseUrl}$privacyPolicy';
  static String get tagsUrl => '${BaseUrl.baseUrl}$tags';
  static String customerFavoritesUrl(dynamic customerId) =>
      '${BaseUrl.baseUrl}$favorites$customerId';
  static String userPricingUrl(dynamic userId) =>
      '${BaseUrl.baseUrl}pricing-details/user/$userId';
  static String pricingIdUrl(dynamic pricingId) =>
      '${BaseUrl.baseUrl}pricing-details/$pricingId';
  static String onlineUsersUrl({
    String role = 'creator',
    int? stateId,
    bool isOnline = true,
  }) {
    String url =
        '${BaseUrl.baseUrl}$onlineUsers?role=$role&is_online=$isOnline';
    if (stateId != null && stateId > 0) {
      url += '&state_id=$stateId';
    }
    return url;
  }

  static String usersFilterUrl({
    String role = 'creator',
    int? stateId,
    bool? isOnline = true,
  }) {
    String url = '${BaseUrl.baseUrl}$usersFilter?role=$role';
    if (isOnline != null) {
      url += '&is_online=$isOnline';
    }
    if (stateId != null && stateId > 0) {
      url += '&state_id=$stateId';
    }
    return url;
  }
}
