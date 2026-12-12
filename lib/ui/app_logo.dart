import 'package:material_ui/material_ui.dart';

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 32});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _WalletLogoPainter(
          primaryColor: Theme.of(context).colorScheme.primary,
          secondaryColor: Theme.of(context).colorScheme.secondary,
        ),
      ),
    );
  }
}

class _WalletLogoPainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;

  _WalletLogoPainter({required this.primaryColor, required this.secondaryColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Background rounded rect
    final bgPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.fill;

    final rRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, w, h),
      Radius.circular(w * 0.22),
    );
    canvas.drawRRect(rRect, bgPaint);

    // Wallet body/flap detail
    final accentPaint = Paint()
      ..color = Color.lerp(Colors.white, primaryColor, 0.15) ?? Colors.white
      ..style = PaintingStyle.fill;

    // Draw a stylish curved crest representing currency and security
    final path = Path();
    path.moveTo(w * 0.2, h * 0.5);
    path.quadraticBezierTo(w * 0.5, h * 0.35, w * 0.8, h * 0.5);
    path.lineTo(w * 0.8, h * 0.75);
    path.quadraticBezierTo(w * 0.5, h * 0.85, w * 0.2, h * 0.75);
    path.close();
    canvas.drawPath(path, accentPaint);

    // Coin / Accent dot
    final coinPaint = Paint()
      ..color = secondaryColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(w * 0.5, h * 0.62), w * 0.12, coinPaint);

    // Inner symbol
    final innerPaint = Paint()
      ..color = primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.03
      ..strokeCap = StrokeCap.round;

    // Dollar/Euro style vertical tick
    canvas.drawLine(
      Offset(w * 0.5, h * 0.53),
      Offset(w * 0.5, h * 0.71),
      innerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
