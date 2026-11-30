import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vyapar_voice/core/security/rbac.dart';
import 'package:vyapar_voice/data/models/shop_models.dart';
import 'package:vyapar_voice/data/repositories/shop_repository.dart';
import 'package:vyapar_voice/data/services/local_shop_database.dart';
import 'package:vyapar_voice/features/voice/application/conversation_manager.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'Critical acceptance scenario: owner setup, cashier credit sale, stock & ledger balance, payment, audit & RBAC',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final controller = container.read(shopControllerProvider.notifier);
      await controller.initialize();

      // 1. Owner registers a shop
      final shop = await controller.registerNewShop(
        ownerName: 'Rajesh Sharma',
        phone: '+919823144109',
        shopName: 'Sharma Kirana',
        category: 'Kirana & Grocery',
        address: 'Main Market',
        city: 'Jaipur',
        stateName: 'Rajasthan',
        pinCode: '302001',
        preferredLanguageLocale: 'hi-IN',
        ownerPin: '1111',
      );
      expect(shop.name, 'Sharma Kirana');

      // 2. Owner adds Ramesh as a customer
      final ramesh = await controller.addCustomer(
        name: 'Ramesh',
        phone: '+919811112222',
      );
      expect(ramesh.outstandingPaise, 0);

      // 3. Owner creates a rice product
      final rice = await controller.addProduct(
        name: 'Rice',
        sku: 'RICE-1KG',
        category: 'Staples',
        unit: 'kg',
        purchaseCostPaise: 5000,
        sellingPricePaise: 6000,
        currentStock: 20,
        minStock: 5,
      );
      expect(rice.currentStock, 20);

      // 4. Owner assigns a cashier role to a staff account
      final cashier = await controller.inviteStaffMember(
        name: 'Rahul',
        phone: '+919800001234',
        role: ShopRole.cashier,
        staffPin: '3456',
      );

      // Switch active user to Cashier with PIN
      final pinOk = await controller.switchMemberWithPin(
        memberId: cashier.userId,
        pin: '3456',
      );
      expect(pinOk, isTrue);

      // 5 & 6. Cashier records a ₹120 credit sale of 2 kg rice to Ramesh
      final sale = await controller.createSale(
        items: [
          SaleLineItem(
            productId: rice.id,
            productName: rice.name,
            quantity: 2,
            unit: rice.unit,
            unitPricePaise: 6000,
            costPricePaise: 5000,
          ),
        ],
        paymentMethod: PaymentMethod.credit,
        cashPaise: 0,
        upiPaise: 0,
        creditPaise: 12000,
        customerId: ramesh.id,
        customerName: ramesh.name,
        source: 'VOICE',
        idempotencyKey: 'accept-sale-1',
      );
      expect(sale.totalPaise, 12000);

      // Duplicate retry with same idempotencyKey must NOT create a second sale
      final duplicateSale = await controller.createSale(
        items: [
          SaleLineItem(
            productId: rice.id,
            productName: rice.name,
            quantity: 2,
            unit: rice.unit,
            unitPricePaise: 6000,
            costPricePaise: 5000,
          ),
        ],
        paymentMethod: PaymentMethod.credit,
        cashPaise: 0,
        upiPaise: 0,
        creditPaise: 12000,
        customerId: ramesh.id,
        customerName: ramesh.name,
        source: 'VOICE',
        idempotencyKey: 'accept-sale-1',
      );
      expect(duplicateSale.id, sale.id);
      expect(container.read(shopControllerProvider).shopSales.length, 1);

      // 7. Customer balance increases by ₹120
      var state = container.read(shopControllerProvider);
      var updatedRamesh = state.shopCustomers.firstWhere(
        (c) => c.id == ramesh.id,
      );
      expect(updatedRamesh.outstandingPaise, 12000);

      // 8. Stock decreases by 2 kg -> 18 kg remaining
      final updatedRice = state.shopProducts.firstWhere((p) => p.id == rice.id);
      expect(updatedRice.currentStock, 18);

      // 9 & 10. Ramesh pays ₹50
      await controller.receiveCustomerPayment(
        customerId: ramesh.id,
        amountPaise: 5000,
        method: PaymentMethod.cash,
        idempotencyKey: 'accept-pay-1',
      );

      // 11. Customer outstanding balance becomes ₹70 (7000 paise)
      state = container.read(shopControllerProvider);
      updatedRamesh = state.shopCustomers.firstWhere((c) => c.id == ramesh.id);
      expect(updatedRamesh.outstandingPaise, 7000);

      // Payment exceeding outstanding balance must be rejected
      await expectLater(
        controller.receiveCustomerPayment(
          customerId: ramesh.id,
          amountPaise: 10000,
          method: PaymentMethod.cash,
        ),
        throwsA(isA<StateError>()),
      );

      // 13. Cashier CANNOT access restricted owner settings
      expect(state.can(AppPermission.manageShopSettings), isFalse);
      expect(state.can(AppPermission.assignRoles), isFalse);
      expect(state.can(AppPermission.emergencyLockTerminals), isFalse);
      await expectLater(
        controller.toggleEmergencyTerminalLock(),
        throwsA(isA<StateError>()),
      );

      // 12. Owner logs back in and sees both transactions & responsible staff member
      final owner = state.shopMembers.firstWhere(
        (m) => m.role == ShopRole.owner,
      );
      expect(
        await controller.switchMemberWithPin(
          memberId: owner.userId,
          pin: '1111',
        ),
        isTrue,
      );
      state = container.read(shopControllerProvider);
      expect(state.can(AppPermission.manageShopSettings), isTrue);
      expect(
        state
            .ledgerForCustomer(ramesh.id)
            .every((e) => e.createdByName == 'Rahul'),
        isTrue,
      );
      expect(
        state.shopAuditLogs.any(
          (a) => a.action == 'CREDIT_SALE_RECORDED' && a.actorName == 'Rahul',
        ),
        isTrue,
      );
      expect(
        state.shopAuditLogs.any(
          (a) =>
              a.action == 'CUSTOMER_PAYMENT_RECEIVED' && a.actorName == 'Rahul',
        ),
        isTrue,
      );

      // Verify persistence across app restart (new LocalShopDatabase instance)
      final reloadedDb = LocalShopDatabase();
      await reloadedDb.init();
      expect(reloadedDb.shops.length, 1);
      expect(
        reloadedDb.customers
            .firstWhere((c) => c.id == ramesh.id)
            .outstandingPaise,
        7000,
      );
    },
  );

  test('Voice assistant commits real cash sale into authenticated shop', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final controller = container.read(shopControllerProvider.notifier);
    await controller.initialize();
    await controller.enterDevelopmentSandbox('+919800000001');

    final initialSales = container
        .read(shopControllerProvider)
        .todayTotalSalesPaise;

    final voice = container.read(conversationManagerProvider.notifier);
    await voice.submitTranscript('Aaj 500 rupees ki sale hui');
    await voice.confirmPendingTransaction();

    final finalSales = container
        .read(shopControllerProvider)
        .todayTotalSalesPaise;
    expect(finalSales, initialSales + 50000);

    // Verify small amounts & fractional quantities commit cleanly without rounding/zero-total errors
    await voice.submitTranscript('prasad 10 rupees');
    await voice.confirmPendingTransaction();
    expect(
      container.read(shopControllerProvider).todayTotalSalesPaise,
      initialSales + 51000,
    );

    await voice.submitTranscript('3 kg sugar 10 rupees');
    await voice.confirmPendingTransaction();
    expect(
      container.read(shopControllerProvider).todayTotalSalesPaise,
      initialSales + 52000,
    );

    await voice.submitTranscript('Prasad ko 10 rupees udhaar diya');
    await voice.confirmPendingTransaction();
    expect(
      container
          .read(shopControllerProvider)
          .shopCustomers
          .any((c) => c.name == 'Prasad' && c.outstandingPaise == 1000),
      isTrue,
    );

    // Voice price update shows before -> after preview and updates catalog price after Confirm
    await voice.submitTranscript('Rice price 68 rupees karo');
    var session = container.read(conversationManagerProvider);
    expect(session.pendingTransaction!.actionSummary, contains('₹60'));
    expect(session.pendingTransaction!.actionSummary, contains('₹68'));
    await voice.confirmPendingTransaction();
    final updatedRice = container
        .read(shopControllerProvider)
        .shopProducts
        .firstWhere((p) => p.name.contains('Rice'));
    expect(updatedRice.sellingPricePaise, 6800);

    // Voice stock update adds stock cleanly after Confirm
    final prevStock = updatedRice.currentStock;
    await voice.submitTranscript('Add 15 kg rice stock');
    await voice.confirmPendingTransaction();
    final restockedRice = container
        .read(shopControllerProvider)
        .shopProducts
        .firstWhere((p) => p.id == updatedRice.id);
    expect(restockedRice.currentStock, prevStock + 15);

    // Incoming UPI payment records UPI sale for Soundbox announcement
    final beforeUpi = container.read(shopControllerProvider).todayUpiPaise;
    await controller.recordIncomingUpiPayment(
      senderName: 'Krishna',
      amountPaise: 100000,
      providerApp: 'PhonePe',
    );
    expect(
      container.read(shopControllerProvider).todayUpiPaise,
      beforeUpi + 100000,
    );

    // Asking today sales & balance resolves immediately in a single turn
    await voice.submitTranscript('how much today sales and balance');
    session = container.read(conversationManagerProvider);
    expect(session.status.name, 'success');
    expect(session.lastAssistantMessage, isNotNull);

    await voice.submitTranscript('balance');
    session = container.read(conversationManagerProvider);
    expect(session.status.name, 'success');

    // Verify fresh voice query escapes an active clarification turn in 1 turn
    await voice.submitTranscript('Suresh ko rice udhaar diya');
    expect(
      container.read(conversationManagerProvider).status.name,
      'clarification',
    );
    await voice.submitTranscript("How much today's sales?");
    session = container.read(conversationManagerProvider);
    expect(session.status.name, 'success');
    expect(session.lastAssistantMessage, contains('₹1,910'));

    // One-time bill customization + custom logo base64 persists permanently
    final customized = await controller.updateBillCustomization(
      shopName: 'Sri Lakshmi Kirana',
      phone: '+919823144109',
      address: 'MG Road',
      city: 'Bengaluru',
      stateName: 'Karnataka',
      pinCode: '560001',
      upiId: 'lakshmi@okicici',
      gstin: '29AABCS1234F1Z2',
      billHeaderTagline: 'Fresh Kirana & General Store',
      billFooterNote: 'Thank You! Visit Again',
      showLogoOnBill: true,
      showGstOnBill: true,
      showUpiQrOnBill: true,
      billTemplateStyle: 'gst_a4',
      customLogoBase64: 'AQIDBA==',
    );
    expect(customized.name, 'Sri Lakshmi Kirana');
    expect(customized.billTemplateStyle, 'gst_a4');
    expect(customized.settlementUpiId, 'lakshmi@okicici');
    expect(customized.customLogoBase64, 'AQIDBA==');
  });
}
