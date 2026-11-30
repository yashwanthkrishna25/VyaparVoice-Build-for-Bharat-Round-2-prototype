import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../core/security/rbac.dart';
import '../models/shop_models.dart';

/// Persistent local multi-tenant store backed by SharedPreferences.
///
/// Works identically across Android, Flutter Web, Desktop, and tests.
/// Tracks shop-scoped tenants, members, customers, immutable ledger entries,
/// products, stock movements, sales, suppliers, expenses, audit logs, and
/// offline sync items without fabricating cloud sync state.
class LocalShopDatabase {
  LocalShopDatabase([this._prefs]);

  static const String _storageKey = 'vyapar_voice_db_v1';
  static const int currentSchemaVersion = 1;
  final Uuid _uuid = const Uuid();
  SharedPreferences? _prefs;

  String? activeUserId;
  String? activeShopId;
  String? activePhone;
  String preferredLanguageLocale = 'hi-IN';
  bool onboardingComplete = false;

  final List<ShopProfile> shops = [];
  final List<ShopMember> members = [];
  final List<Customer> customers = [];
  final List<LedgerEntry> ledgerEntries = [];
  final List<Product> products = [];
  final List<StockMovement> stockMovements = [];
  final List<SaleRecord> sales = [];
  final List<Supplier> suppliers = [];
  final List<ExpenseRecord> expenses = [];
  final List<AuditLogEntry> auditLogs = [];
  final List<OfflineSyncItem> syncQueue = [];
  final Set<String> committedIdempotencyKeys = {};

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;

    final map = jsonDecode(raw) as Map<String, dynamic>;
    activeUserId = map['activeUserId'] as String?;
    activeShopId = map['activeShopId'] as String?;
    activePhone = map['activePhone'] as String?;
    preferredLanguageLocale =
        (map['preferredLanguageLocale'] as String?) ?? 'hi-IN';
    onboardingComplete = (map['onboardingComplete'] as bool?) ?? false;

    shops
      ..clear()
      ..addAll(
        ((map['shops'] as List?) ?? []).map(
          (e) => ShopProfile.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    members
      ..clear()
      ..addAll(
        ((map['members'] as List?) ?? []).map(
          (e) => ShopMember.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    customers
      ..clear()
      ..addAll(
        ((map['customers'] as List?) ?? []).map(
          (e) => Customer.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    ledgerEntries
      ..clear()
      ..addAll(
        ((map['ledgerEntries'] as List?) ?? []).map(
          (e) => LedgerEntry.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    products
      ..clear()
      ..addAll(
        ((map['products'] as List?) ?? []).map(
          (e) => Product.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    stockMovements
      ..clear()
      ..addAll(
        ((map['stockMovements'] as List?) ?? []).map(
          (e) => StockMovement.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    sales
      ..clear()
      ..addAll(
        ((map['sales'] as List?) ?? []).map(
          (e) => SaleRecord.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    suppliers
      ..clear()
      ..addAll(
        ((map['suppliers'] as List?) ?? []).map(
          (e) => Supplier.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    expenses
      ..clear()
      ..addAll(
        ((map['expenses'] as List?) ?? []).map(
          (e) => ExpenseRecord.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    auditLogs
      ..clear()
      ..addAll(
        ((map['auditLogs'] as List?) ?? []).map(
          (e) => AuditLogEntry.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    syncQueue
      ..clear()
      ..addAll(
        ((map['syncQueue'] as List?) ?? []).map(
          (e) => OfflineSyncItem.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    committedIdempotencyKeys
      ..clear()
      ..addAll(
        ((map['committedIdempotencyKeys'] as List?) ?? []).map(
          (e) => e.toString(),
        ),
      );
  }

  Future<void> save() async {
    _prefs ??= await SharedPreferences.getInstance();
    final payload = {
      'schemaVersion': currentSchemaVersion,
      'activeUserId': activeUserId,
      'activeShopId': activeShopId,
      'activePhone': activePhone,
      'preferredLanguageLocale': preferredLanguageLocale,
      'onboardingComplete': onboardingComplete,
      'shops': shops.map((e) => e.toJson()).toList(),
      'members': members.map((e) => e.toJson()).toList(),
      'customers': customers.map((e) => e.toJson()).toList(),
      'ledgerEntries': ledgerEntries.map((e) => e.toJson()).toList(),
      'products': products.map((e) => e.toJson()).toList(),
      'stockMovements': stockMovements.map((e) => e.toJson()).toList(),
      'sales': sales.map((e) => e.toJson()).toList(),
      'suppliers': suppliers.map((e) => e.toJson()).toList(),
      'expenses': expenses.map((e) => e.toJson()).toList(),
      'auditLogs': auditLogs.map((e) => e.toJson()).toList(),
      'syncQueue': syncQueue.map((e) => e.toJson()).toList(),
      'committedIdempotencyKeys': committedIdempotencyKeys.toList(),
    };
    await _prefs!.setString(_storageKey, jsonEncode(payload));
  }

  Future<void> clearAll() async {
    activeUserId = null;
    activeShopId = null;
    activePhone = null;
    onboardingComplete = false;
    shops.clear();
    members.clear();
    customers.clear();
    ledgerEntries.clear();
    products.clear();
    stockMovements.clear();
    sales.clear();
    suppliers.clear();
    expenses.clear();
    auditLogs.clear();
    syncQueue.clear();
    committedIdempotencyKeys.clear();
    await save();
  }

  /// Explicitly seeds a clearly marked development sample shop when the user
  /// enters Development Sandbox mode so evaluators can explore multi-role flows.
  Future<ShopProfile> seedDevelopmentSampleShop({
    required String ownerPhone,
  }) async {
    final existing = shops.where((s) => s.isSampleData).firstOrNull;
    if (existing != null) {
      final idx = shops.indexWhere((s) => s.shopId == existing.shopId);
      if (idx != -1) {
        shops[idx] = existing.copyWith(
          preferredLanguageLocale: preferredLanguageLocale,
        );
      }
      activeShopId = existing.shopId;
      activeUserId = members
          .where((m) => m.shopId == existing.shopId && m.role == ShopRole.owner)
          .first
          .userId;
      activePhone = ownerPhone;
      onboardingComplete = true;
      await save();
      return shops[idx != -1 ? idx : 0];
    }

    final now = DateTime.now();
    final shopId = 'sample-shop-${_uuid.v4().substring(0, 8)}';
    final shop = ShopProfile(
      shopId: shopId,
      name: 'Sample Kirana & General Store',
      ownerName: 'Rajesh (Sample Owner)',
      ownerPhone: ownerPhone,
      category: 'Kirana & Grocery',
      address: 'Main Bazaar Road (Sample Data)',
      city: 'Jaipur',
      state: 'Rajasthan',
      pinCode: '302001',
      gstin: '08SAMPLE0000A1Z5',
      preferredLanguageLocale: preferredLanguageLocale,
      settlementBankName: 'Sample Bank',
      settlementAccountMasked: '4821',
      settlementUpiId: 'sample.store@upi',
      isSampleData: true,
      createdAt: now,
    );
    shops.add(shop);

    final ownerId = 'user-owner-sample';
    final managerId = 'user-manager-sample';
    final cashierId = 'user-cashier-sample';
    final invId = 'user-inventory-sample';
    final accId = 'user-accountant-sample';

    members.addAll([
      ShopMember(
        userId: ownerId,
        shopId: shopId,
        name: 'Rajesh (Sample Owner)',
        phone: ownerPhone,
        role: ShopRole.owner,
        staffPin: '1234',
        lastActiveAt: now,
      ),
      ShopMember(
        userId: managerId,
        shopId: shopId,
        name: 'Amit (Sample Manager)',
        phone: '+919800000002',
        role: ShopRole.storeManager,
        staffPin: '2345',
        lastActiveAt: now.subtract(const Duration(minutes: 15)),
      ),
      ShopMember(
        userId: cashierId,
        shopId: shopId,
        name: 'Rahul (Sample Cashier)',
        phone: '+919800000003',
        role: ShopRole.cashier,
        staffPin: '3456',
        lastActiveAt: now.subtract(const Duration(minutes: 5)),
      ),
      ShopMember(
        userId: invId,
        shopId: shopId,
        name: 'Vikas (Sample Inventory)',
        phone: '+919800000004',
        role: ShopRole.inventoryManager,
        staffPin: '4567',
        lastActiveAt: now.subtract(const Duration(hours: 1)),
      ),
      ShopMember(
        userId: accId,
        shopId: shopId,
        name: 'Mahendra (Sample Munim)',
        phone: '+919800000005',
        role: ShopRole.accountant,
        staffPin: '5678',
        lastActiveAt: now.subtract(const Duration(hours: 2)),
      ),
    ]);

    final custRamesh = Customer(
      id: 'cust-sample-ramesh',
      shopId: shopId,
      name: 'Ramesh (Sample)',
      phone: '+919811111101',
      address: 'Station Road',
      openingBalancePaise: 0,
      outstandingPaise: 7000,
      creditLimitPaise: 200000,
      createdAt: now.subtract(const Duration(days: 10)),
      lastTransactionAt: now.subtract(const Duration(days: 1)),
    );
    final custAnita = Customer(
      id: 'cust-sample-anita',
      shopId: shopId,
      name: 'Anita (Sample)',
      phone: '+919811111102',
      address: 'Market Lane',
      openingBalancePaise: 0,
      outstandingPaise: 85000,
      creditLimitPaise: 300000,
      createdAt: now.subtract(const Duration(days: 20)),
      lastTransactionAt: now.subtract(const Duration(days: 9)),
    );
    final custSuresh = Customer(
      id: 'cust-sample-suresh',
      shopId: shopId,
      name: 'Suresh (Sample)',
      phone: '+919811111103',
      address: 'Temple Street',
      openingBalancePaise: 0,
      outstandingPaise: 15000,
      creditLimitPaise: 200000,
      createdAt: now.subtract(const Duration(days: 5)),
      lastTransactionAt: now.subtract(const Duration(days: 2)),
    );
    customers.addAll([custRamesh, custAnita, custSuresh]);

    ledgerEntries.addAll([
      LedgerEntry(
        id: 'led-sample-1',
        shopId: shopId,
        customerId: custRamesh.id,
        reference: 'VV-SAMPLE-01',
        description: '2 kg Rice (Sample Credit Sale)',
        debitPaise: 12000,
        creditPaise: 0,
        runningBalancePaise: 12000,
        createdByUserId: cashierId,
        createdByName: 'Rahul (Sample Cashier)',
        createdAt: now.subtract(const Duration(days: 2)),
        idempotencyKey: 'sample-idem-1',
      ),
      LedgerEntry(
        id: 'led-sample-2',
        shopId: shopId,
        customerId: custRamesh.id,
        reference: 'PAY-SAMPLE-01',
        description: 'Cash payment received (Sample)',
        debitPaise: 0,
        creditPaise: 5000,
        runningBalancePaise: 7000,
        createdByUserId: cashierId,
        createdByName: 'Rahul (Sample Cashier)',
        createdAt: now.subtract(const Duration(days: 1)),
        idempotencyKey: 'sample-idem-2',
      ),
      LedgerEntry(
        id: 'led-sample-3',
        shopId: shopId,
        customerId: custAnita.id,
        reference: 'VV-SAMPLE-02',
        description: 'Monthly Grocery Udhaar (Sample)',
        debitPaise: 85000,
        creditPaise: 0,
        runningBalancePaise: 85000,
        createdByUserId: ownerId,
        createdByName: 'Rajesh (Sample Owner)',
        createdAt: now.subtract(const Duration(days: 9)),
        idempotencyKey: 'sample-idem-3',
      ),
    ]);

    final pRice = Product(
      id: 'prod-sample-rice',
      shopId: shopId,
      name: 'Sona Masoori Rice',
      sku: 'RICE-1KG',
      category: 'Staples',
      unit: 'kg',
      purchaseCostPaise: 5200,
      sellingPricePaise: 6000,
      currentStock: 42,
      minStock: 10,
      supplierName: 'Sample Agro Traders',
      gstPercent: 5,
    );
    final pOil = Product(
      id: 'prod-sample-oil',
      shopId: shopId,
      name: 'Mustard Oil 1L',
      sku: 'OIL-1L',
      category: 'Cooking Oil',
      unit: 'pouch',
      purchaseCostPaise: 12500,
      sellingPricePaise: 14500,
      currentStock: 4,
      minStock: 8,
      supplierName: 'Sample Agro Traders',
      gstPercent: 5,
    );
    final pSoap = Product(
      id: 'prod-sample-soap',
      shopId: shopId,
      name: 'Bath Soap Pack',
      sku: 'SOAP-1P',
      category: 'Personal Care',
      unit: 'pcs',
      purchaseCostPaise: 2400,
      sellingPricePaise: 3000,
      currentStock: 28,
      minStock: 10,
      supplierName: 'Sample FMCG Depot',
      gstPercent: 18,
    );
    products.addAll([pRice, pOil, pSoap]);

    suppliers.addAll([
      Supplier(
        id: 'sup-sample-1',
        shopId: shopId,
        name: 'Sample Agro Traders',
        phone: '+919822222201',
        category: 'Grains & Oils',
        outstandingPayablePaise: 180000,
        lastPurchaseAt: now.subtract(const Duration(days: 3)),
      ),
      Supplier(
        id: 'sup-sample-2',
        shopId: shopId,
        name: 'Sample FMCG Depot',
        phone: '+919822222202',
        category: 'FMCG',
        outstandingPayablePaise: 65000,
        lastPurchaseAt: now.subtract(const Duration(days: 5)),
      ),
    ]);

    sales.add(
      SaleRecord(
        id: 'sale-sample-1',
        shopId: shopId,
        invoiceNumber: 'VV-1001',
        items: const [
          SaleLineItem(
            productId: 'prod-sample-oil',
            productName: 'Mustard Oil 1L',
            quantity: 2,
            unit: 'pouch',
            unitPricePaise: 14500,
            costPricePaise: 12500,
          ),
          SaleLineItem(
            productId: 'prod-sample-soap',
            productName: 'Bath Soap Pack',
            quantity: 3,
            unit: 'pcs',
            unitPricePaise: 3000,
            costPricePaise: 2400,
          ),
        ],
        subtotalPaise: 38000,
        discountPaise: 0,
        taxPaise: 0,
        totalPaise: 38000,
        cashPaise: 38000,
        upiPaise: 0,
        creditPaise: 0,
        paymentMethod: PaymentMethod.cash,
        source: 'POS',
        createdByUserId: cashierId,
        createdByName: 'Rahul (Sample Cashier)',
        createdAt: now,
        idempotencyKey: 'sample-sale-idem-1',
      ),
    );

    expenses.add(
      ExpenseRecord(
        id: 'exp-sample-1',
        shopId: shopId,
        category: 'Electricity',
        amountPaise: 120000,
        paymentMethod: PaymentMethod.cash,
        description: 'Monthly shop electricity bill (Sample)',
        recordedByUserId: accId,
        recordedByName: 'Mahendra (Sample Munim)',
        createdAt: now,
        idempotencyKey: 'sample-exp-idem-1',
      ),
    );

    auditLogs.add(
      AuditLogEntry(
        id: 'audit-sample-1',
        shopId: shopId,
        actorUserId: ownerId,
        actorName: 'Rajesh (Sample Owner)',
        actorRole: ShopRole.owner,
        action: 'SANDBOX_SEEDED',
        targetSummary: 'Initialized Sample Development Shop',
        createdAt: now,
      ),
    );

    activeShopId = shopId;
    activeUserId = ownerId;
    activePhone = ownerPhone;
    onboardingComplete = true;
    await save();
    return shop;
  }
}
