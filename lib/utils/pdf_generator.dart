import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:qr/qr.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart' show rootBundle;
import 'package:dio/dio.dart';
import 'package:manju_medical/config/api_client.dart';
import 'package:printing/printing.dart';
import 'package:manju_medical/utils/pdf_thermal_generator.dart';
import 'package:manju_medical/utils/pdf_a4_generator.dart';
import 'package:manju_medical/utils/pdf_a5_generator.dart';

Future<Uint8List> generateBillIsolate(Map<String, dynamic> args) async {
  return PdfGenerator.generateBill(
    items: args['items'],
    subtotal: args['subtotal'],
    discount: args['discount'],
    tax: args['tax'],
    grandTotal: args['grandTotal'],
    invoiceNumber: args['invoiceNumber'],
    customerName: args['customerName'],
    format: args['format'],
    customerPhone: args['customerPhone'],
    customerLocation: args['customerLocation'],
    paymentMethod: args['paymentMethod'],
    doctorName: args['doctorName'],
    shopSettings: args['shopSettings'],
    logoBytes: args['logoBytes'],
    qrBytes: args['qrBytes'],
    billingDate: args['billingDate'] != null ? DateTime.tryParse(args['billingDate'].toString()) : null,
  );
}

class PdfGenerator {
  static pw.Font? _cachedFont;
  static pw.Font? _cachedFontBold;
  static Uint8List? _cachedDefaultLogo;
  static Uint8List? _cachedLogoBytes;
  static String? _cachedLogoUrl;

  static Uint8List? _cachedQrBytes;
  static String? _cachedQrUrl;

  static String? getCachedLogoUrl() => _cachedLogoUrl;
  static String? getCachedQrUrl() => _cachedQrUrl;
  static Uint8List? getCachedLogoBytes() => _cachedLogoBytes ?? _cachedDefaultLogo;
  static Uint8List? getCachedQrBytes() => _cachedQrBytes;

  /// Ensures logo bytes are resolved and returned, fetching from shopSettings or falling back to default asset.
  static Future<Uint8List?> resolveLogoBytes(Map<String, dynamic>? shopSettings) async {
    if (_cachedLogoBytes != null) return _cachedLogoBytes;
    if (shopSettings?['logo_url'] != null && shopSettings!['logo_url'].toString().trim().isNotEmpty) {
      final url = shopSettings['logo_url'].toString().trim();
      final bytes = await _fetchImageBytes(url);
      if (bytes != null) {
        _cachedLogoBytes = bytes;
        _cachedLogoUrl = url;
        return bytes;
      }
    }
    if (_cachedDefaultLogo == null) {
      try {
        final ByteData data = await rootBundle.load('assets/iconn.png');
        _cachedDefaultLogo = data.buffer.asUint8List();
      } catch (_) {}
    }
    return _cachedDefaultLogo;
  }

  /// Ensures QR code image bytes are resolved and returned from shopSettings.
  static Future<Uint8List?> resolveQrBytes(Map<String, dynamic>? shopSettings) async {
    if (_cachedQrBytes != null) return _cachedQrBytes;
    if (shopSettings?['qr_url'] != null && shopSettings!['qr_url'].toString().trim().isNotEmpty) {
      final url = shopSettings['qr_url'].toString().trim();
      final bytes = await _fetchImageBytes(url);
      if (bytes != null) {
        _cachedQrBytes = bytes;
        _cachedQrUrl = url;
        return bytes;
      }
    }
    return null;
  }

  /// Clear in-memory cached image bytes and URLs so fresh images are re-fetched.
  static void clearImageCache() {
    _cachedLogoBytes = null;
    _cachedLogoUrl = null;
    _cachedQrBytes = null;
    _cachedQrUrl = null;
  }

  /// Safely downloads image bytes from a URL with URI encoding, byte conversion,
  /// and cache-busting to bypass stale browser HTTP caches.
  static Future<Uint8List?> _fetchImageBytes(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    try {
      final encodedUrl = Uri.encodeFull(trimmed);
      final cacheBusterUrl = encodedUrl.contains('?')
          ? '$encodedUrl&_t=${DateTime.now().millisecondsSinceEpoch}'
          : '$encodedUrl?_t=${DateTime.now().millisecondsSinceEpoch}';

      final res = await ApiClient().dio.get(
        cacheBusterUrl,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Cache-Control': 'no-cache'},
        ),
      );

      if (res.statusCode == 200 && res.data != null) {
        return Uint8List.fromList(List<int>.from(res.data));
      }
    } catch (e) {
      debugPrint('PdfGenerator: Failed to fetch image bytes from $rawUrl: $e');
    }
    return null;
  }
  
  static Future<void> preloadLogo(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed == _cachedLogoUrl) return;
    final bytes = await _fetchImageBytes(trimmed);
    if (bytes != null) {
      _cachedLogoBytes = bytes;
      _cachedLogoUrl = trimmed;
    }
  }

  static Future<void> preloadFonts() async {
    _cachedFont ??= await PdfGoogleFonts.robotoRegular();
    _cachedFontBold ??= await PdfGoogleFonts.robotoBold();
  }
  
  static Future<void> preloadQr(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed == _cachedQrUrl) return;
    final bytes = await _fetchImageBytes(trimmed);
    if (bytes != null) {
      _cachedQrBytes = bytes;
      _cachedQrUrl = trimmed;
    }
  }

  static Future<Uint8List> generateBill({
    required List<Map<String, dynamic>> items,
    required double subtotal,
    required double discount,
    required double tax,
    required double grandTotal,
    required String invoiceNumber,
    required String customerName,
    required String format,
    String? customerPhone,
    String? customerLocation,
    String? paymentMethod,
    String? doctorName,
    String? gstNumber,
    Map<String, dynamic>? shopSettings,
    Uint8List? logoBytes,
    Uint8List? qrBytes,
    DateTime? billingDate,
  }) async {
    _cachedFont ??= await PdfGoogleFonts.robotoRegular();
    _cachedFontBold ??= await PdfGoogleFonts.robotoBold();

    final theme = pw.ThemeData.withFont(base: _cachedFont, bold: _cachedFontBold);

    pw.ImageProvider? logoImage;
    pw.ImageProvider? qrImage;

    if (logoBytes != null) {
      logoImage = pw.MemoryImage(logoBytes);
    } else if (shopSettings?['logo_url'] != null &&
        shopSettings!['logo_url'].toString().trim().isNotEmpty) {
      String url = shopSettings['logo_url'].toString().trim();
      if (_cachedLogoUrl == url && _cachedLogoBytes != null) {
        logoImage = pw.MemoryImage(_cachedLogoBytes!);
      } else {
        final bytes = await _fetchImageBytes(url);
        if (bytes != null) {
          _cachedLogoBytes = bytes;
          _cachedLogoUrl = url;
          logoImage = pw.MemoryImage(bytes);
        }
      }
    }

    // Final fallback for logo
    if (logoImage == null) {
      try {
        if (_cachedDefaultLogo == null) {
          final ByteData data = await rootBundle.load('assets/iconn.png');
          _cachedDefaultLogo = data.buffer.asUint8List();
        }
        logoImage = pw.MemoryImage(_cachedDefaultLogo!);
      } catch (e) {
        // ignore
      }
    }

    if (qrBytes != null) {
      qrImage = pw.MemoryImage(qrBytes);
    } else if (shopSettings?['upi_id'] != null &&
        shopSettings!['upi_id'].toString().trim().isNotEmpty) {
      final upiId = shopSettings['upi_id'].toString().trim();
      final shop = (shopSettings['shop_name'] ?? 'SirfBill Pharmacy')
          .toString()
          .trim();
      final double amount = grandTotal > 0 ? grandTotal : 0.0;
      final upiUri = amount > 0
          ? 'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(shop)}&am=${amount.toStringAsFixed(2)}&cu=INR'
          : 'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(shop)}&cu=INR';
      try {
        final qrCode = QrCode.fromData(
          data: upiUri,
          errorCorrectLevel: QrErrorCorrectLevel.M,
        );
        final qrMatrix = QrImage(qrCode);
        const int pxSize = 240;
        const int quietZone = 2;
        final int moduleCount = qrMatrix.moduleCount;
        final double cellSize = pxSize / (moduleCount + quietZone * 2);

        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder);
        final whitePaint = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
        final blackPaint = ui.Paint()..color = const ui.Color(0xFF000000);
        canvas.drawRect(
          ui.Rect.fromLTWH(0, 0, pxSize.toDouble(), pxSize.toDouble()),
          whitePaint,
        );
        for (int r = 0; r < moduleCount; r++) {
          for (int c = 0; c < moduleCount; c++) {
            if (qrMatrix.isDark(r, c)) {
              canvas.drawRect(
                ui.Rect.fromLTWH(
                  (c + quietZone) * cellSize,
                  (r + quietZone) * cellSize,
                  cellSize,
                  cellSize,
                ),
                blackPaint,
              );
            }
          }
        }
        final picture = recorder.endRecording();
        final img = await picture.toImage(pxSize, pxSize);
        final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
        if (byteData != null) {
          qrImage = pw.MemoryImage(byteData.buffer.asUint8List());
        }
      } catch (e) {
        // Fallback to qr_url below if dynamic QR generation fails
      }
    }

    if (qrImage == null &&
        shopSettings?['qr_url'] != null &&
        shopSettings!['qr_url'].toString().trim().isNotEmpty) {
      String url = shopSettings['qr_url'].toString().trim();
      if (_cachedQrUrl == url && _cachedQrBytes != null) {
        qrImage = pw.MemoryImage(_cachedQrBytes!);
      } else {
        final bytes = await _fetchImageBytes(url);
        if (bytes != null) {
          _cachedQrBytes = bytes;
          _cachedQrUrl = url;
          qrImage = pw.MemoryImage(bytes);
        }
      }
    }

    final String shopName = shopSettings?['shop_name'] ?? 'SirfBill Pharmacy';
    final String tagline =
        shopSettings?['tagline'] ?? 'Your Trusted Health Partner';
    final String address =
        shopSettings?['address'] ?? '123 Health Avenue, Medical District';
    final String phone = shopSettings?['phone'] ?? '+91 98765 43210';
    final String landline = shopSettings?['landline'] ?? '';
    final String email = shopSettings?['email'] ?? 'contact@sirfbill.com';
    final String shopGstNo = shopSettings?['gst_number'] ?? 'Not Available';
    final String drugLicence = shopSettings?['drug_licence'] ?? '';
    final String customerGstNo = gstNumber?.isNotEmpty == true
        ? gstNumber!
        : '';

    final String bankName = (shopSettings?['bank_name']?.toString().trim().isNotEmpty == true)
        ? shopSettings!['bank_name'].toString().trim()
        : 'NA';
    final String branchName = (shopSettings?['branch_name']?.toString().trim().isNotEmpty == true)
        ? shopSettings!['branch_name'].toString().trim()
        : 'NA';
    final String acHolder = (shopSettings?['ac_holder_name']?.toString().trim().isNotEmpty == true)
        ? shopSettings!['ac_holder_name'].toString().trim()
        : 'NA';
    final String acNumber = (shopSettings?['ac_number']?.toString().trim().isNotEmpty == true)
        ? shopSettings!['ac_number'].toString().trim()
        : 'NA';
    final String ifsc = (shopSettings?['ifsc_code']?.toString().trim().isNotEmpty == true)
        ? shopSettings!['ifsc_code'].toString().trim()
        : 'NA';

    final String term1 =
        shopSettings?['terms_1'] ??
        '1. Medicines once sold will not be taken back.';
    final String term2 =
        shopSettings?['terms_2'] ?? '2. Store in cool and dry place.';
    final String term3 = shopSettings?['terms_3'] ?? '';

    final primaryGreen = PdfColor.fromHex('#166534');
    final secondaryGreen = PdfColor.fromHex('#4ade80'); // For A5

    // Calculate rounded total
    double roundedTotal = grandTotal.roundToDouble();
    double roundOff = roundedTotal - grandTotal;

    if (format == 'Thermal') {
      return PdfThermalGenerator.generateThermalBill(
        items: items,
        subtotal: subtotal,
        discount: discount,
        tax: tax,
        grandTotal: grandTotal,
        roundedTotal: roundedTotal,
        invoiceNumber: invoiceNumber,
        customerName: customerName,
        customerPhone: customerPhone,
        customerGstNo: customerGstNo,
        shopName: shopName,
        address: address,
        phone: phone,
        shopGstNo: shopGstNo,
        drugLicence: drugLicence,
        logoImage: logoImage,
        qrImage: qrImage,
        billingDate: billingDate,
        theme: theme,
      );
    } else if (format == 'A5') {
      return PdfA5Generator.generateA5Bill(
        items: items,
        subtotal: subtotal,
        discount: discount,
        tax: tax,
        grandTotal: grandTotal,
        roundedTotal: roundedTotal,
        roundOff: roundOff,
        invoiceNumber: invoiceNumber,
        customerName: customerName,
        customerPhone: customerPhone,
        customerLocation: customerLocation,
        paymentMethod: paymentMethod,
        doctorName: doctorName,
        customerGstNo: customerGstNo,
        shopName: shopName,
        tagline: tagline,
        address: address,
        phone: phone,
        email: email,
        shopGstNo: shopGstNo,
        drugLicence: drugLicence,
        bankName: bankName,
        branchName: branchName,
        acHolder: acHolder,
        acNumber: acNumber,
        ifsc: ifsc,
        term1: term1,
        term2: term2,
        term3: term3,
        logoImage: logoImage,
        qrImage: qrImage,
        billingDate: billingDate,
        primaryGreen: primaryGreen,
        secondaryGreen: secondaryGreen,
        theme: theme,
      );
    } else {
      return PdfA4Generator.generateA4Bill(
        items: items,
        subtotal: subtotal,
        discount: discount,
        tax: tax,
        grandTotal: grandTotal,
        roundedTotal: roundedTotal,
        roundOff: roundOff,
        invoiceNumber: invoiceNumber,
        customerName: customerName,
        customerPhone: customerPhone,
        customerLocation: customerLocation,
        paymentMethod: paymentMethod,
        doctorName: doctorName,
        customerGstNo: customerGstNo,
        shopName: shopName,
        tagline: tagline,
        address: address,
        phone: phone,
        landline: landline,
        email: email,
        shopGstNo: shopGstNo,
        drugLicence: drugLicence,
        bankName: bankName,
        branchName: branchName,
        acHolder: acHolder,
        acNumber: acNumber,
        ifsc: ifsc,
        term1: term1,
        term2: term2,
        term3: term3,
        logoImage: logoImage,
        qrImage: qrImage,
        billingDate: billingDate,
        primaryGreen: primaryGreen,
        theme: theme,
      );
    }
  }
}
