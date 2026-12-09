import 'package:shop_sphere/models/shop_user_profile_model.dart';
import 'package:shop_sphere/services/shop_user_profile_service.dart';

class ShopUserProfileRepository {
  final ShopUserProfileService _service;

  ShopUserProfileRepository({ShopUserProfileService? service})
      : _service = service ?? ShopUserProfileService();

  Future<ShopUserProfileData?> getProfile(String uid) {
    return _service.fetchUserProfile(uid);
  }

  Future<void> saveProfile({
    required String uid,
    required String name,
    required String phone,
    required String address,
    required String photoUrl,
    required String bannerUrl,
  }) {
    return _service.updateUserProfile(
      uid: uid,
      name: name,
      phone: phone,
      address: address,
      photoUrl: photoUrl,
      bannerUrl: bannerUrl,
    );
  }
}