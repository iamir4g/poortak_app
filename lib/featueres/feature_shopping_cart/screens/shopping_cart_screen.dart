import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';

import 'package:poortak/common/widgets/dot_loading_widget.dart';
import 'package:poortak/common/widgets/primaryButton.dart';
import 'package:poortak/common/widgets/reusable_modal.dart';
import 'package:poortak/featueres/feature_profile/screens/how_to_get_points_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/login_screen.dart';

import 'package:poortak/common/resources/data_state.dart';
import 'package:poortak/common/utils/svg_embedded_png.dart';
import 'package:poortak/config/dimens.dart';
import 'package:poortak/config/myColors.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_bloc.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_event.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_state.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/shopping_cart_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/presentation/bloc/shopping_cart_bloc.dart';
import 'package:poortak/featueres/feature_shopping_cart/presentation/bloc/shopping_cart_event.dart';
import 'package:poortak/featueres/feature_shopping_cart/presentation/bloc/shopping_cart_state.dart';
import 'package:poortak/featueres/feature_shopping_cart/data/models/checkout_cart_model.dart';
import 'package:poortak/featueres/feature_shopping_cart/repositories/shopping_cart_repository.dart';
import 'package:poortak/featueres/feature_shopping_cart/utils/cafebazaar_payment_errors.dart';
import 'package:poortak/featueres/feature_payment/presentation/screens/payment_result_screen.dart';
import 'package:poortak/featueres/feature_sayareh/data/models/iknow_package_pricing.dart';
import 'package:poortak/featueres/feature_sayareh/data/models/iknow_summary_model.dart';
import 'package:poortak/featueres/feature_sayareh/data/models/sayareh_home_model.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/iknow_access_bloc/iknow_access_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/widgets/iknow_package_breakdown.dart';
import 'package:poortak/featueres/feature_sayareh/data/models/single_book_model.dart';
import 'package:poortak/featueres/feature_sayareh/repositories/sayareh_repository.dart';
import 'package:poortak/featueres/feature_kavoosh/data/models/kavoosh_book_detail_model.dart';
import 'package:poortak/featueres/feature_kavoosh/data/models/video_course_detail_model.dart';
import 'package:poortak/featueres/feature_kavoosh/repositories/kavoosh_repository.dart';
import 'package:poortak/common/services/getImageUrl_service.dart';
import 'package:poortak/featueres/feature_shopping_cart/widgets/cart_summary_section.dart';
import 'package:poortak/featueres/feature_shopping_cart/widgets/cart_item_card.dart';
import 'package:poortak/featueres/feature_shopping_cart/widgets/cart_points_discount_panel.dart';
import 'package:poortak/featueres/feature_shopping_cart/widgets/referral_code_card.dart';
import 'package:poortak/featueres/feature_shopping_cart/utils/cart_item_pricing.dart';
import 'package:poortak/featueres/feature_shopping_cart/presentation/cubit/cart_points_discount_cubit.dart';
import 'package:poortak/l10n/app_localizations.dart';
import 'package:poortak/locator.dart';
// import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:url_launcher/url_launcher.dart';
import 'package:poortak/common/utils/money_utils.dart';
import 'package:poortak/common/utils/prefs_operator.dart';
import 'package:poortak/common/error_handling/app_exception.dart';
import 'package:poortak/common/bloc/in_app_purchase_bloc/in_app_purchase_bloc.dart';
import 'package:poortak/common/models/bazaar_checkout_item.dart';
import 'package:poortak/config/app_flavor.dart';
import 'package:poortak/config/env.dart';
import 'dart:developer';

class _LocalCartDisplayItem {
  final String title;
  final String description;
  final int price;
  final String? thumbnailId;
  final String type;
  final String? bazaarSku;
  final IKnowPackagePricing? packagePricing;

  const _LocalCartDisplayItem({
    required this.title,
    required this.description,
    required this.price,
    required this.type,
    this.thumbnailId,
    this.bazaarSku,
    this.packagePricing,
  });
}

class ShoppingCartScreen extends StatefulWidget {
  static const routeName = "/shopping_cart_screen";
  const ShoppingCartScreen({super.key});

  @override
  State<ShoppingCartScreen> createState() => _ShoppingCartScreenState();
}

class _ShoppingCartScreenState extends State<ShoppingCartScreen> {
  final SayarehRepository _sayarehRepository = locator<SayarehRepository>();
  final KavooshRepository _kavooshRepository = locator<KavooshRepository>();
  final Map<String, Future<_LocalCartDisplayItem>> _localCartItemCache = {};
  Future<IKnowSummaryModel>? _summaryFuture;
  late final CartPointsDiscountCubit _pointsDiscountCubit;

  @override
  void dispose() {
    _pointsDiscountCubit.close();
    super.dispose();
  }

  String? _getCartItemOverlayIconPath(String type) {
    if (type == 'IKnowBook' || type == 'Book') {
      return 'assets/images/icons/arcticons--pdf-viewer.svg';
    }
    if (type == 'IKnowCourse' || type == 'VideoCourse') {
      return 'assets/images/icons/carbon--play-outline.svg';
    }
    return null;
  }

  Widget _buildCartItemOverlayIcon(String type) {
    final assetPath = _getCartItemOverlayIconPath(type);
    if (assetPath == null) return const SizedBox.shrink();

    return Positioned(
      right: Dimens.nw(6),
      bottom: Dimens.nh(6),
      child: Container(
        width: Dimens.nr(24),
        height: Dimens.nr(24),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(Dimens.nr(6)),
        ),
        child: Center(
          child: SvgPicture.asset(
            assetPath,
            width: Dimens.nr(16),
            height: Dimens.nr(16),
            colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _pointsDiscountCubit = CartPointsDiscountCubit(
      repository: locator<ShoppingCartRepository>(),
    );
    // Load appropriate cart when screen is initialized
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bloc = context.read<ShoppingCartBloc>();
      _loadAppropriateCart(bloc);
    });
  }

  void _syncPointsDiscountEligibility(
    List<BazaarCheckoutItem> checkoutItems, {
    required int payableToman,
  }) {
    if (!AppFlavor.useBazaarIap || !locator<PrefsOperator>().isLoggedIn()) {
      _pointsDiscountCubit.configureEligibility(
        eligible: false,
        maxPoints: 0,
      );
      return;
    }

    final valid = checkoutItems
        .where(
          (e) => e.bazaarSku.trim().isNotEmpty && e.productType.trim().isNotEmpty,
        )
        .toList();
    final pointsState = locator<UserPointsTotalBloc>().state;
    final remaining = switch (pointsState) {
      UserPointsTotalSuccess(:final data) => data.remaining,
      _ => 0,
    };
    final priceCap = payableToman <= 0
        ? 0
        : payableToman ~/ Env.pointValueToman;
    final eligible = valid.length == 1;
    _pointsDiscountCubit.configureEligibility(
      eligible: eligible,
      item: eligible ? valid.first : null,
      maxPoints: [remaining, priceCap].reduce((a, b) => a < b ? a : b),
    );
  }


  CartTotals _applyPointsDiscountToTotals(CartTotals base) {
    final pointsState = _pointsDiscountCubit.state;
    if (!pointsState.hasActiveDiscount || pointsState.quote == null) {
      return base;
    }
    final payable = pointsState.quote!.finalPriceToman;
    final discount = (base.subTotal - payable).clamp(0, base.subTotal);
    return CartTotals(
      subTotal: base.subTotal,
      discount: discount,
      payable: payable,
    );
  }

  void _promptLogin() {
    ReusableModal.show(
      context: context,
      title: '',
      message: 'لطفا ابتدا وارد حساب کاربری خود شوید',
      type: ModalType.info,
      buttonText: 'ورود به حساب کاربری',
      onButtonPressed: () {
        Navigator.of(context).pop();
        Navigator.pushNamed(context, LoginScreen.routeName);
      },
    );
  }

  void _invalidateSummaryCache() {
    _summaryFuture = null;
    _localCartItemCache.clear();
  }

  IKnowPackagePricing? _packagePricingFromCart(ShoppingCart? cart) {
    return cart?.iknowPackagePricing;
  }

  Future<void> _handlePayNow(
    List<BazaarCheckoutItem> checkoutItems, {
    String? payload,
    String? referrerCode,
    int? pointsToSpend,
    ShoppingCart? cart,
    IKnowPackagePricing? packagePricing,
  }) async {
    if (!locator<PrefsOperator>().isLoggedIn()) {
      _promptLogin();
      return;
    }

    if (context.read<InAppPurchaseBloc>().state is InAppPurchasePurchasing) {
      return;
    }

    final resolvedPackage =
        packagePricing ?? _packagePricingFromCart(cart);

    debugPrint(
      '🛒 PayNow channel=${AppFlavor.paymentChannel} '
      'flavor=${AppFlavor.appFlavor} '
      'useBazaarIap=${AppFlavor.useBazaarIap} '
      'items=$checkoutItems '
      'pointsToSpend=$pointsToSpend '
      'payable=${resolvedPackage?.payablePrice} '
      'deduction=${resolvedPackage?.appliedDeduction}',
    );

    if (resolvedPackage != null && resolvedPackage.isFree) {
      await _completeServerCheckout(allowOnBazaar: true);
      return;
    }

    if (AppFlavor.useBazaarIap) {
      final items = <BazaarCheckoutItem>[];
      for (final item in checkoutItems) {
        final sku = item.bazaarSku.trim();
        final type = item.productType.trim();
        if (sku.isEmpty || type.isEmpty) continue;
        items.add(BazaarCheckoutItem(bazaarSku: sku, productType: type));
      }
      if (items.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'شناسه یا نوع محصول بازار برای این آیتم‌ها تنظیم نشده',
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final pointsState = _pointsDiscountCubit.state;
      final spend = pointsState.serviceUnavailable
          ? 0
          : (pointsToSpend ?? pointsState.pointsToSpend);

      if (spend > 0 && pointsState.isQuoting) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('در حال محاسبه تخفیف امتیاز… کمی صبر کنید'),
            duration: Duration(seconds: 2),
          ),
        );
        return;
      }

      final quote = pointsState.hasActiveDiscount ? pointsState.quote : null;
      final reuseQuote = quote != null &&
          !quote.isExpired &&
          quote.token.trim().isNotEmpty &&
          quote.nonce.trim().isNotEmpty;

      debugPrint(
        '🛒 Bazaar purchase, skipping IPG checkout. '
        'items=${items.map((e) => '${e.productType}:${e.bazaarSku}').toList()} '
        'points=$spend reuseQuote=$reuseQuote '
        'requireOwnershipQuote=${resolvedPackage?.hasOwnershipDeduction == true}',
      );
      if (reuseQuote) {
        _pointsDiscountCubit.commitQuoteForPayment();
      }
      context.read<InAppPurchaseBloc>().add(
            PurchaseProductsEvent(
              items: items,
              payload: payload,
              referrerCode: referrerCode,
              pointsToSpend: spend > 0 ? spend : null,
              quoteNonce: reuseQuote ? quote.nonce.trim() : null,
              quoteToken: reuseQuote ? quote.token.trim() : null,
              quoteExpiresAt: reuseQuote ? quote.expiresAt : null,
              requireOwnershipQuote:
                  resolvedPackage?.hasOwnershipDeduction == true,
            ),
          );
      return;
    }

    await _completeServerCheckout(allowOnBazaar: false);
  }

  Future<void> _completeServerCheckout({required bool allowOnBazaar}) async {
    try {
      final result = await locator<ShoppingCartRepository>().checkoutCart(
        allowOnBazaar: allowOnBazaar,
      );
      log("✅ Checkout response isFree=${result.isFree} "
          "amount=${result.amount} paymentId=${result.paymentId}");

      if (result.isFree || result.amount <= 0 || !result.shouldOpenGateway) {
        await _handleCheckoutSuccess(result);
        return;
      }

      await launchUrl(
        Uri.parse(result.url!),
        mode: LaunchMode.externalApplication,
      );
    } catch (e) {
      log("❌ Checkout failed: $e");
      if (!mounted) return;
      await _handleCheckoutError(e);
    }
  }

  Future<void> _handleCheckoutSuccess(CheckoutData result) async {
    _invalidateSummaryCache();
    locator<IknowAccessBloc>().add(
      FetchIknowAccessEvent(forceRefresh: true),
    );
    await locator<ShoppingCartBloc>().clearAfterSuccessfulPayment();
    if (!mounted) return;
    Navigator.of(context).pushNamed(
      PaymentResultScreen.routeName,
      arguments: {
        'status': 1,
        'ref': result.paymentId.isNotEmpty ? result.paymentId : null,
      },
    );
  }

  Future<void> _handleCheckoutError(Object error) async {
    if (error is UnauthorisedException) {
      _promptLogin();
      return;
    }

    String message = 'خطا در پردازش پرداخت';
    var shouldRefreshCart = false;
    if (error is DioException) {
      message = CafeBazaarPaymentErrors.extractMessage(
        error.response?.data,
        fallback: error.message ?? message,
      );
      if (error.response?.statusCode == 422) {
        shouldRefreshCart = true;
      }
    } else {
      message = '$message: $error';
    }

    if (shouldRefreshCart && mounted) {
      context.read<ShoppingCartBloc>().add(GetCartEvent());
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitReferralCode(String code) async {
    if (!locator<PrefsOperator>().isLoggedIn()) {
      _promptLogin();
      throw ReferralCodeSubmitAborted();
    }

    try {
      await locator<ShoppingCartRepository>().applyReferrerCode(code);
    } on UnauthorisedException {
      if (mounted) {
        _promptLogin();
      }
      throw ReferralCodeSubmitAborted();
    }

    if (!mounted) return;

    context.read<ShoppingCartBloc>().add(GetCartEvent());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BlocListener<InAppPurchaseBloc, InAppPurchaseState>(
      listenWhen: (previous, current) =>
          current is InAppPurchaseFreeCheckoutRequired,
      listener: (context, state) {
        if (state is InAppPurchaseFreeCheckoutRequired) {
          _completeServerCheckout(allowOnBazaar: true);
        }
      },
      child: BlocProvider<CartPointsDiscountCubit>.value(
      value: _pointsDiscountCubit,
      child: BlocBuilder<ShoppingCartBloc, ShoppingCartState>(
        builder: (context, state) {
          log("🔄 Builder called with state: ${state.runtimeType}");

          if (state is ShoppingCartLoading) {
            return _buildCartLoadingUI(isDark);
          }

          // Handle server cart (for logged-in users)
          if (state is ShoppingCartLoaded) {
            log("📦 Builder: ShoppingCartLoaded state - Cart has ${state.cart.items.length} items");
            log("💰 Cart totals - SubTotal: ${state.cart.subTotal}, GrandTotal: ${state.cart.grandTotal}");
            log("🆔 Cart ID: ${state.cart.id}");

            if (state.cart.items.isEmpty) {
              log("📭 Builder: Server cart is empty - showing empty UI");
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _pointsDiscountCubit.reset();
                }
              });
              return buildEmptyCartUI();
            }

            log("✅ Builder: Server cart has items - showing cart UI");
            return _buildCartItemsUI(state.cart, l10n);
          }

          // Handle local cart (for non-logged-in users)
          if (state is LocalCartLoaded) {
            log("📱 Builder: LocalCartLoaded state - Cart has ${state.items.length} items");

            if (state.items.isEmpty) {
              log("📭 Builder: Local cart is empty - showing empty UI");
              return buildEmptyCartUI();
            }

            log("✅ Builder: Local cart has items - showing local cart UI");
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _pointsDiscountCubit.reset();
              }
            });
            return _buildLocalCartItemsUI(state.items, l10n);
          }

        // Handle local cart item added/removed states
        if (state is LocalCartItemAdded || state is LocalCartItemRemoved) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _loadAppropriateCart(context.read<ShoppingCartBloc>());
          });
          return _buildCartLoadingUI(isDark);
        }

        // Handle local cart cleared state
        if (state is LocalCartCleared) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!locator<PrefsOperator>().isLoggedIn()) {
              _loadAppropriateCart(context.read<ShoppingCartBloc>());
            }
          });
          return buildEmptyCartUI();
        }

        if (state is ShoppingCartError) {
          return Container(
            decoration: BoxDecoration(
              gradient: isDark
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF171926),
                        MyColors.darkBackground,
                        Color(0xFF171926),
                      ],
                      stops: [0.1, 0.54, 1.0],
                    )
                  : const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        MyColors.shoppingCartBackground,
                        MyColors.shoppingCartBackground,
                      ],
                    ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    state.message,
                    style: TextStyle(
                      color: isDark ? MyColors.darkTextPrimary : Colors.white,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade800),
                    onPressed: () {
                      _loadAppropriateCart(context.read<ShoppingCartBloc>());
                    },
                    child: const Text("Try Again"),
                  ),
                ],
              ),
            ),
          );
        }

        return Container();
        },
      ),
    ),
    );
  }

  // Helper method to load appropriate cart based on login status
  void _loadAppropriateCart(ShoppingCartBloc bloc) async {
    final prefsOperator = locator<PrefsOperator>();
    final isLoggedIn = prefsOperator.isLoggedIn();

    log("🛒 Loading appropriate cart...");
    log("   User logged in: $isLoggedIn");

    if (isLoggedIn) {
      log("📤 Loading cart from server...");
      bloc.add(GetCartEvent());
      locator<UserPointsTotalBloc>().add(LoadUserPointsTotalEvent());
    } else {
      // User is not logged in - get local cart
      log("📱 Loading local cart...");
      bloc.add(GetLocalCartEvent());
    }
  }

  Future<IKnowSummaryModel?> _getSummaryData() async {
    _summaryFuture ??= () async {
      final DataState<IKnowSummaryModel> summaryState =
          await _sayarehRepository.fetchIknowSummary();
      if (summaryState is DataSuccess<IKnowSummaryModel> &&
          summaryState.data != null) {
        return summaryState.data!;
      }
      throw Exception(summaryState.error ?? 'خطا در دریافت اطلاعات مجموعه');
    }();

    return _summaryFuture;
  }

  int _calculateBundlePayableAmount(IKnowSummaryModel summary) {
    return summary.data.resolvedPayableToman;
  }

  Future<_LocalCartDisplayItem> _loadLocalCartItemData(
      String itemType, String itemId) async {
    if (itemType == 'IKnowCourse') {
      final DataState<Lesson> courseState =
          await _sayarehRepository.fetchCourseById(itemId);
      if (courseState is DataSuccess<Lesson> && courseState.data != null) {
        final course = courseState.data!;
        return _LocalCartDisplayItem(
          title: course.name,
          description: course.description,
          price: MoneyUtils.parseRialToTomanInt(course.price),
          thumbnailId: course.videoThumbnailOrThumbnail,
          type: itemType,
          bazaarSku: course.bazaarSku,
        );
      }
    } else if (itemType == 'IKnowBook') {
      final DataState<SingleBookModel> bookState =
          await _sayarehRepository.fetchBookById(itemId);
      if (bookState is DataSuccess<SingleBookModel> && bookState.data != null) {
        final book = bookState.data!.data;
        return _LocalCartDisplayItem(
          title: book.title,
          description: book.description ?? '',
          price: MoneyUtils.parseRialToTomanInt(book.price),
          thumbnailId: book.thumbnail,
          type: itemType,
          bazaarSku: book.bazaarSku,
        );
      }
    } else if (itemType == 'IKnow') {
      final summary = await _getSummaryData();
      if (summary != null) {
        return _LocalCartDisplayItem(
          title: 'مجموعه کامل سیاره آی نو',
          description:
              'شامل ${summary.data.courses.length} درس و ${summary.data.books.length} کتاب',
          price: _calculateBundlePayableAmount(summary),
          type: itemType,
          bazaarSku: summary.data.settings.bazaarSku,
          packagePricing: summary.data.packageInfo,
        );
      }
    } else if (itemType == 'Book') {
      final DataState<KavooshBookDetail> bookState =
          await _kavooshRepository.fetchBookDetail(bookId: itemId);
      if (bookState is DataSuccess<KavooshBookDetail> &&
          bookState.data != null) {
        final book = bookState.data!;
        return _LocalCartDisplayItem(
          title: book.title,
          description: book.description,
          price: MoneyUtils.parseRialToTomanInt(book.price),
          thumbnailId: book.thumbnailId,
          type: itemType,
        );
      }
    } else if (itemType == 'VideoCourse') {
      final DataState<VideoCourseDetailResponse> courseState =
          await _kavooshRepository.fetchVideoCourseDetail(courseId: itemId);
      if (courseState is DataSuccess<VideoCourseDetailResponse> &&
          courseState.data != null) {
        final course = courseState.data!.course;
        return _LocalCartDisplayItem(
          title: course.title,
          description: course.description,
          price: MoneyUtils.parseRialToTomanInt(course.price),
          thumbnailId: course.thumbnailId,
          type: itemType,
        );
      }
    }

    return _LocalCartDisplayItem(
      title: 'محصول',
      description: 'اطلاعات این آیتم در دسترس نیست',
      price: 0,
      type: itemType,
    );
  }

  Future<_LocalCartDisplayItem> _resolveLocalCartItem(
      Map<String, dynamic> item) {
    final itemType = item['type'] as String;
    final itemId = item['itemId'] as String;
    final cacheKey = '$itemType::$itemId';

    return _localCartItemCache.putIfAbsent(
      cacheKey,
      () => _loadLocalCartItemData(itemType, itemId),
    );
  }

  Future<int> _calculateTotalPrice(
      List<Map<String, dynamic>> localCartItems) async {
    final resolvedItems =
        await Future.wait(localCartItems.map(_resolveLocalCartItem));
    return resolvedItems.fold<int>(0, (sum, item) => sum + item.price);
  }

  Widget _buildPointsHeader() {
    final isLoggedIn = locator<PrefsOperator>().isLoggedIn();
    if (!isLoggedIn) {
      return const SizedBox.shrink();
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: Dimens.nw(32),
        vertical: Dimens.nh(12),
      ),
      decoration: BoxDecoration(
        color: isDark ? MyColors.darkBackgroundSecondary : Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(Dimens.nr(15)),
          bottomRight: Radius.circular(Dimens.nr(15)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'مجموع امتیاز های شما : ',
                        style: TextStyle(
                          fontSize: Dimens.nsp(16),
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? MyColors.darkTextPrimary
                              : const Color(0xFF29303D),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    BlocBuilder<UserPointsTotalBloc, UserPointsTotalState>(
                      builder: (context, state) {
                        final pointsText = switch (state) {
                          UserPointsTotalSuccess(:final data) =>
                            data.remainingDisplay,
                          UserPointsTotalLoading() ||
                          UserPointsTotalInitial() =>
                            '...',
                          UserPointsTotalError() => '—',
                          UserPointsTotalState() => '...',
                        };

                        return Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Dimens.nw(12),
                            vertical: Dimens.nh(6),
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? MyColors.primary.withValues(alpha: 0.18)
                                : const Color(0xFFFFE8CC),
                            borderRadius: BorderRadius.circular(Dimens.nr(10)),
                          ),
                          child: Text(
                            pointsText,
                            style: TextStyle(
                              fontSize: Dimens.nsp(16),
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? MyColors.darkTextPrimary
                                  : const Color(0xFF29303D),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: Dimens.nw(56),
                height: Dimens.nh(56),
                child: Lottie.asset(
                  'assets/images/cart/star.json',
                  fit: BoxFit.contain,
                ),
              ),
            ],
          ),
          SizedBox(height: Dimens.nh(12)),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    HowToGetPointsScreen.routeName,
                  );
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: Dimens.nw(12),
                    vertical: Dimens.nh(8),
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: MyColors.text6),
                    borderRadius: BorderRadius.circular(Dimens.nr(22)),
                  ),
                  child: Center(
                    child: Text(
                      'راهنما ؟',
                      style: TextStyle(
                        fontSize: Dimens.nsp(14),
                        fontWeight: FontWeight.bold,
                        color: MyColors.text6,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: Dimens.small),
              Expanded(
                child: BlocBuilder<CartPointsDiscountCubit,
                    CartPointsDiscountState>(
                  builder: (context, pointsState) {
                    final canUsePoints =
                        pointsState.eligible && AppFlavor.useBazaarIap;
                    final applied = pointsState.hasActiveDiscount ||
                        pointsState.pointsToSpend > 0;
                    final accent = isDark
                        ? MyColors.darkTextSecondary
                        : const Color(0xFFFFA73F);
                    final label = !canUsePoints
                        ? 'امتیاز فقط برای یک محصول بازار'
                        : pointsState.isQuoting
                            ? 'در حال محاسبه امتیاز…'
                            : applied
                                ? 'امتیاز اعمال شد (لغو)'
                                : 'محاسبه امتیاز بر روی سبد خرید';
                    return GestureDetector(
                      onTap: !canUsePoints || pointsState.isQuoting
                          ? null
                          : () => context
                              .read<CartPointsDiscountCubit>()
                              .toggleApplyAllPoints(),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: Dimens.nh(8)),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: canUsePoints
                                ? (isDark
                                    ? MyColors.darkBorder
                                    : const Color(0xFFFFA73F))
                                : (isDark
                                    ? MyColors.darkBorder
                                    : MyColors.text6),
                          ),
                          borderRadius: BorderRadius.circular(Dimens.nr(22)),
                          color: applied && canUsePoints
                              ? (isDark
                                  ? MyColors.primary.withValues(alpha: 0.12)
                                  : const Color(0xFFFFF3E0))
                              : null,
                        ),
                        child: Center(
                          child: pointsState.isQuoting
                              ? SizedBox(
                                  height: Dimens.nh(18),
                                  width: Dimens.nw(18),
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: Dimens.nsp(14),
                                    fontWeight: FontWeight.bold,
                                    color:
                                        canUsePoints ? accent : MyColors.text6,
                                  ),
                                ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCartLoadingUI(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF171926),
                  MyColors.darkBackground,
                  Color(0xFF171926),
                ],
                stops: [0.1, 0.54, 1.0],
              )
            : const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  MyColors.shoppingCartBackground,
                  MyColors.shoppingCartBackground,
                ],
              ),
      ),
      child: Center(child: DotLoadingWidget()),
    );
  }

  // Build empty cart UI
  Widget buildEmptyCartUI() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color:
            isDark ? MyColors.darkBackground : MyColors.shoppingCartBackground,
      ),
      child: Column(
        children: [
          // Header section with points
          _buildPointsHeader(),
          // Main content - empty cart
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  SizedBox(height: Dimens.nh(24)),
                  // White card container
                  Container(
                    margin: EdgeInsets.symmetric(horizontal: Dimens.medium),
                    padding: EdgeInsets.all(Dimens.nw(24)),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color:
                          isDark ? MyColors.termsBackgroundDark : Colors.white,
                      borderRadius: BorderRadius.circular(Dimens.nr(22)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: Dimens.nw(138),
                          height: Dimens.nh(117),
                          child: buildImageFromAssetOrEmbeddedSvg(
                            'assets/images/cart/shopping_cart.svg',
                            fit: BoxFit.contain,
                          ),
                        ),
                        SizedBox(height: Dimens.nh(20)),
                        Text(
                          'سبد خرید شما خالی است!',
                          style: TextStyle(
                            fontSize: Dimens.nsp(16),
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? MyColors.darkTextPrimary
                                : const Color(0xFF3D495C),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: Dimens.nh(24)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Build server cart items UI
  Widget _buildCartItemsUI(ShoppingCart cart, AppLocalizations? l10n) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseTotals = resolveCartTotals(cart);
    final checkoutItems = cart.items
        .map(
          (item) => BazaarCheckoutItem(
            bazaarSku: item.bazaarSku ?? '',
            productType: item.type ?? '',
          ),
        )
        .toList();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncPointsDiscountEligibility(
          checkoutItems,
          payableToman: baseTotals.payable,
        );
      }
    });

    return BlocListener<UserPointsTotalBloc, UserPointsTotalState>(
      listener: (context, _) {
        _syncPointsDiscountEligibility(
          checkoutItems,
          payableToman: baseTotals.payable,
        );
      },
      child: BlocBuilder<CartPointsDiscountCubit, CartPointsDiscountState>(
      builder: (context, pointsState) {
        final totals = _applyPointsDiscountToTotals(baseTotals);
        return Container(
          decoration: BoxDecoration(
            color: isDark
                ? MyColors.darkBackground
                : MyColors.shoppingCartBackground,
          ),
          child: Column(
            children: [
              _buildPointsHeader(),
              // Points slider panel kept in codebase but disabled in cart UI.
              // ignore: dead_code
              if (false) const CartPointsDiscountPanel(),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.of(context).viewInsets.bottom +
                        Dimens.nh(12),
                  ),
                  itemCount: cart.items.length + 1,
                  itemBuilder: (context, index) {
                    if (index == cart.items.length) {
                      return CartSummarySection(
                        subTotal: totals.subTotal,
                        discount: totals.discount,
                        payable: totals.payable,
                        packagePricing: cart.iknowPackagePricing,
                        onReferralSubmit: _submitReferralCode,
                      );
                    }
                    final item = cart.items[index];
                    final pricing = resolveServerCartItemPricing(item);
                    final typeLabel = item.type != null
                        ? _getItemTypeLabel(item.type!)
                        : null;
                    final subtitle =
                        item.quantity != null && item.quantity! > 1
                            ? 'تعداد: ${item.quantity}'
                            : typeLabel;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CartItemCard(
                          title: item.title,
                          subtitle: subtitle,
                          pricing: pricing,
                          onRemove: () {
                            if (item.itemId != null) {
                              context
                                  .read<ShoppingCartBloc>()
                                  .add(RemoveFromCartEvent(item.itemId!));
                            }
                          },
                          image: Stack(
                            fit: StackFit.expand,
                            children: [
                              _buildCartItemImage(item),
                              if (item.type != null)
                                _buildCartItemOverlayIcon(item.type!),
                            ],
                          ),
                        ),
                        if (item.packagePricing != null)
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              Dimens.medium,
                              0,
                              Dimens.medium,
                              Dimens.small,
                            ),
                            child: IKnowPackageBreakdown(
                              pricing: item.packagePricing!,
                              compact: true,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              Container(
                padding: EdgeInsets.all(Dimens.medium),
                decoration: BoxDecoration(
                  color: isDark
                      ? MyColors.darkBackgroundSecondary
                      : MyColors.background,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(Dimens.nr(20)),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    PrimaryButton(
                      width: Dimens.nw(160),
                      height: Dimens.nh(50),
                      lable: totals.payable <= 0
                          ? 'دریافت رایگان'
                          : (l10n?.pay_now ?? "Pay Now"),
                      backgroundColor:
                          isDark ? MyColors.primary : MyColors.secondary,
                      onPressed: () async {
                        await _handlePayNow(
                          checkoutItems,
                          payload: cart.id,
                          cart: cart,
                          packagePricing: cart.iknowPackagePricing,
                          pointsToSpend: pointsState.serviceUnavailable
                              ? 0
                              : pointsState.pointsToSpend,
                        );
                      },
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          textDirection: TextDirection.rtl,
                          text: TextSpan(
                            style: DefaultTextStyle.of(context).style.copyWith(
                                  color: isDark
                                      ? MyColors.darkTextPrimary
                                      : MyColors.textMatn1,
                                  height: 1.0,
                                ),
                            children: [
                              TextSpan(
                                text: MoneyUtils.formatTomanDisplay(
                                  totals.payable,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: Dimens.nsp(18),
                                ),
                              ),
                              TextSpan(
                                text: ' ${l10n?.toman ?? 'تومان'}',
                                style: TextStyle(
                                  fontSize: Dimens.nsp(12),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
    );
  }

  // Build local cart items UI
  Widget _buildLocalCartItemsUI(
      List<Map<String, dynamic>> localCartItems, AppLocalizations? l10n) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color:
            isDark ? MyColors.darkBackground : MyColors.shoppingCartBackground,
      ),
      child: Column(
        children: [
          // Header section with points
          _buildPointsHeader(),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(
                bottom:
                    MediaQuery.of(context).viewInsets.bottom + Dimens.nh(12),
              ),
              itemCount: localCartItems.length + 1,
              itemBuilder: (context, index) {
                if (index == localCartItems.length) {
                  return FutureBuilder<int>(
                    future: _calculateTotalPrice(localCartItems),
                    builder: (context, snapshot) {
                      final totalPrice = snapshot.data ?? 0;
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          Dimens.medium,
                          Dimens.small,
                          Dimens.medium,
                          Dimens.nh(12),
                        ),
                        child: CartSummarySection(
                          subTotal: totalPrice,
                          discount: 0,
                          payable: totalPrice,
                          onReferralSubmit: _submitReferralCode,
                        ),
                      );
                    },
                  );
                }
                final item = localCartItems[index];
                final itemType = item['type'] as String;
                final itemId = item['itemId'] as String;
                return FutureBuilder<_LocalCartDisplayItem>(
                  future: _resolveLocalCartItem(item),
                  builder: (context, snapshot) {
                    final resolvedItem = snapshot.data;
                    final isLoading =
                        snapshot.connectionState == ConnectionState.waiting &&
                            resolvedItem == null;

                    return CartItemCard(
                      title: resolvedItem?.title ??
                          (isLoading ? 'در حال بارگذاری...' : 'محصول'),
                      subtitle: 'نوع: ${_getItemTypeLabel(itemType)}',
                      pricing: resolveCartItemPricing(
                        finalPriceToman: resolvedItem?.price ?? 0,
                      ),
                      onRemove: () {
                        context
                            .read<ShoppingCartBloc>()
                            .add(RemoveFromLocalCartEvent(itemType, itemId));
                      },
                      image: Stack(
                        fit: StackFit.expand,
                        children: [
                          _buildLocalCartItemImage(
                            resolvedItem,
                            itemType,
                          ),
                          _buildCartItemOverlayIcon(itemType),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: EdgeInsets.all(Dimens.medium),
            decoration: BoxDecoration(
              color: isDark
                  ? MyColors.darkBackgroundSecondary
                  : MyColors.background,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(Dimens.nr(20)),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                PrimaryButton(
                  width: Dimens.nw(160),
                  height: Dimens.nh(50),
                  lable: l10n?.pay_now ?? "Pay Now",
                  backgroundColor:
                      isDark ? MyColors.primary : MyColors.secondary,
                  onPressed: () async {
                    final resolvedItems = await Future.wait(
                      localCartItems.map(_resolveLocalCartItem),
                    );
                    await _handlePayNow(
                      resolvedItems
                          .map(
                            (item) => BazaarCheckoutItem(
                              bazaarSku: item.bazaarSku ?? '',
                              productType: item.type,
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                FutureBuilder<int>(
                  future: _calculateTotalPrice(localCartItems),
                  builder: (context, snapshot) {
                    final totalPrice = snapshot.data ?? 0;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          textDirection: TextDirection.rtl,
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: DefaultTextStyle.of(context).style.copyWith(
                                  color: isDark
                                      ? MyColors.darkTextPrimary
                                      : MyColors.textMatn1,
                                  height: 1.0,
                                ),
                            children: [
                              TextSpan(
                                text: MoneyUtils.formatTomanDisplay(totalPrice),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: Dimens.nsp(16),
                                ),
                              ),
                              TextSpan(
                                text: ' ${l10n?.toman ?? 'تومان'}',
                                style: TextStyle(
                                  fontSize: Dimens.nsp(12),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getItemTypeLabel(String itemType) {
    if (itemType == 'IKnowCourse') {
      return 'دوره تکی';
    }
    if (itemType == 'IKnowBook' || itemType == 'Book') {
      return 'کتاب';
    }
    if (itemType == 'VideoCourse') {
      return 'دوره ویدیویی';
    }
    if (itemType == 'IKnow') {
      return 'مجموعه کامل';
    }
    return 'محصول';
  }

  Widget _buildLocalCartItemImage(
      _LocalCartDisplayItem? item, String itemType) {
    if (item?.thumbnailId != null && item!.thumbnailId!.isNotEmpty) {
      return FutureBuilder<String>(
        future: GetImageUrlService().getImageUrl(item.thumbnailId!),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError ||
              !snapshot.hasData ||
              snapshot.data!.isEmpty) {
            return _buildLocalCartFallbackImage(itemType);
          }
          return Image.network(
            snapshot.data!,
            fit: BoxFit.cover,
            width: 100,
            height: 100,
            errorBuilder: (context, error, stackTrace) {
              return _buildLocalCartFallbackImage(itemType);
            },
          );
        },
      );
    }

    if (itemType == 'IKnow') {
      return Image.asset(
        'assets/images/cart/bundle_lesson.png',
        fit: BoxFit.cover,
      );
    }

    return _buildLocalCartFallbackImage(itemType);
  }

  Widget _buildLocalCartFallbackImage(String itemType) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final IconData icon;
    if (itemType == 'IKnowCourse' || itemType == 'VideoCourse') {
      icon = Icons.school;
    } else if (itemType == 'IKnowBook' || itemType == 'Book') {
      icon = Icons.menu_book;
    } else {
      icon = Icons.library_books;
    }

    return Container(
      color: isDark ? MyColors.darkCardBackground : Colors.grey[300],
      child: Icon(
        icon,
        size: Dimens.nr(40),
        color: isDark ? MyColors.darkTextSecondary : Colors.grey[600],
      ),
    );
  }

  String? _resolveCartItemThumbnailId(ShoppingCartItem item) {
    final source = item.source;
    if (source == null) return null;

    if (item.type == 'IKnowCourse') {
      final videoThumbnail = source['videoThumbnail']?.toString();
      if (videoThumbnail != null && videoThumbnail.isNotEmpty) {
        return videoThumbnail;
      }
    }

    final thumbnail = source['thumbnail']?.toString();
    if (thumbnail != null && thumbnail.isNotEmpty) {
      return thumbnail;
    }

    final thumbnailId = source['thumbnailId']?.toString();
    if (thumbnailId != null && thumbnailId.isNotEmpty) {
      return thumbnailId;
    }

    return null;
  }

  // Helper method to build cart item image
  Widget _buildCartItemImage(ShoppingCartItem item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final thumbnailId = _resolveCartItemThumbnailId(item);

    // If we have a thumbnail ID, use GetImageUrlService
    if (thumbnailId != null && thumbnailId.isNotEmpty) {
      return FutureBuilder<String>(
        future: GetImageUrlService().getImageUrl(thumbnailId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError ||
              !snapshot.hasData ||
              snapshot.data!.isEmpty) {
            return Container(
              color: isDark ? MyColors.darkCardBackground : Colors.grey[300],
              child: Icon(
                Icons.image_not_supported,
                size: Dimens.nr(40),
                color: isDark ? MyColors.darkTextSecondary : Colors.grey,
              ),
            );
          }
          return Image.network(
            snapshot.data!,
            fit: BoxFit.cover,
            width: 100,
            height: 100,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: isDark ? MyColors.darkCardBackground : Colors.grey[300],
                child: Icon(
                  Icons.image_not_supported,
                  size: Dimens.nr(40),
                  color: isDark ? MyColors.darkTextSecondary : Colors.grey,
                ),
              );
            },
          );
        },
      );
    }

    if (item.type == 'IKnow') {
      return Image.asset(
        'assets/images/cart/bundle_lesson.png',
        fit: BoxFit.cover,
      );
    }

    // If we have a direct image URL
    if (item.image.isNotEmpty) {
      return Image.network(
        item.image,
        fit: BoxFit.cover,
        width: 100,
        height: 100,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: isDark ? MyColors.darkCardBackground : Colors.grey[300],
            child: Icon(
              Icons.image_not_supported,
              size: Dimens.nr(40),
              color: isDark ? MyColors.darkTextSecondary : Colors.grey,
            ),
          );
        },
      );
    }

    // Default placeholder
    return Container(
      color: isDark ? MyColors.darkCardBackground : Colors.grey[300],
      child: Icon(
        Icons.shopping_cart,
        size: Dimens.nr(40),
        color: isDark ? MyColors.darkTextSecondary : Colors.grey,
      ),
    );
  }
}
