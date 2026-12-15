import 'dart:async';
import 'dart:developer';

import 'package:app_links/app_links.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poortak/common/utils/prefs_operator.dart';
import 'package:poortak/common/utils/system_ui_helper.dart';
import 'package:poortak/common/widgets/main_tab_header.dart';
import 'package:poortak/common/widgets/adaptive_safe_area.dart';
import 'package:poortak/common/widgets/bottom_nav.dart';
import 'package:poortak/common/widgets/custom_drawer.dart';
import 'package:poortak/common/widgets/logout_confirmation_modal.dart';
import 'package:poortak/common/widgets/exit_confirmation_modal.dart';
import 'package:poortak/common/services/payment_deep_link_service.dart';
import 'package:poortak/common/services/auth_navigation_manager.dart';
import 'package:poortak/common/services/otp_login_session_manager.dart';
import 'package:poortak/common/utils/custom_snackbar.dart';
import 'package:poortak/config/myColors.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/kavoosh_main_screen.dart';
import 'package:poortak/featueres/feature_litner/screens/litner_main_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/profile_screen.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/bloc_storage_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/iknow_access_bloc/iknow_access_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/repositories/sayareh_repository.dart';
import 'package:poortak/featueres/feature_sayareh/screens/sayareh_screen.dart';
import 'package:poortak/featueres/feature_bookmarks/presentation/cubit/bookmark_cubit.dart';
import 'package:poortak/featueres/feature_shopping_cart/screens/shopping_cart_screen.dart';
import 'package:poortak/featueres/feature_shopping_cart/presentation/bloc/shopping_cart_bloc.dart';
import 'package:poortak/featueres/feature_shopping_cart/presentation/bloc/shopping_cart_event.dart';
import 'package:poortak/featueres/feature_payment/presentation/screens/payment_result_screen.dart';
import 'package:poortak/locator.dart';
import 'package:poortak/common/bloc/theme_cubit/theme_cubit.dart';
import 'package:poortak/common/blocs/bottom_nav_cubit/bottom_nav_cubit.dart';
import 'package:poortak/main.dart';

class MainWrapper extends StatefulWidget {
  static const routeName = "/main_wrapper";
  final int? initialIndex;
  const MainWrapper({super.key, this.initialIndex});

  @override
  State<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends State<MainWrapper>
    with RouteAware, WidgetsBindingObserver {
  // Using late init to ensure PageController is created only once
  late final PageController controller;
  final PrefsOperator prefsOperator = locator<PrefsOperator>();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final AuthNavigationManager _authNavigationManager = AuthNavigationManager();
  late final VoidCallback _authNavigationListener;

  late int currentPageIndex;
  bool _isProgrammaticNavigation = false;
  int? _targetPageIndex;

  static const _tabAnimationDuration = Duration(milliseconds: 350);
  static const _tabAnimationCurve = Curves.easeOutCubic;

  // Deep link handling
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  // Define screens as getters to ensure they're created when needed
  List<Widget> get topLevelScreens => [
        const SayarehScreen(),
        const KavooshMainScreen(),
        const ShoppingCartScreen(),
        const LitnerMainScreen(),
        const ProfileScreen(),
      ];

  @override
  void initState() {
    super.initState();
    // Initialize currentPageIndex from widget.initialIndex or default to 0
    currentPageIndex = widget.initialIndex ?? 0;
    // Initialize PageController with initial page
    controller = PageController(initialPage: currentPageIndex);
    _authNavigationListener = _handleAuthNavigation;
    _authNavigationManager.addListener(_authNavigationListener);
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _restoreSystemUi();
      if (widget.initialIndex != null) {
        try {
          context
              .read<BottomNavCubit>()
              .changeSelectedIndex(widget.initialIndex!);
        } catch (e) {
          // BottomNavCubit might not be available yet, ignore
        }
      }
      _handleAuthNavigation();
      _showPendingPaymentResultIfNeeded();
    });

    // Initialize deep link handling for when app is already running
    _initDeepLinks();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      routeObserver.subscribe(this, route);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      applyAppSystemUiMode();
    }
  }

  @override
  void didPopNext() {
    _restoreSystemUi();
  }

  @override
  void didPush() {
    _restoreSystemUi();
  }

  void _showPendingPaymentResultIfNeeded() {
    final pending = locator<PaymentDeepLinkService>().takePendingResult();
    if (pending == null) return;
    _openPaymentResultScreen(pending);
  }

  void _openPaymentResultScreen(PaymentDeepLinkData data) {
    if (!mounted) return;

    Navigator.pushNamed(
      context,
      PaymentResultScreen.routeName,
      arguments: {
        "status": data.ok,
        "ref": data.ref,
      },
    ).then((_) async {
      if (!mounted || data.ok != 1) return;
      try {
        await locator<ShoppingCartBloc>().clearAfterSuccessfulPayment();
      } catch (e) {
        log("⚠️ MainWrapper: Failed to refresh cart after payment: $e");
      }
    });
  }

  Future<void> _initDeepLinks() async {
    _appLinks = AppLinks();

    // Listen for deep links when app is already running
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (Uri uri) {
        log("🔗 MainWrapper: Deep link received: $uri");
        _handleIncomingLink(uri);
      },
      onError: (error) {
        log("❌ MainWrapper: Deep link stream error: $error");
      },
    );
  }

  Future<void> _handleIncomingLink(Uri uri) async {
    log("📌 MainWrapper: Deep Link received: $uri");

    final paymentData = await locator<PaymentDeepLinkService>().tryConsume(uri);
    if (paymentData == null) {
      log("📌 MainWrapper: Deep link ignored (already handled or invalid)");
      return;
    }

    log("📌 MainWrapper: Navigating to PaymentResultScreen");
    if (!mounted) return;

    _openPaymentResultScreen(paymentData);
  }

  @override
  void dispose() {
    routeObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    _linkSubscription?.cancel();
    _authNavigationManager.removeListener(_authNavigationListener);
    controller.dispose();
    super.dispose();
  }

  void _clearPendingLoginIfLeavingLoginTab(int index) {
    if (index == 4) return;
    if (prefsOperator.isLoggedIn()) return;
    if (_authNavigationManager.pendingRequest == null) return;
    _authNavigationManager.clearPendingRequest();
  }

  void _handleAuthNavigation() {
    if (_authNavigationManager.sessionExpiredLogoutRequested) {
      _handleSessionExpiredLogout();
      return;
    }

    if (_authNavigationManager.requestedTabIndex == null &&
        _authNavigationManager.pendingRequest == null) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final requestedTab = _authNavigationManager.requestedTabIndex;
      if (requestedTab != null) {
        _animateToTab(requestedTab);
        _authNavigationManager.clearRequestedTab();
      }

      final pending = _authNavigationManager.pendingRequest;
      if (pending == null) return;

      if (!prefsOperator.isLoggedIn()) {
        // Only navigate once to login tab; keep pending for successful login return.
        if (currentPageIndex != 4) {
          _animateToTab(4);
        }
        return;
      }

      _animateToTab(pending.returnTabIndex);
      final returnRouteName = pending.returnRouteName;
      if (returnRouteName != null && returnRouteName.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 320), () {
          if (!mounted) return;
          Navigator.pushNamed(
            context,
            returnRouteName,
            arguments: pending.returnRouteArguments,
          );
        });
      }
      _authNavigationManager.clearPendingRequest();
    });
  }

  void _handleSessionExpiredLogout() {
    _authNavigationManager.clearSessionExpiredLogout();
    _authNavigationManager.clearPendingRequest();
    _authNavigationManager.clearRequestedTab();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        navigator.popUntil((route) {
          return route.settings.name == MainWrapper.routeName ||
              route.isFirst;
        });
      }

      _logout();
      CustomSnackBar.showSnack(
        context,
        'نشست شما منقضی شده است. لطفا دوباره وارد شوید.',
        MyColors.error,
      );
    });
  }

  void _refreshShoppingCartIfNeeded(int index) {
    if (index != 2) return;

    try {
      final cartBloc = locator<ShoppingCartBloc>();
      if (prefsOperator.isLoggedIn()) {
        cartBloc.add(GetCartEvent());
      } else {
        cartBloc.add(GetLocalCartEvent());
      }
    } catch (e) {
      log("⚠️ Failed to refresh shopping cart: $e");
    }
  }

  void _animateToTab(int index) {
    if (!mounted) return;
    _clearPendingLoginIfLeavingLoginTab(index);
    if (index == currentPageIndex) return;

    _isProgrammaticNavigation = true;
    _targetPageIndex = index;

    context.read<BottomNavCubit>().changeSelectedIndex(index);
    setState(() {
      currentPageIndex = index;
    });
    _refreshShoppingCartIfNeeded(index);

    controller
        .animateToPage(
      index,
      duration: _tabAnimationDuration,
      curve: _tabAnimationCurve,
    )
        .whenComplete(() {
      if (!mounted) return;
      _isProgrammaticNavigation = false;
      _targetPageIndex = null;
    });
  }

  void _onPageChanged(int index) {
    if (_isProgrammaticNavigation && index != _targetPageIndex) {
      return;
    }

    _clearPendingLoginIfLeavingLoginTab(index);
    context.read<BottomNavCubit>().changeSelectedIndex(index);
    if (currentPageIndex != index) {
      setState(() {
        currentPageIndex = index;
      });
    }
    _refreshShoppingCartIfNeeded(index);
  }

  void _logout() async {
    // Clear user data from preferences
    OtpLoginSessionManager().clearSession();
    await prefsOperator.logout();
    final accessBloc = locator<IknowAccessBloc>();
    accessBloc.add(ClearIknowAccessEvent());
    accessBloc.add(FetchIknowAccessEvent(forceRefresh: true));

    // Clear shopping cart (both local and remote)
    try {
      context.read<ShoppingCartBloc>().add(ClearLocalCartEvent());
    } catch (e) {
      log("⚠️ Failed to clear shopping cart: $e");
    }

    try {
      locator<BookmarkCubit>().clear();
    } catch (e) {
      log("⚠️ Failed to clear bookmarks: $e");
    }

    // Navigate to Sayareh screen (index 0) instead of login screen
    _animateToTab(0);
  }

  void _showLogoutConfirmation() {
    LogoutConfirmationModal.show(
      context: context,
      onLogout: _logout,
      onStay: () {
        // Do nothing, just close the modal
      },
    );
  }

  void _showExitConfirmation() {
    ExitConfirmationModal.show(
      context: context,
      onExit: () {
        // Exit the app
        SystemNavigator.pop();
      },
      onStay: () {
        // Do nothing, just close the modal
      },
    );
  }

  void _restoreSystemUi() {
    if (!mounted) return;
    final isDark = context.read<ThemeCubit>().state.isDark;
    applyAppSystemUiMode();
    _applyStatusBarStyle(isDark);
  }

  void _applyStatusBarStyle(bool isDark) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor:
            isDark ? MyColors.darkBackground : Colors.white,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
    );
  }

  Future<bool> _onWillPop() async {
    // First, check if drawer is open
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      // Close the drawer first
      Navigator.of(context).pop();
      return false; // Prevent default back behavior
    }

    // If not on Sayareh screen (index 0), navigate to Sayareh
    if (currentPageIndex != 0) {
      _animateToTab(0);
      return false; // Prevent default back behavior
    }

    // If on Sayareh screen, show exit confirmation
    _showExitConfirmation();
    return false; // Prevent default back behavior
  }

  @override
  Widget build(BuildContext context) {
    // تنظیم مرکزی status bar برای تمام صفحات
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   SystemChrome.setSystemUIOverlayStyle(
    //     const SystemUiOverlayStyle(
    //       statusBarColor: MyColors.primary,
    //       statusBarIconBrightness: Brightness.dark,
    //       statusBarBrightness: Brightness.light,
    //     ),
    //   );
    // });

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => BlocStorageBloc(
            sayarehRepository: locator<SayarehRepository>(),
          ),
        ),
        // BlocProvider(
        //   create: (context) => locator<LitnerBloc>(),
        // ),
      ],
      child: BlocConsumer<ThemeCubit, ThemeState>(
        listenWhen: (previous, current) => previous.isDark != current.isDark,
        listener: (context, themeState) {
          _restoreSystemUi();
        },
        builder: (context, themeState) {
          return PopScope(
            canPop: false,
            onPopInvoked: (didPop) async {
              if (!didPop) {
                await _onWillPop();
              }
            },
            child: Scaffold(
              key: _scaffoldKey,
              backgroundColor: themeState.isDark
                  ? MyColors.darkBackground
                  : Colors.white,
              resizeToAvoidBottomInset: false,
              drawerScrimColor: Colors.black54,
              drawer: const CustomDrawer(),
              body: Column(
                children: [
                  MainTabHeader(
                    isDark: themeState.isDark,
                    onMenuPressed: () =>
                        _scaffoldKey.currentState?.openDrawer(),
                    showLogoutMenu: currentPageIndex == 4 &&
                        prefsOperator.isLoggedIn(),
                    onLogout: _showLogoutConfirmation,
                  ),
                  Expanded(
                    child: MainWrapperScope(
                      isEmbedded: true,
                      child: PageView(
                        controller: controller,
                        physics: const ClampingScrollPhysics(),
                        onPageChanged: _onPageChanged,
                        children: topLevelScreens,
                      ),
                    ),
                  ),
                  BottomNav(
                    controller: controller,
                    onTabSelected: _animateToTab,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
