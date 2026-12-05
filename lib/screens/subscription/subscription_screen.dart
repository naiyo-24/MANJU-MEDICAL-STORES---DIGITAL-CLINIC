import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/theme_provider.dart';
import 'widgets/subscription_pricing_widgets.dart';
import 'widgets/subscription_status_widgets.dart';

class SubscriptionScreen extends ConsumerStatefulWidget {
  const SubscriptionScreen({super.key});

  @override
  ConsumerState<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends ConsumerState<SubscriptionScreen> {
  String? _selectedPlanId;
  bool _isRefreshing = false;

  final List<SubscriptionInvoiceRecord> _mockInvoices = const [
    SubscriptionInvoiceRecord(
      invoiceNo: 'INV-SUB-20261128-01',
      date: '2026-11-28',
      planCycle: 'SirfBill Pharma (1 Month)',
      amount: '₹353',
      paymentRef: 'pay_Phase2Mock001',
      status: 'ACTIVE',
    ),
  ];

  void _handleSubscribe(SubscriptionPlan plan) {
    setState(() => _selectedPlanId = plan.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Selected ${plan.durationLabel} (${plan.priceLabel} ${plan.gstNote})',
        ),
        backgroundColor: const Color(0xFF166534),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() => _isRefreshing = false);
  }

  Future<void> _openWhatsApp() async {
    final uri = Uri.parse(
      'https://wa.me/918100463128?text=${Uri.encodeComponent('Hi SirfBill Pharma Support Team, I Need Assistance With SirfBill Pharma. Please help.')}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openDialer() async {
    await launchUrl(Uri.parse('tel:+918100463128'));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF4FBF7);
    final isMobileAppBar = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        toolbarHeight: isMobileAppBar ? 64 : 88,
        automaticallyImplyLeading: false,
        leadingWidth: isMobileAppBar ? 76 : 150,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
          child: OverflowBox(
            maxHeight: isMobileAppBar ? 72 : 160,
            maxWidth: isMobileAppBar ? 80 : 200,
            alignment: Alignment.centerLeft,
            child: Image.asset(
              isDark ? 'assets/icon.png' : 'assets/iconn.png',
              height: isMobileAppBar ? 72 : 160,
              fit: BoxFit.contain,
            ),
          ),
        ),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        elevation: 0,
        title: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'Subscription Plans',
            style: TextStyle(
              fontSize: isMobileAppBar ? 17 : 22,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
        ),
        actions: [
          if (!isMobileAppBar) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: SubscriptionLiveClock(isDark: isDark),
            ),
            const SizedBox(width: 8),
          ],
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isRefreshing ? null : _handleRefresh,
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    Icons.refresh_rounded,
                    color: isDark ? Colors.white : const Color(0xFF1E293B),
                  ),
          ),
          IconButton(
            onPressed: () => ref.read(themeProvider.notifier).toggleTheme(),
            icon: Icon(
              isDark ? Icons.light_mode : Icons.dark_mode,
              color: isDark ? Colors.white : const Color(0xFF1E293B),
            ),
          ),
          if (isMobileAppBar)
            IconButton(
              tooltip: 'Logout',
              onPressed: () => context.go('/dashboard'),
              icon: const Icon(Icons.logout_rounded, color: Colors.red),
            )
          else ...[
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: OutlinedButton.icon(
                onPressed: () => context.go('/dashboard'),
                icon: const Icon(Icons.logout_rounded, size: 16, color: Colors.red),
                label: const Text(
                  'Logout',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
          ],
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 700;
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 16 : 32,
              vertical: isCompact ? 20 : 28,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  children: [
                    SubscriptionLicenseBanner(
                      isDark: isDark,
                      planName: 'SirfBill Pharma Suite (1 Month)',
                      validUntil: '2026-12-28',
                      daysRemaining: 30,
                      latestInvoiceNo: _mockInvoices.first.invoiceNo,
                      onViewInvoice: () {},
                    ),
                    const SizedBox(height: 28),
                    SubscriptionHeaderSection(
                      isDark: isDark,
                      isCompact: isCompact,
                    ),
                    const SizedBox(height: 24),
                    SubscriptionPricingGrid(
                      isDark: isDark,
                      selectedPlanId: _selectedPlanId,
                      onSubscribe: _handleSubscribe,
                    ),
                    const SizedBox(height: 20),
                    SubscriptionInvoicesTable(
                      isDark: isDark,
                      invoices: _mockInvoices,
                      onViewInvoice: (_) {},
                    ),
                    const SizedBox(height: 20),
                    SubscriptionEnquiryDesk(
                      isDark: isDark,
                      onWhatsAppTap: _openWhatsApp,
                      onCallTap: _openDialer,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
