import 'package:matrix_sphere/config/profile_config.dart';
import 'package:matrix_sphere/utils/profile_format_utils.dart';

class ShopUserProfileData {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String photoUrl;
  final String bannerUrl;
  final String role;
  final bool isActive;
  final bool isVerifiedByMatrix;
  final String verificationStatus;
  final String verifiedAt;
  final String verifiedBy;
  final Map<String, bool> roles;

  const ShopUserProfileData({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.photoUrl,
    required this.bannerUrl,
    required this.role,
    required this.isActive,
    required this.isVerifiedByMatrix,
    required this.verificationStatus,
    required this.verifiedAt,
    required this.verifiedBy,
    required this.roles,
  });

  factory ShopUserProfileData.fromMap({
    required String uid,
    required Map<dynamic, dynamic> userMap,
  }) {
    final rawRoles = userMap['roles'];
    final parsedRoles = <String, bool>{};
    if (rawRoles is Map) {
      rawRoles.forEach((key, value) {
        if (key != null) {
          parsedRoles[key.toString()] = value == true;
        }
      });
    }

    return ShopUserProfileData(
      uid: ProfileFormatUtils.pickString([userMap['uid']], fallback: uid),
      name: ProfileFormatUtils.pickString(
        [userMap['name']],
        fallback: ProfileConfig.defaultUserName,
      ),
      email: ProfileFormatUtils.pickString([userMap['email']]),
      phone: ProfileFormatUtils.pickString([userMap['phone']]),
      address: ProfileFormatUtils.pickString([userMap['address']]),
      photoUrl: ProfileFormatUtils.pickString([userMap['photoUrl']]),
      bannerUrl: ProfileFormatUtils.pickString([userMap['bannerUrl']]),
      role: ProfileFormatUtils.pickString(
        [userMap['role']],
        fallback: ProfileConfig.defaultRole,
      ),
      isActive: userMap['isActive'] != false,
      isVerifiedByMatrix: userMap['isVerifiedByMatrix'] == true,
      verificationStatus: ProfileFormatUtils.pickString(
        [userMap['verificationStatus']],
        fallback: ProfileConfig.emptyPlaceholder,
      ),
      verifiedAt: ProfileFormatUtils.pickString(
        [userMap['verifiedAt']],
        fallback: ProfileConfig.emptyPlaceholder,
      ),
      verifiedBy: ProfileFormatUtils.pickString(
        [userMap['verifiedBy']],
        fallback: ProfileConfig.emptyPlaceholder,
      ),
      roles: parsedRoles,
    );
  }
}