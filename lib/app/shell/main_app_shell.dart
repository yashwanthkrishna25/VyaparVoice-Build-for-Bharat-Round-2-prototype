import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/localization/app_strings.dart';
import '../../core/security/rbac.dart';
import '../../data/repositories/shop_repository.dart';
import '../../features/customers/presentation/customer_ledger_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/pos/presentation/pos_billing_screen.dart';
import '../../features/reports/presentation/more_reports_screen.dart';
import '../theme/design_tokens.dart';

/// Main 5-slot shopkeeper shell with floating central Tangerine Orange Voice Mic.
class MainAppShell extends ConsumerStatefulWidget {
  const MainAppShell({super.key});

  @override
  ConsumerState<MainAppShell> createState() => _MainAppShellState();
}

class _MainAppShellState extends ConsumerState<MainAppShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopControllerProvider);
    final strings = ref.watch(appStringsProvider);

    final pages = [
      DashboardScreen(
        onNavigateTab: (index) => setState(() => _tabIndex = index),
        onOpenVoiceAssistant: () => context.push('/voice'),
      ),
      state.can(AppPermission.viewCustomers)
          ? const CustomerLedgerScreen()
          : const _RestrictedTabNotice('Customer Khata'),
      state.can(AppPermission.createSale)
          ? const PosBillingScreen()
          : const _RestrictedTabNotice('POS & Billing'),
      const MoreReportsScreen(),
    ];

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(child: pages[_tabIndex]),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Semantics(
        button: true,
        label: 'Open VyaparVoice AI Assistant',
        child: FloatingActionButton(
          key: const ValueKey('central_voice_fab'),
          backgroundColor: VyaparColors.tangerineOrange,
          foregroundColor: VyaparColors.white,
          elevation: 6,
          shape: const CircleBorder(),
          onPressed: () => context.push('/voice'),
          child: const Icon(Icons.mic_rounded, size: 30),
        ),
      ),
      bottomNavigationBar: BottomAppBar(
        color: VyaparColors.white,
        surfaceTintColor: VyaparColors.white,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8,
        height: 66,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavSlot(
              icon: Icons.home_rounded,
              label: strings.navHome,
              selected: _tabIndex == 0,
              onTap: () => setState(() => _tabIndex = 0),
            ),
            _NavSlot(
              icon: Icons.menu_book_rounded,
              label: strings.navLedger,
              selected: _tabIndex == 1,
              onTap: () => setState(() => _tabIndex = 1),
            ),
            const SizedBox(width: 48),
            _NavSlot(
              icon: Icons.point_of_sale_rounded,
              label: strings.navBilling,
              selected: _tabIndex == 2,
              onTap: () => setState(() => _tabIndex = 2),
            ),
            _NavSlot(
              icon: Icons.grid_view_rounded,
              label: strings.navMore,
              selected: _tabIndex == 3,
              onTap: () => setState(() => _tabIndex = 3),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavSlot extends StatelessWidget {
  const _NavSlot({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? VyaparColors.deepTeal : VyaparColors.slateMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RestrictedTabNotice extends StatelessWidget {
  const _RestrictedTabNotice(this.moduleName);
  final String moduleName;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Your current shop role does not have access to $moduleName.',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: VyaparColors.slateMuted,
          ),
        ),
      ),
    );
  }
}
