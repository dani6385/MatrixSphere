import 'package:flutter/material.dart';

import '../presentations/features/company/form/company_profile_form_controller.dart';

class WorkHoursFormCard extends StatelessWidget {
  final CompanyProfileFormController form;
  final bool isLocating;
  final bool isSaving;
  final VoidCallback onFillCurrentLocation;
  final ValueChanged<String?> onPhotoTypeChanged;

  const WorkHoursFormCard({
    super.key,
    required this.form,
    required this.isLocating,
    required this.isSaving,
    required this.onFillCurrentLocation,
    required this.onPhotoTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Jam Kerja, Lokasi & Aturan Absensi',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: form.workStartController,
                decoration: const InputDecoration(
                  labelText: 'Jam Mulai (HH:mm)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: form.workEndController,
                decoration: const InputDecoration(
                  labelText: 'Jam Selesai (HH:mm)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: form.graceMinutesController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Toleransi Terlambat (menit)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: form.latitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Latitude',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: form.longitudeController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Longitude',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: (isLocating || isSaving) ? null : onFillCurrentLocation,
            icon: isLocating
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_outlined, size: 18),
            label: Text(
              isLocating
                  ? 'Mengambil Koordinat...'
                  : 'Gunakan Lokasi GPS Saat Ini',
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: form.radiusController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Radius Absensi (meter)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: form.photoType,
          decoration: const InputDecoration(
            labelText: 'Jenis Kamera / Foto',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(
              value: 'front_selfie',
              child: Text('Kamera Depan (Selfie)'),
            ),
            DropdownMenuItem(
              value: 'rear_site',
              child: Text('Kamera Belakang (Bukti Lokasi/Kerja)'),
            ),
            DropdownMenuItem(
              value: 'both',
              child: Text('Kamera Depan & Belakang'),
            ),
          ],
          onChanged: onPhotoTypeChanged,
        ),
      ],
    );
  }
}