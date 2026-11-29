import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:matrix_sphere/utils/company_image_helper.dart';
import 'package:shared_services/shared_services.dart';

import '../core/constants/company_constants.dart';
import '../data/repositories/company_remote_datasource.dart';
import '../models/attendance_rule_model.dart';
import '../models/company_profile_model.dart';

class CompanyProfileBundle {
  final CompanyProfileModel company;
  final AttendanceRuleModel attendanceRule;

  const CompanyProfileBundle({
    required this.company,
    required this.attendanceRule,
  });
}

class CompanyService {
  final CompanyRemoteDataSource _dataSource;
  final FirebaseAuth _auth;

  CompanyService({CompanyRemoteDataSource? dataSource, FirebaseAuth? auth})
    : _dataSource = dataSource ?? CompanyRemoteDataSource(),
      _auth = auth ?? FirebaseAuth.instance;

  Future<bool> checkIsMatrixAdmin() async {
    final User? user = _dataSource.currentUser;
    if (user == null) return false;
    if (user.uid == CompanyConstants.permanentAdminUid) return true;

    try {
      final IdTokenResult tokenResult = await user.getIdTokenResult(true);
      final Map<String, dynamic>? claims = tokenResult.claims;
      return claims?['admin'] == true || claims?['isAdmin'] == true;
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'CompanyService.checkIsMatrixAdmin failed',
      );
      return false;
    }
  }

  Stream<CompanyProfileBundle> watchCompanyBundle() {
    return _dataSource.watchCompanyProfileRaw().map((event) {
      Map<dynamic, dynamic>? rawData;
      if (event.snapshot.value is Map) {
        rawData = event.snapshot.value as Map<dynamic, dynamic>;
      }

      return CompanyProfileBundle(
        company: CompanyProfileModel.fromMap(rawData),
        attendanceRule: AttendanceRuleModel.fromMap(rawData),
      );
    });
  }

  Stream<String?> watchCurrentUserPhotoUrl() {
    return _auth.authStateChanges().asyncExpand((User? user) {
      final String? uid = user?.uid ?? rtdbService.currentUid;
      final String? authPhoto = user?.photoURL ?? _auth.currentUser?.photoURL;

      if (uid == null || uid.isEmpty) {
        return Stream<String?>.value(
          (authPhoto != null && authPhoto.trim().isNotEmpty)
              ? authPhoto.trim()
              : null,
        );
      }

      return rtdbService
          .watchValue<Map<String, dynamic>>(
            'members/matrix_member/$uid',
            fromMap: (json, _) => json,
          )
          .map((Map<String, dynamic>? data) {
            final String? rtdbPhoto = (data?['photoUrl'] ?? data?['photo_url'])
                ?.toString()
                .trim();
            if (rtdbPhoto != null && rtdbPhoto.isNotEmpty) {
              return rtdbPhoto;
            }
            if (authPhoto != null && authPhoto.trim().isNotEmpty) {
              return authPhoto.trim();
            }
            return null;
          });
    });
  }

  Future<void> saveCompanyProfile(Map<String, Object?> payload) async {
    await _dataSource.updateCompanyProfile(payload);
    await analyticsService.logSystemAction(
      targetType: 'company_profile',
      decision: 'updated',
      targetId: CompanyConstants.dbNodeCompanyProfile,
    );
  }

  Future<String> uploadCompanyImage({
    required File file,
    required String prefix,
    int maxWidth = 1080,
    int maxHeight = 1080,
    int quality = 75,
  }) async {
    try {
      final Uint8List? bytes = await await CompanyImageHelper.compressToBytes(
        file: file,
        minWidth: maxWidth,
        minHeight: maxHeight,
        quality: quality,
      );
      final String fileName =
          '${prefix}_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final ImgbbUploadResult result = await imgbbService.uploadBytes(
        bytes!,
        fileName: fileName,
      );
      return result.displayUrl.isNotEmpty ? result.displayUrl : result.url;
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'CompanyService.uploadCompanyImage($prefix)',
      );
      rethrow;
    }
  }

  Future<String> uploadCompanyBanner({
    required File file,
    required String prefix,
    int maxWidth = 1080,
    int maxHeight = 1080,
    int quality = 75,
  }) async {
    try {
      final Uint8List? bytes = await await CompanyImageHelper.compressToBytes(
        file: file,
        minWidth: maxWidth,
        minHeight: maxHeight,
        quality: quality,
      );
      final String fileName =
          '${prefix}_${DateTime.now().millisecondsSinceEpoch}.jpg';

      final ImgbbUploadResult result = await imgbbService.uploadBytes(
        bytes!,
        fileName: fileName,
      );
      return result.displayUrl.isNotEmpty ? result.displayUrl : result.url;
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'CompanyService.uploadCompanyImage($prefix)',
      );
      rethrow;
    }
  }
}
