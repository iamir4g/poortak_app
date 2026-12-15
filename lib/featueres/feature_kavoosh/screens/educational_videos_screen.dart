import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:poortak/common/widgets/poortak_app_bar.dart';
import 'package:poortak/config/myColors.dart';
import 'package:poortak/config/myTextStyle.dart';
import 'package:poortak/featueres/feature_kavoosh/data/models/category_nodes_summary_model.dart';
import 'package:poortak/featueres/feature_kavoosh/data/models/kavoosh_tree_type.dart';
import 'package:poortak/featueres/feature_kavoosh/presentation/bloc/categories_bloc/categories_bloc.dart';
import 'package:poortak/featueres/feature_kavoosh/presentation/bloc/categories_bloc/categories_event.dart';
import 'package:poortak/featueres/feature_kavoosh/presentation/bloc/categories_bloc/categories_state.dart';
import 'package:poortak/featueres/feature_kavoosh/widgets/category_content_section.dart';
import 'package:poortak/featueres/feature_kavoosh/widgets/kavoosh_category_tabs.dart';
import 'package:poortak/featueres/feature_kavoosh/widgets/kavoosh_hero_background.dart';
import 'package:poortak/locator.dart';

class EducationalVideosScreen extends StatefulWidget {
  static const String routeName = '/educational-videos';

  const EducationalVideosScreen({super.key});

  @override
  State<EducationalVideosScreen> createState() =>
      _EducationalVideosScreenState();
}

class _EducationalVideosScreenState extends State<EducationalVideosScreen> {
  int _selectedTabIndex = 0;
  List<CategoryNodeSummary> _rootTabs = const [];
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  IconData _tabIconFor(CategoryNodeSummary tab) {
    if (tab.isShortsTab) return Icons.movie_outlined;
    return Icons.play_circle_outline;
  }

  int _defaultTabIndex(List<CategoryNodeSummary> tabs) {
    final preferred = tabs.indexWhere((e) => e.title == 'دوره ها');
    return preferred >= 0 ? preferred : 0;
  }

  List<CategoryNodeSummary> _tabsFromSummary(
    List<CategoryNodeSummary> roots,
  ) {
    final courseTabs = <CategoryNodeSummary>[];
    CategoryNodeSummary? shortsTab;

    for (final root in roots) {
      if (root.looksLikeShortsTab) {
        if (root.subtreeShortVideoCount > 0) {
          shortsTab = root;
        }
        continue;
      }
      courseTabs.add(root);
    }

    if (shortsTab == null) {
      final totalShorts = roots.fold<int>(
        0,
        (sum, root) => sum + root.subtreeShortVideoCount,
      );
      if (totalShorts > 0) {
        shortsTab = CategoryNodeSummary.injectedShorts(
          shortVideoCount: totalShorts,
        );
      }
    }

    if (shortsTab != null) {
      courseTabs.add(shortsTab);
    }
    return courseTabs;
  }

  Widget _buildShortsTabContent(CategoryNodeSummary tab) {
    final childSections = tab.children
        .where((section) => section.subtreeShortVideoCount > 0)
        .toList();
    final sections = childSections.isNotEmpty ? childSections : [tab];

    return SingleChildScrollView(
      padding: EdgeInsets.only(top: 16.h, bottom: 20.h),
      child: Column(
        children: sections
            .map(
              (section) => CategoryContentSection(
                key: ValueKey('short-${section.id}'),
                section: section,
                treeType: KavooshTreeType.video,
                isShortVideo: true,
                seeAllTitlePrefix: 'ویدیوهای کوتاه',
              ),
            )
            .toList(),
      ),
    );
  }

  void _onTabSelected(int index) {
    if (index == _selectedTabIndex) return;
    setState(() => _selectedTabIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  Widget _buildTabContent(CategoryNodeSummary tab, bool isDark) {
    if (tab.isShortsTab) {
      return _buildShortsTabContent(tab);
    }

    if (tab.children.isEmpty) {
      return Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 32.h),
          child: Text(
            'زیردسته‌ای یافت نشد',
            style: MyTextStyle.textMatn14Bold.copyWith(
              color: isDark ? MyColors.darkTextSecondary : Colors.grey,
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.only(top: 16.h, bottom: 20.h),
      child: Column(
        children: tab.children
            .map(
              (section) => CategoryContentSection(
                key: ValueKey(section.id),
                section: section,
                treeType: KavooshTreeType.video,
                seeAllTitlePrefix: 'ویدئو های آموزشی',
              ),
            )
            .toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BlocProvider(
      create: (context) => locator<CategoriesBloc>()
        ..add(
          FetchCategoryNodesSummaryEvent(
            treeType: KavooshTreeType.video,
          ),
        ),
      child: Scaffold(
        backgroundColor: isDark ? MyColors.darkBackground : Colors.white,
        appBar: PoortakAppBar(
          title: 'ویدئو های آموزشی',
          titleStyle: MyTextStyle.textMatn16Bold,
          foregroundColor:
              isDark ? MyColors.darkTextPrimary : const Color(0xFF29303D),
        ),
        body: SafeArea(
          top: false,
          child: BlocConsumer<CategoriesBloc, CategoriesState>(
            listener: (context, state) {
              if (state is CategoriesLoaded) {
                final wasEmpty = _rootTabs.isEmpty;
                final nextTabs = _tabsFromSummary(state.categories);
                var nextIndex = _selectedTabIndex;

                if (wasEmpty) {
                  nextIndex = _defaultTabIndex(nextTabs);
                } else if (nextIndex >= nextTabs.length) {
                  nextIndex = 0;
                }

                setState(() {
                  _rootTabs = nextTabs;
                  _selectedTabIndex = nextIndex;
                });

                if (wasEmpty && nextTabs.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!_pageController.hasClients) return;
                    _pageController.jumpToPage(nextIndex);
                  });
                }
              }
            },
            builder: (context, state) {
              if (state is CategoriesLoading && _rootTabs.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state is CategoriesError && _rootTabs.isEmpty) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: Text(
                      state.message,
                      style: MyTextStyle.textMatn14Bold.copyWith(
                        color: Colors.red,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              if (_rootTabs.isEmpty) {
                return Center(
                  child: Text(
                    'دسته‌بندی‌ای یافت نشد',
                    style: MyTextStyle.textMatn14Bold.copyWith(
                      color: isDark ? MyColors.darkTextSecondary : Colors.grey,
                    ),
                  ),
                );
              }

              final selectedTab = _rootTabs[_selectedTabIndex];

              return Column(
                children: [
                  KavooshHeroBackground(
                    backgroundImageId: selectedTab.backgroundImageId,
                  ),
                  KavooshCategoryTabs(
                    tabs: _rootTabs,
                    selectedIndex: _selectedTabIndex,
                    onSelected: _onTabSelected,
                    iconFor: _tabIconFor,
                  ),
                  Expanded(
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: _rootTabs.length,
                      onPageChanged: (index) {
                        setState(() => _selectedTabIndex = index);
                      },
                      itemBuilder: (context, index) {
                        return _buildTabContent(_rootTabs[index], isDark);
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
