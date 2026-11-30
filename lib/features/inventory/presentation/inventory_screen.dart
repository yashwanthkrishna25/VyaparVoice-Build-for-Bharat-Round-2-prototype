import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/security/rbac.dart';
import '../../../core/widgets/vyapar_components.dart';
import '../../../data/models/shop_models.dart';
import '../../../data/repositories/shop_repository.dart';
import '../../voice/domain/models/voice_intent.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  String _search = '';
  bool _showMovementsTab = false;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(shopControllerProvider);
    final canEditProducts = state.can(AppPermission.editProducts);
    final canAdjustStock = state.can(AppPermission.manageInventory);
    final products = state.shopProducts
        .where(
          (p) =>
              _search.isEmpty ||
              p.name.toLowerCase().contains(_search.toLowerCase()) ||
              p.category.toLowerCase().contains(_search.toLowerCase()),
        )
        .toList();

    return Scaffold(
      backgroundColor: VyaparColors.softCream,
      body: SafeArea(
        child: Column(
          children: [
            VyaparTealHeader(
              title: 'Inventory & Stock',
              subtitle:
                  '${state.shopProducts.length} SKUs • Valuation ${formatInrFromPaise(state.totalInventoryValuationPaise)}',
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: VyaparColors.white,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
              actions: [
                IconButton(
                  tooltip: 'Voice Update Price / Stock',
                  icon: const Icon(
                    Icons.mic_rounded,
                    color: VyaparColors.tangerineOrange,
                  ),
                  onPressed: () => context.push('/voice'),
                ),
                if (canEditProducts)
                  IconButton(
                    key: const ValueKey('add_product_btn'),
                    icon: const Icon(
                      Icons.add_box_outlined,
                      color: VyaparColors.white,
                    ),
                    onPressed: () => _showAddProductDialog(context),
                  ),
              ],
              bottom: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  VyaparBadge(
                    label: '${state.lowStockProducts.length} Low Stock',
                    backgroundColor: state.lowStockProducts.isNotEmpty
                        ? VyaparColors.error
                        : VyaparColors.freshGreen,
                    textColor: VyaparColors.white,
                  ),
                  ChoiceChip(
                    label: const Text('Products'),
                    selected: !_showMovementsTab,
                    onSelected: (_) =>
                        setState(() => _showMovementsTab = false),
                  ),
                  ChoiceChip(
                    label: const Text('Stock Log'),
                    selected: _showMovementsTab,
                    onSelected: (_) => setState(() => _showMovementsTab = true),
                  ),
                ],
              ),
            ),
            if (!_showMovementsTab)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded),
                    hintText: 'Search stock items or category...',
                  ),
                  onChanged: (v) => setState(() => _search = v.trim()),
                ),
              ),
            Expanded(
              child: _showMovementsTab
                  ? _StockMovementList(movements: state.shopStockMovements)
                  : products.isEmpty
                  ? VyaparEmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'No Products Yet',
                      message:
                          'Add products to track stock levels, low-stock alerts, and COGS.',
                      actionLabel: canEditProducts ? 'Add Product' : null,
                      onAction: canEditProducts
                          ? () => _showAddProductDialog(context)
                          : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: products.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, idx) {
                        final p = products[idx];
                        return VyaparCard(
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            p.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15.5,
                                            ),
                                          ),
                                        ),
                                        if (p.isLowStock)
                                          const VyaparBadge(
                                            label: 'LOW STOCK',
                                            backgroundColor:
                                                VyaparColors.errorSurface,
                                            textColor: VyaparColors.error,
                                          ),
                                      ],
                                    ),
                                    Text(
                                      '${p.sku} • ${p.category} • Sell ${formatInrFromPaise(p.sellingPricePaise)}/${p.unit}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: VyaparColors.slateMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'In Stock: ${p.currentStock} ${p.unit} (Min: ${p.minStock})',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: p.isLowStock
                                            ? VyaparColors.error
                                            : VyaparColors.deepTeal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (canAdjustStock)
                                IconButton.outlined(
                                  tooltip: 'Adjust Stock',
                                  icon: const Icon(Icons.tune_rounded),
                                  onPressed: () =>
                                      _showAdjustStockDialog(context, p),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddProductDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final skuCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'Staples');
    final unitCtrl = TextEditingController(text: 'kg');
    final costCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '10');
    final minCtrl = TextEditingController(text: '5');
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add New Product'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const ValueKey('prod_name_input'),
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Product Name *',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: skuCtrl,
                  decoration: const InputDecoration(labelText: 'SKU *'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: catCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: unitCtrl,
                        decoration: const InputDecoration(labelText: 'Unit'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Cost (₹)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('prod_price_input'),
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Sell (₹) *',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Opening Stock',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: minCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Min Stock',
                        ),
                      ),
                    ),
                  ],
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    dialogError!,
                    style: const TextStyle(
                      color: VyaparColors.error,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const ValueKey('save_product_dialog_btn'),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) {
                  setModalState(() => dialogError = 'Enter product name.');
                  return;
                }
                final sellRupees = double.tryParse(priceCtrl.text.trim()) ?? 0;
                if (sellRupees <= 0) {
                  setModalState(
                    () => dialogError = 'Enter a valid selling price > ₹0.',
                  );
                  return;
                }
                final costRupees =
                    double.tryParse(costCtrl.text.trim()) ?? sellRupees;
                try {
                  await ref
                      .read(shopControllerProvider.notifier)
                      .addProduct(
                        name: nameCtrl.text,
                        sku: skuCtrl.text.trim().isEmpty
                            ? nameCtrl.text.trim().toUpperCase().substring(
                                0,
                                nameCtrl.text.trim().length.clamp(1, 6),
                              )
                            : skuCtrl.text,
                        category: catCtrl.text,
                        unit: unitCtrl.text,
                        purchaseCostPaise: (costRupees * 100).round(),
                        sellingPricePaise: (sellRupees * 100).round(),
                        currentStock: double.tryParse(stockCtrl.text) ?? 0,
                        minStock: double.tryParse(minCtrl.text) ?? 5,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setModalState(() => dialogError = e.toString());
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAdjustStockDialog(
    BuildContext context,
    Product product,
  ) async {
    final qtyCtrl = TextEditingController(text: '10');
    var reason = 'PURCHASE_INWARD';
    var isAdd = true;
    String? dialogError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Adjust Stock • ${product.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('+ Add Stock'),
                    selected: isAdd,
                    onSelected: (_) => setModalState(() {
                      isAdd = true;
                      reason = 'PURCHASE_INWARD';
                    }),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('- Damage / Return'),
                    selected: !isAdd,
                    onSelected: (_) => setModalState(() {
                      isAdd = false;
                      reason = 'DAMAGED';
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Quantity (${product.unit})',
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(
                  dialogError!,
                  style: const TextStyle(
                    color: VyaparColors.error,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final qty = double.tryParse(qtyCtrl.text.trim()) ?? 0;
                if (qty <= 0) {
                  setModalState(() => dialogError = 'Enter quantity > 0.');
                  return;
                }
                try {
                  await ref
                      .read(shopControllerProvider.notifier)
                      .adjustProductStock(
                        productId: product.id,
                        deltaQty: isAdd ? qty : -qty,
                        reason: reason,
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  setModalState(() => dialogError = e.toString());
                }
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockMovementList extends StatelessWidget {
  const _StockMovementList({required this.movements});

  final List<StockMovement> movements;

  @override
  Widget build(BuildContext context) {
    if (movements.isEmpty) {
      return const VyaparEmptyState(
        icon: Icons.history_rounded,
        title: 'No Stock Movements Yet',
        message: 'Every sale, purchase, or damage adjustment is logged here.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: movements.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final m = movements[idx];
        final isPositive = m.deltaQty >= 0;
        return VyaparCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${m.productName} • ${m.reason}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '${m.previousStock} -> ${m.newStock} • ${DateFormat('d MMM, hh:mm a').format(m.createdAt)} • By ${m.createdByName}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: VyaparColors.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${isPositive ? '+' : ''}${m.deltaQty}',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: isPositive ? VyaparColors.success : VyaparColors.error,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
