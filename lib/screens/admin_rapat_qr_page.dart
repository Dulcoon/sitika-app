import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../models/rapat_model.dart';
import 'package:intl/intl.dart';

class AdminRapatQrPage extends StatelessWidget {
  final Rapat rapat;

  const AdminRapatQrPage({super.key, required this.rapat});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('QR Code Absensi - ${rapat.judul}')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (rapat.qrCodeData != null) ...[
              QrImageView(
                data: rapat.qrCodeData!,
                version: QrVersions.auto,
                size: 200,
              ),
              const SizedBox(height: 20),
              Text(
                'Kode: ${rapat.qrCodeData}',
                style: const TextStyle(fontSize: 12),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Text(
                'QR Code akan aktif pada:\n${DateFormat('dd MMM yyyy HH:mm').format(rapat.qrCodeActiveTime!)}',
                textAlign: TextAlign.center,
              ),
            ] else
              const Text('QR Code belum tersedia'),
          ],
        ),
      ),
    );
  }
}
