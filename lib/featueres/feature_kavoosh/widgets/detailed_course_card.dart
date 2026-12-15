import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:poortak/common/services/getImageUrl_service.dart';
import 'package:poortak/config/dimens.dart';
import 'package:poortak/config/myColors.dart';
import 'package:poortak/config/myTextStyle.dart';

class DetailedCourseCard extends StatelessWidget {
  final String title;
  final String author;
  final String date;
  final bool isPurchased;
  final String? imagePath;
  final String? thumbnailId;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  const DetailedCourseCard({
    super.key,
    required this.title,
    required this.author,
    required this.date,
    this.isPurchased = false,
    this.imagePath,
    this.thumbnailId,
    this.backgroundColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: EdgeInsets.only(
          bottom: Dimens.medium,
          left: Dimens.medium,
          right: Dimens.medium,
        ),
        constraints: BoxConstraints(minHeight: 140.h),
        decoration: BoxDecoration(
          color: isDark ? MyColors.termsBackgroundDark : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: isDark ? Border.all(color: MyColors.darkBorder) : null,
          // boxShadow: isDark
          //     ? null
          //     : [
          //         BoxShadow(
          //           color: Colors.black.withValues(alpha: 0.05),
          //           blurRadius: 10.r,
          //           offset: Offset(0, 4.h),
          //         ),
          //       ],
        ),
        child: Row(
          children: [
            // Image Container
            Padding(
              padding: EdgeInsets.all(12.0.r),
              child: Container(
                width: 100.w,
                height: 116.h,
                decoration: BoxDecoration(
                  color: isDark
                      ? MyColors.darkBackgroundSecondary
                      : (backgroundColor ?? MyColors.background1),
                  borderRadius: BorderRadius.circular(16.r),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16.r),
                  child: _buildImage(isDark),
                ),
              ),
            ),

            // Text Content
            Expanded(
              child: Padding(
                padding:
                    EdgeInsets.symmetric(vertical: 16.0.h, horizontal: 8.0.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Title
                    Text(
                      title,
                      style: MyTextStyle.textMatn16Bold.copyWith(
                        color: isDark
                            ? MyColors.darkTextPrimary
                            : MyColors.textMatn2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 8.h),

                    // Author
                    Text(
                      author,
                      style: MyTextStyle.textMatn12W500.copyWith(
                        color: isDark
                            ? MyColors.darkTextSecondary
                            : MyColors.text3,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    SizedBox(height: 12.h),

                    // Bottom Row: Date and Purchased Badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Date
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 14.r,
                                color: isDark
                                    ? MyColors.darkTextSecondary
                                    : MyColors.text4,
                              ),
                              SizedBox(width: 4.w),
                              Flexible(
                                child: Text(
                                  date,
                                  style: MyTextStyle.textMatn10W300.copyWith(
                                    color: isDark
                                        ? MyColors.darkTextSecondary
                                        : MyColors.text4,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),

                        if (isPurchased)
                          Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 8.w, vertical: 4.h),
                            decoration: BoxDecoration(
                              color: MyColors.success.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'خریداری شده',
                                  style: MyTextStyle.textMatn10W300.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: MyColors.success,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(width: 4.w),
                                Icon(
                                  Icons.check_circle,
                                  size: 14.r,
                                  color: MyColors.success,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(bool isDark) {
    final placeholder = Center(
      child: Icon(
        Icons.image,
        color: isDark ? MyColors.darkTextSecondary : Colors.grey,
        size: 40.r,
      ),
    );

    if (imagePath != null && imagePath!.isNotEmpty) {
      return Image.asset(
        imagePath!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    }

    if (thumbnailId != null && thumbnailId!.isNotEmpty) {
      return FutureBuilder<String>(
        future: GetImageUrlService().getImageUrl(thumbnailId!),
        builder: (context, snapshot) {
          final url = snapshot.data;
          if (url == null || url.isEmpty) return placeholder;
          return Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => placeholder,
          );
        },
      );
    }

    return placeholder;
  }
}
