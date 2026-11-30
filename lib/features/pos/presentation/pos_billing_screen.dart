import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/language_picker_pill.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/models/shop_models.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../reports/presentation/upi_soundbox_sheet.dart';
import '../../voice/domain/models/voice_intent.dart';
import 'bill_receipt_and_customizer.dart';

class _CartLine {
  _CartLine({required this.product, required this.qty});
  final Product product;
  double qty;
}

class PosBillingScreen extends ConsumerStatefulWidget {
  const PosBillingScreen({super.key});

  @override
  ConsumerState<PosBillingScreen> createState() => _PosBillingScreenState();
}

class _PosBillingScreenState extends ConsumerState<PosBillingScreen> {
  final Map<String, _CartLine> _cart = {};
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _discountCtrl = TextEditingController(text: '0');
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  String? _selectedCustomerId;
  String? _error;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _discountCtrl.dispose();
    super.dispose();
  }

  int get _subtotalPaise => _cart.values.fold(
    0,
    (sum, line) => sum + (line.product.sellingPricePaise * line.qty).round(),
  );

  int get _discountPaise {
    final d = double.tryParse(_discountCtrl.text.trim()) ?? 0;
    return (d * 100).round().clamp(0, _subtotalPaise);
  }

  int get _totalPaise {
    final raw = _subtotalPaise - _discountPaise;
    return raw < 0 ? 0 : raw;
  }

  void _addProduct(Product product) {
    setState(() {
      _error = null;
      final existing = _cart[product.id];
      if (existing != null) {
        existing.qty += 1;
      } else {
        _cart[product.id] = _CartLine(product: product, qty: 1);
      }
    });
  }

  void _changeQty(String productId, double delta) {
    setState(() {
      _error = null;
      final line = _cart[productId];
      if (line == null) return;
      final next = line.qty + delta;
      if (next <= 0) {
        _cart.remove(productId);
      } else {
        line.qty = next;
      }
    });
  }

  Future<void> _generateBill() async {
    if (_cart.isEmpty) {
      setState(() => _error = 'Add at least one item to the cart.');
      return;
    }

    final total = _totalPaise;
    var cash = 0;
    var upi = 0;
    var credit = 0;

    switch (_paymentMethod) {
      case PaymentMethod.cash:
        cash = total;
      case PaymentMethod.upi:
        upi = total;
      case PaymentMethod.credit:
        credit = total;
      case PaymentMethod.split:
        cash = total ~/ 2;
        upi = total - cash;
    }

    final customers = ref.read(shopControllerProvider).shopCustomers;
    final selectedCust = _selectedCustomerId != null
        ? customers.where((c) => c.id == _selectedCustomerId).firstOrNull
        : null;

    if (credit > 0 && selectedCust == null) {
      setState(() => _error = 'Select a customer for Udhaar / Credit bill.');
      return;
    }

    final items = _cart.values
        .map(
          (line) => SaleLineItem(
            productId: line.product.id,
            productName: line.product.name,
            quantity: line.qty,
            unit: line.product.unit,
            unitPricePaise: line.product.sellingPricePaise,
            costPricePaise: line.product.purchaseCostPaise,
          ),
        )
        .toList();

    try {
      final sale = await ref
          .read(shopControllerProvider.notifier)
          .createSale(
            items: items,
            paymentMethod: _paymentMethod,
            cashPaise: cash,
            upiPaise: upi,
            creditPaise: credit,
            discountPaise: _discountPaise,
            customerId: selectedCust?.id,
            customerName: selectedCust?.name,
            source: 'POS',
          );
      setState(() {
        _cart.clear();
        _discountCtrl.text = '0';
        _error = null;
      });
      if (mounted) {
        showVyaparReceiptDialog(context, ref, sale);
      }
    } catch (e) {
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopControllerProvider);
    final strings = ref.watch(appStringsProvider);
    final canCreateSale = state.can(AppPermission.createSale);
    final canCreditSale = state.can(AppPermission.createCreditSale);
    final query = _searchCtrl.text.trim().toLowerCase();
    final products = state.shopProducts
        .where(
          (p) =>
              query.isEmpty ||
              p.name.toLowerCase().contains(query) ||
              p.sku.toLowerCase().contains(query),
        )
        .toList();

    return Column(
      children: [
        VyaparTealHeader(
          title: strings.posTitle,
          subtitle:
              'Bill #VV-${1001 + state.shopSales.length} • ${state.activeMember?.name ?? ""}',
          actions: [
            IconButton(
              key: const ValueKey('customize_bill_header_btn'),
              tooltip: 'Customize / Edit Bill Template',
              icon: const Icon(
                Icons.receipt_long_rounded,
                color: VyaparColors.white,
              ),
              onPressed: () => showBillTemplateCustomizerDialog(context, ref),
            ),
            const LanguagePickerPill(onDarkHeader: true),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              TextField(
                controller: _searchCtrl,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search_rounded),
                  hintText: strings.searchProductsHint,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 12),
              if (products.isEmpty)
                const VyaparCard(
                  child: Text(
                    'No products in catalog yet. Add products in Inventory.',
                    style: TextStyle(color: VyaparColors.slateMuted),
                  ),
                )
              else
                SizedBox(
                  height: 112,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final p = products[idx];
                      return SizedBox(
                        width: 170,
                        child: VyaparCard(
                          padding: const EdgeInsets.all(10),
                          onTap: canCreateSale ? () => _addProduct(p) : null,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                'Stock: ${p.currentStock} ${p.unit}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: p.isLowStock
                                      ? VyaparColors.error
                                      : VyaparColors.slateMuted,
                                ),
                              ),
                              const Spacer(),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    formatInrFromPaise(p.sellingPricePaise),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: VyaparColors.deepTeal,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.add_circle_rounded,
                                    color: VyaparColors.tangerineOrange,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 14),
              VyaparCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.currentCart,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_cart.isEmpty)
                      const Text(
                        'Tap any product above to add it to the bill.',
                        style: TextStyle(color: VyaparColors.slateMuted),
                      )
                    else
                      ..._cart.values.map((line) {
                        final lineTotal =
                            (line.product.sellingPricePaise * line.qty).round();
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      line.product.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      '${formatInrFromPaise(line.product.sellingPricePaise)} / ${line.product.unit}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: VyaparColors.slateMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () =>
                                    _changeQty(line.product.id, -1),
                              ),
                              Text(
                                line.qty.toStringAsFixed(0),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => _changeQty(line.product.id, 1),
                              ),
                              SizedBox(
                                width: 70,
                                child: Text(
                                  formatInrFromPaise(lineTotal),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(child: Text(strings.discountLabel)),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: _discountCtrl,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.right,
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          strings.grandTotal,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          formatInrFromPaise(_totalPaise),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: VyaparColors.deepTeal,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              VyaparCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.paymentOptions,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: PaymentMethod.values.map((m) {
                        final disabled =
                            m == PaymentMethod.credit && !canCreditSale;
                        return ChoiceChip(
                          label: Text(m.label),
                          selected: _paymentMethod == m,
                          onSelected: disabled
                              ? null
                              : (_) => setState(() => _paymentMethod = m),
                        );
                      }).toList(),
                    ),
                    if (_paymentMethod == PaymentMethod.upi) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: VyaparColors.lightBlue,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            VyaparUpiQrCode(
                              upiId:
                                  state.activeShop?.settlementUpiId ??
                                  'shop@upi',
                              payeeName:
                                  state.activeShop?.name ?? 'VyaparVoice Shop',
                              amountPaise: _totalPaise,
                              size: 86,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'UPI: ${state.activeShop?.settlementUpiId ?? "Not set"} • ${formatInrFromPaise(_totalPaise)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const Text(
                                    'Open PhonePe, Paytm, GPay, FamPay or trigger AI Soundbox alert:',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: VyaparColors.slateMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      minimumSize: const Size(0, 32),
                                    ),
                                    onPressed: () =>
                                        showUpiSoundboxSheet(context, ref),
                                    icon: const Icon(
                                      Icons.campaign_rounded,
                                      size: 16,
                                    ),
                                    label: const Text(
                                      'Open UPI Soundbox & Apps',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_paymentMethod == PaymentMethod.credit) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue:
                            state.shopCustomers.any(
                              (c) => c.id == _selectedCustomerId,
                            )
                            ? _selectedCustomerId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Select Customer for Khata *',
                        ),
                        items: state.shopCustomers
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.id,
                                child: Text(
                                  '${c.name} (Due: ${formatInrFromPaise(c.outstandingPaise)})',
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedCustomerId = v),
                      ),
                    ],
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: VyaparColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              ElevatedButton.icon(
                key: const ValueKey('generate_bill_btn'),
                onPressed: canCreateSale ? _generateBill : null,
                icon: const Icon(Icons.receipt_long_rounded),
                label: Text(strings.generateBill),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
