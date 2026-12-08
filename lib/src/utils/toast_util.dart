import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';

FToast _fToast = FToast();

void initToast(BuildContext context) {
  _fToast.init(context);
}

void toast(String msg, {bool isCenter = true, bool isShort = true}) {
  if (_fToast.context == null || Get.context == null) {
    return;
  }

  final BuildContext ctx = Get.context!;
  Widget toastWidget = LiquidGlassContainer(
    borderRadius: 999,
    blurSigma: 22,
    refraction: 10,
    chromatic: 1.2,
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    child: Text(
      msg,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.2,
        color: IOS27Palette.label(ctx),
      ),
    ),
  );

  _fToast.removeCustomToast();
  _fToast.showToast(
    child: toastWidget,
    toastDuration: Duration(seconds: isShort ? 1 : 2),
    positionedToastBuilder: (context, child) {
      if (isCenter) {
        return Positioned(
          top: 50,
          bottom: 50,
          left: 24,
          right: 24,
          child: Center(child: child),
        );
      }
      return Positioned(
        bottom: 112.0,
        left: 24.0,
        right: 24.0,
        child: Center(child: child),
      );
    },
  );
}
