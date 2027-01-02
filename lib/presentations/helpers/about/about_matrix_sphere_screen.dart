import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'widgets/about_matrix_sphere_appbar.dart';
import 'widgets/about_matrix_sphere_body.dart';

class AboutMatrixSphereScreen extends StatefulWidget {
  final String companyPath;
  final MatrixAppSource appSource;
  final String appVersion;
  final String buildNumber;

  const AboutMatrixSphereScreen({
    super.key,
    this.companyPath = 'company_profile',
    this.appSource = MatrixAppSource.matrixSphere,
    this.appVersion = '1.0.0',
    this.buildNumber = '1',
  });

  @override
  State<AboutMatrixSphereScreen> createState() =>
      _AboutMatrixSphereScreenState();
}

class _AboutMatrixSphereScreenState extends State<AboutMatrixSphereScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;

  AboutCompanyInfo _info = const AboutCompanyInfo();
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _info = AboutCompanyInfo(
      appVersion: widget.appVersion,
      buildNumber: widget.buildNumber,
    );

    _unifiedService.setCurrentRoute('/about');
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'about_matrix_sphere_screen',
            screenClass: 'AboutMatrixSphereScreen',
          )
          .catchError((_) {}),
    );

    unawaited(_loadCompanyInfo());
  }

  Future<void> _loadCompanyInfo() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Hindari request auth-gated saat sesi belum siap jika rules mensyaratkan auth.
      if (FirebaseAuth.instance.currentUser == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        return;
      }

      final raw = await rtdbService.getMap(widget.companyPath);
      if (!mounted) return;

      if (raw != null) {
        final name = (raw['name'] ?? raw['companyName'] ?? raw['displayName'])
            ?.toString()
            .trim();
        final tagline =
            (raw['tagline'] ?? raw['subtitle'] ?? raw['address'])
                ?.toString()
                .trim();
        final description =
            (raw['description'] ?? raw['about'])?.toString().trim();
        final logoUrl = (raw['logoPhotoUrl'] ??
                raw['logoUrl'] ??
                raw['logo_url'] ??
                raw['photoUrl'])
            ?.toString()
            .trim();
        final bannerUrl = (raw['bannerUrl'] ??
                raw['banner_url'] ??
                raw['coverUrl'])
            ?.toString()
            .trim();

        setState(() {
          _info = AboutCompanyInfo(
            name: (name != null && name.isNotEmpty) ? name : _info.name,
            tagline: (tagline != null && tagline.isNotEmpty)
                ? tagline
                : _info.tagline,
            description: (description != null && description.isNotEmpty)
                ? description
                : _info.description,
            logoUrl: (logoUrl != null && logoUrl.isNotEmpty) ? logoUrl : null,
            bannerUrl:
                (bannerUrl != null && bannerUrl.isNotEmpty) ? bannerUrl : null,
            appVersion: widget.appVersion,
            buildNumber: widget.buildNumber,
          );
        });
      }

      setState(() => _isLoading = false);
    } on FirebaseException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.code == 'permission-denied'
            ? 'Akses profil perusahaan dibatasi oleh kebijakan keamanan.'
            : 'Gagal memuat info MatrixSphere: ${e.message ?? e.code}';
      });
    } catch (e, st) {
      unawaited(
        _unifiedService
            .recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.error,
              message: 'Gagal memuat AboutMatrixSphereScreen: $e',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat info MatrixSphere: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AboutMatrixSphereAppBar(
        title: 'Tentang MatrixSphere',
        subtitle: _info.name,
        isBusy: _isLoading,
        onRefresh: () => unawaited(_loadCompanyInfo()),
      ),
      body: AboutMatrixSphereBody(
        info: _info,
        isLoading: _isLoading,
        errorMessage: _errorMessage,
        onRefresh: _loadCompanyInfo,
        onOpenCompanyProfile: () =>
            unawaited(AppNavigation.pushToCompanyProfile<void>(context)),
        onOpenHelpCenter: () =>
            AppNavigation.openHelpCenter(context),
      ),
    );
  }
}
