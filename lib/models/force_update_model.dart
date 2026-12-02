class ForceUpdateModel {
  final int id;
  final String platform;
  final String currentVersion;
  final String minSupportedVersion;
  final String updateTitle;
  final String? updateTitleKn;
  final String? updateTitleHi;
  final String updateMessage;
  final String? updateMessageKn;
  final String? updateMessageHi;
  final String updateUrl;
  final bool isForceUpdate;
  final bool isActive;

  const ForceUpdateModel({
    required this.id,
    required this.platform,
    required this.currentVersion,
    required this.minSupportedVersion,
    required this.updateTitle,
    this.updateTitleKn,
    this.updateTitleHi,
    required this.updateMessage,
    this.updateMessageKn,
    this.updateMessageHi,
    required this.updateUrl,
    required this.isForceUpdate,
    this.isActive = true,
  });

  factory ForceUpdateModel.fromJson(Map<String, dynamic> json) {
    return ForceUpdateModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '1') ?? 1,
      platform: json['platform']?.toString() ?? 'android',
      currentVersion: json['current_version']?.toString().trim() ?? '1.0.0',
      minSupportedVersion: json['min_supported_version']?.toString().trim() ?? '1.0.0',
      updateTitle: json['title']?.toString() ?? json['update_title']?.toString() ?? 'New Update Available',
      updateTitleKn: json['title_kn']?.toString() ?? json['update_title_kn']?.toString(),
      updateTitleHi: json['title_hi']?.toString() ?? json['update_title_hi']?.toString(),
      updateMessage: json['message']?.toString() ?? json['update_message']?.toString() ?? 'A new version of Shrigiri Jyotishya is available. Please update to continue.',
      updateMessageKn: json['message_kn']?.toString() ?? json['update_message_kn']?.toString(),
      updateMessageHi: json['message_hi']?.toString() ?? json['update_message_hi']?.toString(),
      updateUrl: json['update_url']?.toString().trim() ?? 'https://play.google.com/store/apps/details?id=com.shrigirijyotishya.sirigiri',
      isForceUpdate: json['is_force_update'] == true || json['is_force_update'] == 1 || json['is_force_update'] == '1',
      isActive: json['is_active'] == null || json['is_active'] == true || json['is_active'] == 1 || json['is_active'] == '1',
    );
  }

  /// Get title localized to devotee's active language
  String getLocalizedTitle(String languageCode) {
    if (languageCode == 'kn' && (updateTitleKn != null && updateTitleKn!.isNotEmpty)) {
      return updateTitleKn!;
    }
    if (languageCode == 'hi' && (updateTitleHi != null && updateTitleHi!.isNotEmpty)) {
      return updateTitleHi!;
    }
    return updateTitle;
  }

  /// Get message localized to devotee's active language
  String getLocalizedMessage(String languageCode) {
    if (languageCode == 'kn' && (updateMessageKn != null && updateMessageKn!.isNotEmpty)) {
      return updateMessageKn!;
    }
    if (languageCode == 'hi' && (updateMessageHi != null && updateMessageHi!.isNotEmpty)) {
      return updateMessageHi!;
    }
    return updateMessage;
  }
}
