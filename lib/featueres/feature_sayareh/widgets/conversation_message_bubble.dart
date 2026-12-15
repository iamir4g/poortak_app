import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:poortak/common/services/storage_service.dart';
import 'package:poortak/common/utils/audio_text_highlight.dart';
import 'package:poortak/common/utils/digit_utils.dart';
import 'package:poortak/common/utils/font_size_helper.dart';
import 'package:poortak/common/utils/sentence_splitter.dart';
import 'package:poortak/config/dimens.dart';
import 'package:poortak/config/myColors.dart';
import 'package:poortak/featueres/feature_sayareh/data/models/conversation_model.dart';
import 'package:poortak/locator.dart';

/// Widget برای نمایش یک حباب پیام در صفحه مکالمه
/// این widget شامل متن پیام، آیکون صوتی و ترجمه (در صورت فعال بودن) می‌باشد
class ConversationMessageBubble extends StatelessWidget {
  /// داده پیام که باید نمایش داده شود
  final Datum message;

  /// مشخص می‌کند که آیا این پیام در حال پخش است
  final bool isCurrentPlaying;

  /// مشخص می‌کند که آیا پخش خودکار فعال است
  final bool isPlaybackActive;

  /// Karaoke highlight synced to audio progress for the current message.
  final AudioHighlightState highlightState;

  /// کلیدهای هر جمله برای اسکرول دقیق به جمله در حال پخش
  final Map<int, GlobalKey>? sentenceKeys;

  /// مشخص می‌کند که آیا ترجمه باید نمایش داده شود
  final bool showTranslations;

  /// تابع callback که هنگام لمس پیام فراخوانی می‌شود
  final VoidCallback onTap;

  const ConversationMessageBubble({
    super.key,
    required this.message,
    required this.isCurrentPlaying,
    this.isPlaybackActive = false,
    this.highlightState = AudioHighlightState.idle,
    this.sentenceKeys,
    required this.showTranslations,
    required this.onTap,
  });

  Widget _sideAvatar({
    required Color backgroundColor,
    String? avatarId,
  }) {
    final hasRemoteAvatar = avatarId != null && avatarId.isNotEmpty;

    return SizedBox(
      width: Dimens.nw(50),
      height: Dimens.nh(50),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: backgroundColor,
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: EdgeInsets.all(0),
          child: ClipOval(
            child: hasRemoteAvatar
                ? CachedNetworkImage(
                    imageUrl: locator<StorageService>()
                        .getDownloadPublicUrl(avatarId),
                    fit: BoxFit.cover,
                    fadeInDuration: const Duration(milliseconds: 150),
                    placeholder: (_, __) => const SizedBox.expand(),
                    errorWidget: (_, __, ___) => const SizedBox.expand(),
                  )
                : const SizedBox.expand(),
          ),
        ),
      ),
    );
  }

  double _sentenceOpacity(int index) {
    if (!isPlaybackActive || !isCurrentPlaying) return 1.0;
    // Whole message stays fully lit while playing (even if multi-sentence / long).
    if (!kEnableWordKaraokeHighlight) return 1.0;
    if (index == highlightState.sentenceIndex) return 1.0;
    if (index < highlightState.sentenceIndex) return 0.72;
    return 0.18;
  }

  /// کاهش opacity برای پیام‌ها و آواتارهای غیرفعال هنگام پخش جمله
  double get _inactiveMessageOpacity {
    if (!isPlaybackActive || isCurrentPlaying) return 1.0;
    return 0.35;
  }

  TextStyle _baseWordStyle(BuildContext context, Color baseTextColor) {
    return FontSizeHelper.getContentTextStyle(
      context,
      baseFontSize: 16.0.sp,
      color: baseTextColor,
    ).copyWith(
      fontFamily: 'IranSansEn',
      fontWeight: FontWeight.w500,
    );
  }

  InlineSpan _wordSpan({
    required HighlightWord word,
    required TextStyle baseStyle,
    required Color baseTextColor,
    required Color activeColor,
  }) {
    if (!isPlaybackActive || !isCurrentPlaying) {
      return TextSpan(text: word.text, style: baseStyle);
    }

    // Whole-message highlight (karaoke disabled via flag).
    if (!kEnableWordKaraokeHighlight) {
      return TextSpan(
        text: word.text,
        style: baseStyle.copyWith(
          color: baseTextColor.withValues(alpha: 1.0),
          fontWeight: FontWeight.w600,
        ),
      );
    }

    final activeIndex = highlightState.globalWordIndex;
    if (word.globalWordIndex < activeIndex) {
      return TextSpan(
        text: word.text,
        style: baseStyle.copyWith(
          color: baseTextColor.withValues(alpha: 1.0),
          fontWeight: FontWeight.w600,
        ),
      );
    }

    if (word.globalWordIndex > activeIndex) {
      return TextSpan(
        text: word.text,
        style: baseStyle.copyWith(
          color: baseTextColor.withValues(alpha: 0.18),
          fontWeight: FontWeight.w500,
        ),
      );
    }

    // Current word — animate emphasis with wordProgress.
    final t = highlightState.wordProgress.clamp(0.0, 1.0);
    final weight = FontWeight.lerp(FontWeight.w600, FontWeight.w800, t)!;
    final color = Color.lerp(
      baseTextColor,
      activeColor,
      0.35 + (0.65 * t),
    )!;

    return TextSpan(
      text: word.text,
      style: baseStyle.copyWith(
        color: color,
        fontWeight: weight,
      ),
    );
  }

  Widget _buildMessageText({
    required BuildContext context,
    required HighlightTimeline timeline,
    required Color baseTextColor,
  }) {
    final baseStyle = _baseWordStyle(context, baseTextColor);
    final activeColor = MyColors.secondary;
    final children = <InlineSpan>[];

    var lastSentence = -1;
    for (final word in timeline.words) {
      if (word.sentenceIndex != lastSentence) {
        lastSentence = word.sentenceIndex;
        if (sentenceKeys?[word.sentenceIndex] != null) {
          children.add(
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: SizedBox(
                key: sentenceKeys![word.sentenceIndex],
                width: 0,
                height: 0,
              ),
            ),
          );
        }
      }

      children.add(
        _wordSpan(
          word: word,
          baseStyle: baseStyle,
          baseTextColor: baseTextColor,
          activeColor: activeColor,
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        style: baseStyle,
        child: Text.rich(
          textDirection: TextDirection.ltr,
          TextSpan(children: children),
        ),
      ),
    );
  }

  Widget _buildTranslationText({
    required BuildContext context,
    required Color translationColor,
  }) {
    final translationSentences =
        splitIntoSentences(localizeDigits(message.translation));

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Text.rich(
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.start,
        TextSpan(
          children: [
            for (var index = 0; index < translationSentences.length; index++)
              TextSpan(
                text: translationSentences[index],
                style: FontSizeHelper.getContentTextStyle(
                  context,
                  baseFontSize: 12.0.sp,
                  color: translationColor.withValues(
                    alpha: _sentenceOpacity(index),
                  ),
                  fontWeight: isPlaybackActive &&
                          isCurrentPlaying &&
                          (!kEnableWordKaraokeHighlight ||
                              index == highlightState.sentenceIndex)
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
          ],
        ),
        softWrap: true,
      ),
    );
  }

  double _bubbleMaxWidth(double rowMaxWidth) {
    // Small safety margin avoids sub-pixel RenderFlex overflow on some devices.
    return (rowMaxWidth - Dimens.nw(50) - Dimens.small - 2)
        .clamp(0.0, double.infinity);
  }

  Widget _buildBubble({
    required double maxWidth,
    required Color bubbleColor,
    required BorderRadius borderRadius,
    required BuildContext context,
    required HighlightTimeline timeline,
    required Color baseTextColor,
    required Color translationColor,
  }) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: maxWidth,
        minHeight: Dimens.nh(49),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: borderRadius,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: Dimens.nw(14),
            vertical: Dimens.nh(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMessageText(
                context: context,
                timeline: timeline,
                baseTextColor: baseTextColor,
              ),
              if (showTranslations) ...[
                SizedBox(height: 4.h),
                _buildTranslationText(
                  context: context,
                  translationColor: translationColor,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFirstPerson = message.isMaleSpeaker;
    final displayText = localizeDigits(message.text);
    final timeline = buildHighlightTimeline(displayText);

    final bubbleColor = isDark
        ? (isFirstPerson
            ? MyColors.conversationFirstPersonBubbleDark
            : MyColors.conversationSecondPersonBubbleDark)
        : (isFirstPerson
            ? MyColors.conversationBubbleRightLight
            : MyColors.conversationBubbleLeftLight);

    final sideCircleColor = isDark
        ? (isFirstPerson
            ? MyColors.conversationSecondPersonBubbleDark
            : MyColors.conversationFirstPersonBubbleDark)
        : (isFirstPerson
            ? MyColors.conversationSideCircleRightLight
            : MyColors.conversationSideCircleLeftLight);

    final baseTextColor =
        isDark ? MyColors.profileTextPrimaryDark : MyColors.text2;
    final translationColor =
        isDark ? MyColors.loginTextSecondaryDark : MyColors.text3;

    final bubbleRadiusRightPerson = BorderRadius.only(
      topLeft: Radius.circular(Dimens.nr(5)),
      topRight: Radius.circular(Dimens.nr(25)),
      bottomRight: Radius.circular(Dimens.nr(25)),
      bottomLeft: Radius.circular(Dimens.nr(25)),
    );

    final bubbleRadiusLeftPerson = BorderRadius.only(
      topLeft: Radius.circular(Dimens.nr(25)),
      topRight: Radius.circular(Dimens.nr(5)),
      bottomRight: Radius.circular(Dimens.nr(25)),
      bottomLeft: Radius.circular(Dimens.nr(25)),
    );
    return Align(
      alignment: isFirstPerson ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: Dimens.nh(6),
            horizontal: Dimens.medium,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bubbleMaxWidth = _bubbleMaxWidth(constraints.maxWidth);

              final messageRow = Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                textDirection: TextDirection.rtl,
                children: isFirstPerson
                    ? [
                        _sideAvatar(
                          backgroundColor: sideCircleColor,
                          avatarId: message.avatarId,
                        ),
                        SizedBox(width: Dimens.small),
                        Flexible(
                          child: _buildBubble(
                            maxWidth: bubbleMaxWidth,
                            bubbleColor: bubbleColor,
                            borderRadius: bubbleRadiusLeftPerson,
                            context: context,
                            timeline: timeline,
                            baseTextColor: baseTextColor,
                            translationColor: translationColor,
                          ),
                        ),
                      ]
                    : [
                        Flexible(
                          child: _buildBubble(
                            maxWidth: bubbleMaxWidth,
                            bubbleColor: bubbleColor,
                            borderRadius: bubbleRadiusRightPerson,
                            context: context,
                            timeline: timeline,
                            baseTextColor: baseTextColor,
                            translationColor: translationColor,
                          ),
                        ),
                        SizedBox(width: Dimens.small),
                        _sideAvatar(
                          backgroundColor: sideCircleColor,
                          avatarId: message.avatarId,
                        ),
                      ],
              );

              return Opacity(
                opacity: _inactiveMessageOpacity,
                child: messageRow,
              );
            },
          ),
        ),
      ),
    );
  }
}
