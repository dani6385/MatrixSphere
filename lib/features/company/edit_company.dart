import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';

import 'logic/company_profile_logic.dart';
import 'services/company_location_service.dart';
import 'services/company_service.dart';
import 'ui/form/company_profile_form_controller.dart';
import 'ui/widgets/company_info_form_card.dart';
import 'ui/widgets/company_media_form_card.dart';
import 'ui/widgets/work_hours_form_card.dart';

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
        maxWidth: isBanner ? 1280 : 512,
        maxHeight: isBanner ? 720 : 512,
        quality: isBanner ? 75 : 80,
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
          appBar: AppBar(
            title: const Text('Edit Profil Perusahaan'),
            actions: [
              TextButton(
                onPressed: _isSaving ? null : _onSave,
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Simpan'),
              ),
            ],
          ),
          body: StreamBuilder<CompanyProfileBundle>(
            stream: _logic.companyStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !_form.isPopulated) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasData) {
                _form.populateFromBundle(
                  snapshot.data!.company,
                  snapshot.data!.attendanceRule,
                );
              }

              return Form(
                key: _form.formKey,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
                  children: [
                    CompanyMediaFormCard(
                      bannerUrl: _form.bannerUrlController.text.trim(),
                      logoUrl: _form.logoUrlController.text.trim(),
                      profilePhotoUrl: _form.photoUrlController.text.trim(),
                      isBusy: _isSaving,
                      onPickBanner: () => _pickAndUploadImage(isBanner: true),
                      onPickLogo: () => _pickAndUploadImage(isBanner: false),
                    ),
                    const SizedBox(height: 24),
                    CompanyInfoFormCard(form: _form),
                    const SizedBox(height: 24),
                    WorkHoursFormCard(
                      form: _form,
                      isLocating: _isLocating,
                      isSaving: _isSaving,
                      onFillCurrentLocation: _fillCurrentLocation,
                      onPhotoTypeChanged: (val) {
                        if (val != null) {
                          setState(() => _form.photoType = val);
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}