import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix_sphere/logic/company_profile_logic.dart';
import 'package:matrix_sphere/services/company_location_service.dart';
import 'package:matrix_sphere/utils/company_image_helper.dart';
import 'package:shared_services/shared_services.dart';
import 'widgets/edit_company_appbar.dart';
import 'widgets/edit_company_body.dart';
import 'form/company_profile_form_controller.dart';

class EditCompanyScreen extends StatefulWidget {
  const EditCompanyScreen({super.key});

  @override
  State<EditCompanyScreen> createState() => _EditCompanyScreenState();
}

class _EditCompanyScreenState extends State<EditCompanyScreen> {
  late final CompanyProfileLogic _logic;
  late final Future<bool> _adminFuture;
  late final CompanyProfileFormController _form;
  final ImagePicker _picker = ImagePicker();

  bool _isSaving = false;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _logic = CompanyProfileLogic();
    _adminFuture = _logic.isAdmin();
    _form = CompanyProfileFormController();
    _logic.logScreenOpen('edit_company_profile');
  }

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _fillCurrentLocation() async {
    if (_isLocating || _isSaving) return;

    setState(() => _isLocating = true);
    try {
      final bool needAddress = _form.addressController.text.trim().isEmpty;
      final CurrentLocationResult result = await _logic.getCurrentLocation(
        includeAddress: needAddress,
      );

      if (!mounted) return;
      setState(() {
        _form.latitudeController.text = result.latitude;
        _form.longitudeController.text = result.longitude;
        if (needAddress &&
            result.address != null &&
            result.address!.isNotEmpty) {
          _form.addressController.text = result.address!;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Koordinat GPS saat ini berhasil diambil.'),
        ),
      );
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'EditCompanyScreen._fillCurrentLocation',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengambil lokasi: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
  }

  Future<void> _pickAndUploadImage({required bool isBanner}) async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _isSaving = true);
    try {
      final String url = await _logic.uploadImage(
        file: File(picked.path),
        prefix: isBanner ? 'company_banner' : 'company_logo',
        maxWidth: isBanner
            ? CompanyImageHelper.bannerMaxWidth
            : CompanyImageHelper.logoMaxWidth,
        maxHeight: isBanner
            ? CompanyImageHelper.bannerMaxHeight
            : CompanyImageHelper.logoMaxHeight,
        quality: isBanner
            ? CompanyImageHelper.bannerQuality
            : CompanyImageHelper.logoQuality,
      );

      if (!mounted) return;
      setState(() {
        if (isBanner) {
          _form.bannerUrlController.text = url;
        } else {
          _form.logoUrlController.text = url;
        }
      });
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'EditCompanyScreen._pickAndUploadImage',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal upload gambar: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _onSave() async {
    if (!_form.formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);
    try {
      await _logic.saveProfile(_form.toPayload());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil perusahaan berhasil disimpan.')),
      );
      Navigator.of(context).pop(true);
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'EditCompanyScreen._onSave',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan profil: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _adminFuture,
      builder: (context, adminSnapshot) {
        if (adminSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final bool isAdmin = adminSnapshot.data ?? false;
        if (!isAdmin) {
          return Scaffold(
            appBar: AppBar(title: const Text('Edit Profil Perusahaan')),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Akses ditolak. Halaman ini hanya tersedia untuk Admin.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        return Scaffold(
          appBar: EditCompanyAppBar(
            isSaving: _isSaving,
            onSave: _onSave,
          ),
          body: EditCompanyBody(
            companyStream: _logic.companyStream,
            form: _form,
            isSaving: _isSaving,
            isLocating: _isLocating,
            onPickBanner: () => _pickAndUploadImage(isBanner: true),
            onPickLogo: () => _pickAndUploadImage(isBanner: false),
            onFillCurrentLocation: _fillCurrentLocation,
            onPhotoTypeChanged: (val) {
              if (val != null) {
                setState(() => _form.photoType = val);
              }
            },
          ),
        );
      },
    );
  }
}