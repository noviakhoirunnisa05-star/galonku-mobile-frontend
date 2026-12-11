import 'package:flutter/material.dart';

class GalonKuHeader extends StatelessWidget {
  final Widget? trailing;
  final Widget? bottomChild;

  const GalonKuHeader({
    super.key,
    this.trailing,
    this.bottomChild,
  });

  static const Color primaryBlue = Color(0xFF0061D5);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE6ECF8), width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFDCE7FE),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 97, 213, 0.08),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/login-galonku.png',
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.two_wheeler,
                      color: primaryBlue,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'GalonKu',
                style: TextStyle(
                  color: primaryBlue,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
              ),
              if (trailing != null) ...[
                const Spacer(),
                trailing!,
              ],
            ],
          ),
          if (bottomChild != null) ...[
            const SizedBox(height: 10),
            bottomChild!,
          ],
        ],
      ),
    );
  }
}