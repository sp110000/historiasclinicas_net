// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';

/// Rediseño ERP (diciembre de 2026, design/erp/DISENO.md): naranja #FF6A13
/// solo en la acción principal, neutros piedra (stone) y color solo con
/// significado: verde = todo bien, ámbar = atención, rojo = solo alertas
/// clínicas. Los nombres son los de siempre para no tocar cada pantalla.
///
/// Los contrastes indicados son sobre blanco (WCAG AA pide 4,5:1 en texto).
abstract final class ColoresMarca {
  /// Naranja de marca (#FF6A13), el del logo: fondo de la acción principal
  /// (con texto blanco), ítem activo y barras de avance. No para texto (2,9:1).
  static const marca = Color(0xFFFF6A13);

  /// Texto y enlaces naranjas sobre blanco, y foco (brandText). Los BOTONES
  /// principales usan [marca] con texto blanco (decisión de diseño).
  static const primario = Color(0xFFC2410C); // brandText · 5,2:1
  static const secundario = primario; // ℞ y números de la receta
  static const estadoOk = Color(0xFF15803D); // success · 5,0:1
  static const estadoOkFondo = Color(0xFFEDF7F0);
  static const aviso = Color(0xFF92400E); // warning · 7,1:1
  static const error = Color(
    0xFFB42318,
  ); // danger: solo alertas clínicas · 6,5:1
  static const errorFondo = Color(0xFFFEF0EF);
  static const fondo = Color(0xFFFFFFFF); // contenido sobre blanco
  static const lateral = Color(0xFFFAFAF9); // menú lateral y paneles derechos
  static const borde = Color(0xFFE7E5E4); // line
  static const bordeCampo = Color(0xFFD6D3D1); // lineStrong
  static const separador = Color(0xFFF5F5F4); // bajo la cabecera de tarjeta
  static const bloqueado = Color(0xFFF5F5F4); // surface
  static const deshabilitado = Color(0xFFE7E5E4);
  static const textoDeshabilitado = Color(0xFFA8A29E);
  static const interruptorApagado = Color(0xFFD6D3D1);
  static const textoSuave = Color(0xFF57534E); // muted · 7,6:1
  static const tinta = Color(0xFF1C1917); // ink · 17:1
  static const tintaSuave = Color(0xFF44403C); // text2 · 10:1
  static const pista = Color(0xFF78716C); // subtle · 4,8:1
  static const tinte = Color(0xFFFFF1E8); // brandTint
  static const tinteSuave = Color(
    0xFFFFF7F2,
  ); // brandTintSoft: hoy, fila activa
  static const tinteTexto = Color(0xFF9A3412); // brandTextStrong
  static const neutroFondo = Color(0xFFF5F5F4); // surface
  static const avisoFondo = Color(0xFFFEF6E4);
  static const avisoBorde = Color(0xFFE9B872);
  static const avisoTexto = Color(0xFF7C2D12); // sobre avisoFondo

  /// [c] mezclado sobre blanco: fondos de los recuadros de ícono y bordes
  /// suaves de los avisos.
  static Color sobreBlanco(Color c, double alfa) =>
      Color.alphaBlend(c.withValues(alpha: alfa), Colors.white);
}

/// Radios de esquina (DISENO.md §3): 10 en botones y campos, 12–14 en
/// tarjetas, píldora solo en filtros y contadores.
abstract final class RadiosMarca {
  /// Campos, avisos flotantes e índice.
  static const control = BorderRadius.all(Radius.circular(10));

  /// Menús y recuadros de ícono.
  static const recuadro = BorderRadius.all(Radius.circular(12));

  /// Tarjetas y avisos.
  static const tarjeta = BorderRadius.all(Radius.circular(14));

  /// Diálogos.
  static const dialogo = BorderRadius.all(Radius.circular(16));

  /// Píldoras.
  static const pildora = BorderRadius.all(Radius.circular(999));
}

/// Estilos de texto propios del sistema que no están en el TextTheme.
abstract final class EstilosMarca {
  /// Rótulo en versalitas: «SECCIÓN 3», «ASÍ APARECERÁ EN TUS DOCUMENTOS».
  static const rotulo = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.9,
    color: ColoresMarca.textoSuave,
  );

  /// Título de tarjeta y de diálogo.
  static const titulo = TextStyle(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: ColoresMarca.tinta,
  );
}

ThemeData temaClaro() {
  final esquema = ColorScheme.fromSeed(seedColor: ColoresMarca.primario)
      .copyWith(
        primary: ColoresMarca.primario,
        onPrimary: Colors.white,
        secondary: ColoresMarca.secundario,
        secondaryContainer: ColoresMarca.tinte,
        onSecondaryContainer: ColoresMarca.tinteTexto,
        error: ColoresMarca.error,
        surface: Colors.white,
        onSurface: ColoresMarca.tinta,
        onSurfaceVariant: ColoresMarca.textoSuave,
        outline: ColoresMarca.bordeCampo,
        outlineVariant: ColoresMarca.borde,
      );
  // Los estilos de los temas de componentes no heredan la familia del
  // TextTheme: sin [fuente] saldrían con la fuente de respaldo del motor.
  const fuente = 'InstrumentSans';
  // Inter viaja con la app y trae los símbolos que Instrument Sans no tiene
  // (℞ de «Formular receta», flechas, «»): sin respaldo, el motor los pediría
  // a la red y, al no encontrar los archivos, reintentaría sin parar.
  const respaldo = ['Inter'];
  // La etiqueta va siempre sobre el borde y Flutter la dibuja al 75 %: con
  // 13 / 0,75 se ve a los 13 px del diseño.
  const etiqueta = TextStyle(
    fontFamily: fuente,
    fontFamilyFallback: respaldo,
    fontSize: 13 / 0.75,
    fontWeight: FontWeight.w500,
    color: ColoresMarca.tintaSuave,
  );
  const botonTexto = TextStyle(
    fontFamily: fuente,
    fontFamilyFallback: respaldo,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    fontFamily: fuente,
    fontFamilyFallback: respaldo,
  );
  // Se mezcla (merge) sobre el TextTheme base para conservar la familia.
  final textos = base.textTheme.apply(
    bodyColor: ColoresMarca.tinta,
    displayColor: ColoresMarca.tinta,
  );

  return base.copyWith(
    scaffoldBackgroundColor: ColoresMarca.fondo,
    textTheme: textos.copyWith(
      titleLarge: textos.titleLarge!.merge(EstilosMarca.titulo),
      titleMedium: textos.titleMedium!.merge(
        const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
        ),
      ),
      bodyLarge: textos.bodyLarge!.merge(
        const TextStyle(fontSize: 15, height: 1.5, letterSpacing: 0),
      ),
      bodyMedium: textos.bodyMedium!.merge(
        const TextStyle(fontSize: 14, height: 1.45, letterSpacing: 0),
      ),
      labelSmall: textos.labelSmall!.merge(EstilosMarca.rotulo),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: ColoresMarca.tinta,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: ColoresMarca.borde)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: etiqueta,
      floatingLabelStyle: etiqueta,
      hintStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        color: ColoresMarca.pista,
      ),
      helperStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        fontSize: 12.5,
        color: ColoresMarca.textoSuave,
      ),
      errorStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: ColoresMarca.error,
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(borderRadius: RadiosMarca.control),
      enabledBorder: OutlineInputBorder(
        borderRadius: RadiosMarca.control,
        borderSide: BorderSide(color: ColoresMarca.bordeCampo),
      ),
      // El foco en el naranja de los botones (5,3:1; el de marca no llega a
      // 3:1), que no se confunde con el carmesí de los errores.
      focusedBorder: OutlineInputBorder(
        borderRadius: RadiosMarca.control,
        borderSide: BorderSide(color: ColoresMarca.primario, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: RadiosMarca.control,
        borderSide: BorderSide(color: ColoresMarca.error, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: RadiosMarca.control,
        borderSide: BorderSide(color: ColoresMarca.error, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: RadiosMarca.control,
        borderSide: BorderSide(color: ColoresMarca.deshabilitado),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ColoresMarca.marca,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: const RoundedRectangleBorder(borderRadius: RadiosMarca.control),
        textStyle: botonTexto,
        disabledBackgroundColor: ColoresMarca.deshabilitado,
        disabledForegroundColor: ColoresMarca.textoDeshabilitado,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const RoundedRectangleBorder(borderRadius: RadiosMarca.control),
        foregroundColor: ColoresMarca.tinta,
        side: const BorderSide(color: ColoresMarca.bordeCampo),
        textStyle: botonTexto,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, 40),
        foregroundColor: ColoresMarca.primario,
        shape: const RoundedRectangleBorder(borderRadius: RadiosMarca.control),
        textStyle: botonTexto,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(44, 44),
        foregroundColor: ColoresMarca.tintaSuave,
      ),
    ),
    chipTheme: const ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: RadiosMarca.pildora),
      side: BorderSide(color: ColoresMarca.borde),
      backgroundColor: Colors.white,
      // Filtros tipo píldora: el activo en tinta (design/erp/DISENO.md §5).
      selectedColor: ColoresMarca.tinta,
      labelStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        fontSize: 13.5,
        color: ColoresMarca.tinta,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    dialogTheme: const DialogThemeData(
      actionsPadding: EdgeInsets.fromLTRB(24, 8, 24, 20),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: RadiosMarca.dialogo),
      titleTextStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: ColoresMarca.tinta,
      ),
      contentTextStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        fontSize: 15,
        height: 1.5,
        color: ColoresMarca.tintaSuave,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ColoresMarca.tinta,
      contentTextStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        fontSize: 14,
        color: Colors.white,
      ),
      actionTextColor: Colors.white,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: RadiosMarca.control),
    ),
    menuTheme: const MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(Colors.white),
        surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: RadiosMarca.recuadro,
            side: BorderSide(color: ColoresMarca.borde),
          ),
        ),
      ),
    ),
    popupMenuTheme: const PopupMenuThemeData(
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: RadiosMarca.recuadro),
    ),
    dividerTheme: const DividerThemeData(color: ColoresMarca.borde, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: ColoresMarca.marca,
      linearTrackColor: ColoresMarca.tinte,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? ColoresMarca.estadoOk
            : ColoresMarca.interruptorApagado,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(4)),
      ),
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? ColoresMarca.primario
            : Colors.transparent,
      ),
    ),
    tooltipTheme: const TooltipThemeData(
      decoration: BoxDecoration(
        color: ColoresMarca.tinta,
        borderRadius: RadiosMarca.control,
      ),
      textStyle: TextStyle(
        fontFamily: fuente,
        fontFamilyFallback: respaldo,
        fontSize: 12.5,
        color: Colors.white,
      ),
    ),
  );
}
