import 'package:extended_image/extended_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/mixin/window_widget_mixin.dart';
import 'package:jhentai/src/routes/routes.dart';
import 'package:jhentai/src/setting/security_setting.dart';
import 'package:jhentai/src/utils/route_util.dart';
import 'package:jhentai/src/utils/string_uril.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';
import 'package:local_auth_windows/local_auth_windows.dart';
import 'package:pinput/pinput.dart';
import 'package:window_manager/window_manager.dart';

class LockPage extends StatefulWidget {
  const LockPage({Key? key}) : super(key: key);

  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> with WindowListener, WindowWidgetMixin {
  String hintText = 'localizedReason'.tr;
  bool _isError = false;

  final TextEditingController controller = TextEditingController();

  @override
  void initState() {
    if (securitySetting.enableBiometricAuth.isTrue) {
      SchedulerBinding.instance.addPostFrameCallback((_) => biometricAuth());
    }
    super.initState();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);
    final Color accent = Theme.of(context).colorScheme.primary;
    final Color dangerColor = IOS27Palette.appleRed(context);

    final PinTheme basePinTheme = PinTheme(
      width: 56,
      height: 60,
      textStyle: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: IOS27Palette.label(context),
      ),
      decoration: BoxDecoration(
        color: IOS27Palette.cardSurface(context).withValues(alpha: isDark ? 0.72 : 0.86),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.14) : Colors.black.withValues(alpha: 0.08),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
    );

    final PinTheme focusedPinTheme = basePinTheme.copyWith(
      decoration: basePinTheme.decoration!.copyWith(
        border: Border.all(color: accent, width: 1.8),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: isDark ? 0.28 : 0.18),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
    );

    final PinTheme submittedPinTheme = basePinTheme.copyWith(
      decoration: basePinTheme.decoration!.copyWith(
        color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
        border: Border.all(color: accent.withValues(alpha: 0.52), width: 1.2),
      ),
    );

    final PinTheme errorPinTheme = basePinTheme.copyWith(
      decoration: basePinTheme.decoration!.copyWith(
        color: dangerColor.withValues(alpha: isDark ? 0.18 : 0.08),
        border: Border.all(color: dangerColor, width: 1.5),
      ),
    );

    return buildWindow(
      child: PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: IOS27Palette.groupedBackground(context),
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Soft iOS 27 ambient radial glow backdrop
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.45),
                    radius: 0.95,
                    colors: [
                      accent.withValues(alpha: isDark ? 0.24 : 0.16),
                      IOS27Palette.appleIndigo.withValues(alpha: isDark ? 0.10 : 0.06),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.48, 1.0],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.65, 0.58),
                    radius: 0.85,
                    colors: [
                      IOS27Palette.appleTeal.withValues(alpha: isDark ? 0.14 : 0.10),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 380),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          LiquidGlassContainer(
                            width: 84,
                            height: 84,
                            borderRadius: 26,
                            blurSigma: 26,
                            refraction: 14,
                            chromatic: 1.8,
                            alignment: Alignment.center,
                            child: Icon(
                              CupertinoIcons.lock_shield_fill,
                              size: 40,
                              color: _isError ? dangerColor : accent,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Text(
                            'JHenTai',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.45,
                              color: IOS27Palette.label(context),
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 180),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: _isError ? FontWeight.w500 : FontWeight.w400,
                              color: _isError ? dangerColor : IOS27Palette.secondaryLabel(context),
                            ),
                            child: Text(
                              hintText,
                              textAlign: TextAlign.center,
                            ),
                          ),
                          if (securitySetting.enablePasswordAuth.isTrue) ...[
                            const SizedBox(height: 32),
                            Pinput(
                              length: 4,
                              controller: controller,
                              pinAnimationType: PinAnimationType.scale,
                              hapticFeedbackType: HapticFeedbackType.lightImpact,
                              obscureText: true,
                              obscuringWidget: Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _isError ? dangerColor : accent,
                                  boxShadow: [
                                    BoxShadow(
                                      color: (_isError ? dangerColor : accent).withValues(alpha: 0.45),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                              separator: const SizedBox(width: 14),
                              preFilledWidget: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: IOS27Palette.tertiaryLabel(context).withValues(alpha: 0.35),
                                ),
                              ),
                              cursor: Container(
                                width: 2,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(1),
                                ),
                              ),
                              defaultPinTheme: basePinTheme,
                              focusedPinTheme: focusedPinTheme,
                              submittedPinTheme: submittedPinTheme,
                              errorPinTheme: errorPinTheme,
                              forceErrorState: _isError,
                              onChanged: (String value) {
                                if (_isError && value.isNotEmpty) {
                                  setState(() {
                                    _isError = false;
                                    hintText = 'localizedReason'.tr;
                                  });
                                }
                              },
                              onCompleted: (String value) {
                                if (keyToMd5(value) != securitySetting.encryptedPassword.value) {
                                  HapticFeedback.heavyImpact();
                                  setState(() {
                                    controller.clear();
                                    _isError = true;
                                    hintText = 'passwordErrorHint'.tr;
                                  });
                                  return;
                                }

                                HapticFeedback.selectionClick();
                                unlock();
                              },
                              closeKeyboardWhenCompleted: false,
                            ),
                          ],
                          if (securitySetting.enableBiometricAuth.isTrue) ...[
                            const SizedBox(height: 36),
                            LiquidGlassIconButton(
                              size: 62,
                              onPressed: biometricAuth,
                              icon: Icon(
                                CupertinoIcons.viewfinder,
                                size: 30,
                                color: accent,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> biometricAuth() async {
    bool success = await LocalAuthentication().authenticate(
      /**
       * @see [local_auth_windows example](https://github.com/flutter/packages/blob/main/packages/local_auth/local_auth_windows/example/lib/main.dart)
       */
      localizedReason: GetPlatform.isWindows ? 'localizedReason'.tr : ' ',
      authMessages: [
        AndroidAuthMessages(
          signInTitle: 'localizedReason'.tr,
          biometricHint: '',
          cancelButton: 'cancel'.tr,
        ),
        IOSAuthMessages(
          localizedFallbackTitle: 'localizedReason'.tr,
          cancelButton: 'cancel'.tr,
        ),
        const WindowsAuthMessages(),
      ],
      options: AuthenticationOptions(
        stickyAuth: true,
        /**
         * @see [local_auth_windows](https://github.com/flutter/packages/blob/733869c981a3d0c649d904febc486b47ddb5f672/packages/local_auth/local_auth_windows/lib/local_auth_windows.dart#L54)
         */
        biometricOnly: !GetPlatform.isWindows,
      ),
    );

    if (!success) {
      return;
    }

    unlock();
  }

  void unlock() {
    /// on launch
    if (isEmptyOrNull(Get.routing.previous)) {
      offRoute(Routes.home);
    }

    /// on resume
    else {
      backRoute();
    }
  }
}
