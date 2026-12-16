import 'package:poortak/featueres/feature_shopping_cart/data/models/shopping_cart_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/cart_enum.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/get_cart_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/bazaar_quote_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/bazaar_quote_reject_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/utils/cafebazaar_payment_errors.dart';
import 'package:poortak/common/utils/money_utils.dart';
import 'package:poortak/common/utils/prefs_operator.dart';
import 'package:poortak/common/resources/data_state.dart';
import 'package:poortak/locator.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/data_source/shopping_cart_api_provider.dart';
import 'package:poortak/common/error_handling/app_exception.dart';
import 'dart:developer';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/checkout_cart_model.dart';
import 'package:poortak/common/models/bazaar_purchase_result.dart';
import 'package:poortak/featueres/feature_profile/data/models/payment_history_model.dart';

class ShoppingCartRepository {
  ShoppingCart _cart = ShoppingCart();
  final PrefsOperator _prefsOperator = locator<PrefsOperator>();
  final ShoppingCartApiProvider _apiProvider;

  ShoppingCartRepository({required ShoppingCartApiProvider apiProvider})
      : _apiProvider = apiProvider;

  Future<ShoppingCart> getCart() async {
    log("🛒 Getting cart from server...");
    try {
      final response = await _apiProvider.getCart();
      log("📦 Server cart response received");

      // Parse the server response
      final getCartModel = GetCartModel.fromJson(response.data);
      log("📊 Server cart has ${getCartModel.data.cart.items?.length ?? 0} items");

      // Check if cart is empty or items is null
      if (getCartModel.data.cart.items == null ||
          getCartModel.data.cart.items!.isEmpty) {
        log("📭 Server cart is empty - creating empty ShoppingCart");
        _cart = ShoppingCart(
          id: getCartModel.data.cart.id,
          userId: getCartModel.data.cart.userId,
          createdAt: getCartModel.data.cart.createdAt,
          updatedAt: getCartModel.data.cart.updatedAt,
          items: [],
          subTotal: MoneyUtils.rialToTomanInt(getCartModel.data.subTotal),
          grandTotal: MoneyUtils.rialToTomanInt(getCartModel.data.grandTotal),
        );
        return _cart;
      }

      // Convert server cart items to ShoppingCartItem format
      final List<ShoppingCartItem> shoppingCartItems = [];

      for (final cartItem in getCartModel.data.cart.items!) {
        log("🔄 Converting server cart item: ${cartItem.itemId} (${cartItem.type})");

        // Use source data if available, otherwise use defaults
        String displayTitle = cartItem.source.name ?? '';
        String displayDescription = cartItem.source.description ?? '';

        // Fallback to default titles if source doesn't have name
        if (displayTitle.isEmpty) {
          if (cartItem.type == 'IKnowCourse') {
            displayTitle = 'دوره آموزشی';
            displayDescription = 'دوره تک درس';
          } else if (cartItem.type == 'IKnow') {
            displayTitle = 'مجموعه کامل سیاره آی نو';
            displayDescription = 'شامل تمام دوره ها و کتاب ها';
          } else {
            displayTitle = 'محصول';
            displayDescription = 'محصول انتخابی';
          }
        }

        // Use thumbnail / thumbnailId from source if available
        final resolvedThumbnail = cartItem.source.thumbnail ??
            cartItem.source.thumbnailId ??
            '';
        String imageUrl = resolvedThumbnail;

        final shoppingCartItem = ShoppingCartItem(
          title: displayTitle,
          description: displayDescription,
          image: imageUrl,
          isLock: false, // Assuming items in cart are unlocked
          price: MoneyUtils.parseRialToTomanInt(cartItem.price),
          itemId: cartItem.itemId,
          type: cartItem.type,
          quantity: cartItem.quantity,
          source: {
            'id': cartItem.source.id,
            'name': cartItem.source.name,
            'description': cartItem.source.description,
            'thumbnail': cartItem.source.thumbnail,
            'thumbnailId': cartItem.source.thumbnailId,
            'videoThumbnail': cartItem.source.videoThumbnail,
            'isDemo': cartItem.source.isDemo,
            'bazaarSku': cartItem.source.bazaarSku,
            'price': cartItem.source.price,
            'video': cartItem.source.video,
            'trailerVideo': cartItem.source.trailerVideo,
            'order': cartItem.source.order,
            'discountType': cartItem.source.discountType,
            'discountAmount': cartItem.source.discountAmount,
          },
          packagePricing: cartItem.pricing,
        );

        shoppingCartItems.add(shoppingCartItem);
        log("✅ Converted item: ${shoppingCartItem.title} - ${shoppingCartItem.price} تومان");
      }

      // Create new ShoppingCart with server items and all metadata
      _cart = ShoppingCart(
        id: getCartModel.data.cart.id,
        userId: getCartModel.data.cart.userId,
        createdAt: getCartModel.data.cart.createdAt,
        updatedAt: getCartModel.data.cart.updatedAt,
        items: shoppingCartItems,
        subTotal: MoneyUtils.rialToTomanInt(getCartModel.data.subTotal),
        grandTotal: MoneyUtils.rialToTomanInt(getCartModel.data.grandTotal),
      );

      log("🎉 Successfully converted server cart to ShoppingCart format with ${shoppingCartItems.length} items");
      log("💰 Cart totals - SubTotal: ${_cart.subTotal}, GrandTotal: ${_cart.grandTotal}");

      return _cart;
    } catch (e) {
      log("❌ Error getting cart from server: $e");
      rethrow;
    }
  }

  Future<ShoppingCart> addToCart(ShoppingCartItem item) async {
    _cart.addItem(item);
    return _cart;
  }

  Future<ShoppingCart> removeFromCart(String itemId) async {
    log("🗑️ Removing item from cart: ItemId=$itemId");

    // Check if user is logged in
    final isLoggedIn = _prefsOperator.isLoggedIn();
    log("   User logged in: $isLoggedIn");

    if (isLoggedIn) {
      // User is logged in - call API to remove from backend
      try {
        log("📤 Calling API to remove item from backend...");
        await _apiProvider.removeFromCart(itemId);
        log("✅ Item removed from backend successfully");

        // Refresh cart from server to get updated state
        log("🔄 Refreshing cart from server...");
        return await getCart();
      } catch (e) {
        log("❌ Failed to remove item from backend: $e");
        rethrow;
      }
    } else {
      // User is not logged in - just remove from local cart
      log("📱 User not logged in - removing from local cart only");
      // Find item by itemId and remove it
      _cart.items = _cart.items.where((item) => item.itemId != itemId).toList();
      return _cart;
    }
  }

  Future<ShoppingCart> updateQuantity(String title, int quantity) async {
    _cart.updateQuantity(title, quantity);
    return _cart;
  }

  Future<ShoppingCart> clearCart() async {
    log("🗑️ Clearing cart...");
    final isLoggedIn = _prefsOperator.isLoggedIn();

    if (isLoggedIn) {
      try {
        log("📤 Calling API to clear cart on server...");
        await _apiProvider.clearCart();
        log("✅ Server cart cleared successfully");
      } catch (e) {
        // Cart may already be empty after successful checkout.
        log("⚠️ Failed to clear cart on server (may already be empty): $e");
      }
    }

    await clearLocalCart();
    _cart = ShoppingCart();
    return _cart;
  }

  // Local Cart Operations
  Future<List<Map<String, dynamic>>> getLocalCartItems() async {
    return await _prefsOperator.getLocalCartItems();
  }

  Future<void> addToLocalCart(String type, String itemId) async {
    await _prefsOperator.saveLocalCartItem(type, itemId);
  }

  Future<void> removeFromLocalCart(String type, String itemId) async {
    await _prefsOperator.removeLocalCartItem(type, itemId);
  }

  Future<void> clearLocalCart() async {
    await _prefsOperator.clearLocalCart();
  }

  Future<DataState<BazaarQuoteRejectData>> rejectBazaarQuote(
      String nonce) async {
    if (nonce.trim().isEmpty) {
      return const DataFailed('nonce خالی است');
    }
    try {
      final response = await _apiProvider.rejectBazaarQuote(nonce.trim());
      final raw = response.data;
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          raw is Map &&
          raw['ok'] == true) {
        final rejectModel = BazaarQuoteRejectModel.fromJson(
          Map<String, dynamic>.from(raw),
        );
        return DataSuccess(rejectModel.data);
      }
      final code = CafeBazaarPaymentErrors.extractCode(raw);
      if (response.statusCode == 404 || response.statusCode == 409) {
        log("🛒 [Bazaar] reject ${response.statusCode} — no-op");
        return const DataSuccess(null);
      }
      return DataFailed(
        CafeBazaarPaymentErrors.extractMessage(
          raw,
          fallback: 'خطا در آزاد کردن امتیازات',
        ),
        errorCode: code,
      );
    } on DioException catch (e) {
      log("❌ [Bazaar] reject failed: $e "
          "status=${e.response?.statusCode} data=${e.response?.data}");
      if (e.response?.statusCode == 404 || e.response?.statusCode == 409) {
        log("🛒 [Bazaar] reject ${e.response?.statusCode} — no-op");
        return const DataSuccess(null);
      }
      return DataFailed(
        e.message ?? 'خطا در آزاد کردن امتیازات',
      );
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  Future<ShoppingCart> applyReferrerCode(String referrerCode) async {
    log("🎟️ Applying referrer code: $referrerCode");
    try {
      await _apiProvider.applyReferrerCode(referrerCode);
      return await getCart();
    } catch (e) {
      log("❌ Error applying referrer code: $e");
      rethrow;
    }
  }

  Future<CheckoutData> checkoutCart({bool allowOnBazaar = false}) async {
    log("💳 Checking out cart...");
    try {
      final response = await _apiProvider.checkoutCart(
        allowOnBazaar: allowOnBazaar,
      );
      log("📦 Checkout response received");

      final raw = response.data;
      if (raw is! Map) {
        throw Exception('Checkout failed: Invalid response from server');
      }
      final checkoutModel = CheckoutCartModel.fromJson(
        Map<String, dynamic>.from(raw),
      );
      log("📊 Checkout successful: ${checkoutModel.ok} "
          "isFree=${checkoutModel.data?.isFree} "
          "amount=${checkoutModel.data?.amount}");

      if (checkoutModel.ok && checkoutModel.data != null) {
        return checkoutModel.data!;
      }
      throw Exception('Checkout failed: Invalid response from server');
    } catch (e) {
      log("❌ Error during checkout: $e");
      rethrow;
    }
  }

  Future<DataState<BazaarQuoteData>> createBazaarQuote({
    required String productType,
    required String bazaarSku,
    required int pointsToSpend,
    bool allowFreePurchase = false,
    String? referrerCode,
  }) async {
    try {
      final response = await _apiProvider.createBazaarQuote(
        productType: productType.trim(),
        bazaarSku: bazaarSku.trim(),
        pointsToSpend: pointsToSpend,
        allowFreePurchase: allowFreePurchase,
        referrerCode: referrerCode,
      );
      final raw = response.data;
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          raw is Map &&
          raw['ok'] == true) {
        final model = BazaarQuoteModel.fromJson(
          Map<String, dynamic>.from(raw),
        );
        return DataSuccess(model.data);
      }
      return DataFailed(
        CafeBazaarPaymentErrors.extractMessage(
          raw,
          fallback: 'خطا در محاسبه تخفیف امتیاز',
        ),
        errorCode: CafeBazaarPaymentErrors.extractCode(raw),
      );
    } on DioException catch (e) {
      log("❌ [Bazaar] quote failed: $e "
          "status=${e.response?.statusCode} data=${e.response?.data}");
      final code = CafeBazaarPaymentErrors.extractCode(e.response?.data) ??
          (e.response?.statusCode == 503
              ? CafeBazaarPaymentErrors.serviceUnavailable
              : null);
      return DataFailed(
        CafeBazaarPaymentErrors.userMessageFor(
          code,
          fallback: CafeBazaarPaymentErrors.extractMessage(
            e.response?.data,
            fallback: e.message ?? 'خطا در محاسبه تخفیف امتیاز',
          ),
        ),
        errorCode: code,
      );
    } on AppException catch (e) {
      return DataFailed(e.message?.toString() ?? 'خطا در محاسبه تخفیف امتیاز');
    } catch (e) {
      return DataFailed(e.toString());
    }
  }

  /// Settles a CafeBazaar purchase. Retries once on transient network errors
  /// with the same [purchaseToken] (and same [nonce] if provided).
  Future<DataState<Datum?>> verifyBazaarPurchase(
    BazaarPurchaseResult purchase, {
    required String productType,
    String? referrerCode,
    String? nonce,
    int maxAttempts = 2,
  }) async {
    if (purchase.purchaseToken.isEmpty) {
      log("🛒 [Bazaar] verify skipped — empty purchaseToken "
          "bazaarSku=${purchase.productId}");
      return const DataFailed('توکن خرید بازار خالی است');
    }
    if (productType.trim().isEmpty) {
      return const DataFailed('نوع محصول برای تأیید پرداخت مشخص نیست');
    }
    log(
      "🛒 [Bazaar] verifyBazaarPurchase → payments/direct — "
      "bazaarSku=${purchase.productId} "
      "productType=$productType "
      "purchaseToken=${purchase.purchaseToken} "
      "orderId=${purchase.orderId} "
      "referrerCode=$referrerCode "
      "nonce=${nonce == null || nonce.isEmpty ? "(none)" : "(set)"}",
    );

    Object? lastError;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final response = await _apiProvider.verifyBazaarPurchase(
          bazaarSku: purchase.productId,
          productType: productType.trim(),
          purchaseToken: purchase.purchaseToken,
          referrerCode: referrerCode,
          nonce: nonce,
        );
        final raw = response.data;
        if ((response.statusCode == 200 || response.statusCode == 201) &&
            raw is Map &&
            raw['ok'] == true) {
          log("✅ [Bazaar] purchase verified: ${purchase.productId}");
          Datum? payment;
          final data = raw['data'];
          if (data is Map) {
            try {
              payment = Datum.fromJson(Map<String, dynamic>.from(data));
            } catch (e) {
              log("⚠️ [Bazaar] could not parse payment datum: $e");
            }
          }
          return DataSuccess(payment);
        }
        final code = CafeBazaarPaymentErrors.extractCode(raw);
        return DataFailed(
          CafeBazaarPaymentErrors.userMessageFor(
            code,
            fallback: CafeBazaarPaymentErrors.extractMessage(
              raw,
              fallback: 'تأیید خرید ناموفق بود',
            ),
          ),
          errorCode: code,
        );
      } on DioException catch (e) {
        lastError = e;
        log("❌ [Bazaar] verify failed attempt=$attempt: $e "
            "status=${e.response?.statusCode} data=${e.response?.data}");
        final code = CafeBazaarPaymentErrors.extractCode(e.response?.data);
        if (code == CafeBazaarPaymentErrors.dynamicPriceInvalid ||
            code == CafeBazaarPaymentErrors.tokenAlreadyUsed ||
            code == CafeBazaarPaymentErrors.verificationFailed) {
          return DataFailed(
            CafeBazaarPaymentErrors.userMessageFor(
              code,
              fallback: CafeBazaarPaymentErrors.extractMessage(
                e.response?.data,
                fallback: e.message ?? 'تأیید خرید ناموفق بود',
              ),
            ),
            errorCode: code,
          );
        }
        final isNetwork = e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.sendTimeout ||
            e.type == DioExceptionType.receiveTimeout ||
            e.type == DioExceptionType.connectionError ||
            e.response == null;
        if (!isNetwork || attempt >= maxAttempts) {
          return DataFailed(
            CafeBazaarPaymentErrors.userMessageFor(
              code,
              fallback: CafeBazaarPaymentErrors.extractMessage(
                e.response?.data,
                fallback: e.message ?? 'تأیید خرید ناموفق بود',
              ),
            ),
            errorCode: code,
          );
        }
        await Future.delayed(Duration(milliseconds: 400 * attempt));
      } on AppException catch (e) {
        return DataFailed(e.message?.toString() ?? 'تأیید خرید ناموفق بود');
      } catch (e) {
        lastError = e;
        if (attempt >= maxAttempts) {
          return DataFailed(e.toString());
        }
      }
    }
    return DataFailed(lastError?.toString() ?? 'تأیید خرید ناموفق بود');
  }

  // Sync Local Cart to Backend with retry mechanism
  Future<void> syncLocalCartToBackend() async {
    log("🔄 Starting local cart sync to backend...");
    final localCartItems = await getLocalCartItems();

    log("📊 Total local cart items to sync: ${localCartItems.length}");

    if (localCartItems.isEmpty) {
      log("📭 No local cart items found - nothing to sync");
      log("ℹ️ Skipping sync process as there are no items to send to server");
      return;
    }

    log("✅ Proceeding with sync for ${localCartItems.length} items");
    int successCount = 0;
    int failureCount = 0;

    for (int i = 0; i < localCartItems.length; i++) {
      final item = localCartItems[i];
      final itemType = item['type'] as String;
      final itemId = item['itemId'] as String;

      log("📤 Syncing item ${i + 1}/${localCartItems.length}:");
      log("   Type: $itemType");
      log("   ID: $itemId");
      log("   Added: ${item['addedAt']}");

      bool syncSuccess = false;
      int retryCount = 0;
      const maxRetries = 3;

      while (!syncSuccess && retryCount < maxRetries) {
        try {
          if (retryCount > 0) {
            log("🔄 Retry attempt ${retryCount + 1} for item ${i + 1}...");
            await Future.delayed(
                Duration(seconds: retryCount * 2)); // Exponential backoff
          }

          log("🌐 Making API call: POST /cart");
          log("   Request body: {\"type\": \"$itemType\", \"itemId\": \"$itemId\"}");

          await _apiProvider.addToCart(
            CartType.values.firstWhere((e) => e.name == itemType),
            itemId,
          );

          log("✅ Successfully synced item ${i + 1}: $itemType - $itemId");
          successCount++;
          syncSuccess = true;
        } catch (e) {
          retryCount++;
          if (e is UnauthorisedException) {
            log("🔐 Authentication error on attempt $retryCount for item ${i + 1}: $e");
            if (retryCount >= maxRetries) {
              log("❌ Max retries reached for item ${i + 1} - authentication failed");
              failureCount++;
            }
          } else {
            log("❌ Failed to sync item ${i + 1} on attempt $retryCount: $e");
            if (retryCount >= maxRetries) {
              log("❌ Max retries reached for item ${i + 1}");
              failureCount++;
            }
          }
        }
      }
    }

    log("📈 Sync summary:");
    log("   ✅ Successfully synced: $successCount items");
    log("   ❌ Failed to sync: $failureCount items");
    log("   📊 Total processed: ${localCartItems.length} items");

    if (successCount > 0) {
      log("🧹 Clearing local cart after successful sync...");
      await clearLocalCart();
      log("✅ Local cart cleared successfully");
    } else {
      log("⚠️ No items were successfully synced - keeping local cart intact");
    }

    log("🎉 Local cart sync process completed!");
  }
}
