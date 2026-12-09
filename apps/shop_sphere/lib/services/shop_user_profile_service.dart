import 'package:firebase_database/firebase_database.dart';
import 'package:matrix_sphere/config/profile_config.dart';
import 'package:shop_sphere/models/shop_user_profile_model.dart';

class ShopUserProfileService {
  final FirebaseDatabase _database;

  ShopUserProfileService({FirebaseDatabase? database})
      : _database = database ?? FirebaseDatabase.instance;

  Future<ShopUserProfileData?> fetchUserProfile(String uid) async {
    final snapshot = await _database.ref(ProfileConfig.userDocPath(uid)).get();
    if (!snapshot.exists || snapshot.value is! Map) {
      return null;
    }

    final map = Map<dynamic, dynamic>.from(snapshot.value as Map);
    return ShopUserProfileData.fromMap(uid: uid, userMap: map);
  }

  Future<void> updateUserProfile({
    required String uid,
    required String name,
    required String phone,
    required String address,
    required String photoUrl,
    required String bannerUrl,
  }) async {
    await _database.ref(ProfileConfig.userDocPath(uid)).update({
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'photoUrl': photoUrl.trim(),
      'bannerUrl': bannerUrl.trim(),
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    });
  }
}