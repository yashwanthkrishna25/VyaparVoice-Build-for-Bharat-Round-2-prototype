import * as admin from "firebase-admin";
import { defineSecret } from "firebase-functions/params";
import { HttpsError, onCall, onRequest } from "firebase-functions/v2/https";

admin.initializeApp();
const db = admin.firestore();
const geminiApiKey = defineSecret("GEMINI_API_KEY");

type ShopRole =
  | "owner"
  | "store_manager"
  | "cashier"
  | "inventory_manager"
  | "accountant";

interface MemberDoc {
  role: ShopRole;
  isActive: boolean;
  name: string;
}

async function assertShopMember(
  uid: string | undefined,
  shopId: string,
  allowedRoles?: ShopRole[],
): Promise<MemberDoc> {
  if (!uid) {
    throw new HttpsError("unauthenticated", "Authentication required.");
  }
  if (!shopId || typeof shopId !== "string") {
    throw new HttpsError("invalid-argument", "Valid shopId is required.");
  }
  const snap = await db
    .collection("shops")
    .doc(shopId)
    .collection("shop_members")
    .doc(uid)
    .get();
  if (!snap.exists) {
    throw new HttpsError("permission-denied", "Not a member of this shop.");
  }
  const member = snap.data() as MemberDoc;
  if (!member.isActive) {
    throw new HttpsError("permission-denied", "Staff membership is suspended.");
  }
  if (allowedRoles && !allowedRoles.includes(member.role)) {
    throw new HttpsError(
      "permission-denied",
      `Role '${member.role}' is not authorized for this action.`,
    );
  }
  return member;
}

/**
 * Parses natural multilingual shopkeeper transcripts into structured JSON via Gemini.
 * Never performs any financial writes.
 */
export const processVoiceIntent = onCall(
  { secrets: [geminiApiKey], region: "asia-south1" },
  async (request) => {
    const { shopId, transcript, language } = request.data as {
      shopId: string;
      transcript: string;
      language?: string;
    };

    await assertShopMember(request.auth?.uid, shopId);
    if (!transcript || typeof transcript !== "string" || !transcript.trim()) {
      throw new HttpsError("invalid-argument", "Transcript is required.");
    }

    const key = geminiApiKey.value();
    if (!key) {
      throw new HttpsError(
        "failed-precondition",
        "GEMINI_API_KEY secret is not configured.",
      );
    }

    const prompt = [
      "You are VyaparVoice intent parser for Indian small shops.",
      "Extract strictly structured JSON with fields:",
      "intent (RECORD_SALE, RECORD_CREDIT_SALE, RECORD_PURCHASE, RECORD_EXPENSE, RECORD_PAYMENT_RECEIVED, RECORD_SUPPLIER_PAYMENT, CHECK_CUSTOMER_BALANCE, CHECK_SUPPLIER_BALANCE, CHECK_TODAY_SALES, CHECK_STOCK, CHECK_LOW_STOCK, CHECK_EXPENSES, CHECK_PROFIT, SHOW_TRANSACTION_HISTORY, UNKNOWN),",
      "language, customer_name, items (array of {name, quantity, unit}), amount_paise (integer paise or null), missing_fields (array), clarification_question (string or null), requires_confirmation (boolean).",
      "Never invent amounts, customer IDs, or balances.",
      `Preferred language: ${language ?? "hi-IN"}`,
      `Transcript: ${transcript}`,
    ].join("\n");

    const response = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${key}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { responseMimeType: "application/json" },
        }),
      },
    );

    if (!response.ok) {
      throw new HttpsError("internal", "AI intent extraction failed.");
    }

    const payload = (await response.json()) as {
      candidates?: Array<{
        content?: { parts?: Array<{ text?: string }> };
      }>;
    };
    const rawText = payload.candidates?.[0]?.content?.parts?.[0]?.text;
    if (!rawText) {
      throw new HttpsError("internal", "Empty response from AI model.");
    }

    return JSON.parse(rawText);
  },
);

/**
 * Atomically records a confirmed sale / credit sale with idempotency protection.
 */
export const createConfirmedTransaction = onCall(
  { region: "asia-south1" },
  async (request) => {
    const data = request.data as {
      shopId: string;
      idempotencyKey: string;
      customerId?: string;
      items: Array<{
        productId?: string;
        productName: string;
        quantity: number;
        unit: string;
        unitPricePaise: number;
      }>;
      cashPaise: number;
      upiPaise: number;
      creditPaise: number;
      source?: string;
    };

    const allowedRoles: ShopRole[] = ["owner", "store_manager", "cashier"];
    const member = await assertShopMember(
      request.auth?.uid,
      data.shopId,
      allowedRoles,
    );

    if (!data.idempotencyKey || typeof data.idempotencyKey !== "string") {
      throw new HttpsError("invalid-argument", "idempotencyKey is required.");
    }
    if (!Array.isArray(data.items) || data.items.length === 0) {
      throw new HttpsError("invalid-argument", "At least one item is required.");
    }

    const totalPaise = data.items.reduce(
      (sum, item) => sum + Math.round(item.unitPricePaise * item.quantity),
      0,
    );
    if (
      !Number.isInteger(totalPaise) ||
      totalPaise <= 0 ||
      data.cashPaise + data.upiPaise + data.creditPaise !== totalPaise
    ) {
      throw new HttpsError(
        "invalid-argument",
        "Payment split must equal integer paise total.",
      );
    }

    const shopRef = db.collection("shops").doc(data.shopId);
    const idemRef = shopRef.collection("idempotency").doc(data.idempotencyKey);

    const receipt = await db.runTransaction(async (tx) => {
      const existingIdem = await tx.get(idemRef);
      if (existingIdem.exists) {
        return existingIdem.data();
      }

      const saleRef = shopRef.collection("sales").doc();
      const now = admin.firestore.FieldValue.serverTimestamp();

      if (data.creditPaise > 0) {
        if (!data.customerId) {
          throw new HttpsError(
            "invalid-argument",
            "customerId required for credit sales.",
          );
        }
        const custRef = shopRef.collection("customers").doc(data.customerId);
        const custSnap = await tx.get(custRef);
        if (!custSnap.exists) {
          throw new HttpsError("not-found", "Customer not found.");
        }
        const prevBal = (custSnap.data()?.outstandingPaise as number) ?? 0;
        const nextBal = prevBal + data.creditPaise;
        tx.update(custRef, {
          outstandingPaise: nextBal,
          lastTransactionAt: now,
        });
        tx.set(shopRef.collection("customer_ledger").doc(), {
          shopId: data.shopId,
          customerId: data.customerId,
          reference: saleRef.id,
          description: "Confirmed credit sale",
          debitPaise: data.creditPaise,
          creditPaise: 0,
          runningBalancePaise: nextBal,
          createdByUserId: request.auth!.uid,
          createdByName: member.name,
          createdAt: now,
          idempotencyKey: `${data.idempotencyKey}-ledger`,
        });
      }

      const saleDoc = {
        id: saleRef.id,
        shopId: data.shopId,
        totalPaise,
        cashPaise: data.cashPaise,
        upiPaise: data.upiPaise,
        creditPaise: data.creditPaise,
        items: data.items,
        source: data.source ?? "VOICE",
        createdByUserId: request.auth!.uid,
        createdByName: member.name,
        createdAt: now,
        idempotencyKey: data.idempotencyKey,
      };
      tx.set(saleRef, saleDoc);
      tx.set(shopRef.collection("audit_logs").doc(), {
        shopId: data.shopId,
        actorUserId: request.auth!.uid,
        actorName: member.name,
        actorRole: member.role,
        action: data.creditPaise > 0 ? "CREDIT_SALE" : "SALE",
        amountPaise: totalPaise,
        createdAt: now,
      });

      const result = { saleId: saleRef.id, totalPaise };
      tx.set(idemRef, result);
      return result;
    });

    return receipt;
  },
);

/**
 * Webhook receiver for Merchant UPI Gateways (PhonePe Business, Paytm Business,
 * Razorpay, Cashfree) to push verified incoming payment alerts to a shop.
 */
export const upiPaymentWebhook = onRequest(
  { region: "asia-south1" },
  async (req, res) => {
    if (req.method !== "POST") {
      res.status(405).json({ error: "Method not allowed" });
      return;
    }
    const { shopId, senderName, amountPaise, providerApp, transactionRef } =
      req.body as {
        shopId?: string;
        senderName?: string;
        amountPaise?: number;
        providerApp?: string;
        transactionRef?: string;
      };
    if (
      !shopId ||
      !Number.isInteger(amountPaise) ||
      (amountPaise ?? 0) <= 0
    ) {
      res.status(400).json({ error: "Valid shopId and amountPaise required." });
      return;
    }
    await db
      .collection("shops")
      .doc(shopId)
      .collection("incoming_payments")
      .add({
        senderName: senderName ?? "UPI Customer",
        amountPaise,
        providerApp: providerApp ?? "UPI",
        transactionRef: transactionRef ?? "",
        receivedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    res.status(200).json({ status: "recorded" });
  },
);

/**
 * Atomically records a customer Udhaar payment without exceeding outstanding balance.
 */
export const recordCustomerPayment = onCall(
  { region: "asia-south1" },
  async (request) => {
    const data = request.data as {
      shopId: string;
      customerId: string;
      amountPaise: number;
      method: string;
      idempotencyKey: string;
    };

    const member = await assertShopMember(request.auth?.uid, data.shopId, [
      "owner",
      "store_manager",
      "cashier",
      "accountant",
    ]);

    if (!Number.isInteger(data.amountPaise) || data.amountPaise <= 0) {
      throw new HttpsError(
        "invalid-argument",
        "amountPaise must be a positive integer.",
      );
    }

    const shopRef = db.collection("shops").doc(data.shopId);
    const idemRef = shopRef.collection("idempotency").doc(data.idempotencyKey);

    return db.runTransaction(async (tx) => {
      const existing = await tx.get(idemRef);
      if (existing.exists) return existing.data();

      const custRef = shopRef.collection("customers").doc(data.customerId);
      const custSnap = await tx.get(custRef);
      if (!custSnap.exists) {
        throw new HttpsError("not-found", "Customer not found.");
      }

      const currentBal = (custSnap.data()?.outstandingPaise as number) ?? 0;
      if (data.amountPaise > currentBal) {
        throw new HttpsError(
          "failed-precondition",
          "Payment exceeds outstanding balance.",
        );
      }

      const nextBal = currentBal - data.amountPaise;
      const now = admin.firestore.FieldValue.serverTimestamp();
      tx.update(custRef, {
        outstandingPaise: nextBal,
        lastTransactionAt: now,
      });

      const payRef = shopRef.collection("customer_payments").doc();
      tx.set(payRef, {
        id: payRef.id,
        shopId: data.shopId,
        customerId: data.customerId,
        amountPaise: data.amountPaise,
        method: data.method,
        createdByUserId: request.auth!.uid,
        createdByName: member.name,
        createdAt: now,
        idempotencyKey: data.idempotencyKey,
      });

      tx.set(shopRef.collection("customer_ledger").doc(), {
        shopId: data.shopId,
        customerId: data.customerId,
        reference: payRef.id,
        description: `Payment received (${data.method})`,
        debitPaise: 0,
        creditPaise: data.amountPaise,
        runningBalancePaise: nextBal,
        createdByUserId: request.auth!.uid,
        createdByName: member.name,
        createdAt: now,
        idempotencyKey: `${data.idempotencyKey}-ledger`,
      });

      const receipt = { paymentId: payRef.id, remainingBalancePaise: nextBal };
      tx.set(idemRef, receipt);
      return receipt;
    });
  },
);

