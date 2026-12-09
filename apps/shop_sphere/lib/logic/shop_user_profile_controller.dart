import 'package:flutter/foundation.dart';
import 'package:matrix_sphere/core/profile_exceptions.dart';
import 'package:shop_sphere/data/shop_user_profile_repository.dart';
import 'package:shop_sphere/models/shop_user_profile_model.dart';

class ShopUserProfileController extends ChangeNotifier {
  final ShopUserProfileRepository _repository;

  ShopUserProfileController({ShopUserProfileRepository? repository})
      : _repository = repository ?? ShopUserProfileRepository();

  ShopUserProfileData? _profile;
  bool _isLoading = true;
  String? _errorMessage;

  ShopUserProfileData? get profile => _profile;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadProfile(String uid, {bool showLoading = false}) async {
    if (uid.trim().isEmpty) {
      _profile = null;
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
      return;
    }

    if (showLoading) {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final data = await _repository.getProfile(uid.trim());
      if (data == null) {
        _profile = null;
        _isLoading = false;
        _errorMessage =
            'Data profil untuk UID "${uid.trim()}" tidak ditemukan di node users/.';
        notifyListeners();
        return;
      }

      _profile = data;
      _isLoading = false;
      _errorMessage = null;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _errorMessage = ProfileErrorMapper.fromError(e, uid: uid.trim());
      notifyListeners();
    }
  }
}