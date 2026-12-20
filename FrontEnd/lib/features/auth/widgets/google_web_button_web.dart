import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_sign_in_web/web_only.dart' as google;

/// Nút "Đăng nhập bằng Google" do Google vẽ trong khung riêng của họ, nên cỡ và chữ theo
/// quy định của Google: rộng tối đa 400.
class GoogleWebButton extends StatefulWidget {
  const GoogleWebButton({super.key});

  @override
  State<GoogleWebButton> createState() => _GoogleWebButtonState();
}

class _GoogleWebButtonState extends State<GoogleWebButton> {
  static const _maxWidth = 400.0;
  static const _height = 44.0;

  /// Giữ lại giữa các lần dựng: cấu hình mới là Google vẽ lại nút, nhìn như nhấp nháy.
  google.GSIButtonConfiguration? _config;

  google.GSIButtonConfiguration _configFor(double width, google.GSIButtonTheme theme) {
    final current = _config;
    if (current != null && current.minimumWidth == width && current.theme == theme) return current;
    return _config = google.GSIButtonConfiguration(
      type: google.GSIButtonType.standard,
      theme: theme,
      size: google.GSIButtonSize.large,
      // Câu "Tiếp tục sử dụng dịch vụ bằng Google" dài quá, bị cắt hai đầu trên điện thoại hẹp.
      text: google.GSIButtonText.signinWith,
      shape: google.GSIButtonShape.pill,
      logoAlignment: google.GSIButtonLogoAlignment.center,
      minimumWidth: width,
      locale: 'vi',
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(builder: (context, constraints) {
      final width = math.min(constraints.maxWidth, _maxWidth).floorToDouble();
      return SizedBox(
        height: _height,
        child: Center(
          child: google.renderButton(
            configuration: _configFor(width, dark ? google.GSIButtonTheme.filledBlack : google.GSIButtonTheme.outline),
          ),
        ),
      );
    });
  }
}
