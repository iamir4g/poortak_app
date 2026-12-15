import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:poortak/config/myColors.dart';
import 'package:poortak/config/myTextStyle.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAllTap;

  const SectionHeader({
    super.key,
    required this.title,
    required this.onSeeAllTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.0.w, vertical: 8.0.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: MyTextStyle.textMatn16Bold.copyWith(
                color: isDark ? MyColors.darkTextPrimary : MyColors.textMatn2,
              ),
              textAlign: TextAlign.start,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: 8.w),
          TextButton(
            onPressed: onSeeAllTap,
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'همه',
              style: MyTextStyle.textMatn12Bold.copyWith(
                color: isDark ? MyColors.darkTextSecondary : MyColors.text3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
