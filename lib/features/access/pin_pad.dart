import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// Titik PIN dan tombol angka.
class PinPad extends StatelessWidget {
  const PinPad({
    super.key,
    required this.length,
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
    this.minLength = 4,
    this.enabled = true,
  });

  final int length;
  final int minLength;
  final bool enabled;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 28,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < (length < 4 ? 4 : length); i++)
                Container(
                  width: 14,
                  height: 14,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < length ? biru : Colors.transparent,
                    border: Border.all(
                      color: i < length ? biru : garis,
                      width: 2,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          _row([for (final d in row) _key(d, onTap: () => onDigit(d))]),
        _row([
          _key('⌫', label: 'Hapus', onTap: onBackspace, tone: latar),
          _key('0', onTap: () => onDigit('0')),
          _key(
            'OK',
            label: 'Masuk',
            onTap: length >= minLength ? onSubmit : null,
            tone: biru,
          ),
        ]),
      ],
    );
  }

  Widget _row(List<Widget> keys) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: keys),
  );

  Widget _key(
    String text, {
    required VoidCallback? onTap,
    String? label,
    Color tone = putih,
  }) {
    final active = enabled && onTap != null;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Semantics(
        button: true,
        label: label ?? text,
        child: Material(
          color: active
              ? tone
              : Color.alphaBlend(tone.withValues(alpha: 0.45), putih),
          elevation: active ? 4 : 0,
          shadowColor: bayang,
          shape: rounded(18, const BorderSide(color: garis)),
          child: InkWell(
            key: ValueKey('pin-$text'),
            customBorder: rounded(18),
            onTap: active ? onTap : null,
            child: SizedBox(
              width: 76,
              height: 64,
              child: Center(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: text.length > 1 ? 18 : 26,
                    fontWeight: FontWeight.w800,
                    color: tone == biru && active ? putih : teks,
                    fontFeatures: figures,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
