import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:qr/qr.dart';
import '../../models/settings_models.dart';

import 'package:file_picker/file_picker.dart';
import 'package:printing/printing.dart';
import '../../services/shop_settings_service.dart';
import '../../utils/pdf_generator.dart';
import '../../config/api_constants.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/counter_providers.dart';

class BillCustomizationScreen extends ConsumerStatefulWidget {
  const BillCustomizationScreen({super.key});

  @override
  ConsumerState<BillCustomizationScreen> createState() =>
      _BillCustomizationScreenState();
}

class _BillCustomizationScreenState
    extends ConsumerState<BillCustomizationScreen> {
  bool _isSaving = false;
  bool _isGenerating = false;

  final TextEditingController _shopNameCtrl = TextEditingController();
  final TextEditingController _taglineCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _landlineCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _gstCtrl = TextEditingController();
  final TextEditingController _drugLicenceCtrl = TextEditingController();

  final TextEditingController _bankNameCtrl = TextEditingController();
  final TextEditingController _branchNameCtrl = TextEditingController();
  final TextEditingController _acHolderCtrl = TextEditingController();
  final TextEditingController _acNumberCtrl = TextEditingController();
  final TextEditingController _ifscCtrl = TextEditingController();
  final TextEditingController _upiIdCtrl = TextEditingController();

  final TextEditingController _terms1Ctrl = TextEditingController();
  final TextEditingController _terms2Ctrl = TextEditingController();
  final TextEditingController _terms3Ctrl = TextEditingController();

  String? _logoUrl;
  String? _qrUrl;

  String _previewFormat = 'A4';
  Uint8List? _previewBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final settings = await ref.read(settingsProvider.future);
        _populateFields(settings);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error loading settings: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  void _populateFields(Map<String, dynamic> settings) {
    if (!mounted) return;
    setState(() {
      _shopNameCtrl.text = settings['shop_name'] ?? '';
      _taglineCtrl.text = settings['tagline'] ?? '';
      _addressCtrl.text = settings['address'] ?? '';
      _phoneCtrl.text = settings['phone'] ?? '';
      _landlineCtrl.text = settings['landline'] ?? '';
      _emailCtrl.text = settings['email'] ?? '';
      _gstCtrl.text = settings['gst_number'] ?? '';
      _drugLicenceCtrl.text = settings['drug_licence'] ?? '';

      _bankNameCtrl.text = settings['bank_name'] ?? '';
      _branchNameCtrl.text = settings['branch_name'] ?? '';
      _acHolderCtrl.text = settings['ac_holder_name'] ?? '';
      _acNumberCtrl.text = settings['ac_number'] ?? '';
      _ifscCtrl.text = settings['ifsc_code'] ?? '';
      _upiIdCtrl.text = settings['upi_id'] ?? '';

      _terms1Ctrl.text = settings['terms_1'] ?? '';
      _terms2Ctrl.text = settings['terms_2'] ?? '';
      _terms3Ctrl.text = settings['terms_3'] ?? '';

      _logoUrl = settings['logo_url'];
      _qrUrl = settings['qr_url'];
    });
  }

  Future<void> _saveSettings() async {
    final gst = _gstCtrl.text.trim();
    if (gst.isNotEmpty && !RegExp(r'^[A-Za-z0-9]{15}$').hasMatch(gst)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'GST Number must be exactly 15 alphanumeric characters',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final phone = _phoneCtrl.text.trim();
    if (phone.isNotEmpty && !RegExp(r'^\d{10}$').hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Phone Number must be exactly 10 digits'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final data = {
        'shop_name': _shopNameCtrl.text,
        'tagline': _taglineCtrl.text,
        'address': _addressCtrl.text,
        'phone': _phoneCtrl.text,
        'landline': _landlineCtrl.text,
        'email': _emailCtrl.text,
        'gst_number': _gstCtrl.text,
        'drug_licence': _drugLicenceCtrl.text,
        'bank_name': _bankNameCtrl.text,
        'branch_name': _branchNameCtrl.text,
        'ac_holder_name': _acHolderCtrl.text,
        'ac_number': _acNumberCtrl.text,
        'ifsc_code': _ifscCtrl.text,
        'upi_id': _upiIdCtrl.text.trim(),
        'terms_1': _terms1Ctrl.text,
        'terms_2': _terms2Ctrl.text,
        'terms_3': _terms3Ctrl.text,
        'logo_url': _logoUrl,
        'qr_url': _qrUrl,
      };

      await ref.read(settingsProvider.notifier).updateSettings(data);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickImage(bool isLogo) async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      final pickedFile = result.files.single;
      Uint8List? bytes = pickedFile.bytes;
      if (bytes == null && pickedFile.path != null && !kIsWeb) {
        try {
          bytes = await File(pickedFile.path!).readAsBytes();
        } catch (e) {
          debugPrint('Error reading file bytes on desktop: $e');
        }
      }

      if (bytes != null) {
        try {
          final filename = pickedFile.name;
          String url;
          if (isLogo) {
            url = await ShopSettingsService.uploadLogo(bytes, filename);
            setState(() {
              _logoUrl = url;
            });
            PdfGenerator.clearImageCache();
          } else {
            url = await ShopSettingsService.uploadQr(bytes, filename);
            setState(() {
              _qrUrl = url;
            });
            PdfGenerator.clearImageCache();
          }
        } catch (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Error uploading image: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    }
  }

  Future<void> _generatePreviewPdf() async {
    setState(() {
      _isGenerating = true;
    });

    // Show loading dialog with spinning animation
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Text('Generating Preview...'),
          ],
        ),
      ),
    );

    try {
      final settings = ShopSettings(
        shopName: _shopNameCtrl.text,
        tagline: _taglineCtrl.text,
        address: _addressCtrl.text,
        phone: _phoneCtrl.text,
        landline: _landlineCtrl.text,
        email: _emailCtrl.text,
        gstNumber: _gstCtrl.text,
        drugLicence: _drugLicenceCtrl.text,
        bankName: _bankNameCtrl.text,
        branchName: _branchNameCtrl.text,
        acHolderName: _acHolderCtrl.text,
        acNumber: _acNumberCtrl.text,
        ifscCode: _ifscCtrl.text,
        terms1: _terms1Ctrl.text,
        terms2: _terms2Ctrl.text,
        terms3: _terms3Ctrl.text,
      );

      final dummyItems = [
        BillItem(
          id: '1',
          name: 'Paracetamol 500mg',
          batch: 'B123',
          expiry: '12/25',
          hsn: '3004',
          qty: 2,
          mrp: 25.0,
          price: 25.0,
          cgst: 6,
          sgst: 6,
          total: 50.0,
        ),
        BillItem(
          id: '2',
          name: 'Amoxicillin 250mg',
          batch: 'B456',
          expiry: '10/24',
          hsn: '3004',
          qty: 1,
          mrp: 120.0,
          price: 120.0,
          cgst: 6,
          sgst: 6,
          total: 120.0,
        ),
        BillItem(
          id: '3',
          name: 'Cough Syrup 100ml',
          batch: 'C789',
          expiry: '05/26',
          hsn: '3004',
          qty: 1,
          mrp: 85.0,
          price: 85.0,
          cgst: 6,
          sgst: 6,
          total: 85.0,
        ),
      ].map((e) => e.toMap()).toList();

      final shopSettingsMap = settings.toMap();
      shopSettingsMap['logo_url'] = _logoUrl;
      shopSettingsMap['qr_url'] = _qrUrl;
      shopSettingsMap['upi_id'] = _upiIdCtrl.text.trim();

      final bytes = await PdfGenerator.generateBill(
        items: dummyItems,
        subtotal: 170.0,
        discount: 0.0,
        tax: 20.4,
        grandTotal: 190.4,
        invoiceNumber: 'PREVIEW-001',
        customerName: 'John Doe',
        customerPhone: '9876543210',
        customerLocation: 'Mumbai',
        doctorName: 'Dr. Smith',
        format: _previewFormat,
        shopSettings: shopSettingsMap,
      );

      if (mounted) {
        setState(() {
          _previewBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating preview: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            maxLines: maxLines,
            maxLength: maxLength,
            keyboardType: keyboardType,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.transparent,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Theme.of(context).dividerColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Theme.of(context).dividerColor),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<Map<String, dynamic>>>(settingsProvider, (previous, next) {
      next.whenData((settings) {
        if (!_isSaving) {
          _populateFields(settings);
        }
      });
    });

    final settingsAsync = ref.watch(settingsProvider);
    if (settingsAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth > 900;

          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 24.0 : 12.0,
              vertical: isDesktop ? 24.0 : 12.0,
            ),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(isDesktop ? 12 : 9),
                              decoration: BoxDecoration(
                                color: const Color(0xFF166534),
                                borderRadius: BorderRadius.circular(isDesktop ? 12 : 10),
                              ),
                              child: Icon(
                                Icons.settings,
                                color: Colors.white,
                                size: isDesktop ? 24 : 20,
                              ),
                            ),
                            SizedBox(width: isDesktop ? 16 : 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Bill Customization',
                                    style: TextStyle(
                                      fontSize: isDesktop ? 22 : 18,
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF1E293B),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Configure your invoice template, shop details and print settings',
                                    style: TextStyle(
                                      fontSize: isDesktop ? 12 : 11,
                                      color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveSettings,
                        icon: _isSaving
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: const Text(
                          'Save',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF22C55E),
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            horizontal: isDesktop ? 16 : 14,
                            vertical: isDesktop ? 12 : 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isDesktop ? 24 : 14),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final cardPadding = EdgeInsets.all(isDesktop ? 24.0 : 14.0);

                      final contentChildren = <Widget>[
                        Card(
                          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: cardPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shop Details',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildTextField('Shop Name', _shopNameCtrl),
                                _buildTextField('Tagline', _taglineCtrl),
                                _buildTextField(
                                  'Address',
                                  _addressCtrl,
                                  maxLines: 2,
                                ),
                                if (isDesktop) ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildTextField(
                                          'Phone',
                                          _phoneCtrl,
                                          maxLength: 10,
                                          keyboardType: TextInputType.phone,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildTextField(
                                          'Landline',
                                          _landlineCtrl,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildTextField('Email', _emailCtrl),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildTextField(
                                          'GST Number',
                                          _gstCtrl,
                                          maxLength: 15,
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        flex: 5,
                                        child: _buildTextField(
                                          'Phone',
                                          _phoneCtrl,
                                          maxLength: 10,
                                          keyboardType: TextInputType.phone,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        flex: 5,
                                        child: _buildTextField(
                                          'Landline',
                                          _landlineCtrl,
                                        ),
                                      ),
                                    ],
                                  ),
                                  _buildTextField('Email', _emailCtrl),
                                  _buildTextField(
                                    'GST Number',
                                    _gstCtrl,
                                    maxLength: 15,
                                  ),
                                ],
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildTextField(
                                        'Drug Licence',
                                        _drugLicenceCtrl,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: cardPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bank Details',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildTextField('Bank Name', _bankNameCtrl),
                                _buildTextField('Branch Name', _branchNameCtrl),
                                _buildTextField('A/C Holder Name', _acHolderCtrl),
                                if (isDesktop) ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _buildTextField(
                                          'Account Number',
                                          _acNumberCtrl,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: _buildTextField(
                                          'IFSC Code',
                                          _ifscCtrl,
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else ...[
                                  _buildTextField(
                                    'Account Number',
                                    _acNumberCtrl,
                                  ),
                                  _buildTextField(
                                    'IFSC Code',
                                    _ifscCtrl,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: cardPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Terms & Conditions (Footer)',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildTextField('Term 1', _terms1Ctrl),
                                _buildTextField('Term 2', _terms2Ctrl),
                                _buildTextField('Term 3', _terms3Ctrl),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: cardPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Media (Logo & UPI QR)',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF1E293B),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _upiIdCtrl,
                                  onChanged: (_) => setState(() {}),
                                  decoration: const InputDecoration(
                                    labelText: 'UPI ID (for Dynamic QR)',
                                    hintText: 'e.g. pharmacy@okaxis',
                                    prefixIcon: Icon(Icons.qr_code_2),
                                    border: OutlineInputBorder(),
                                    isDense: true,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  children: [
                                    Column(
                                      children: [
                                        Text(
                                          'Shop Logo',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : const Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Stack(
                                          children: [
                                            Container(
                                              width: 120,
                                              height: 120,
                                              decoration: BoxDecoration(
                                                border: Border.all(
                                                  color: Colors.grey.shade300,
                                                ),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: _logoUrl != null
                                                  ? ClipRRect(
                                                      borderRadius: BorderRadius.circular(8),
                                                      child: Image.network(
                                                        '${ApiConstants.baseUrl}$_logoUrl',
                                                        fit: BoxFit.contain,
                                                      ),
                                                    )
                                                  : const Icon(
                                                      Icons.image,
                                                      size: 40,
                                                      color: Colors.grey,
                                                    ),
                                            ),
                                            if (_logoUrl != null)
                                              Positioned(
                                                top: -8,
                                                right: -8,
                                                child: IconButton(
                                                  icon: const Icon(Icons.cancel, color: Colors.red),
                                                  onPressed: () {
                                                    setState(() {
                                                      _logoUrl = null;
                                                    });
                                                  },
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        OutlinedButton.icon(
                                          onPressed: () => _pickImage(true),
                                          icon: const Icon(Icons.upload),
                                          label: const Text('Upload'),
                                        ),
                                      ],
                                    ),
                                    Column(
                                      children: [
                                        Text(
                                          'UPI QR Code',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : const Color(0xFF64748B),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Stack(
                                          children: [
                                            Container(
                                              width: 120,
                                              height: 120,
                                              decoration: BoxDecoration(
                                                border: Border.all(
                                                  color: Colors.grey.shade300,
                                                ),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: _upiIdCtrl.text.trim().isNotEmpty
                                                  ? ClipRRect(
                                                      borderRadius: BorderRadius.circular(8),
                                                      child: Container(
                                                        color: Colors.white,
                                                        padding: const EdgeInsets.all(6),
                                                        child: CustomPaint(
                                                          painter: _DynamicQrPainter(
                                                            'upi://pay?pa=${_upiIdCtrl.text.trim()}&pn=${Uri.encodeComponent(_shopNameCtrl.text.trim())}&cu=INR',
                                                          ),
                                                        ),
                                                      ),
                                                    )
                                                  : (_qrUrl != null
                                                      ? ClipRRect(
                                                          borderRadius: BorderRadius.circular(8),
                                                          child: Image.network(
                                                            '${ApiConstants.baseUrl}$_qrUrl',
                                                            fit: BoxFit.contain,
                                                          ),
                                                        )
                                                      : const Icon(
                                                          Icons.qr_code,
                                                          size: 40,
                                                          color: Colors.grey,
                                                        )),
                                            ),
                                            if (_qrUrl != null)
                                              Positioned(
                                                top: -8,
                                                right: -8,
                                                child: IconButton(
                                                  icon: const Icon(Icons.cancel, color: Colors.red),
                                                  onPressed: () {
                                                    setState(() {
                                                      _qrUrl = null;
                                                    });
                                                  },
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        OutlinedButton.icon(
                                          onPressed: () => _pickImage(false),
                                          icon: const Icon(Icons.upload),
                                          label: const Text('Upload'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ];

                      final rightPane = Card(
                        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(isDesktop ? 16.0 : 12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isDesktop) ...[
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 12,
                                  runSpacing: 8,
                                  children: [
                                    Text(
                                      'Live Preview',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context).brightness == Brightness.dark ? Colors.white : const Color(0xFF1E293B),
                                      ),
                                    ),
                                    Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 12,
                                      runSpacing: 8,
                                      children: [
                                        ToggleButtons(
                                          isSelected: [
                                            _previewFormat == 'Thermal',
                                            _previewFormat == 'A4',
                                            _previewFormat == 'A5',
                                          ],
                                          onPressed: (index) {
                                            setState(() {
                                              _previewFormat = index == 0
                                                  ? 'Thermal'
                                                  : (index == 1 ? 'A4' : 'A5');
                                              _previewBytes = null;
                                            });
                                          },
                                          borderRadius: BorderRadius.circular(8),
                                          color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : const Color(0xFF64748B),
                                          selectedColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF4ADE80) : const Color(0xFF22C55E),
                                          fillColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF064E3B).withValues(alpha: 0.55) : const Color(0xFFF1F8F5),
                                          children: const [
                                            Padding(
                                              padding: EdgeInsets.symmetric(horizontal: 12),
                                              child: Text('Thermal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                            ),
                                            Padding(
                                              padding: EdgeInsets.symmetric(horizontal: 12),
                                              child: Text('A4', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                            ),
                                            Padding(
                                              padding: EdgeInsets.symmetric(horizontal: 12),
                                              child: Text('A5', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(width: 12),
                                        ElevatedButton.icon(
                                          onPressed: _isGenerating ? null : _generatePreviewPdf,
                                          icon: const Icon(Icons.refresh),
                                          label: const Text('Generate Preview'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF3B82F6),
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ] else ...[
                                Column(
                                  children: [
                                    ToggleButtons(
                                      isSelected: [
                                        _previewFormat == 'Thermal',
                                        _previewFormat == 'A4',
                                        _previewFormat == 'A5',
                                      ],
                                      onPressed: (index) {
                                        setState(() {
                                          _previewFormat = index == 0
                                              ? 'Thermal'
                                              : (index == 1 ? 'A4' : 'A5');
                                          _previewBytes = null;
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(8),
                                      color: Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : const Color(0xFF64748B),
                                      selectedColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF052E16) : const Color(0xFF22C55E),
                                      fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.transparent : const Color(0xFFF1F8F5),
                                      children: const [
                                        Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                          child: Text('Thermal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        ),
                                        Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                          child: Text('A4', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        ),
                                        Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                          child: Text('A5', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: _isGenerating ? null : _generatePreviewPdf,
                                        icon: const Icon(Icons.refresh),
                                        label: const Text('Generate Preview'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0xFF3B82F6),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 12),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 16),
                              Expanded(
                                child: _previewBytes == null
                                    ? const Center(
                                        child: Text(
                                          'Click "Generate Preview" to see the bill format',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 16,
                                          ),
                                        ),
                                      )
                                    : PdfPreview(
                                        build: (format) async => _previewBytes!,
                                        canChangePageFormat: false,
                                        canChangeOrientation: false,
                                        canDebug: false,
                                        allowPrinting: false,
                                        allowSharing: false,
                                      ),
                              ),
                            ],
                          ),
                        ),
                      );

                      final leftPane = DefaultTabController(
                        length: isDesktop ? 2 : 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: TabBar(
                                isScrollable: !isDesktop,
                                tabAlignment: !isDesktop ? TabAlignment.start : TabAlignment.fill,
                                labelColor: Theme.of(context).brightness == Brightness.dark ? Colors.green[400] : const Color(0xFF166534),
                                unselectedLabelColor: Theme.of(context).brightness == Brightness.dark ? Colors.grey[400] : const Color(0xFF64748B),
                                indicatorColor: const Color(0xFF22C55E),
                                tabs: [
                                  const Tab(text: 'Shop Details'),
                                  const Tab(text: 'Bill Customization'),
                                  if (!isDesktop) const Tab(text: 'Live Preview'),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            Expanded(
                              child: TabBarView(
                                children: [
                                  SingleChildScrollView(
                                    child: Column(
                                      children: [
                                        contentChildren[0], // Shop Details
                                        contentChildren[1], // SizedBox
                                        contentChildren[2], // Bank Details
                                      ],
                                    ),
                                  ),
                                  SingleChildScrollView(
                                    child: Column(
                                      children: [
                                        contentChildren[4], // Terms & Conditions
                                        contentChildren[5], // SizedBox
                                        contentChildren[6], // Media
                                      ],
                                    ),
                                  ),
                                  if (!isDesktop) rightPane,
                                ],
                              ),
                            ),
                          ],
                        ),
                      );

                      if (isDesktop) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: leftPane),
                            const SizedBox(width: 24),
                            Expanded(child: rightPane),
                          ],
                        );
                      } else {
                        return leftPane;
                      }
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DynamicQrPainter extends CustomPainter {
  final String data;

  _DynamicQrPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final qrCode = QrCode.fromData(
      data: data,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    );
    final qrImage = QrImage(qrCode);
    final moduleCount = qrImage.moduleCount;
    final cellSize = size.width / moduleCount;
    final paint = Paint()..color = Colors.black;

    for (int row = 0; row < moduleCount; row++) {
      for (int col = 0; col < moduleCount; col++) {
        if (qrImage.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(
              col * cellSize,
              row * cellSize,
              cellSize + 0.5,
              cellSize + 0.5,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DynamicQrPainter oldDelegate) =>
      oldDelegate.data != data;
}
