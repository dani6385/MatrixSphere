// lib/peresentation/screens/home/Matrix_body.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_router.dart';
import 'package:shared_services/shared_services.dart';

class MatrixBody extends StatefulWidget {
  const MatrixBody({super.key});

  @override
  State<MatrixBody> createState() => _MatrixBodyState();
}

class _MatrixBodyState extends State<MatrixBody> {
  String? _lastReportedErrorKey;

  void _reportMatrixErrorOnce(Object error, StackTrace? stackTrace) {
    final String errorKey =
        '${error.toString()}|${stackTrace?.toString() ?? ''}';
    if (_lastReportedErrorKey == errorKey) return;
    _lastReportedErrorKey = errorKey;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final rejectMsg = consumeMatrixRejectMessage();
      if (rejectMsg != null && rejectMsg.isNotEmpty) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(rejectMsg),
              backgroundColor: Colors.red.shade700,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
      unawaited(
        AppTelemetryService.instance.recordCrash(
          app: MatrixAppSource.matrixSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'MatrixBody.watchMatrixs_error',
          fatal: false,
          extra: {'path': 'matrixs'},
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: rtdbService.watchList<Map<String, dynamic>>(
        'matrixs',
        fromMap: (json, key) => <String, dynamic>{...json, 'id': key},
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final Object errorObj = snapshot.error!;
          final StackTrace? stackObj = snapshot.stackTrace;
          _reportMatrixErrorOnce(errorObj, snapshot.stackTrace);

          unawaited(
            AppTelemetryService.instance.recordCrash(
              app: MatrixAppSource.matrixSphere,
              error: errorObj,
              stackTrace: stackObj,
              reason: 'MatrixBody.watchMatrixs_permission_denied',
              fatal: false,
              extra: {'path': 'matrixs'},
            ),
          );
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Gagal memuat data toko: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        // Reset penanda error ketika data normal kembali masuk
        if (snapshot.hasData) {
          _lastReportedErrorKey = null;
        }
        final matrixs = (snapshot.data ?? const <Map<String, dynamic>>[])
            .where((matrix) => matrix['isActive'] != false)
            .toList();

        if (matrixs.isEmpty) {
          return const Center(child: Text('Belum ada toko aktif tersedia.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: matrixs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final matrix = matrixs[index];
            final matrixName =
                matrix['matrixName']?.toString().trim().isNotEmpty == true
                ? matrix['matrixName'].toString().trim()
                : 'Toko Tanpa Nama';
            final address = matrix['address']?.toString().trim() ?? '-';
            final bannerUrl = matrix['bannerUrl']?.toString().trim() ?? '';
            final photoUrl = matrix['photoUrl']?.toString().trim() ?? '';

            return Card(
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bannerUrl.isNotEmpty)
                    Image.network(
                      bannerUrl,
                      height: 130,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundImage: photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl.isEmpty
                          ? const Icon(Icons.storefront_outlined)
                          : null,
                    ),
                    title: Text(
                      matrixName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(address),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      // Arahkan ke halaman detail toko memakai matrix['id'] / matrix['matrixId']
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
