import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/language_picker_pill.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../pos/presentation/bill_receipt_and_customizer.dart';
import '../../voice/application/conversation_manager.dart';
import '../../voice/domain/models/voice_intent.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateTab,
    required this.onOpenVoiceAssistant,
  });

  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenVoiceAssistant;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(shopControllerProvider);
    final strings = ref.watch(appStringsProvider);
    final shop = state.activeShop;
    final member = state.activeMember;

    if (shop == null || member == null) {
      return VyaparEmptyState(
        icon: Icons.storefront_outlined,
        title: 'No Active Shop',
        message: 'Sign in or register your Dukaan to open the dashboard.',
        actionLabel: 'Go to Login',
        onAction: () => context.go('/login'),
      );
    }

    final todayDate = DateFormat('EEE, d MMM yyyy').format(DateTime.now());
    final lowStock = state.lowStockProducts;
    final recentSales = state.shopSales.take(5).toList();
    final voiceShortcuts = <String>[
      strings.tr(
        en: "What are today's sales?",
        hi: 'Aaj ki total sale batao',
        te: 'నేటి మొత్తం అమ్మకాలు చెప్పు',
      ),
      strings.tr(
        en: 'Which items are low stock?',
        hi: 'Low stock items batao',
        te: 'తక్కువ స్టాక్ ఉన్న వస్తువులు ఏవి?',
      ),
      strings.tr(
        en: 'Ramesh ki 2 kilo rice 120 rupees udhaar diya',
        hi: 'Ramesh ki 2 kilo rice 120 rupees udhaar diya',
        te: 'రమేష్ కి 2 కేజీ బియ్యం 120 రూపాయలు ఉధార్ ఇచ్చాను',
      ),
    ];

    return RefreshIndicator(
      color: VyaparColors.deepTeal,
      onRefresh: () =>
          ref.read(shopControllerProvider.notifier).retryOfflineSyncQueue(),
      child: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          // Deep Teal Curved Shopkeeper Hero Header (matching Screenshot 3)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [VyaparColors.deepTeal, VyaparColors.darkTeal],
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: VyaparColors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: ShopLogoImage(
                        shop: shop,
                        size: 40,
                        borderRadius: 12,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shop.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: VyaparColors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            '$todayDate • ${member.role.displayName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: VyaparColors.white.withValues(alpha: 0.8),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const LanguagePickerPill(onDarkHeader: true),
                    IconButton(
                      tooltip: strings.switchRole,
                      icon: const Icon(
                        Icons.switch_account_rounded,
                        color: VyaparColors.white,
                      ),
                      onPressed: () => context.go('/roles'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${strings.tr(en: 'Namaste', hi: 'नमस्ते', te: 'నమస్తే')}, ${member.name.split(' ').first}!',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: VyaparColors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              VyaparBadge(
                                label: state.isOnline
                                    ? strings.online
                                    : strings.offline,
                                backgroundColor: state.isOnline
                                    ? VyaparColors.freshGreen
                                    : VyaparColors.error,
                                textColor: VyaparColors.white,
                                icon: state.isOnline
                                    ? Icons.check_circle_outline
                                    : Icons.wifi_off_rounded,
                              ),
                              VyaparBadge(
                                label: shop.isSampleData
                                    ? 'Sample Shop'
                                    : (state.isFirebaseConnected
                                          ? 'Firebase Ready'
                                          : 'Local Sync'),
                                backgroundColor: VyaparColors.white.withValues(
                                  alpha: 0.16,
                                ),
                                textColor: VyaparColors.white,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: onOpenVoiceAssistant,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VyaparColors.tangerineOrange,
                        minimumSize: const Size(110, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.mic_rounded, size: 18),
                      label: Text(strings.qaVoiceSale),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (shop.terminalsLocked)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: VyaparCard(
                      color: VyaparColors.errorSurface,
                      borderColor: VyaparColors.error,
                      child: const Row(
                        children: [
                          Icon(Icons.lock_rounded, color: VyaparColors.error),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Emergency Terminal Lock is ACTIVE. Only the Owner can unlock staff actions in Owner Settings.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: VyaparColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                // Today's Total Sales Card (computed from real sales)
                VyaparCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              strings.todaysTotalSales,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: VyaparColors.slateMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          VyaparBadge(
                            label:
                                '${state.todaySales.length} ${strings.bills}',
                            backgroundColor: VyaparColors.lightAqua,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        formatInrFromPaise(state.todayTotalSalesPaise),
                        key: const ValueKey('dashboard_today_sales'),
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: VyaparColors.charcoal,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _MetricChip(
                              label: strings.cash,
                              value: formatInrFromPaise(state.todayCashPaise),
                              color: VyaparColors.successSurface,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MetricChip(
                              label: strings.upi,
                              value: formatInrFromPaise(state.todayUpiPaise),
                              color: VyaparColors.lightBlue,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _MetricChip(
                              label: strings.credit,
                              value: formatInrFromPaise(
                                state.todayCreditSalesPaise,
                              ),
                              color: VyaparColors.warningSurface,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Market Udhaar Card with Tangerine CTA
                VyaparCard(
                  onTap: state.can(AppPermission.viewCustomers)
                      ? () => onNavigateTab(1)
                      : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.marketUdhaar,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: VyaparColors.slateMuted,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatInrFromPaise(
                                    state.totalCustomerUdhaarPaise,
                                  ),
                                  key: const ValueKey('dashboard_total_udhaar'),
                                  style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    color: VyaparColors.tangerineDark,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          VyaparBadge(
                            label:
                                '${state.shopCustomers.where((c) => c.outstandingPaise > 0).length} Due',
                            backgroundColor: VyaparColors.warningSurface,
                            textColor: VyaparColors.tangerineDark,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: state.can(AppPermission.viewCustomers)
                              ? () => onNavigateTab(1)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: VyaparColors.tangerineOrange,
                            minimumSize: const Size(double.infinity, 44),
                          ),
                          icon: const Icon(Icons.menu_book_rounded, size: 18),
                          label: Text(strings.navLedger),
                        ),
                      ),
                    ],
                  ),
                ),
                if (lowStock.isNotEmpty &&
                    state.can(AppPermission.viewProducts)) ...[
                  const SizedBox(height: 12),
                  VyaparCard(
                    onTap: () => context.push('/inventory'),
                    color: VyaparColors.warningSurface,
                    borderColor: VyaparColors.warning.withValues(alpha: 0.5),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: VyaparColors.charcoal,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${lowStock.length} low stock: ${lowStock.take(2).map((p) => p.name).join(", ")}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: VyaparColors.charcoal,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  strings.voiceShortcuts,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: VyaparColors.charcoal,
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: voiceShortcuts.map((cmd) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          backgroundColor: VyaparColors.white,
                          side: const BorderSide(color: VyaparColors.deepTeal),
                          avatar: const Icon(
                            Icons.mic_rounded,
                            size: 16,
                            color: VyaparColors.tangerineOrange,
                          ),
                          label: Text(
                            cmd,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                          onPressed: () {
                            onOpenVoiceAssistant();
                            ref
                                .read(conversationManagerProvider.notifier)
                                .submitTranscript(cmd);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  strings.quickActions,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: VyaparColors.charcoal,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.88,
                  children: [
                    _QuickActionTile(
                      icon: Icons.mic_rounded,
                      label: strings.qaVoiceSale,
                      color: VyaparColors.tangerineOrange,
                      enabled: state.can(AppPermission.createSale),
                      onTap: onOpenVoiceAssistant,
                    ),
                    _QuickActionTile(
                      icon: Icons.point_of_sale_rounded,
                      label: strings.qaNewBill,
                      color: VyaparColors.deepTeal,
                      enabled: state.can(AppPermission.createSale),
                      onTap: () => onNavigateTab(2),
                    ),
                    _QuickActionTile(
                      icon: Icons.payments_outlined,
                      label: strings.qaUdhaarPay,
                      color: VyaparColors.freshGreen,
                      enabled: state.can(AppPermission.receivePayment),
                      onTap: () => onNavigateTab(1),
                    ),
                    _QuickActionTile(
                      icon: Icons.inventory_2_outlined,
                      label: strings.qaInventory,
                      color: VyaparColors.deepTeal,
                      enabled: state.can(AppPermission.viewProducts),
                      onTap: () => context.push('/inventory'),
                    ),
                    _QuickActionTile(
                      icon: Icons.receipt_long_outlined,
                      label: strings.qaExpenses,
                      color: VyaparColors.warning,
                      enabled: state.can(AppPermission.recordExpense),
                      onTap: () => context.push('/expenses'),
                    ),
                    _QuickActionTile(
                      icon: Icons.local_shipping_outlined,
                      label: strings.qaSuppliers,
                      color: VyaparColors.deepTeal,
                      enabled: state.can(AppPermission.manageSuppliers),
                      onTap: () => context.push('/suppliers'),
                    ),
                    _QuickActionTile(
                      icon: Icons.calculate_outlined,
                      label: strings.qaMunim,
                      color: VyaparColors.freshGreen,
                      enabled: state.can(AppPermission.viewAccounting),
                      onTap: () => context.push('/accountant'),
                    ),
                    _QuickActionTile(
                      icon: Icons.bar_chart_rounded,
                      label: strings.qaReports,
                      color: VyaparColors.deepTeal,
                      enabled: state.can(AppPermission.viewDashboard),
                      onTap: () => onNavigateTab(3),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  strings.liveDukaanFeed,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: VyaparColors.charcoal,
                  ),
                ),
                const SizedBox(height: 10),
                if (recentSales.isEmpty)
                  const VyaparCard(
                    child: Text(
                      'No bills recorded yet. Tap Voice Sale or New Bill to record your first sale.',
                      style: TextStyle(color: VyaparColors.slateMuted),
                    ),
                  )
                else
                  ...recentSales.map((sale) {
                    final title = sale.customerName ?? sale.invoiceNumber;
                    final initials = title.trim().isNotEmpty
                        ? title.trim().substring(0, 1).toUpperCase()
                        : 'V';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: VyaparCard(
                        onTap: () =>
                            showVyaparReceiptDialog(context, ref, sale),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: sale.creditPaise > 0
                                  ? VyaparColors.warningSurface
                                  : VyaparColors.lightAqua,
                              child: Text(
                                initials,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  color: sale.creditPaise > 0
                                      ? VyaparColors.tangerineDark
                                      : VyaparColors.deepTeal,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: VyaparColors.charcoal,
                                    ),
                                  ),
                                  Text(
                                    '${sale.paymentMethod.label} • ${sale.source} • By ${sale.createdByName}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: VyaparColors.slateMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatInrFromPaise(sale.totalPaise),
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 15.5,
                                color: sale.creditPaise > 0
                                    ? VyaparColors.tangerineDark
                                    : VyaparColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 10),
                // Vyapar AI Copilot Ready Banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [VyaparColors.deepTeal, VyaparColors.darkTeal],
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: VyaparColors.tangerineOrange,
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          color: VyaparColors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Vyapar AI Copilot Ready',
                              style: TextStyle(
                                color: VyaparColors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${strings.language.nativeName} (${strings.language.localeId}) voice active',
                              style: TextStyle(
                                color: VyaparColors.white.withValues(
                                  alpha: 0.8,
                                ),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_forward_rounded,
                          color: VyaparColors.white,
                        ),
                        onPressed: onOpenVoiceAssistant,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: VyaparColors.slateMuted,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: VyaparColors.charcoal,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.4,
      child: VyaparCard(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        onTap: enabled ? onTap : null,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: color.withValues(alpha: 0.14),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: VyaparColors.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
