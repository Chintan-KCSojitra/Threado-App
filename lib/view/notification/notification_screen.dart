import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:thredo/res/color.dart';

import '../../base/base_stateful_widget_state.dart';
import '../../res/style.dart';
import '../../widget/common_appbar.dart';
import '../../widget/text_widget.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends BaseStatefulWidgetState<NotificationScreen> {
  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return const CommonAppBar(title: 'Notifications');
  }

  @override
  Widget buildBody(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_none_rounded, size: 52.sp, color: colorD9D9D9),
            SizedBox(height: 12.h),
            TextWidget(
              text: 'Notifications are not available yet.',
              textAlign: TextAlign.center,
              textStyle: BaseTextStyle.text500.copyWith(fontSize: 14.sp, color: color79747E),
            ),
          ],
        ),
      ),
    );
  }
}
