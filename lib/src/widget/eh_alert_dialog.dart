import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/utils/route_util.dart';

class EHDialog extends StatelessWidget {
  final String title;
  final String? content;
  final bool showCancelButton;

  const EHDialog({
    Key? key,
    required this.title,
    this.content,
    this.showCancelButton = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return CupertinoAlertDialog(
      title: Text(title),
      content: content == null ? null : Padding(padding: const EdgeInsets.only(top: 6), child: Text(content!)),
      actions: [
        if (showCancelButton)
          CupertinoDialogAction(
            onPressed: backRoute,
            child: Text('cancel'.tr),
          ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => backRoute(result: true),
          child: Text('OK'.tr),
        ),
      ],
    );
  }
}
