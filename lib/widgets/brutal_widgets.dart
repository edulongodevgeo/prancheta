import 'package:flutter/material.dart';

const ink = Color(0xFF111111);
const paper = Color(0xFFF3EFDC);
const signalRed = Color(0xFFFF3B18);
const signalYellow = Color(0xFFFFE600);
const signalBlue = Color(0xFF2055FF);

class BrutalBox extends StatelessWidget {
  const BrutalBox({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(12),
    this.shadow = true,
  });
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) => Container(
    margin: EdgeInsets.only(right: shadow ? 5 : 0, bottom: shadow ? 5 : 0),
    padding: padding,
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: ink, width: 3),
      boxShadow: shadow
          ? const [BoxShadow(color: ink, offset: Offset(5, 5), blurRadius: 0)]
          : null,
    ),
    child: child,
  );
}

class BrutalButton extends StatelessWidget {
  const BrutalButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = signalYellow,
    this.foreground = ink,
    this.expanded = true,
    this.fontSize = 15,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final Color foreground;
  final bool expanded;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      backgroundColor: onPressed == null ? Colors.grey.shade400 : color,
      foregroundColor: foreground,
      disabledForegroundColor: ink,
      minimumSize: const Size(0, 54),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: ink, width: 3),
      ),
      textStyle: TextStyle(
        fontWeight: FontWeight.w900,
        fontSize: fontSize,
        letterSpacing: .7,
      ),
    );
    final button = Container(
      decoration: const BoxDecoration(
        boxShadow: [BoxShadow(color: ink, offset: Offset(4, 4), blurRadius: 0)],
      ),
      child: icon == null
          ? FilledButton(onPressed: onPressed, style: style, child: Text(label))
          : FilledButton.icon(
              onPressed: onPressed,
              icon: Icon(icon, size: 20),
              label: Text(label),
              style: style,
            ),
    );
    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class AppBrand extends StatelessWidget {
  const AppBrand({super.key, this.compact = false, this.onTap});
  final bool compact;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.zero,
    child: Row(
      children: [
        Container(
          width: compact ? 34 : 42,
          height: compact ? 34 : 42,
          decoration: BoxDecoration(
            color: signalRed,
            border: Border.all(color: ink, width: 3),
          ),
          child: Icon(Icons.sports_soccer, size: compact ? 21 : 26),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PRANCHETA',
              style: TextStyle(
                fontSize: compact ? 17 : 21,
                fontWeight: FontWeight.w900,
                height: .95,
              ),
            ),
            Text(
              'FUTEBOL SIMULADO',
              style: TextStyle(
                fontSize: compact ? 8 : 9,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

Future<void> confirmReturnHome(BuildContext context) async {
  final leave = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: ink, width: 3),
      ),
      title: const Text('VOLTAR À TELA INICIAL?'),
      content: const Text(
        'As alterações desta tela que ainda não foram salvas serão descartadas.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('PERMANECER'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('IR PARA A HOME'),
        ),
      ],
    ),
  );
  if (leave == true && context.mounted) {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
