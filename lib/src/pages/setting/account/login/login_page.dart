import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:jhentai/src/extension/get_logic_extension.dart';
import 'package:jhentai/src/pages/setting/account/login/login_page_logic.dart';
import 'package:jhentai/src/pages/setting/account/login/login_page_state.dart';
import 'package:jhentai/src/widget/ios27/ios27_components.dart';
import 'package:jhentai/src/widget/ios27/ios27_palette.dart';
import 'package:jhentai/src/widget/ios27/liquid_glass.dart';
import 'package:jhentai/src/widget/loading_state_indicator.dart';

class LoginPage extends StatelessWidget {
  final LoginPageLogic logic = Get.put<LoginPageLogic>(LoginPageLogic());
  final LoginPageState state = Get.find<LoginPageLogic>().state;

  LoginPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: IOS27Palette.groupedBackground(context),
      appBar: LiquidGlassAppBar(
        title: Text('login'.tr),
      ),
      body: Builder(
        builder: (bodyContext) {
          final double topInset = MediaQuery.paddingOf(bodyContext).top;
          final double bottomInset = MediaQuery.viewInsetsOf(bodyContext).bottom;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            padding: EdgeInsets.fromLTRB(20, topInset + 24, 20, bottomInset + 36),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: GetBuilder<LoginPageLogic>(
                  id: LoginPageLogic.formId,
                  builder: (_) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(bodyContext),
                      const SizedBox(height: 24),
                      _buildModeSegment(bodyContext),
                      const SizedBox(height: 20),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: KeyedSubtree(
                          key: ValueKey<LoginType>(state.loginType),
                          child: _buildActiveForm(bodyContext),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    final bool isDark = IOS27Palette.isDark(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LiquidGlassContainer(
          width: 72,
          height: 72,
          borderRadius: 22,
          blurSigma: 24,
          refraction: 14,
          chromatic: 1.5,
          tintColor: accent.withValues(alpha: isDark ? 0.22 : 0.12),
          alignment: Alignment.center,
          child: Icon(
            CupertinoIcons.person_crop_circle_fill,
            size: 40,
            color: accent,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'login'.tr,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: IOS27Palette.label(context),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'E-Hentai / ExHentai',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
            letterSpacing: -0.1,
            color: IOS27Palette.secondaryLabel(context),
          ),
        ),
      ],
    );
  }

  Widget _buildModeSegment(BuildContext context) {
    final bool isDark = IOS27Palette.isDark(context);

    return CupertinoSlidingSegmentedControl<LoginType>(
      groupValue: state.loginType,
      backgroundColor: IOS27Palette.fill(context).withValues(alpha: isDark ? 0.85 : 0.78),
      thumbColor: isDark ? const Color(0xFF3A3A3C) : IOS27Palette.lightCardSurface,
      padding: const EdgeInsets.all(3),
      children: {
        LoginType.password: _buildSegmentLabel(context, 'passwordTab'.tr, state.loginType == LoginType.password),
        LoginType.cookie: _buildSegmentLabel(context, 'cookieTab'.tr, state.loginType == LoginType.cookie),
        LoginType.web: _buildSegmentLabel(context, 'webTab'.tr, state.loginType == LoginType.web),
      },
      onValueChanged: (LoginType? value) {
        if (value == null || value == state.loginType) {
          return;
        }
        HapticFeedback.selectionClick();
        state.loginType = value;
        logic.tabController.index = value.index;
        logic.update([LoginPageLogic.formId]);
      },
    );
  }

  Widget _buildSegmentLabel(BuildContext context, String text, bool selected) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          letterSpacing: -0.2,
          color: selected ? IOS27Palette.label(context) : IOS27Palette.secondaryLabel(context),
        ),
      ),
    );
  }

  Widget _buildActiveForm(BuildContext context) {
    switch (state.loginType) {
      case LoginType.password:
        return _PasswordTabBody(logic: logic, state: state);
      case LoginType.cookie:
        return _CookieTabBody(logic: logic, state: state);
      case LoginType.web:
        return _WebTabBody(logic: logic, state: state);
    }
  }
}

class _PasswordTabBody extends StatelessWidget {
  final LoginPageLogic logic;
  final LoginPageState state;

  const _PasswordTabBody({required this.logic, required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        IOS27GroupedSection(
          margin: EdgeInsets.zero,
          dividerIndent: 48,
          children: [
            _buildUsernameField(context),
            _buildPasswordField(context),
          ],
        ),
        const SizedBox(height: 20),
        _PrimaryPillButton(
          onPressed: logic.handleLogin,
          child: GetBuilder<LoginPageLogic>(
            id: LoginPageLogic.loadingStateId,
            builder: (_) => LoadingStateIndicator(
              useCupertinoIndicator: true,
              loadingState: state.loginState,
              indicatorRadius: 10,
              indicatorColor: Colors.white,
              idleWidgetBuilder: () => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(CupertinoIcons.arrow_right_circle_fill, size: 19, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'login'.tr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              successWidgetBuilder: () => const Icon(CupertinoIcons.checkmark, color: Colors.white, size: 20),
              errorWidgetSameWithIdle: true,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildUsernameField(BuildContext context) {
    return _IOS27InputRow(
      icon: CupertinoIcons.person_fill,
      child: TextFormField(
        initialValue: state.userName,
        textInputAction: TextInputAction.next,
        onEditingComplete: state.passwordFocusNode.requestFocus,
        onChanged: (userName) => state.userName = userName,
        style: TextStyle(fontSize: 15.5, color: IOS27Palette.label(context)),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          hintText: 'userName'.tr,
          hintStyle: TextStyle(fontSize: 15, color: IOS27Palette.tertiaryLabel(context)),
        ),
      ),
    );
  }

  Widget _buildPasswordField(BuildContext context) {
    return GetBuilder<LoginPageLogic>(
      builder: (_) => _IOS27InputRow(
        icon: CupertinoIcons.lock_fill,
        trailing: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              state.obscureText = !state.obscureText;
              logic.update();
            },
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                state.obscureText ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                size: 19,
                color: IOS27Palette.secondaryLabel(context),
              ),
            ),
          ),
        ),
        child: TextFormField(
          initialValue: state.password,
          focusNode: state.passwordFocusNode,
          obscureText: state.obscureText,
          textInputAction: TextInputAction.done,
          onChanged: (password) => state.password = password,
          onFieldSubmitted: (_) => logic.handleLogin(),
          style: TextStyle(fontSize: 15.5, color: IOS27Palette.label(context)),
          decoration: InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            hintText: 'password'.tr,
            hintStyle: TextStyle(fontSize: 15, color: IOS27Palette.tertiaryLabel(context)),
          ),
        ),
      ),
    );
  }
}

class _CookieTabBody extends StatelessWidget {
  final LoginPageLogic logic;
  final LoginPageState state;

  const _CookieTabBody({required this.logic, required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GetBuilder<LoginPageLogic>(
          id: LoginPageLogic.cookieFormId,
          builder: (_) => IOS27GroupedSection(
            margin: EdgeInsets.zero,
            dividerIndent: 48,
            children: [
              _buildIpbMemberIdField(context),
              _buildIpbPassHashField(context),
              _buildIgneousRow(context),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildVerificationOptions(context),
        const SizedBox(height: 20),
        _PrimaryPillButton(
          onPressed: logic.handleLogin,
          child: GetBuilder<LoginPageLogic>(
            id: LoginPageLogic.loadingStateId,
            builder: (_) => LoadingStateIndicator(
              useCupertinoIndicator: true,
              loadingState: state.loginState,
              indicatorRadius: 10,
              indicatorColor: Colors.white,
              idleWidgetBuilder: () => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(CupertinoIcons.checkmark_shield_fill, size: 19, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(
                    'verifyAndLogin'.tr,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              successWidgetBuilder: () => const Icon(CupertinoIcons.checkmark, color: Colors.white, size: 20),
              errorWidgetSameWithIdle: true,
            ),
          ),
        ),
      ],
    );
  }

  TextEditingController _controllerWithEndSelection(String? value) {
    final String text = value ?? '';
    return TextEditingController.fromValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );
  }

  Widget _buildIpbMemberIdField(BuildContext context) {
    return _IOS27InputRow(
      icon: CupertinoIcons.number,
      trailing: Text(
        '*',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: IOS27Palette.appleRed(context)),
      ),
      child: TextFormField(
        key: const Key('ipbMemberId'),
        textInputAction: TextInputAction.next,
        onEditingComplete: state.ipbPassHashFocusNode.requestFocus,
        controller: _controllerWithEndSelection(state.ipbMemberId),
        style: TextStyle(fontSize: 15, color: IOS27Palette.label(context)),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          hintText: 'ipb_member_id',
          hintStyle: TextStyle(fontSize: 14.5, color: IOS27Palette.tertiaryLabel(context)),
        ),
        onChanged: (ipbMemberId) => state.ipbMemberId = ipbMemberId,
      ),
    );
  }

  Widget _buildIpbPassHashField(BuildContext context) {
    return _IOS27InputRow(
      icon: CupertinoIcons.lock_shield,
      trailing: Text(
        '*',
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: IOS27Palette.appleRed(context)),
      ),
      child: TextFormField(
        key: const Key('ipbPassHash'),
        focusNode: state.ipbPassHashFocusNode,
        textInputAction: TextInputAction.next,
        controller: _controllerWithEndSelection(state.ipbPassHash),
        style: TextStyle(fontSize: 15, color: IOS27Palette.label(context)),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          hintText: 'ipb_pass_hash',
          hintStyle: TextStyle(fontSize: 14.5, color: IOS27Palette.tertiaryLabel(context)),
        ),
        onEditingComplete: state.igneousFocusNode.requestFocus,
        onFieldSubmitted: (_) => logic.handleLogin(),
        onChanged: (ipbPassHash) => state.ipbPassHash = ipbPassHash,
      ),
    );
  }

  Widget _buildIgneousRow(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    final bool isDark = IOS27Palette.isDark(context);

    return _IOS27InputRow(
      icon: CupertinoIcons.sparkles,
      trailing: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            logic.pasteCookie();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.doc_on_clipboard, size: 14, color: accent),
                const SizedBox(width: 4),
                Text(
                  'parse'.tr,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      child: TextFormField(
        key: const Key('igneous'),
        focusNode: state.igneousFocusNode,
        textInputAction: TextInputAction.done,
        controller: _controllerWithEndSelection(state.igneous),
        style: TextStyle(fontSize: 15, color: IOS27Palette.label(context)),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          hintText: 'igneousHint'.tr,
          hintStyle: TextStyle(fontSize: 14.5, color: IOS27Palette.tertiaryLabel(context)),
        ),
        onChanged: (igneous) => state.igneous = igneous,
        onFieldSubmitted: (_) => logic.handleLogin(),
      ),
    );
  }

  Widget _buildVerificationOptions(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;

    return GetBuilder<LoginPageLogic>(
      id: LoginPageLogic.cookieVerificationTypeId,
      builder: (_) => IOS27GroupedSection(
        margin: EdgeInsets.zero,
        dividerIndent: 16,
        children: [
          _buildVerificationRow(
            context: context,
            type: CookieVerificationType.normal,
            title: 'onlineVerification'.tr,
            accent: accent,
          ),
          _buildVerificationRow(
            context: context,
            type: CookieVerificationType.webview,
            title: '${'onlineVerification'.tr}（WebView${'assist'.tr}）',
            accent: accent,
          ),
          _buildVerificationRow(
            context: context,
            type: CookieVerificationType.skip,
            title: 'skipVerification'.tr,
            accent: accent,
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationRow({
    required BuildContext context,
    required CookieVerificationType type,
    required String title,
    required Color accent,
  }) {
    final bool isSelected = state.cookieVerificationType == type;
    return IOS27NavigationTile(
      title: title,
      showChevron: false,
      trailing: isSelected
          ? Icon(CupertinoIcons.checkmark, size: 18, color: accent)
          : const SizedBox(width: 18),
      onTap: () {
        state.cookieVerificationType = type;
        logic.updateSafely([LoginPageLogic.cookieVerificationTypeId]);
      },
    );
  }
}

class _WebTabBody extends StatelessWidget {
  final LoginPageLogic logic;
  final LoginPageState state;

  const _WebTabBody({required this.logic, required this.state});

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        IOS27GroupedSection(
          margin: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IOS27IconBadge(
                    icon: CupertinoIcons.globe,
                    color: accent,
                    size: 48,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'webTabHint'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: IOS27Palette.secondaryLabel(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _PrimaryPillButton(
          onPressed: logic.handleWebLogin,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(CupertinoIcons.compass_fill, size: 19, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                'launchWebLogin'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IOS27InputRow extends StatelessWidget {
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  const _IOS27InputRow({
    required this.icon,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Icon(icon, size: 19, color: IOS27Palette.secondaryLabel(context)),
          ),
          const SizedBox(width: 10),
          Expanded(child: child),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class _PrimaryPillButton extends StatefulWidget {
  final VoidCallback onPressed;
  final Widget child;

  const _PrimaryPillButton({
    required this.onPressed,
    required this.child,
  });

  @override
  State<_PrimaryPillButton> createState() => _PrimaryPillButtonState();
}

class _PrimaryPillButtonState extends State<_PrimaryPillButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;
    final bool isDark = IOS27Palette.isDark(context);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          HapticFeedback.selectionClick();
          widget.onPressed();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(IOS27Palette.pillRadius),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: isDark ? 0.34 : 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
