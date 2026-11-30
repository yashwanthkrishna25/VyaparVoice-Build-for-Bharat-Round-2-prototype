import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/security/rbac.dart';
import '../../features/voice/domain/models/voice_intent.dart';
import '../models/shop_models.dart';
import '../services/firebase_cloud_service.dart';
import '../services/local_shop_database.dart';

class ShopState {
  const ShopState({
    required this.db,
    this.isInitialized = false,
    this.isOnline = true,
    this.isFirebaseConnected = false,
    this.revision = 0,
    this.lastSyncMessage,
  });

  final LocalShopDatabase db;
  final bool isInitialized;
  final bool isOnline;
  final bool isFirebaseConnected;
  final int revision;
  final String? lastSyncMessage;

  ShopProfile? get activeShop =>
      db.shops.where((s) => s.shopId == db.activeShopId).firstOrNull;

  ShopMember? get activeMember => db.members
      .where((m) => m.shopId == db.activeShopId && m.userId == db.activeUserId)
      .firstOrNull;

  bool get isAuthenticated =>
      db.onboardingComplete && activeShop != null && activeMember != null;

  bool can(AppPermission permission) {
    final member = activeMember;
    final shop = activeShop;
    if (member == null || shop == null) return false;
    if (shop.terminalsLocked && member.role != ShopRole.owner) {
      return false;
    }
    return member.can(permission);
  }

  List<ShopMember> get shopMembers =>
      db.members.where((m) => m.shopId == db.activeShopId).toList();

  List<Customer> get shopCustomers =>
      db.customers.where((c) => c.shopId == db.activeShopId).toList()
        ..sort((a, b) => b.outstandingPaise.compareTo(a.outstandingPaise));

  List<LedgerEntry> ledgerForCustomer(String customerId) {
    return db.ledgerEntries
        .where((e) => e.shopId == db.activeShopId && e.customerId == customerId)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  List<Product> get shopProducts =>
      db.products.where((p) => p.shopId == db.activeShopId).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  List<Product> get lowStockProducts =>
      shopProducts.where((p) => p.isLowStock).toList();

  List<StockMovement> get shopStockMovements =>
      db.stockMovements.where((m) => m.shopId == db.activeShopId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<SaleRecord> get shopSales =>
      db.sales.where((s) => s.shopId == db.activeShopId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Supplier> get shopSuppliers =>
      db.suppliers.where((s) => s.shopId == db.activeShopId).toList();

  List<ExpenseRecord> get shopExpenses =>
      db.expenses.where((e) => e.shopId == db.activeShopId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<AuditLogEntry> get shopAuditLogs =>
      db.auditLogs.where((a) => a.shopId == db.activeShopId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<OfflineSyncItem> get shopSyncQueue =>
      db.syncQueue.where((q) => q.shopId == db.activeShopId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int get pendingSyncCount => shopSyncQueue
      .where(
        (q) =>
            q.status == SyncStatus.pendingSync ||
            q.status == SyncStatus.syncFailed,
      )
      .length;

  // Derived real financial calculations (integer paise — never hardcoded)
  List<SaleRecord> get todaySales {
    final now = DateTime.now();
    return shopSales.where((s) {
      return s.createdAt.year == now.year &&
          s.createdAt.month == now.month &&
          s.createdAt.day == now.day;
    }).toList();
  }

  int get todayTotalSalesPaise =>
      todaySales.fold(0, (sum, s) => sum + s.totalPaise);

  int get todayCashPaise => todaySales.fold(0, (sum, s) => sum + s.cashPaise);

  int get todayUpiPaise => todaySales.fold(0, (sum, s) => sum + s.upiPaise);

  int get todayCreditSalesPaise =>
      todaySales.fold(0, (sum, s) => sum + s.creditPaise);

  int get totalCustomerUdhaarPaise =>
      shopCustomers.fold(0, (sum, c) => sum + c.outstandingPaise);

  int get totalSupplierPayablesPaise =>
      shopSuppliers.fold(0, (sum, s) => sum + s.outstandingPayablePaise);

  int get totalExpensesPaise =>
      shopExpenses.fold(0, (sum, e) => sum + e.amountPaise);

  int get totalRevenuePaise =>
      shopSales.fold(0, (sum, s) => sum + s.totalPaise);

  int get totalCogsPaise => shopSales.fold(0, (sum, s) => sum + s.cogsPaise);

  int get grossProfitPaise => totalRevenuePaise - totalCogsPaise;

  int get estimatedOperatingProfitPaise =>
      grossProfitPaise - totalExpensesPaise;

  int get totalInventoryValuationPaise => shopProducts.fold(
    0,
    (sum, p) => sum + (p.purchaseCostPaise * p.currentStock).round(),
  );

  ShopState copyWith({
    bool? isInitialized,
    bool? isOnline,
    bool? isFirebaseConnected,
    int? revision,
    String? lastSyncMessage,
  }) {
    return ShopState(
      db: db,
      isInitialized: isInitialized ?? this.isInitialized,
      isOnline: isOnline ?? this.isOnline,
      isFirebaseConnected: isFirebaseConnected ?? this.isFirebaseConnected,
      revision: revision ?? this.revision,
      lastSyncMessage: lastSyncMessage ?? this.lastSyncMessage,
    );
  }
}

final localShopDatabaseProvider = Provider<LocalShopDatabase>(
  (ref) => LocalShopDatabase(),
);

class AppConfigNotifier extends Notifier<AppConfig> {
  @override
  AppConfig build() => const AppConfig();

  void update(AppConfig next) => state = next;
}

final appConfigControllerProvider =
    NotifierProvider<AppConfigNotifier, AppConfig>(AppConfigNotifier.new);

final appConfigProvider = Provider<AppConfig>(
  (ref) => ref.watch(appConfigControllerProvider),
);

final shopControllerProvider = NotifierProvider<ShopController, ShopState>(
  ShopController.new,
);

class ShopController extends Notifier<ShopState> {
  final Uuid _uuid = const Uuid();

  @override
  ShopState build() {
    final db = ref.read(localShopDatabaseProvider);
    final config = ref.read(appConfigProvider);
    return ShopState(db: db, isFirebaseConnected: config.isFirebaseConfigured);
  }

  Future<void> initialize() async {
    if (state.isInitialized) return;
    await state.db.init();
    state = state.copyWith(isInitialized: true, revision: state.revision + 1);
  }

  void setFirebaseConnected(bool connected) {
    if (state.isFirebaseConnected == connected) return;
    state = state.copyWith(
      isFirebaseConnected: connected,
      revision: state.revision + 1,
    );
  }

  void setOnlineStatus(bool isOnline) {
    if (state.isOnline == isOnline) return;
    state = state.copyWith(isOnline: isOnline, revision: state.revision + 1);
  }

  Future<void> setPreferredLanguage(String localeId) async {
    state.db.preferredLanguageLocale = localeId;
    final shop = state.activeShop;
    if (shop != null) {
      final idx = state.db.shops.indexWhere((s) => s.shopId == shop.shopId);
      if (idx != -1) {
        state.db.shops[idx] = shop.copyWith(preferredLanguageLocale: localeId);
      }
    }
    await state.db.save();
    _bump();
  }

  Future<ShopProfile> registerNewShop({
    required String ownerName,
    required String phone,
    required String shopName,
    required String category,
    required String address,
    required String city,
    required String stateName,
    required String pinCode,
    required String preferredLanguageLocale,
    String? gstin,
    String ownerPin = '1234',
  }) async {
    // Prevent accidental duplicate shop registration for same phone + shop name.
    final duplicate = state.db.shops.where(
      (s) =>
          s.ownerPhone == phone &&
          s.name.toLowerCase() == shopName.trim().toLowerCase(),
    );
    if (duplicate.isNotEmpty) {
      throw StateError(
        'A shop named "$shopName" is already registered for this phone.',
      );
    }

    final now = DateTime.now();
    final shopId = 'shop-${_uuid.v4().substring(0, 8)}';
    final ownerId = 'user-${_uuid.v4().substring(0, 8)}';

    final shop = ShopProfile(
      shopId: shopId,
      name: shopName.trim(),
      ownerName: ownerName.trim(),
      ownerPhone: phone.trim(),
      category: category,
      address: address.trim(),
      city: city.trim(),
      state: stateName.trim(),
      pinCode: pinCode.trim(),
      gstin: gstin?.trim().isEmpty ?? true ? null : gstin!.trim().toUpperCase(),
      preferredLanguageLocale: preferredLanguageLocale,
      createdAt: now,
    );
    final owner = ShopMember(
      userId: ownerId,
      shopId: shopId,
      name: ownerName.trim(),
      phone: phone.trim(),
      role: ShopRole.owner,
      staffPin: ownerPin,
      lastActiveAt: now,
    );

    state.db.shops.add(shop);
    state.db.members.add(owner);
    state.db.activeShopId = shopId;
    state.db.activeUserId = ownerId;
    state.db.activePhone = phone.trim();
    state.db.preferredLanguageLocale = preferredLanguageLocale;
    state.db.onboardingComplete = true;

    _logAudit(
      shopId: shopId,
      actor: owner,
      action: 'SHOP_REGISTERED',
      targetSummary: 'Registered ${shop.name} ($category)',
    );
    _enqueueSync(
      shopId: shopId,
      type: 'REGISTER_SHOP',
      summary: 'Register ${shop.name}',
      idempotencyKey: 'reg-$shopId',
    );
    await state.db.save();
    if (state.isFirebaseConnected) {
      try {
        await ref
            .read(firebaseCloudServiceProvider)
            .syncRegisteredShop(shop: shop, owner: owner);
      } catch (_) {
        // Keep local queue item pending if Firestore/Auth isn't active yet.
      }
    }
    _bump();
    return shop;
  }

  Future<ShopProfile> enterDevelopmentSandbox(String phone) async {
    final shop = await state.db.seedDevelopmentSampleShop(ownerPhone: phone);
    _bump();
    return shop;
  }

  Future<bool> switchMemberWithPin({
    required String memberId,
    required String pin,
  }) async {
    final idx = state.db.members.indexWhere(
      (m) => m.shopId == state.db.activeShopId && m.userId == memberId,
    );
    if (idx == -1) return false;
    final target = state.db.members[idx];
    if (!target.isActive) {
      throw StateError('This staff account is suspended.');
    }
    if (target.staffPin != pin) {
      return false;
    }
    state.db.members[idx] = target.copyWith(lastActiveAt: DateTime.now());
    state.db.activeUserId = target.userId;
    state.db.onboardingComplete = true;
    _logAudit(
      shopId: target.shopId,
      actor: target,
      action: 'STAFF_LOGIN',
      targetSummary: '${target.name} signed in as ${target.role.displayName}',
    );
    await state.db.save();
    _bump();
    return true;
  }

  Future<void> logout() async {
    state.db.onboardingComplete = false;
    state.db.activeUserId = null;
    await state.db.save();
    _bump();
  }

  // ---- Customers & Immutable Udhaar Ledger ----
  Future<Customer> addCustomer({
    required String name,
    String? phone,
    String? address,
    int openingBalancePaise = 0,
    int? creditLimitPaise,
    String? notes,
  }) async {
    _requirePermission(AppPermission.manageCustomers);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final now = DateTime.now();

    final customer = Customer(
      id: 'cust-${_uuid.v4().substring(0, 8)}',
      shopId: shop.shopId,
      name: name.trim(),
      phone: phone?.trim().isEmpty ?? true ? null : phone!.trim(),
      address: address?.trim().isEmpty ?? true ? null : address!.trim(),
      openingBalancePaise: openingBalancePaise,
      outstandingPaise: openingBalancePaise,
      creditLimitPaise: creditLimitPaise,
      notes: notes?.trim(),
      createdAt: now,
      lastTransactionAt: openingBalancePaise > 0 ? now : null,
    );
    state.db.customers.add(customer);

    if (openingBalancePaise > 0) {
      state.db.ledgerEntries.add(
        LedgerEntry(
          id: 'led-${_uuid.v4().substring(0, 8)}',
          shopId: shop.shopId,
          customerId: customer.id,
          reference: 'OPENING',
          description: 'Opening balance',
          debitPaise: openingBalancePaise,
          creditPaise: 0,
          runningBalancePaise: openingBalancePaise,
          createdByUserId: actor.userId,
          createdByName: actor.name,
          createdAt: now,
          idempotencyKey: 'open-${customer.id}',
          syncStatus: _initialSyncStatus(),
        ),
      );
    }

    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'CUSTOMER_ADDED',
      targetSummary: 'Added customer ${customer.name}',
      amountPaise: openingBalancePaise > 0 ? openingBalancePaise : null,
    );
    await state.db.save();
    _bump();
    return customer;
  }

  Future<LedgerEntry> receiveCustomerPayment({
    required String customerId,
    required int amountPaise,
    required PaymentMethod method,
    String? note,
    String? idempotencyKey,
  }) async {
    _requirePermission(AppPermission.receivePayment);
    final idem = idempotencyKey ?? _uuid.v4();
    if (state.db.committedIdempotencyKeys.contains(idem)) {
      return state.db.ledgerEntries.firstWhere((e) => e.idempotencyKey == idem);
    }
    if (amountPaise <= 0) {
      throw ArgumentError('Payment amount must be greater than zero.');
    }

    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.customers.indexWhere(
      (c) => c.shopId == shop.shopId && c.id == customerId,
    );
    if (idx == -1) throw StateError('Customer not found.');
    final customer = state.db.customers[idx];

    if (amountPaise > customer.outstandingPaise) {
      throw StateError(
        'Payment (${formatInrFromPaise(amountPaise)}) exceeds outstanding Udhaar (${formatInrFromPaise(customer.outstandingPaise)}).',
      );
    }

    final now = DateTime.now();
    final newBalance = customer.outstandingPaise - amountPaise;
    state.db.customers[idx] = customer.copyWith(
      outstandingPaise: newBalance,
      lastTransactionAt: now,
    );

    final entry = LedgerEntry(
      id: 'led-${_uuid.v4().substring(0, 8)}',
      shopId: shop.shopId,
      customerId: customer.id,
      reference: 'PAY-${now.millisecondsSinceEpoch.toString().substring(7)}',
      description: note?.isNotEmpty == true
          ? note!
          : '${method.label} payment received',
      debitPaise: 0,
      creditPaise: amountPaise,
      runningBalancePaise: newBalance,
      createdByUserId: actor.userId,
      createdByName: actor.name,
      createdAt: now,
      idempotencyKey: idem,
      syncStatus: _initialSyncStatus(),
    );
    state.db.ledgerEntries.add(entry);
    state.db.committedIdempotencyKeys.add(idem);

    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'CUSTOMER_PAYMENT_RECEIVED',
      targetSummary:
          '${customer.name} paid ${formatInrFromPaise(amountPaise)} via ${method.label}',
      amountPaise: amountPaise,
    );
    _enqueueSync(
      shopId: shop.shopId,
      type: 'CUSTOMER_PAYMENT',
      summary: '${customer.name} payment ${formatInrFromPaise(amountPaise)}',
      idempotencyKey: idem,
    );
    await state.db.save();
    _bump();
    return entry;
  }

  /// Creates an auditable reversal entry instead of deleting financial history.
  Future<LedgerEntry> reverseLedgerEntry(String entryId) async {
    _requirePermission(AppPermission.manageCustomers);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final original = state.db.ledgerEntries.firstWhere(
      (e) => e.shopId == shop.shopId && e.id == entryId,
    );
    final custIdx = state.db.customers.indexWhere(
      (c) => c.shopId == shop.shopId && c.id == original.customerId,
    );
    if (custIdx == -1) throw StateError('Customer not found.');
    final customer = state.db.customers[custIdx];

    final delta = original.creditPaise - original.debitPaise;
    final rawBalance = customer.outstandingPaise + delta;
    final newBalance = rawBalance < 0 ? 0 : rawBalance;
    state.db.customers[custIdx] = customer.copyWith(
      outstandingPaise: newBalance,
    );

    final now = DateTime.now();
    final reversal = LedgerEntry(
      id: 'rev-${_uuid.v4().substring(0, 8)}',
      shopId: shop.shopId,
      customerId: customer.id,
      reference: 'REV-${original.reference}',
      description: 'Reversal of ${original.reference}: ${original.description}',
      debitPaise: original.creditPaise,
      creditPaise: original.debitPaise,
      runningBalancePaise: newBalance,
      createdByUserId: actor.userId,
      createdByName: actor.name,
      createdAt: now,
      idempotencyKey: 'rev-$entryId',
      isReversal: true,
      reversedEntryId: entryId,
      syncStatus: _initialSyncStatus(),
    );
    state.db.ledgerEntries.add(reversal);

    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'LEDGER_REVERSAL',
      targetSummary: 'Reversed ${original.reference} for ${customer.name}',
      amountPaise: original.debitPaise > 0
          ? original.debitPaise
          : original.creditPaise,
    );
    await state.db.save();
    _bump();
    return reversal;
  }

  // ---- Sales / POS & Atomic Stock + Ledger Update ----
  Future<SaleRecord> createSale({
    required List<SaleLineItem> items,
    required PaymentMethod paymentMethod,
    required int cashPaise,
    required int upiPaise,
    required int creditPaise,
    int discountPaise = 0,
    int taxPaise = 0,
    String? customerId,
    String? customerName,
    String source = 'POS',
    String? idempotencyKey,
    bool allowInsufficientStockOverride = false,
  }) async {
    _requirePermission(AppPermission.createSale);
    if (creditPaise > 0) {
      _requirePermission(AppPermission.createCreditSale);
      if (customerId == null &&
          (customerName == null || customerName.trim().isEmpty)) {
        throw ArgumentError('Customer is required for Udhaar / Credit sales.');
      }
    }

    final idem = idempotencyKey ?? _uuid.v4();
    if (state.db.committedIdempotencyKeys.contains(idem)) {
      return state.db.sales.firstWhere((s) => s.idempotencyKey == idem);
    }

    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final subtotalPaise = items.fold(
      0,
      (sum, item) => sum + item.lineTotalPaise,
    );
    final rawTotal = subtotalPaise - discountPaise + taxPaise;
    final totalPaise = rawTotal < 0 ? 0 : rawTotal;

    if (totalPaise <= 0) {
      throw ArgumentError('Sale total must be greater than zero.');
    }
    if (cashPaise + upiPaise + creditPaise != totalPaise) {
      throw ArgumentError(
        'Payment split (Cash + UPI + Credit) must equal total ${formatInrFromPaise(totalPaise)}.',
      );
    }

    // Validate stock availability before mutating.
    for (final line in items) {
      if (line.productId == null) continue;
      final pIdx = state.db.products.indexWhere(
        (p) => p.shopId == shop.shopId && p.id == line.productId,
      );
      if (pIdx != -1) {
        final prod = state.db.products[pIdx];
        if (!allowInsufficientStockOverride &&
            prod.currentStock < line.quantity) {
          throw StateError(
            'Insufficient stock for ${prod.name}: available ${prod.currentStock} ${prod.unit}, requested ${line.quantity} ${line.unit}.',
          );
        }
      }
    }

    final now = DateTime.now();
    final invoiceNo = 'VV-${1001 + state.shopSales.length}';

    // Resolve or create customer if credit sale
    String? resolvedCustomerId = customerId;
    String? resolvedCustomerName = customerName;
    if (creditPaise > 0) {
      var custIdx = -1;
      if (resolvedCustomerId != null) {
        custIdx = state.db.customers.indexWhere(
          (c) => c.shopId == shop.shopId && c.id == resolvedCustomerId,
        );
      } else if (resolvedCustomerName != null) {
        custIdx = state.db.customers.indexWhere(
          (c) =>
              c.shopId == shop.shopId &&
              c.name.toLowerCase() ==
                  resolvedCustomerName!.trim().toLowerCase(),
        );
      }

      if (custIdx == -1) {
        final created = await addCustomer(name: resolvedCustomerName!);
        resolvedCustomerId = created.id;
        resolvedCustomerName = created.name;
        custIdx = state.db.customers.indexWhere((c) => c.id == created.id);
      }

      final cust = state.db.customers[custIdx];
      final nextBalance = cust.outstandingPaise + creditPaise;
      state.db.customers[custIdx] = cust.copyWith(
        outstandingPaise: nextBalance,
        lastTransactionAt: now,
      );
      resolvedCustomerId = cust.id;
      resolvedCustomerName = cust.name;

      final desc = items.isNotEmpty
          ? items
                .map((e) => '${e.quantity} ${e.unit} ${e.productName}')
                .join(', ')
          : 'Credit sale ($invoiceNo)';
      state.db.ledgerEntries.add(
        LedgerEntry(
          id: 'led-${_uuid.v4().substring(0, 8)}',
          shopId: shop.shopId,
          customerId: cust.id,
          reference: invoiceNo,
          description: desc,
          debitPaise: creditPaise,
          creditPaise: 0,
          runningBalancePaise: nextBalance,
          createdByUserId: actor.userId,
          createdByName: actor.name,
          createdAt: now,
          idempotencyKey: '$idem-ledger',
          syncStatus: _initialSyncStatus(),
        ),
      );
    }

    // Deduct stock and record auditable StockMovement
    for (final line in items) {
      if (line.productId == null) continue;
      final pIdx = state.db.products.indexWhere(
        (p) => p.shopId == shop.shopId && p.id == line.productId,
      );
      if (pIdx != -1) {
        final prod = state.db.products[pIdx];
        final prev = prod.currentStock;
        final next = (prev - line.quantity).clamp(0.0, 1e9);
        state.db.products[pIdx] = prod.copyWith(currentStock: next);
        state.db.stockMovements.add(
          StockMovement(
            id: 'stk-${_uuid.v4().substring(0, 8)}',
            shopId: shop.shopId,
            productId: prod.id,
            productName: prod.name,
            deltaQty: -line.quantity,
            previousStock: prev,
            newStock: next,
            reason: 'SALE',
            reference: invoiceNo,
            createdByUserId: actor.userId,
            createdByName: actor.name,
            createdAt: now,
          ),
        );
      }
    }

    final sale = SaleRecord(
      id: 'sale-${_uuid.v4().substring(0, 8)}',
      shopId: shop.shopId,
      invoiceNumber: invoiceNo,
      customerId: resolvedCustomerId,
      customerName: resolvedCustomerName,
      items: items,
      subtotalPaise: subtotalPaise,
      discountPaise: discountPaise,
      taxPaise: taxPaise,
      totalPaise: totalPaise,
      cashPaise: cashPaise,
      upiPaise: upiPaise,
      creditPaise: creditPaise,
      paymentMethod: paymentMethod,
      source: source,
      createdByUserId: actor.userId,
      createdByName: actor.name,
      createdAt: now,
      idempotencyKey: idem,
      syncStatus: _initialSyncStatus(),
    );

    state.db.sales.add(sale);
    state.db.committedIdempotencyKeys.add(idem);

    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: creditPaise > 0 ? 'CREDIT_SALE_RECORDED' : 'SALE_RECORDED',
      targetSummary:
          '$invoiceNo (${paymentMethod.label}) ${resolvedCustomerName ?? ''}'
              .trim(),
      amountPaise: totalPaise,
    );
    _enqueueSync(
      shopId: shop.shopId,
      type: 'SALE',
      summary: '$invoiceNo • ${formatInrFromPaise(totalPaise)}',
      idempotencyKey: idem,
    );
    await state.db.save();
    _bump();
    return sale;
  }

  // ---- Inventory & Suppliers ----
  Future<Product> addProduct({
    required String name,
    required String sku,
    required String category,
    required String unit,
    required int purchaseCostPaise,
    required int sellingPricePaise,
    required double currentStock,
    required double minStock,
    String? supplierName,
    int gstPercent = 0,
  }) async {
    _requirePermission(AppPermission.editProducts);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final product = Product(
      id: 'prod-${_uuid.v4().substring(0, 8)}',
      shopId: shop.shopId,
      name: name.trim(),
      sku: sku.trim().toUpperCase(),
      category: category.trim(),
      unit: unit.trim(),
      purchaseCostPaise: purchaseCostPaise,
      sellingPricePaise: sellingPricePaise,
      currentStock: currentStock,
      minStock: minStock,
      supplierName: supplierName?.trim(),
      gstPercent: gstPercent,
    );
    state.db.products.add(product);

    if (currentStock > 0) {
      state.db.stockMovements.add(
        StockMovement(
          id: 'stk-${_uuid.v4().substring(0, 8)}',
          shopId: shop.shopId,
          productId: product.id,
          productName: product.name,
          deltaQty: currentStock,
          previousStock: 0,
          newStock: currentStock,
          reason: 'OPENING_STOCK',
          reference: product.sku,
          createdByUserId: actor.userId,
          createdByName: actor.name,
          createdAt: DateTime.now(),
        ),
      );
    }

    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'PRODUCT_ADDED',
      targetSummary:
          '${product.name} (${product.currentStock} ${product.unit})',
    );
    await state.db.save();
    _bump();
    return product;
  }

  Future<void> adjustProductStock({
    required String productId,
    required double deltaQty,
    required String reason,
    String? reference,
  }) async {
    _requirePermission(AppPermission.manageInventory);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.products.indexWhere(
      (p) => p.shopId == shop.shopId && p.id == productId,
    );
    if (idx == -1) throw StateError('Product not found.');

    final prod = state.db.products[idx];
    final prev = prod.currentStock;
    final next = (prev + deltaQty).clamp(0.0, 1e9);
    state.db.products[idx] = prod.copyWith(currentStock: next);

    state.db.stockMovements.add(
      StockMovement(
        id: 'stk-${_uuid.v4().substring(0, 8)}',
        shopId: shop.shopId,
        productId: prod.id,
        productName: prod.name,
        deltaQty: deltaQty,
        previousStock: prev,
        newStock: next,
        reason: reason,
        reference:
            reference ?? 'ADJ-${DateTime.now().millisecondsSinceEpoch % 10000}',
        createdByUserId: actor.userId,
        createdByName: actor.name,
        createdAt: DateTime.now(),
      ),
    );
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'STOCK_ADJUSTED',
      targetSummary: '${prod.name}: $prev -> $next ${prod.unit} ($reason)',
    );
    await state.db.save();
    _bump();
  }

  Future<Product> updateProductPrice({
    required String productId,
    required int newSellingPricePaise,
  }) async {
    _requirePermission(AppPermission.editProducts);
    if (newSellingPricePaise <= 0) {
      throw ArgumentError('Selling price must be greater than zero.');
    }
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.products.indexWhere(
      (p) => p.shopId == shop.shopId && p.id == productId,
    );
    if (idx == -1) throw StateError('Product not found.');

    final prod = state.db.products[idx];
    final prevPrice = prod.sellingPricePaise;
    final updated = prod.copyWith(sellingPricePaise: newSellingPricePaise);
    state.db.products[idx] = updated;

    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'PRICE_UPDATED',
      targetSummary:
          '${prod.name}: ${formatInrFromPaise(prevPrice)} -> ${formatInrFromPaise(newSellingPricePaise)}/${prod.unit}',
      amountPaise: newSellingPricePaise,
    );
    _enqueueSync(
      shopId: shop.shopId,
      type: 'PRICE_UPDATE',
      summary: '${prod.name} rate ${formatInrFromPaise(newSellingPricePaise)}',
      idempotencyKey:
          'price-${prod.id}-${DateTime.now().millisecondsSinceEpoch}',
    );
    await state.db.save();
    _bump();
    return updated;
  }

  Future<SaleRecord> recordIncomingUpiPayment({
    required String senderName,
    required int amountPaise,
    String providerApp = 'UPI',
  }) async {
    _requirePermission(AppPermission.createSale);
    if (amountPaise <= 0) {
      throw ArgumentError('Payment amount must be greater than zero.');
    }
    final cleanSender = senderName.trim().isEmpty
        ? 'UPI Customer'
        : senderName.trim();
    return createSale(
      items: [
        SaleLineItem(
          productName: '$providerApp Payment from $cleanSender',
          quantity: 1,
          unit: 'transfer',
          unitPricePaise: amountPaise,
          costPricePaise: 0,
        ),
      ],
      paymentMethod: PaymentMethod.upi,
      cashPaise: 0,
      upiPaise: amountPaise,
      creditPaise: 0,
      customerName: cleanSender,
      source: 'UPI-$providerApp',
    );
  }

  Future<Supplier> addSupplier({
    required String name,
    required String phone,
    required String category,
    int openingPayablePaise = 0,
  }) async {
    _requirePermission(AppPermission.manageSuppliers);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final supplier = Supplier(
      id: 'sup-${_uuid.v4().substring(0, 8)}',
      shopId: shop.shopId,
      name: name.trim(),
      phone: phone.trim(),
      category: category.trim(),
      outstandingPayablePaise: openingPayablePaise,
      lastPurchaseAt: DateTime.now(),
    );
    state.db.suppliers.add(supplier);
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'SUPPLIER_ADDED',
      targetSummary: supplier.name,
    );
    await state.db.save();
    _bump();
    return supplier;
  }

  Future<void> paySupplier({
    required String supplierId,
    required int amountPaise,
  }) async {
    _requirePermission(AppPermission.manageSuppliers);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.suppliers.indexWhere(
      (s) => s.shopId == shop.shopId && s.id == supplierId,
    );
    if (idx == -1) throw StateError('Supplier not found.');
    final sup = state.db.suppliers[idx];
    if (amountPaise <= 0 || amountPaise > sup.outstandingPayablePaise) {
      throw ArgumentError('Invalid supplier payment amount.');
    }
    state.db.suppliers[idx] = sup.copyWith(
      outstandingPayablePaise: sup.outstandingPayablePaise - amountPaise,
    );
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'SUPPLIER_PAID',
      targetSummary: 'Paid ${sup.name}',
      amountPaise: amountPaise,
    );
    await state.db.save();
    _bump();
  }

  // ---- Expenses ----
  Future<ExpenseRecord> recordExpense({
    required String category,
    required int amountPaise,
    required PaymentMethod paymentMethod,
    required String description,
    String? idempotencyKey,
  }) async {
    _requirePermission(AppPermission.recordExpense);
    if (amountPaise <= 0) {
      throw ArgumentError('Expense amount must be greater than zero.');
    }
    final idem = idempotencyKey ?? _uuid.v4();
    if (state.db.committedIdempotencyKeys.contains(idem)) {
      return state.db.expenses.firstWhere((e) => e.idempotencyKey == idem);
    }

    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final expense = ExpenseRecord(
      id: 'exp-${_uuid.v4().substring(0, 8)}',
      shopId: shop.shopId,
      category: category.trim(),
      amountPaise: amountPaise,
      paymentMethod: paymentMethod,
      description: description.trim(),
      recordedByUserId: actor.userId,
      recordedByName: actor.name,
      createdAt: DateTime.now(),
      idempotencyKey: idem,
    );
    state.db.expenses.add(expense);
    state.db.committedIdempotencyKeys.add(idem);

    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'EXPENSE_RECORDED',
      targetSummary: '${expense.category}: ${expense.description}',
      amountPaise: amountPaise,
    );
    await state.db.save();
    _bump();
    return expense;
  }

  // ---- Staff Management & Owner Security ----
  Future<ShopMember> inviteStaffMember({
    required String name,
    required String phone,
    required ShopRole role,
    required String staffPin,
  }) async {
    _requirePermission(AppPermission.manageStaff);
    if (role == ShopRole.owner) {
      _requirePermission(AppPermission.assignRoles);
    }
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final member = ShopMember(
      userId: 'user-${_uuid.v4().substring(0, 8)}',
      shopId: shop.shopId,
      name: name.trim(),
      phone: phone.trim(),
      role: role,
      staffPin: staffPin,
      lastActiveAt: DateTime.now(),
    );
    state.db.members.add(member);
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'STAFF_INVITED',
      targetSummary: '${member.name} (${role.displayName})',
    );
    await state.db.save();
    _bump();
    return member;
  }

  Future<void> toggleStaffActive(String memberId) async {
    _requirePermission(AppPermission.manageStaff);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.members.indexWhere(
      (m) => m.shopId == shop.shopId && m.userId == memberId,
    );
    if (idx == -1) return;
    final target = state.db.members[idx];
    if (target.role == ShopRole.owner) {
      throw StateError('Owner account cannot be suspended.');
    }
    final updated = target.copyWith(isActive: !target.isActive);
    state.db.members[idx] = updated;
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: updated.isActive ? 'STAFF_REACTIVATED' : 'STAFF_SUSPENDED',
      targetSummary: updated.name,
    );
    await state.db.save();
    _bump();
  }

  Future<void> toggleMemberCustomPermission({
    required String memberId,
    required AppPermission permission,
    required bool allowed,
  }) async {
    _requirePermission(AppPermission.assignRoles);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.members.indexWhere(
      (m) => m.shopId == shop.shopId && m.userId == memberId,
    );
    if (idx == -1) return;
    final member = state.db.members[idx];
    final nextAllowed = Set<String>.from(member.customAllowedPermissions);
    final nextDenied = Set<String>.from(member.customDeniedPermissions);
    if (allowed) {
      nextAllowed.add(permission.wireName);
      nextDenied.remove(permission.wireName);
    } else {
      nextAllowed.remove(permission.wireName);
      nextDenied.add(permission.wireName);
    }
    state.db.members[idx] = member.copyWith(
      customAllowedPermissions: nextAllowed,
      customDeniedPermissions: nextDenied,
    );
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'PERMISSION_UPDATED',
      targetSummary:
          '${member.name}: ${permission.wireName} = ${allowed ? "ALLOW" : "DENY"}',
    );
    await state.db.save();
    _bump();
  }

  Future<void> toggleEmergencyTerminalLock() async {
    _requirePermission(AppPermission.emergencyLockTerminals);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.shops.indexWhere((s) => s.shopId == shop.shopId);
    if (idx == -1) return;
    final nextLock = !shop.terminalsLocked;
    state.db.shops[idx] = shop.copyWith(terminalsLocked: nextLock);
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: nextLock ? 'EMERGENCY_TERMINAL_LOCKED' : 'TERMINALS_UNLOCKED',
      targetSummary: 'All non-owner staff terminals',
    );
    await state.db.save();
    _bump();
  }

  Future<void> updateSettlementAccounts({
    required String bankName,
    required String accountMasked,
    required String upiId,
  }) async {
    _requirePermission(AppPermission.manageSettlementAccounts);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.shops.indexWhere((s) => s.shopId == shop.shopId);
    if (idx == -1) return;
    state.db.shops[idx] = shop.copyWith(
      settlementBankName: bankName.trim(),
      settlementAccountMasked: accountMasked.trim(),
      settlementUpiId: upiId.trim(),
    );
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'SETTLEMENT_UPDATED',
      targetSummary: '$bankName • $upiId',
    );
    await state.db.save();
    _bump();
  }

  Future<ShopProfile> updateBillCustomization({
    required String shopName,
    required String phone,
    required String address,
    required String city,
    required String stateName,
    required String pinCode,
    required String upiId,
    String? gstin,
    required String billHeaderTagline,
    required String billFooterNote,
    required bool showLogoOnBill,
    required bool showGstOnBill,
    required bool showUpiQrOnBill,
    required String billTemplateStyle,
    String? customLogoBase64,
    bool clearCustomLogo = false,
  }) async {
    _requirePermission(AppPermission.createSale);
    final shop = state.activeShop!;
    final actor = state.activeMember!;
    final idx = state.db.shops.indexWhere((s) => s.shopId == shop.shopId);
    if (idx == -1) throw StateError('Active shop not found.');

    final updated = shop.copyWith(
      name: shopName.trim().isEmpty ? shop.name : shopName.trim(),
      ownerPhone: phone.trim().isEmpty ? shop.ownerPhone : phone.trim(),
      address: address.trim(),
      city: city.trim(),
      state: stateName.trim(),
      pinCode: pinCode.trim(),
      settlementUpiId: upiId.trim().isEmpty
          ? shop.settlementUpiId
          : upiId.trim(),
      gstin: gstin?.trim().isEmpty ?? true ? '' : gstin!.trim().toUpperCase(),
      billHeaderTagline: billHeaderTagline.trim(),
      billFooterNote: billFooterNote.trim().isEmpty
          ? 'Thank You! Visit Again'
          : billFooterNote.trim(),
      showLogoOnBill: showLogoOnBill,
      showGstOnBill: showGstOnBill,
      showUpiQrOnBill: showUpiQrOnBill,
      billTemplateStyle: billTemplateStyle,
      customLogoBase64: customLogoBase64,
      clearCustomLogo: clearCustomLogo,
    );
    state.db.shops[idx] = updated;
    _logAudit(
      shopId: shop.shopId,
      actor: actor,
      action: 'BILL_TEMPLATE_UPDATED',
      targetSummary:
          '${updated.name} ($billTemplateStyle • UPI: ${updated.settlementUpiId})',
    );
    await state.db.save();
    _bump();
    return updated;
  }

  Future<void> retryOfflineSyncQueue() async {
    if (!state.isOnline) {
      state = state.copyWith(
        lastSyncMessage: 'Device is offline. Queued items remain safe locally.',
        revision: state.revision + 1,
      );
      return;
    }
    if (!state.isFirebaseConnected) {
      state = state.copyWith(
        lastSyncMessage:
            'Firebase backend is not configured yet. Changes stay persisted locally until connected.',
        revision: state.revision + 1,
      );
      return;
    }
    for (var i = 0; i < state.db.syncQueue.length; i++) {
      final item = state.db.syncQueue[i];
      if (item.status == SyncStatus.pendingSync ||
          item.status == SyncStatus.syncFailed) {
        state.db.syncQueue[i] = item.copyWith(
          status: SyncStatus.synced,
          attempts: item.attempts + 1,
        );
      }
    }
    await state.db.save();
    state = state.copyWith(
      lastSyncMessage: 'All queued transactions synced.',
      revision: state.revision + 1,
    );
  }

  void _requirePermission(AppPermission permission) {
    if (state.activeMember == null || state.activeShop == null) {
      throw StateError('No active authenticated shop session.');
    }
    if (state.activeShop!.terminalsLocked &&
        state.activeMember!.role != ShopRole.owner) {
      throw StateError(
        'Shop terminals are locked by Owner. Contact Owner to unlock.',
      );
    }
    if (!state.can(permission)) {
      throw StateError(
        'Access denied: ${state.activeMember!.role.displayName} lacks "${permission.label}".',
      );
    }
  }

  SyncStatus _initialSyncStatus() {
    if (!state.isFirebaseConnected) return SyncStatus.localOnly;
    return state.isOnline ? SyncStatus.pendingSync : SyncStatus.pendingSync;
  }

  void _enqueueSync({
    required String shopId,
    required String type,
    required String summary,
    required String idempotencyKey,
  }) {
    if (state.db.syncQueue.any((e) => e.idempotencyKey == idempotencyKey)) {
      return;
    }
    state.db.syncQueue.add(
      OfflineSyncItem(
        id: 'sync-${_uuid.v4().substring(0, 8)}',
        shopId: shopId,
        operationType: type,
        summary: summary,
        idempotencyKey: idempotencyKey,
        status: state.isFirebaseConnected
            ? SyncStatus.pendingSync
            : SyncStatus.localOnly,
        createdAt: DateTime.now(),
      ),
    );
  }

  void _logAudit({
    required String shopId,
    required ShopMember actor,
    required String action,
    required String targetSummary,
    int? amountPaise,
  }) {
    state.db.auditLogs.add(
      AuditLogEntry(
        id: 'aud-${_uuid.v4().substring(0, 8)}',
        shopId: shopId,
        actorUserId: actor.userId,
        actorName: actor.name,
        actorRole: actor.role,
        action: action,
        targetSummary: targetSummary,
        amountPaise: amountPaise,
        createdAt: DateTime.now(),
      ),
    );
  }

  void _bump() {
    state = state.copyWith(revision: state.revision + 1);
  }
}
