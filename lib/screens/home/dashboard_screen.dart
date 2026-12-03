import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/theme_provider.dart';
import '../../services/windows_auto_updater.dart';
import '../subscription/widgets/subscription_pricing_widgets.dart';
import 'widgets/subscription_dashboard_button.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Widget _buildDashboardCard({
    required BuildContext context,
    required String title,
    required String description,
    required IconData icon,
    required Color primaryColor,
    required String nextRoute,
    required bool isDark,
    required String indexText,
    bool isWeb = false,
  }) {
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final descColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF64748B);

    return Container(
      margin: EdgeInsets.only(bottom: isWeb ? 0 : 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: isDark
            ? Border.all(color: primaryColor.withValues(alpha: 0.4), width: 1.5)
            : null,
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: primaryColor.withValues(alpha: 0.08),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            if (title == 'Lab Test' || title == 'CRM') {
              showDialog(
                context: context,
                builder: (context) => Dialog(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  child: Container(
                    width: 400,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.rocket_launch_rounded,
                          size: 48,
                          color: primaryColor,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Coming Soon',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'The $title module is under development.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: descColor),
                        ),
                        const SizedBox(height: 32),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: const Text('Got it'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            } else {
              context.push(
                '/role_login',
                extra: {
                  'roleName': title,
                  'themeColor': primaryColor,
                  'nextRoute': nextRoute,
                },
              );
            }
          },
          child: Stack(
            children: [
              // Watermark number
              Positioned(
                top: 24,
                right: 24,
                child: Text(
                  indexText,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: primaryColor.withValues(alpha: 0.6),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isWeb ? 32 : 20,
                  vertical: isWeb ? 40 : 24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(icon, size: 24, color: primaryColor),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                description,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: descColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: primaryColor.withValues(alpha: 0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Open',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward,
                              color: Colors.white,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0F172A)
            : const Color(
                0xFFE6F4F1, // Soft Medical Mint
              ),
        body: SafeArea(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _DotGridPainter(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : const Color(0xFFB5DCD1),
              ),
              child: RepaintBoundary(
                child: LayoutBuilder(
              builder: (context, constraints) {
              final isWeb = constraints.maxWidth > 800;

              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: constraints.maxWidth,
                    minHeight: constraints.maxHeight,
                  ),
                  child: SizedBox(
                    width: constraints.maxWidth,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                      // Top App Bar Area (Toggle button right)
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isWeb ? 48.0 : 24.0,
                          vertical: 4,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            SubscriptionDashboardButton(
                              isDark: isDark,
                              onTap: () => context.push('/subscription-login'),
                            ),
                            const SizedBox(width: 12),
                            if (!kIsWeb &&
                                (Platform.isWindows ||
                                    Platform.isMacOS ||
                                    Platform.isLinux)) ...[
                              OutlinedButton.icon(
                                onPressed: () async {
                                  final messenger = ScaffoldMessenger.of(context);
                                  final checkResult =
                                      await WindowsAutoUpdater
                                          .checkForUpdateDetailed();
                                  if (!context.mounted) return;
                                  if (checkResult.isAvailable &&
                                      checkResult.updateInfo != null) {
                                    WindowsAutoUpdater.showUpdateDialog(
                                      context,
                                      checkResult.updateInfo!,
                                    );
                                  } else {
                                    messenger.showSnackBar(
                                      SnackBar(
                                        content: Text(checkResult.message),
                                        backgroundColor: checkResult.isError
                                            ? Colors.red.shade700
                                            : const Color(0xFF166534),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        margin: const EdgeInsets.all(16),
                                      ),
                                    );
                                  }
                                },
                                icon: const Icon(
                                  Icons.install_desktop_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Check for Updates',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: isDark
                                      ? const Color(0xFF4ADE80)
                                      : const Color(0xFF166534),
                                  side: BorderSide(
                                    color: isDark
                                        ? const Color(0xFF059669)
                                            .withValues(alpha: 0.5)
                                        : const Color(0xFF86EFAC),
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                            ],
                            IconButton(
                              onPressed: () => ref
                                  .read(themeProvider.notifier)
                                  .toggleTheme(),
                              icon: Icon(
                                isDark ? Icons.light_mode : Icons.dark_mode,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF1E293B),
                                size: 24,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Main Content
                      Transform.translate(
                        offset: const Offset(0, -40), // Shift slightly upwards
                        child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: isWeb ? 64.0 : 24.0,
                          vertical: 24.0,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            if (!isWeb) const SizedBox(height: 18),
                            Center(
                              child: SizedBox(
                                height: isWeb ? 130 : 95,
                                child: OverflowBox(
                                  maxHeight: isWeb ? 320 : 210,
                                  child: Image.asset(
                                    isDark
                                        ? 'assets/icon.png'
                                        : 'assets/iconn.png',
                                    height: isWeb ? 320 : 210,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.local_hospital,
                                      color: Color(0xFF166534),
                                      size: 40,
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            Center(
                              child: Text(
                                'CLINICAL WORKSPACE!',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    color: isDark
                                        ? Colors.white
                                        : const Color(0xFF1E293B),
                                  ),
                                  children: const [
                                    TextSpan(text: 'Select a '),
                                    TextSpan(
                                      text: 'Module',
                                      style: TextStyle(
                                        color: Color(0xFF166534),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: Text(
                                'Choose a module to continue and manage your services',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            ),
                            const SizedBox(height: 32),

                            // Cards
                            if (isWeb)
                              Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildDashboardCard(
                                      context: context,
                                      title: 'Billing Counter',
                                      description:
                                          'Manage sales, billing, inventory.',
                                      icon: Icons.point_of_sale_rounded,
                                      primaryColor: const Color(
                                        0xFF22C55E,
                                      ),
                                      nextRoute: '/counter/billing',
                                      isDark: isDark,
                                      indexText: '01',
                                      isWeb: isWeb,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildDashboardCard(
                                      context: context,
                                      title: 'Lab Test',
                                      description:
                                          'Manage lab test bookings, reports.',
                                      icon: Icons.science_rounded,
                                      primaryColor: const Color(
                                        0xFFF97316,
                                      ),
                                      nextRoute: '/lab/dashboard',
                                      isDark: isDark,
                                      indexText: '02',
                                      isWeb: isWeb,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _buildDashboardCard(
                                      context: context,
                                      title: 'CRM',
                                      description:
                                          'Manage patients, follow-ups.',
                                      icon: Icons.people_alt_rounded,
                                      primaryColor: const Color(
                                        0xFF8B5CF6,
                                      ),
                                      nextRoute: '/crm/dashboard',
                                      isDark: isDark,
                                      indexText: '03',
                                      isWeb: isWeb,
                                    ),
                                  ),
                                ],
                              )
                            else
                              Column(
                                children: [
                                  _buildDashboardCard(
                                    context: context,
                                    title: 'Billing Counter',
                                    description:
                                        'Manage sales, billing, inventory.',
                                    icon: Icons.point_of_sale_rounded,
                                    primaryColor: const Color(0xFF22C55E),
                                    nextRoute: '/counter/billing',
                                    isDark: isDark,
                                    indexText: '01',
                                    isWeb: isWeb,
                                  ),
                                  _buildDashboardCard(
                                    context: context,
                                    title: 'Lab Test',
                                    description:
                                        'Manage lab test bookings, reports.',
                                    icon: Icons.science_rounded,
                                    primaryColor: const Color(0xFFF97316),
                                    nextRoute: '/lab/dashboard',
                                    isDark: isDark,
                                    indexText: '02',
                                    isWeb: isWeb,
                                  ),
                                  _buildDashboardCard(
                                    context: context,
                                    title: 'CRM',
                                    description:
                                        'Manage patients, follow-ups.',
                                    icon: Icons.people_alt_rounded,
                                    primaryColor: const Color(0xFF8B5CF6),
                                    nextRoute: '/crm/dashboard',
                                    isDark: isDark,
                                    indexText: '03',
                                    isWeb: isWeb,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      ), // Close Transform.translate

                      // Footer
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 24,
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: EdgeInsets.only(
                                left: isWeb ? 0 : 20,
                                right: isWeb ? 0 : 20,
                                bottom: 14,
                              ),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 1100),
                                child: SubscriptionEnquiryDesk(
                                  isDark: isDark,
                                  onWhatsAppTap: () async {
                                    final uri = Uri.parse(
                                      'https://wa.me/9181004 https://wa.me/qr/2EC5RV22N6W4E163128?text=${Uri.encodeComponent('Hi SirfBill Pharma Support Team, I Need Assistance With SirfBill Pharma. Please help.')}',
                                    );
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  },
                                  onCallTap: () async {
                                    await launchUrl(Uri.parse('tel:+9181004 63128'));
                                  },
                                ),
                              ),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Together for a Healither Tomorrow',
                                    style: TextStyle(
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF94A3B8),
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.eco,
                                    size: 14,
                                    color: Color(0xFF22C55E),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: RichText(
                                textAlign: TextAlign.center,
                                text: TextSpan(
                                  style: TextStyle(
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : const Color(0xFF334155),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text: '© 2026 SirfBill Pharma — ',
                                    ),
                                    TextSpan(
                                      text: 'Naiyo24 Pvt. Ltd.',
                                      style: GoogleFonts.jaldi(
                                        color: isDark
                                            ? const Color(0xFF4ADE80)
                                            : const Color(0xFF166534),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ),
              );
            },
          ),
          ), // RepaintBoundary
          ), // CustomPaint
          ), // RepaintBoundary
        ), // SafeArea
      ), // Scaffold
    ); // PopScope
  }
}

class _DotGridPainter extends CustomPainter {
  final Color color;

  _DotGridPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    const double spacing = 20.0;
    const double radius = 1.0;

    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
