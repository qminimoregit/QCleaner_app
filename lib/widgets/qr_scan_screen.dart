import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QRScanScreen extends StatefulWidget {
  final dynamic expectedProjectId; // Accept int or String
  final VoidCallback onVerified;

  QRScanScreen({required this.expectedProjectId, required this.onVerified});

  @override
  State<QRScanScreen> createState() => _QRScanScreenState();
}

class _QRScanScreenState extends State<QRScanScreen> {
  bool isScanned = false;
  final MobileScannerController _scannerController = MobileScannerController();

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Scan Project QR Code")),
      body: MobileScanner(
        controller: _scannerController,
        onDetect: (BarcodeCapture capture) {
          if (isScanned) return;

          final barcode = capture.barcodes.first;
          final raw = barcode.rawValue;

          if (raw == null) return;

          try {
            final data = jsonDecode(raw);
            final scannedId = data['id'].toString().trim();
            final expectedId = widget.expectedProjectId.toString().trim();

            if (scannedId == expectedId) {
              isScanned = true;
              widget.onVerified();
              Get.back();
            } else {
              _showError("Invalid QR", "This QR code doesn't match your assigned project.");
            }
          } catch (e) {
            _showError("Scan Error", "Invalid QR code format.");
          }
        },
      ),
    );
  }

  void _showError(String title, String message) {
    isScanned = true;
    Get.snackbar(title, message,
        backgroundColor: Colors.red, colorText: Colors.white);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => isScanned = false);
    });
  }
}
