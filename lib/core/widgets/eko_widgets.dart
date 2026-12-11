import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/eko_colors.dart';
import '../theme/eko_theme.dart';

/// Logo oficial de EKO+ sobre fondo blanco redondeado, fiel al estilo web.
class EkoLogo extends StatelessWidget {
  const EkoLogo({
    super.key,
    this.size = 116,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: EkoColors.background,
        borderRadius: BorderRadius.circular(EkoRadius.sm),
      ),
      child: Image.asset(
        'assets/images/eko_plus_logo.png',
        fit: BoxFit.contain,
        semanticLabel: 'EKO+',
      ),
    );
  }
}

/// Avatar circular con iniciales y degradado rosado EKO+, equivalente a `Avatar`.
class EkoAvatar extends StatelessWidget {
  const EkoAvatar({
    super.key,
    required this.name,
    this.size = 36,
  });

  final String name;
  final double size;

  String get _initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'EK';
    return parts.map((p) => p[0]).take(2).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [EkoColors.primaryAccent, EkoColors.primarySoft],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials,
        style: TextStyle(
          fontSize: size * 0.35,
          fontWeight: FontWeight.w700,
          color: EkoColors.primary,
        ),
      ),
    );
  }
}

/// Encabezado de página móvil con título, descripción y acción principal opcional.
class EkoPageHeader extends StatelessWidget {
  const EkoPageHeader({
    super.key,
    required this.title,
    required this.description,
    this.action,
  });

  final String title;
  final String description;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: textTheme.headlineMedium?.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? EkoColors.darkTextPrimary
                          : EkoColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: isDark
                          ? EkoColors.darkTextSecondary
                          : EkoColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (action != null) ...[
          const SizedBox(height: 14),
          action!,
        ],
      ],
    );
  }
}

/// Campo de formulario con etiqueta superior, borde accesible y mensaje de error
/// con ícono de advertencia, equivalente a `FormRow` + `Input` de la web.
class EkoFormField extends StatelessWidget {
  const EkoFormField({
    super.key,
    required this.label,
    required this.controller,
    this.placeholder,
    this.errorText,
    this.obscureText = false,
    this.required = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.suffixIcon,
    this.inputFormatters,
  });

  final String label;
  final TextEditingController controller;
  final String? placeholder;
  final String? errorText;
  final bool obscureText;
  final bool required;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffixIcon;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null && errorText!.isNotEmpty;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final labelColor =
        isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary;
    final fillColor = enabled
        ? (isDark ? EkoColors.darkSurface : EkoColors.background)
        : (isDark
            ? EkoColors.darkSurfaceSecondary
            : EkoColors.surfaceSecondary);
    final defaultBorderColor =
        isDark ? EkoColors.darkBorder : EkoColors.inputBorder;
    final focusBorderColor =
        isDark ? EkoColors.darkPrimaryText : EkoColors.primary;
    final errorColor = isDark ? EkoColors.errorBorder : EkoColors.errorFg;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: theme.textTheme.labelMedium?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
            children: required
                ? const [
                    TextSpan(
                      text: ' *',
                      style: TextStyle(
                        color: EkoColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ]
                : null,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          inputFormatters: inputFormatters,
          obscureText: obscureText,
          enabled: enabled,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontSize: 14,
            color: labelColor,
          ),
          cursorColor: EkoColors.primary,
          decoration: InputDecoration(
            hintText: placeholder,
            hintStyle: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 14,
              color: isDark
                  ? EkoColors.darkTextSecondary
                  : EkoColors.textSecondary.withValues(alpha: 0.75),
            ),
            filled: true,
            fillColor: fillColor,
            suffixIcon: suffixIcon,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(EkoRadius.sm),
              borderSide: BorderSide(
                color: hasError ? errorColor : defaultBorderColor,
                width: hasError ? 1.5 : 1,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(EkoRadius.sm),
              borderSide: BorderSide(
                color: hasError ? errorColor : focusBorderColor,
                width: 1.5,
              ),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(EkoRadius.sm),
              borderSide: const BorderSide(color: EkoColors.border, width: 1),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topLeft,
          child: hasError
              ? Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 15,
                        color: errorColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          errorText!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: errorColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class EkoResponsiveFormRow extends StatelessWidget {
  const EkoResponsiveFormRow({
    super.key,
    required this.first,
    required this.second,
    this.spacing = 12,
    this.breakpoint = 520,
  });

  final Widget first;
  final Widget second;
  final double spacing;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < breakpoint) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              SizedBox(height: spacing),
              second,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            SizedBox(width: spacing),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class EkoAdvancedFilterPanel extends StatefulWidget {
  const EkoAdvancedFilterPanel({
    super.key,
    required this.activeCount,
    required this.child,
    this.onExpandedChanged,
  });

  final int activeCount;
  final Widget child;
  final ValueChanged<bool>? onExpandedChanged;

  @override
  State<EkoAdvancedFilterPanel> createState() => _EkoAdvancedFilterPanelState();
}

class _EkoAdvancedFilterPanelState extends State<EkoAdvancedFilterPanel> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryText =
        isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: isDark ? EkoColors.darkSurface : EkoColors.background,
          borderRadius: BorderRadius.circular(EkoRadius.md),
          child: InkWell(
            onTap: () {
              setState(() => _expanded = !_expanded);
              widget.onExpandedChanged?.call(_expanded);
            },
            borderRadius: BorderRadius.circular(EkoRadius.md),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(EkoRadius.md),
                border: Border.all(
                  color: isDark ? EkoColors.darkBorder : EkoColors.inputBorder,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.tune_rounded, size: 18, color: secondaryText),
                  const SizedBox(width: 8),
                  Text(
                    'Filtros',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (widget.activeCount > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? EkoColors.darkPrimarySoft
                            : EkoColors.primarySoft,
                        borderRadius: BorderRadius.circular(EkoRadius.pill),
                      ),
                      child: Text(
                        '${widget.activeCount}',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? EkoColors.darkPrimaryText
                              : EkoColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: secondaryText,
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeInOut,
          alignment: Alignment.topCenter,
          child: _expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: widget.child,
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

typedef EkoFormSubmit<T> = Future<Map<String, String>?> Function(T value);

class EkoPasswordField extends StatefulWidget {
  const EkoPasswordField({
    super.key,
    required this.label,
    required this.controller,
    required this.placeholder,
    this.errorText,
    this.required = false,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final String placeholder;
  final String? errorText;
  final bool required;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<EkoPasswordField> createState() => _EkoPasswordFieldState();
}

class _EkoPasswordFieldState extends State<EkoPasswordField> {
  bool _obscureText = true;

  @override
  Widget build(BuildContext context) {
    return EkoFormField(
      label: widget.label,
      controller: widget.controller,
      placeholder: widget.placeholder,
      errorText: widget.errorText,
      required: widget.required,
      obscureText: _obscureText,
      textInputAction: widget.textInputAction,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      suffixIcon: ExcludeSemantics(
        child: IconButton(
          onPressed: () => setState(() => _obscureText = !_obscureText),
          icon: Icon(
            _obscureText
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
          ),
        ),
      ),
    );
  }
}

/// Campo de búsqueda redondeado equivalente a `SearchInput`.
class EkoSearchInput extends StatelessWidget {
  const EkoSearchInput({
    super.key,
    required this.controller,
    this.placeholder = 'Buscar...',
    this.onChanged,
  });

  final TextEditingController controller;
  final String placeholder;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: theme.textTheme.bodyMedium?.copyWith(
        fontSize: 13.5,
        color: isDark ? EkoColors.darkTextPrimary : EkoColors.textPrimary,
      ),
      cursorColor: EkoColors.primary,
      decoration: InputDecoration(
        hintText: placeholder,
        hintStyle: theme.textTheme.bodyMedium?.copyWith(
          fontSize: 13.5,
          color: isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 18,
          color: isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary,
        ),
        filled: true,
        fillColor: isDark ? EkoColors.darkSurface : EkoColors.background,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.md),
          borderSide: BorderSide(
            color: isDark ? EkoColors.darkBorder : EkoColors.inputBorder,
            width: 1,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EkoRadius.md),
          borderSide: BorderSide(
            color: isDark ? EkoColors.darkPrimaryText : EkoColors.primary,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}

/// Pill de filtro equivalente a `FilterPill`.
class EkoFilterPill extends StatelessWidget {
  const EkoFilterPill({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = active
        ? (isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft)
        : (isDark ? EkoColors.darkSurface : EkoColors.background);
    final fg = active
        ? (isDark ? EkoColors.darkPrimaryText : EkoColors.primary)
        : (isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary);
    final borderColor = active
        ? EkoColors.primaryAccent
        : (isDark ? EkoColors.darkBorder : EkoColors.border);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(EkoRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(EkoRadius.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(EkoRadius.sm),
            border: Border.all(
              color: borderColor,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: fg,
                ),
          ),
        ),
      ),
    );
  }
}

/// Botón primario frambuesa (#B8405E) con sombra suave de marca, equivalente a `PrimaryBtn`.
class EkoPrimaryButton extends StatelessWidget {
  const EkoPrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.loadingLabel = 'Validando...',
    this.icon,
    this.compact = false,
    this.fullWidth = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final String loadingLabel;
  final IconData? icon;
  final bool compact;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || isLoading;
    final radius = compact ? EkoRadius.sm : EkoRadius.md;

    final button = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: disabled
            ? null
            : const [
                BoxShadow(
                  color: EkoColors.primaryShadow,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: disabled
            ? EkoColors.primary.withValues(alpha: 0.7)
            : EkoColors.primary,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: disabled ? null : onPressed,
          borderRadius: BorderRadius.circular(radius),
          splashColor: EkoColors.primaryDark.withValues(alpha: 0.35),
          highlightColor: EkoColors.primaryDark.withValues(alpha: 0.2),
          child: Container(
            constraints: BoxConstraints(minHeight: compact ? 38 : 46),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 14 : 18,
              vertical: compact ? 8 : 12,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading) ...[
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else if (icon != null) ...[
                  Icon(icon, size: 16, color: Colors.white),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    isLoading ? loadingLabel : label,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: compact ? 13 : 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return fullWidth ? button : IntrinsicWidth(child: button);
  }
}

/// Botón secundario suave o de peligro, equivalente a `GhostBtn`.
class EkoGhostButton extends StatelessWidget {
  const EkoGhostButton({
    super.key,
    required this.label,
    this.onPressed,
    this.danger = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool danger;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = danger
        ? EkoColors.errorBg
        : (isDark
            ? EkoColors.darkSurfaceSecondary
            : EkoColors.surfaceSecondary);
    final fg = danger
        ? EkoColors.errorFg
        : (isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary);
    final borderColor = danger
        ? EkoColors.errorBg
        : (isDark ? EkoColors.darkBorder : EkoColors.border);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(EkoRadius.sm),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(EkoRadius.sm),
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(EkoRadius.sm),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: fg,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum EkoIconButtonVariant { ghost, primary, danger }

/// Botón de ícono cuadrado redondeado, equivalente a `IconBtn`.
class EkoIconButton extends StatelessWidget {
  const EkoIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.variant = EkoIconButtonVariant.ghost,
    this.tooltip,
    this.size = 34,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final EkoIconButtonVariant variant;
  final String? tooltip;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (bg, borderColor, fg) = switch (variant) {
      EkoIconButtonVariant.ghost => (
          isDark ? EkoColors.darkSurfaceSecondary : EkoColors.surfaceSecondary,
          isDark ? EkoColors.darkBorder : EkoColors.border,
          isDark ? EkoColors.darkTextSecondary : EkoColors.textSecondary,
        ),
      EkoIconButtonVariant.primary => (
          isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft,
          isDark ? EkoColors.darkPrimarySoft : EkoColors.primarySoft,
          isDark ? EkoColors.darkPrimaryText : EkoColors.primary,
        ),
      EkoIconButtonVariant.danger => (
          EkoColors.errorBg,
          EkoColors.errorBg,
          EkoColors.errorFg,
        ),
    };

    final widget = Material(
      color: bg,
      borderRadius: BorderRadius.circular(EkoRadius.sm),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(EkoRadius.sm),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(EkoRadius.sm),
            border: Border.all(color: borderColor, width: 1),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 16, color: fg),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: widget);
    }
    return widget;
  }
}

enum EkoBannerKind { success, error, warning, info }

/// Banner de estado en línea con ícono + texto y contraste AA, equivalente a `Banner`.
class EkoBanner extends StatelessWidget {
  const EkoBanner({
    super.key,
    required this.kind,
    required this.message,
  });

  final EkoBannerKind kind;
  final String message;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, border, icon) = switch (kind) {
      EkoBannerKind.success => (
          EkoColors.successBg,
          EkoColors.successFg,
          EkoColors.successBorder,
          Icons.check_rounded,
        ),
      EkoBannerKind.error => (
          EkoColors.errorBg,
          EkoColors.errorFg,
          EkoColors.errorBorder,
          Icons.error_outline_rounded,
        ),
      EkoBannerKind.warning => (
          EkoColors.warningBg,
          EkoColors.warningFg,
          EkoColors.warningBorder,
          Icons.warning_amber_rounded,
        ),
      EkoBannerKind.info => (
          EkoColors.infoBg,
          EkoColors.infoFg,
          EkoColors.infoBorder,
          Icons.info_outline_rounded,
        ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(EkoRadius.md),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: fg),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: fg,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta base blanca con borde 1px y sombra sutil, equivalente a `Card`.
class EkoCard extends StatelessWidget {
  const EkoCard({
    super.key,
    required this.child,
    this.padding,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: isDark ? EkoColors.darkSurface : EkoColors.background,
        borderRadius: BorderRadius.circular(EkoRadius.card),
        border: Border.all(
          color: isDark ? EkoColors.darkBorder : EkoColors.border,
          width: 1,
        ),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: EkoColors.cardShadow,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(EkoRadius.card),
        child:
            padding != null ? Padding(padding: padding!, child: child) : child,
      ),
    );
  }
}

/// Fila de detalle clave-valor con separador sutil, equivalente a `DetailRow`.
class EkoDetailRow extends StatelessWidget {
  const EkoDetailRow({
    super.key,
    required this.label,
    this.value,
    this.valueWidget,
    this.showDivider = true,
  });

  final String label;
  final String? value;
  final Widget? valueWidget;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: showDivider
            ? Border(
                bottom: BorderSide(
                  color: isDark ? EkoColors.darkBorder : EkoColors.border,
                  width: 1,
                ),
              )
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? EkoColors.darkTextSecondary
                    : EkoColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            flex: 5,
            child: Align(
              alignment: Alignment.centerRight,
              child: valueWidget ??
                  Text(
                    value ?? '',
                    textAlign: TextAlign.right,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? EkoColors.darkTextPrimary
                          : EkoColors.textPrimary,
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pill de estado con colores semánticos AA, equivalente a `Badge`.
class EkoStatusBadge extends StatelessWidget {
  const EkoStatusBadge({
    super.key,
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (label) {
      'Programada' => (EkoColors.infoBg, EkoColors.infoFg),
      'Confirmada' || 'Parcial' || 'Pendiente' => (
          EkoColors.warningBg,
          EkoColors.warningFg,
        ),
      'Atendida' || 'Activo' || 'Activa' || 'Pagada' => (
          EkoColors.successBg,
          EkoColors.successFg,
        ),
      'Cancelada' || 'No asistió' || 'Anulada' => (
          EkoColors.errorBg,
          EkoColors.errorFg,
        ),
      _ => (EkoColors.surfaceInactive, EkoColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(EkoRadius.pill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fg,
              letterSpacing: 0.2,
            ),
      ),
    );
  }
}

class EkoStatusSwitch extends StatelessWidget {
  const EkoStatusSwitch({
    super.key,
    required this.value,
    required this.entityLabel,
    required this.onChanged,
  });

  final bool value;
  final String entityLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: value,
      label: value ? 'Inactivar $entityLabel' : 'Activar $entityLabel',
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(EkoRadius.pill),
        child: SizedBox(
          width: 42,
          height: 32,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 42,
              height: 24,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(EkoRadius.pill),
                color:
                    value ? const Color(0xFF16A765) : const Color(0xFFD4D4D8),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 180),
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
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

enum EkoToastKind { success, warning, error, info }

EkoToastKind inferEkoToastKind(String message) {
  final normalized = message.toLowerCase();
  if ([
    'eliminad',
    'error',
    'no se pudo',
    'no puedes',
    'no tienes permiso',
    'no existe',
    'ya existe',
    'inválid',
    'invalíd',
    'no coincide',
    'no puede',
  ].any(normalized.contains)) {
    return EkoToastKind.error;
  }
  if (normalized.contains('activado') || normalized.contains('activada')) {
    return EkoToastKind.success;
  }
  if ([
    'actualizad',
    'editad',
    'inactivad',
    'cancelad',
    'anulad',
    'ingresa',
    'selecciona',
    'no hay',
    'debe tener',
    'disponible',
  ].any(normalized.contains)) {
    return EkoToastKind.warning;
  }
  if ([
    'correctamente',
    'guardad',
    'registrad',
    'cread',
    'asignad',
    'restablecida',
  ].any(normalized.contains)) {
    return EkoToastKind.success;
  }
  return EkoToastKind.info;
}

void showEkoToast(
  BuildContext context,
  String message, {
  EkoToastKind? kind,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _EkoToastEntry(
      entry: entry,
      message: message,
      kind: kind ?? inferEkoToastKind(message),
    ),
  );
  overlay.insert(entry);
}

class _EkoToastEntry extends StatefulWidget {
  const _EkoToastEntry({
    required this.entry,
    required this.message,
    required this.kind,
  });

  final OverlayEntry entry;
  final String message;
  final EkoToastKind kind;

  @override
  State<_EkoToastEntry> createState() => _EkoToastEntryState();
}

class _EkoToastEntryState extends State<_EkoToastEntry>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _lifetimeController;
  late final Animation<Offset> _position;
  bool _isClosing = false;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _position = Tween<Offset>(
      begin: const Offset(0.08, -0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      ),
    );
    _lifetimeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3800),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) _dismiss();
      });
    _entryController.forward();
    _lifetimeController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    _lifetimeController.dispose();
    super.dispose();
  }

  void _dismiss() {
    if (_isClosing) return;
    _isClosing = true;
    _lifetimeController.stop();
    _entryController.reverse().whenComplete(() {
      if (mounted) widget.entry.remove();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (background, foreground, border) = switch (widget.kind) {
      EkoToastKind.success => (
          EkoColors.successBg,
          EkoColors.successFg,
          EkoColors.successBorder,
        ),
      EkoToastKind.warning => (
          EkoColors.warningBg,
          EkoColors.warningFg,
          EkoColors.warningBorder,
        ),
      EkoToastKind.error => (
          EkoColors.errorBg,
          EkoColors.errorFg,
          EkoColors.errorBorder,
        ),
      EkoToastKind.info => (
          EkoColors.infoBg,
          EkoColors.infoFg,
          EkoColors.infoBorder,
        ),
    };
    final icon = switch (widget.kind) {
      EkoToastKind.success => Icons.check_circle_outline_rounded,
      EkoToastKind.warning =>
        widget.message.toLowerCase().contains('actualizad') ||
                widget.message.toLowerCase().contains('editad')
            ? Icons.edit_outlined
            : Icons.warning_amber_rounded,
      EkoToastKind.error => Icons.error_outline_rounded,
      EkoToastKind.info => Icons.info_outline_rounded,
    };

    return Positioned.fill(
      child: Align(
        alignment: Alignment.topRight,
        child: Padding(
          padding: EdgeInsets.only(
            top: MediaQuery.paddingOf(context).top + kToolbarHeight + 8,
            left: 16,
            right: 16,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: FadeTransition(
              opacity: _entryController,
              child: SlideTransition(
                position: _position,
                child: Dismissible(
                  key: ValueKey(widget.entry),
                  direction: DismissDirection.horizontal,
                  onDismissed: (_) => _dismiss(),
                  child: Material(
                    color: isDark ? EkoColors.darkSurface : background,
                    elevation: 12,
                    shadowColor: Colors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(13),
                    clipBehavior: Clip.antiAlias,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: isDark ? EkoColors.darkBorder : border,
                        ),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                            child: Row(
                              children: [
                                Icon(icon, size: 20, color: foreground),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.message,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: isDark
                                              ? EkoColors.darkTextPrimary
                                              : EkoColors.textPrimary,
                                          fontWeight: FontWeight.w500,
                                        ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Cerrar notificación',
                                  visualDensity: VisualDensity.compact,
                                  onPressed: _dismiss,
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: foreground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          AnimatedBuilder(
                            animation: _lifetimeController,
                            builder: (context, _) => LinearProgressIndicator(
                              value: 1 - _lifetimeController.value,
                              minHeight: 3,
                              backgroundColor: border.withValues(alpha: 0.35),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(foreground),
                            ),
                          ),
                        ],
                      ),
                    ),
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

class EkoPrimaryFloatingActionButton extends StatelessWidget {
  const EkoPrimaryFloatingActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      onPressed: onPressed,
      tooltip: label,
      icon: Icon(icon),
      label: Text(label),
      backgroundColor: EkoColors.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(EkoRadius.md),
      ),
    );
  }
}
