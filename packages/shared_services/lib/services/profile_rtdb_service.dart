// lib/services/profile_rtdb_service.dart
import 'dart:typed_data';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_core/shared_core.dart';
//import '../utils/tenure_calculator.dart';

class ProfileRtdbService {
  final ImagePicker _picker = ImagePicker();

  User? get currentUser => FirebaseAuth.instance.currentUser;

  String? resolveUid(String? targetUid) => targetUid ?? rtdbService.currentUid;

  Stream<DatabaseEvent> watchMember(String uid) {
    return rtdbService.ref(ProfileConfig.memberPath(uid)).onValue;
  }

  Future<Map<dynamic, dynamic>?> fetchMemberMap(String uid) async {
    final DataSnapshot snap = await FirebaseDatabase.instance
        .ref(ProfileConfig.memberPath(uid))
        .get();
    if (!snap.exists || snap.value is! Map) return null;
    return snap.value as Map<dynamic, dynamic>;
  }

  Future<void> setUserStartDate({
    required String uid,
    required DateTime startDate,
  }) async {
    await rtdbService.updateData(
      ProfileConfig.memberPath(uid),
      <String, dynamic>{
        'startDate': formatDateToIso(startDate),
      },
    );
  }

  Future<void> upsertMemberProfile({
    required String uid,
    required Map<String, dynamic> payload,
    String group = ProfileConfig.matrixMemberGroup,
  }) async {
    await rtdbService
        .ref(ProfileConfig.memberPath(uid, group: group))
        .update(payload);
  }

  Future<Uint8List> _compressImage(
    Uint8List sourceBytes, {
    required int maxWidth,
    required int maxHeight,
    required int quality,
  }) async {
    final Uint8List compressed = await FlutterImageCompress.compressWithList(
      sourceBytes,
      minWidth: maxWidth,
      minHeight: maxHeight,
      quality: quality,
      format: CompressFormat.jpeg,
    );

    return compressed.lengthInBytes < sourceBytes.lengthInBytes
        ? compressed
        : sourceBytes;
  }

  Future<String?> pickAndUploadImage({
    required String uid,
    required bool isBanner,
  }) async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return null;

    final Uint8List rawBytes = await picked.readAsBytes();
    final Uint8List compressedBytes = await _compressImage(
      rawBytes,
      maxWidth: isBanner ? 1280 : 800,
      maxHeight: isBanner ? 720 : 800,
      quality: isBanner ? 75 : 78,
    );

    final String prefix = isBanner ? 'banner' : 'profile';
    final String fileName =
        '${prefix}_${uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';

    final ImgbbUploadResult uploadResult = await imgbbService.uploadBytes(
      compressedBytes,
      fileName: fileName,
    );
    return uploadResult.displayUrl;
  }

  String formatDateToIso(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}