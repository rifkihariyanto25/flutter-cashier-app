import 'package:material_ui/material_ui.dart';

const _ink = Color(0xFF12231A);
const _lime = Color(0xFFC9F26B);

/// How the color roles are used here:
/// `secondary` is the lime of the main button, `inverseSurface` the green bar
/// under it, `primaryContainer` the mint areas with the large amounts,
/// `tertiaryContainer` the yellow notices.
ColorScheme _colors(Brightness brightness) {
  final seeded = ColorScheme.fromSeed(
    seedColor: const Color(0xFF0B6B40),
    brightness: brightness,
  );
  if (brightness == Brightness.light) {
    return seeded.copyWith(
      primary: const Color(0xFF0B6B40),
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFC5F0DC),
      onPrimaryContainer: _ink,
      secondary: _lime,
      onSecondary: _ink,
      tertiaryContainer: const Color(0xFFFFE79A),
      onTertiaryContainer: _ink,
      surface: const Color(0xFFF3F7F4),
      onSurface: _ink,
      onSurfaceVariant: const Color(0xFF52635A),
      surfaceContainerLow: Colors.white,
      surfaceContainerHigh: const Color(0xFFEBF1ED),
      outlineVariant: const Color(0xFFD5DFD9),
      inverseSurface: const Color(0xFF0A3A25),
      onInverseSurface: Colors.white,
      inversePrimary: _lime,
      error: const Color(0xFFA3201A),
    );
  }
  return seeded.copyWith(
    primary: _lime,
    onPrimary: _ink,
    primaryContainer: const Color(0xFF17452F),
    onPrimaryContainer: const Color(0xFFF1F7F3),
    secondary: _lime,
    onSecondary: _ink,
    tertiaryContainer: const Color(0xFF5A4A12),
    onTertiaryContainer: const Color(0xFFFFF3CC),
    surface: const Color(0xFF0B1610),
    onSurface: const Color(0xFFF1F7F3),
    onSurfaceVariant: const Color(0xFFAFC2B7),
    surfaceContainerLow: const Color(0xFF16231B),
    surfaceContainerHigh: const Color(0xFF24362C),
    outlineVariant: const Color(0xFF33463B),
    inverseSurface: const Color(0xFF1B5A3C),
    onInverseSurface: Colors.white,
    inversePrimary: _lime,
    error: const Color(0xFFFFB0A6),
  );
}

ThemeData laciTheme(Brightness brightness) {
  final colors = _colors(brightness);
  const bold = TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.6);
  const button = TextStyle(
    fontFamily: 'Bricolage Grotesque',
    fontWeight: FontWeight.w700,
    fontSize: 19,
  );
  const text = TextTheme(
    displayLarge: TextStyle(
      fontSize: 72,
      height: 1,
      letterSpacing: -3.5,
      fontWeight: FontWeight.w700,
    ),
    displayMedium: TextStyle(
      fontSize: 54,
      height: 1.05,
      letterSpacing: -2.4,
      fontWeight: FontWeight.w700,
    ),
    headlineMedium: TextStyle(
      fontSize: 32,
      height: 1.1,
      letterSpacing: -1.1,
      fontWeight: FontWeight.w700,
    ),
    headlineSmall: bold,
    titleLarge: bold,
    titleMedium: TextStyle(
      fontSize: 17,
      letterSpacing: 0,
      fontWeight: FontWeight.w700,
    ),
    bodyLarge: TextStyle(letterSpacing: 0, fontWeight: FontWeight.w500),
    bodyMedium: TextStyle(
      fontSize: 16,
      letterSpacing: 0,
      fontWeight: FontWeight.w500,
    ),
    labelLarge: TextStyle(
      fontSize: 16,
      letterSpacing: 0,
      fontWeight: FontWeight.w700,
    ),
  );
  return ThemeData(
    colorScheme: colors,
    textTheme: text,
    fontFamily: 'Bricolage Grotesque',
    scaffoldBackgroundColor: colors.surface,
    appBarTheme: AppBarTheme(
      toolbarHeight: 72,
      centerTitle: false,
      backgroundColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Bricolage Grotesque',
        fontSize: 26,
        letterSpacing: -0.8,
        fontWeight: FontWeight.w700,
        color: colors.onSurface,
      ),
      actionsPadding: const EdgeInsets.only(right: 16),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colors.secondary,
        foregroundColor: colors.onSecondary,
        minimumSize: const Size(64, 60),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        textStyle: button,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        backgroundColor: colors.surfaceContainerLow,
        foregroundColor: colors.onSurface,
        minimumSize: const Size.square(48),
      ),
    ),
    chipTheme: ChipThemeData(
      showCheckmark: false,
      side: BorderSide.none,
      shape: const StadiumBorder(),
      backgroundColor: colors.surfaceContainerLow,
      selectedColor: colors.inverseSurface,
      labelStyle: TextStyle(
        fontFamily: 'Bricolage Grotesque',
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.onInverseSurface
              : colors.onSurface,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    ),
  );
}

/// The bar of every page below the first one.
class BackBar extends AppBar {
  BackBar({super.key, super.title, super.actions})
    : super(
        leadingWidth: 64,
        leading: const Align(
          alignment: AlignmentDirectional.centerEnd,
          child: BackButton(),
        ),
        titleSpacing: 12,
      );
}

/// An amount that shrinks instead of wrapping or being cut off.
class Amount extends StatelessWidget {
  const Amount(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(text, style: style, maxLines: 1),
    );
  }
}
