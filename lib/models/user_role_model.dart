// [Chat #22: "create a role table in db based on this we will provide admin & user role based access"]

class UserRoleModel {
  final int id;
  final String name;
  final String displayName;
  final String? description;

  const UserRoleModel({
    required this.id,
    required this.name,
    required this.displayName,
    this.description,
  });

  bool get isAdmin => name.toLowerCase() == 'admin';
  bool get isUser => name.toLowerCase() == 'user';
  bool get isAstrologer => name.toLowerCase() == 'astrologer';

  factory UserRoleModel.fromJson(Map<String, dynamic> json) {
    return UserRoleModel(
      id: json['id'] is int ? json['id'] : int.tryParse('${json['id']}') ?? 2,
      name: json['name'] as String? ?? 'user',
      displayName: json['display_name'] as String? ?? 'Devotee / User',
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'display_name': displayName,
      'description': description,
    };
  }
}

class UserProfile {
  final int? id;
  final String firebaseUid;
  final String name;
  final String email;
  final String? phone;
  final String? photoUrl;
  final int roleId;
  final String roleName;
  final String roleDisplayName;
  final bool isAdmin;

  const UserProfile({
    this.id,
    required this.firebaseUid,
    required this.name,
    required this.email,
    this.phone,
    this.photoUrl,
    required this.roleId,
    required this.roleName,
    required this.roleDisplayName,
    required this.isAdmin,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final roleName = json['role_name'] as String? ?? 'user';
    return UserProfile(
      id: json['id'] as int?,
      firebaseUid: json['firebase_uid'] as String? ?? '',
      name: json['name'] as String? ?? 'Devotee',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String?,
      photoUrl: json['photo_url'] as String?,
      roleId: json['role_id'] is int ? json['role_id'] : int.tryParse('${json['role_id']}') ?? 2,
      roleName: roleName,
      roleDisplayName: json['role_display_name'] as String? ?? 'Devotee / User',
      isAdmin: json['is_admin'] == true || roleName.toLowerCase() == 'admin',
    );
  }
}
