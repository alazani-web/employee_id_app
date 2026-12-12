
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

enum ActionResultType { success, delete, error, info }

class ActionResultDialog extends StatefulWidget {
  final ActionResultType type;
  final String title;
  final String? name;
  final String message;

  const ActionResultDialog({
    super.key,
    required this.type,
    required this.title,
    this.name,
    required this.message,
  });

  static Future<void> show(
    BuildContext context, {
    required ActionResultType type,
    required String title,
    String? name,
    required String message,
  }) {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'إغلاق',
      barrierColor: Colors.black45,
      transitionDuration: const Duration(milliseconds: 250),
      pageBuilder: (_, __, ___) => ActionResultDialog(
        type: type,
        title: title,
        name: name,
        message: message,
      ),
      transitionBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
        );

        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: .88, end: 1).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  // اللون الأساسي للرمز والنص.
  Color get mainColor {
    switch (type) {
      case ActionResultType.delete:
      case ActionResultType.error:
        return const Color(0xffE5252A);
      case ActionResultType.info:
        return const Color(0xff2864D7);
      case ActionResultType.success:
        return const Color(0xff218B0D);
    }
  }

  // لون خلفية شارة الحالة.
  Color get lightColor {
    switch (type) {
      case ActionResultType.delete:
      case ActionResultType.error:
        return const Color(0xffffeeee);
      case ActionResultType.info:
        return const Color(0xffEAF1FF);
      case ActionResultType.success:
        return const Color(0xffE7F9EE);
    }
  }

  // لون حدود الدائرة.
  Color get circleBorderColor {
    switch (type) {
      case ActionResultType.delete:
      case ActionResultType.error:
        return const Color(0xffF0AAAA);
      case ActionResultType.info:
        return const Color(0xffA9C4F3);
      case ActionResultType.success:
        return const Color(0xffB5D99B);
    }
  }

  @override
  State<ActionResultDialog> createState() => _ActionResultDialogState();
}

class _ActionResultDialogState extends State<ActionResultDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _checkController;

  @override
  void initState() {
    super.initState();

    _checkController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..forward();
  }

  @override
  void dispose() {
    _checkController.dispose();
    super.dispose();
  }

  String get _statusText {
    switch (widget.type) {
      case ActionResultType.delete:
        return 'تم الحذف بنجاح';
      case ActionResultType.error:
        return 'تعذر إكمال العملية';
      case ActionResultType.info:
        return 'يرجى مراجعة التفاصيل';
      case ActionResultType.success:
        return 'تمت العملية بنجاح';
    }
  }

  IconData get _icon {
    switch (widget.type) {
      case ActionResultType.delete:
        return LucideIcons.trash2;
      case ActionResultType.error:
        return LucideIcons.circleAlert;
      case ActionResultType.info:
        return LucideIcons.info;
      case ActionResultType.success:
        return LucideIcons.check;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);

    final dialogWidth = math.min(280.0, screen.width - 32);
    final dialogHeight = math.min(245.0, screen.height - 48);

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Center(
          child: SizedBox(
            width: dialogWidth,
            height: dialogHeight,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(21),
                border: Border.all(
                  color: const Color(0xffE9EDF4),
                  width: 1,
                ),
                boxShadow: const [
                  BoxShadow(
                    blurRadius: 24,
                    offset: Offset(0, 8),
                    color: Color(0x26000000),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _iconCircle(),

                  const SizedBox(height: 9),

                  // عنوان العملية.
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xff172033),
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),

                  // اسم الموظف أو الزائر.
                  if (widget.name != null &&
                      widget.name!.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      widget.name!,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xff526078),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],

                  const SizedBox(height: 8),

                  // تفاصيل العملية.
                  Text(
                    widget.message,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xff7A8495),
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),

                  const SizedBox(height: 9),

                  // شارة حالة العملية.
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: widget.lightColor,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _icon,
                          color: widget.mainColor,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _statusText,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: widget.mainColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // الدائرة الشفافة ذات الحدود الملونة.
  Widget _iconCircle() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .7, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) {
        return Transform.scale(
          scale: scale,
          child: child,
        );
      },
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          color: Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: widget.circleBorderColor,
            width: 2,
          ),
        ),
        alignment: Alignment.center,
        child: widget.type == ActionResultType.success
            ? AnimatedBuilder(
                animation: _checkController,
                builder: (_, __) => CustomPaint(
                  size: const Size(29, 29),
                  painter: _CheckPainter(
                    progress: _checkController.value,
                    color: widget.mainColor,
                  ),
                ),
              )
            : Icon(
                _icon,
                color: widget.mainColor,
                size: 23,
              ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _CheckPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(size.width * .18, size.height * .52)
      ..lineTo(size.width * .42, size.height * .73)
      ..lineTo(size.width * .82, size.height * .27);

    final metric = path.computeMetrics().first;

    canvas.drawPath(
      metric.extractPath(
        0,
        metric.length * progress.clamp(0, 1),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color;
  }
}
