import 'package:flutter/material.dart';
import 'package:qr_code_scanner/qr_code_scanner.dart';
import '../../core/services/absensi_service.dart';

class ScanAbsensiPage extends StatefulWidget {
  final String rapatId;
  final String userId;
  final String namaUser;

  const ScanAbsensiPage({
    super.key,
    required this.rapatId,
    required this.userId,
    required this.namaUser,
  });

  @override
  State<ScanAbsensiPage> createState() => _ScanAbsensiPageState();
}

class _ScanAbsensiPageState extends State<ScanAbsensiPage> {
  final GlobalKey qrKey = GlobalKey(debugLabel: 'QR');
  QRViewController? controller;
  bool _isProcessing = false;

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR Absensi')),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: QRView(
              key: qrKey,
              onQRViewCreated: _onQRViewCreated,
              overlay: QrScannerOverlayShape(
                borderColor: Colors.blue,
                borderRadius: 10,
                borderLength: 30,
                borderWidth: 10,
                cutOutSize: MediaQuery.of(context).size.width * 0.8,
              ),
            ),
          ),
          if (_isProcessing)
            const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            )
          else
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Arahkan kamera ke QR Code absensi',
                style: TextStyle(fontSize: 16),
              ),
            ),
        ],
      ),
    );
  }

  void _onQRViewCreated(QRViewController controller) {
    this.controller = controller;
    controller.scannedDataStream.listen((scanData) async {
      if (scanData.code == null || _isProcessing) return;

      if (mounted) {
        setState(() => _isProcessing = true);
      }

      try {
        final absensiService = AbsensiService();
        final result = await absensiService.prosesAbsensi(
          rapatId: widget.rapatId,
          userId: widget.userId,
          namaUser: widget.namaUser,
          qrData: scanData.code!,
        );

        if (mounted) {
          controller.pauseCamera();
          Navigator.pop(context, result);
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${e.toString()}')),
          );
        }
      }
    });
  }
}
