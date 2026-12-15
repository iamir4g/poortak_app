import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:poortak/common/blocs/bottom_nav_cubit/bottom_nav_cubit.dart';
import 'package:poortak/common/services/tts_service.dart';
import 'package:poortak/common/utils/system_ui_helper.dart';
import 'package:poortak/common/widgets/main_wrapper.dart';
import 'package:poortak/config/my_theme.dart';
import 'package:poortak/common/bloc/long_caption_bloc/long_caption_bloc.dart';
import 'package:poortak/featueres/feature_Menu/screens/aboutUs_screen.dart';
import 'package:poortak/featueres/feature_Menu/screens/contactUs_screen.dart';
import 'package:poortak/featueres/feature_Menu/presentation/bloc/contact_us_bloc/contact_us_bloc.dart';
import 'package:poortak/featueres/feature_Menu/screens/faq_screen.dart';
import 'package:poortak/featueres/feature_Menu/presentation/bloc/faq_bloc/faq_bloc.dart';
import 'package:poortak/featueres/feature_Menu/screens/settings_screen.dart';
import 'package:poortak/featueres/feature_Menu/screens/main_reminder.dart';
import 'package:poortak/featueres/feature_intro/presentation/screens/splash_screen.dart';
import 'package:poortak/featueres/feature_match/screens/main_match_screen.dart';
import 'package:poortak/featueres/feature_match/screens/match_screen.dart';
import 'package:poortak/featueres/feature_match/screens/prize_screen.dart'
    as match_prize;
import 'package:poortak/featueres/feature_payment/presentation/screens/payment_result_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/kavoosh_main_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/educational_videos_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/ebooks_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/course_list_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/data/models/kavoosh_tree_type.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/video_detail_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/short_video_player_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/short_video_list_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/book_details_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/self_assessment_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/self_assessment_quizzes_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/screens/self_assessment_quiz_screen.dart';
import 'package:poortak/featueres/feature_kavoosh/presentation/bloc/quiz_session_bloc/quiz_session_bloc.dart';
import 'package:poortak/featueres/feature_litner/presentation/bloc/litner_bloc.dart';
import 'package:poortak/featueres/feature_litner/screens/litner_word_completed_screen.dart';
import 'package:poortak/featueres/feature_litner/screens/litner_word_box_screen.dart';
import 'package:poortak/featueres/feature_litner/screens/litner_words_inprogress_screen.dart';
import 'package:poortak/featueres/feature_sayareh/screens/word_detail_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/favorit_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/login_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/main_points_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/history_prize_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/prize_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/how_to_get_points_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/profile_screen.dart';
import 'package:poortak/featueres/feature_profile/screens/edit_profile_screen.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/lesson_bloc/lesson_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/practice_vocabulary_bloc/practice_vocabulary_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/screens/converstion_screen.dart';
import 'package:poortak/featueres/feature_sayareh/screens/lesson_screen.dart';
import 'package:poortak/featueres/feature_sayareh/screens/practice_vocabulary_screen.dart';
import 'package:poortak/featueres/feature_sayareh/screens/reviewed_vocabularies_screen.dart';
import 'package:poortak/featueres/feature_sayareh/screens/quiz_screen.dart';
import 'package:poortak/featueres/feature_sayareh/screens/quizzes_screen.dart';
import 'package:poortak/featueres/feature_sayareh/screens/vocabulary_screen.dart';
import 'package:poortak/featueres/feature_intro/presentation/bloc/splash_bloc/splash_cubit.dart';
import 'package:poortak/featueres/feature_intro/presentation/screens/intro_main_wrapper.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_bloc.dart';
import 'package:poortak/featueres/feature_profile/presentation/bloc/user_points_total_bloc/user_points_total_event.dart';
import 'package:poortak/featueres/feature_shopping_cart/presentation/bloc/shopping_cart_bloc.dart';
import 'package:poortak/featueres/feature_shopping_cart/presentation/bloc/shopping_cart_event.dart';
import 'package:poortak/featueres/feature_bookmarks/presentation/cubit/bookmark_cubit.dart';
import 'package:poortak/common/utils/prefs_operator.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/sayareh_bloc/sayareh_cubit.dart';
import 'package:poortak/common/bloc/video_download_cubit/video_download_cubit.dart';
import 'package:poortak/locator.dart';
import 'package:poortak/test_screen.dart';
import 'package:poortak/l10n/app_localizations.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/quizes_cubit/cubit/quizes_cubit.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/quiz_start_bloc/quiz_start_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/quiz_answer_bloc/quiz_answer_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/quiz_progress_bloc/quiz_progress_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/data/models/quiz_progress_model.dart';
import 'package:poortak/featueres/feature_sayareh/data/models/quiz_question_model.dart';
import 'package:poortak/featueres/feature_sayareh/screens/first_quiz_screen.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/quiz_result_bloc/quiz_result_bloc.dart';
// For RouteAware
import 'package:poortak/common/bloc/theme_cubit/theme_cubit.dart';
import 'package:poortak/common/bloc/settings_cubit/settings_cubit.dart';
import 'package:poortak/common/bloc/connectivity_cubit/connectivity_cubit.dart';
import 'package:poortak/common/widgets/connectivity_listener.dart';
import 'package:poortak/featueres/feature_match/presentation/bloc/match_bloc/match_bloc.dart';
import 'package:poortak/featueres/feature_sayareh/screens/pdf_reader_screen.dart';
import 'package:poortak/featueres/feature_sayareh/screens/book_detail_screen.dart';
import 'package:poortak/featueres/feature_sayareh/presentation/bloc/single_book_bloc/single_book_cubit.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:poortak/common/services/reminder_notification_service.dart';
import 'dart:io' show Platform;

import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:poortak/config/app_flavor.dart';
import 'package:poortak/config/constants.dart';
import 'package:poortak/config/env.dart';
import 'package:poortak/common/bloc/in_app_purchase_bloc/in_app_purchase_bloc.dart';
import 'package:poortak/common/widgets/in_app_purchase_listener.dart';

final RouteObserver<ModalRoute<void>> routeObserver =
    RouteObserver<ModalRoute<void>>();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void _loadInitialShoppingCart() {
  final bloc = locator<ShoppingCartBloc>();
  final prefsOperator = locator<PrefsOperator>();
  if (prefsOperator.isLoggedIn()) {
    bloc.add(GetCartEvent());
    locator<UserPointsTotalBloc>().add(LoadUserPointsTotalEvent());
  } else {
    bloc.add(GetLocalCartEvent());
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Env.load();
  await initLocator();

  debugPrint(
    '🛒 [Bazaar] android=${Platform.isAndroid} '
    'useBazaarIap=${AppFlavor.useBazaarIap} '
    'flavor=${AppFlavor.appFlavor} '
    'channel=${AppFlavor.paymentChannel}',
  );
  debugPrint('🌐 API baseUrl=${Constants.baseUrl}');

  final startupToken = await locator<PrefsOperator>().getUserToken();
  debugPrint('==================== AUTH TOKEN ====================');
  debugPrint(startupToken ?? 'null');
  debugPrint('====================================================');

  // Request notification and alarm permissions
  if (Platform.isAndroid) {
    final notificationStatus = await Permission.notification.status;
    if (!notificationStatus.isGranted) {
      await Permission.notification.request();
    }

    // Request exact alarm permission for Android 12+
    final exactAlarmStatus = await Permission.scheduleExactAlarm.status;
    if (!exactAlarmStatus.isGranted) {
      await Permission.scheduleExactAlarm.request();
    }
  }

  await locator<TTSService>().initialize();
  await ReminderNotificationService.initialize();
  _loadInitialShoppingCart();

  await applyAppSystemUiMode();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  runApp(MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => SplashCubit()),
        BlocProvider(create: (_) => BottomNavCubit()),
        BlocProvider(create: (_) => locator<ThemeCubit>()),
        BlocProvider(create: (_) => locator<SettingsCubit>()),
        BlocProvider(create: (_) => locator<ConnectivityCubit>()),
        BlocProvider(create: (_) => locator<VideoDownloadCubit>()),
        BlocProvider.value(
          value: locator<ShoppingCartBloc>(),
        ),
        BlocProvider.value(
          value: locator<BookmarkCubit>(),
        ),
        BlocProvider.value(
          value: locator<InAppPurchaseBloc>()
            ..add(const ConnectInAppPurchaseEvent()),
        ),
        BlocProvider.value(
          value: locator<UserPointsTotalBloc>(),
        ),
        BlocProvider(create: (_) => locator<LitnerBloc>()),
      ],
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, themeState) {
          return ScreenUtilInit(
            designSize: const Size(393, 852),
            minTextAdapt: true,
            splitScreenMode: true,
            builder: (context, child) {
              return ConnectivityListener(
                navigatorKey: navigatorKey,
                child: InAppPurchaseListener(
                  navigatorKey: navigatorKey,
                  child: MaterialApp(
                    navigatorKey: navigatorKey,
                    navigatorObservers: [routeObserver],
                    themeMode: themeState.themeMode,
                    theme: MyThemes.lightTheme,
                    darkTheme: MyThemes.darkTheme,
                    initialRoute: "/",
                    localizationsDelegates: const [
                      AppLocalizations.delegate,
                      GlobalMaterialLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                    ],
                    locale: const Locale("fa", ""),
                    supportedLocales: const [
                      Locale("en", ""),
                      Locale("fa", "")
                    ],
                    routes: {
                      AboutUsScreen.routeName: (context) => BlocProvider(
                            create: (context) => locator<LongCaptionBloc>(),
                            child: const AboutUsScreen(),
                          ),
                      ContactUsScreen.routeName: (context) => BlocProvider(
                            create: (context) => locator<ContactUsBloc>(),
                            child: const ContactUsScreen(),
                          ),
                      SettingsScreen.routeName: (context) => SettingsScreen(),
                      FAQScreen.routeName: (context) => BlocProvider(
                            create: (context) => locator<FaqBloc>(),
                            child: const FAQScreen(),
                          ),
                      ReminderScreen.routeName: (context) => ReminderScreen(),
                      IntroMainWrapper.routeName: (context) =>
                          IntroMainWrapper(),
                      TestScreen.routeName: (context) => TestScreen(),
                      MainWrapper.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments;
                        final initialIndex = args is Map<String, dynamic>
                            ? args['initialIndex'] as int?
                            : null;
                        return MainWrapper(initialIndex: initialIndex);
                      },
                      LessonScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return MultiBlocProvider(
                          providers: [
                            BlocProvider(
                              create: (context) =>
                                  SayarehCubit(sayarehRepository: locator()),
                            ),
                            BlocProvider(
                              create: (context) =>
                                  LessonBloc(sayarehRepository: locator()),
                            ),
                          ],
                          child: LessonScreen(
                            index: args['index'],
                            title: args['title'],
                            lessonId: args['lessonId'],
                            purchased: args['purchased'] ?? false,
                          ),
                        );
                      },
                      LoginScreen.routeName: (context) => LoginScreen(),
                      ProfileScreen.routeName: (context) => ProfileScreen(),
                      EditProfileScreen.routeName: (context) =>
                          EditProfileScreen(),
                      VocabularyScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return VocabularyScreen(id: args['id']);
                      },
                      PracticeVocabularyScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return BlocProvider(
                          create: (context) => PracticeVocabularyBloc(
                              sayarehRepository: locator()),
                          child: PracticeVocabularyScreen(
                            courseId: args['courseId'],
                            restart: args['restart'] == true,
                          ),
                        );
                      },
                      ReviewedVocabulariesScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return ReviewedVocabulariesScreen(
                          reviewedVocabularies: (args['reviewedVocabularies']
                                  as List<ReviewedVocabulary>?) ??
                              const [],
                          courseId: args['courseId'],
                        );
                      },
                      ConversationScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return ConversationScreen(
                            conversationId: args['conversationId']);
                      },
                      QuizzesScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return BlocProvider(
                          create: (context) => QuizesCubit(),
                          child: QuizzesScreen(courseId: args['courseId']),
                        );
                      },
                      FirstQuizScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return MultiBlocProvider(
                          providers: [
                            BlocProvider(
                              create: (context) => QuizStartBloc(locator()),
                            ),
                            BlocProvider(
                              create: (context) => QuizAnswerBloc(locator()),
                            ),
                            BlocProvider(
                              create: (context) => QuizProgressBloc(locator()),
                            ),
                            BlocProvider(
                              create: (context) => QuizResultBloc(locator()),
                            ),
                          ],
                          child: FirstQuizScreen(
                            quizId: args['quizId'],
                            courseId: args['courseId'],
                            title: args['title'],
                            description: args['description'] as String?,
                          ),
                        );
                      },
                      QuizScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        final initialProgress = args['quizProgress'];
                        return MultiBlocProvider(
                          providers: [
                            BlocProvider(
                              create: (context) => QuizStartBloc(locator()),
                            ),
                            BlocProvider(
                              create: (context) => QuizAnswerBloc(locator()),
                            ),
                            BlocProvider(
                              create: (context) => QuizProgressBloc(
                                locator(),
                                initialProgress:
                                    initialProgress is QuizProgressData
                                        ? initialProgress
                                        : null,
                              ),
                            ),
                            BlocProvider(
                              create: (context) => QuizResultBloc(locator()),
                            ),
                          ],
                          child: QuizScreen(
                            quizId: args['quizId'],
                            courseId: args['courseId'],
                            title: args['title'],
                            description: args['description'] as String?,
                            initialQuestion: args['initialQuestion']
                                as QuizesQuestion?,
                          ),
                        );
                      },
                      LitnerWordsInprogressScreen.routeName: (context) =>
                          LitnerWordsInprogressScreen(),
                      LitnerWordBoxScreen.routeName: (context) =>
                          LitnerWordBoxScreen(),
                      LitnerWordCompletedScreen.routeName: (context) =>
                          LitnerWordCompletedScreen(),
                      WordDetailScreen.routeName: (context) {
                        final raw = ModalRoute.of(context)?.settings.arguments;
                        if (raw is Map<String, dynamic>) {
                          final w = raw['word'];
                          final t = raw['translation'];
                          if (w is String && t is String && w.isNotEmpty) {
                            debugPrint(
                                '[Routes] Navigating to WordDetailScreen word="$w" translation="$t"');
                            return WordDetailScreen(
                              word: w,
                              translation: t,
                            );
                          }
                        }
                        debugPrint(
                            '[Routes] Invalid arguments for WordDetailScreen: $raw');
                        return const Scaffold(
                          body: Center(
                              child: Text(
                                  'پارامترهای ورودی صفحه کلمه نامعتبر هستند')),
                        );
                      },
                      KavooshMainScreen.routeName: (context) =>
                          KavooshMainScreen(),
                      EducationalVideosScreen.routeName: (context) =>
                          const EducationalVideosScreen(),
                      EBooksScreen.routeName: (context) => const EBooksScreen(),
                      CourseListScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return CourseListScreen(
                          title: args['title']?.toString() ?? '',
                          type: args['type']?.toString(),
                          categoryId: args['categoryId']?.toString() ?? '',
                          treeType: args['treeType'] is KavooshTreeType
                              ? args['treeType'] as KavooshTreeType
                              : null,
                        );
                      },
                      VideoDetailScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>?;
                        return VideoDetailScreen(
                          courseId: args?['courseId']?.toString() ?? '',
                          title: args?['title']?.toString(),
                        );
                      },
                      ShortVideoPlayerScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>?;
                        return ShortVideoPlayerScreen(
                          videoId: args?['videoId']?.toString() ?? '',
                          title: args?['title']?.toString(),
                        );
                      },
                      ShortVideoListScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>?;
                        return ShortVideoListScreen(
                          title: args?['title']?.toString() ?? 'ویدیوهای کوتاه',
                          categoryId: args?['categoryId']?.toString(),
                        );
                      },
                      BookDetailsScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>?;
                        return BookDetailsScreen(
                          bookId: args?['bookId']?.toString() ?? '',
                          title: args?['title']?.toString(),
                        );
                      },
                      SelfAssessmentScreen.routeName: (context) =>
                          const SelfAssessmentScreen(),
                      SelfAssessmentQuizzesScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>?;
                        return SelfAssessmentQuizzesScreen(
                          categoryId: args?['categoryId']?.toString() ?? '',
                          categoryTitle:
                              args?['categoryTitle']?.toString() ?? '',
                        );
                      },
                      SelfAssessmentQuizScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>?;
                        return BlocProvider(
                          create: (_) => locator<QuizSessionBloc>(),
                          child: SelfAssessmentQuizScreen(
                            quizId: args?['quizId']?.toString() ?? '',
                            title: args?['title']?.toString() ?? '',
                            questionCount: args?['questionCount'] is int
                                ? args!['questionCount'] as int
                                : int.tryParse(
                                      args?['questionCount']?.toString() ??
                                          '',
                                    ) ??
                                    20,
                          ),
                        );
                      },
                      PaymentResultScreen.routeName: (context) {
                        final args = ModalRoute.of(context)?.settings.arguments
                            as Map<String, dynamic>;
                        return PaymentResultScreen(
                          ok: args['status'] is int
                              ? args['status']
                              : int.parse(args['status'].toString()),
                          ref: args['ref'],
                        );
                      },
                      MainMatchScreen.routeName: (context) => MainMatchScreen(),
                      MatchScreen.routeName: (context) => BlocProvider(
                            create: (context) => locator<MatchBloc>(),
                            child: const MatchScreen(),
                          ),
                      match_prize.MatchPrizeScreen.routeName: (context) =>
                          const match_prize.MatchPrizeScreen(),
                      MainPointsScreen.routeName: (context) =>
                          MainPointsScreen(),
                      HistoryPrizeScreen.routeName: (context) =>
                          HistoryPrizeScreen(),
                      PrizeScreen.routeName: (context) => PrizeScreen(),
                      HowToGetPointsScreen.routeName: (context) =>
                          HowToGetPointsScreen(),
                      FavoritScreen.routeName: (context) => FavoritScreen(),
                      BookDetailScreen.routeName: (context) =>
                          const BookDetailScreen(),
                      PdfReaderScreen.routeName: (context) {
                        return MultiBlocProvider(
                          providers: [
                            BlocProvider(
                              create: (context) =>
                                  SingleBookCubit(sayarehRepository: locator()),
                            ),
                            BlocProvider(
                              create: (context) =>
                                  ShoppingCartBloc(repository: locator()),
                            ),
                          ],
                          child: PdfReaderScreen(),
                        );
                      },
                    },
                    debugShowCheckedModeBanner: false,
                    title: 'Poortak',
                    home: SplashScreen(),
                  ),
                ),
              );
            },
          );
        },
      )));
}
