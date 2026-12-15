import 'package:material_ui/material_ui.dart';
import 'package:poortak/common/widgets/bottom_nav.dart';

class TestScreen extends StatelessWidget {
  static const routeName = "/test_screen";

  TestScreen({super.key});

  final PageController pageController = PageController();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: BottomNav(
        controller: pageController,
        onTabSelected: (index) {
          pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        },
      ),
    );
  }
}
