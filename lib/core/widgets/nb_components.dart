import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/nb_theme.dart';

enum NbButtonVariant {
  primary,
  secondary,
  accent,
  destructive,
  compact,
  text,
  icon,
}

class NbButton extends StatelessWidget {
  const NbButton({
    required this.label,
    required this.onPressed,
    this.variant = NbButtonVariant.primary,
    this.icon,
    this.loading = false,
    this.enabled = true,
    this.expand = true,
    this.semanticLabel,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final NbButtonVariant variant;
  final IconData? icon;
  final bool loading;
  final bool enabled;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.nbColors;
    final compact = variant == NbButtonVariant.compact;
    final text = variant == NbButtonVariant.text;
    final iconOnly = variant == NbButtonVariant.icon;
    final background = switch (variant) {
      NbButtonVariant.primary => colors.primary,
      NbButtonVariant.secondary || NbButtonVariant.compact => colors.surface2,
      NbButtonVariant.accent => colors.accent,
      NbButtonVariant.destructive => colors.error,
      NbButtonVariant.text || NbButtonVariant.icon => Colors.transparent,
    };
    final foreground = switch (variant) {
      NbButtonVariant.primary => colors.onPrimary,
      NbButtonVariant.secondary ||
      NbButtonVariant.compact ||
      NbButtonVariant.text ||
      NbButtonVariant.icon => colors.textPrimary,
      NbButtonVariant.accent => colors.onAccent,
      NbButtonVariant.destructive => colors.onError,
    };
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        compact || iconOnly ? context.nbRadii.pill : context.nbRadii.md,
      ),
      side: variant == NbButtonVariant.secondary
          ? BorderSide(color: colors.borderSubtle)
          : BorderSide.none,
    );
    final child = SizedBox(
      height: compact ? 36 : (text ? 44 : (iconOnly ? 48 : 52)),
      child: iconOnly
          ? Icon(icon ?? Icons.more_horiz, size: 24)
          : loading
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
              ),
            )
          : Row(
              mainAxisSize: expand && !compact
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: compact
                        ? context.nbText.caption.copyWith(color: foreground)
                        : context.nbText.button.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
    );
    final button = Material(
      color: enabled ? background : background.withValues(alpha: 0.38),
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled && !loading ? onPressed : null,
        customBorder: shape,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 16 : (iconOnly ? 0 : 20),
          ),
          child: child,
        ),
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled && !loading,
      label: semanticLabel ?? (iconOnly ? label : null),
      child: compact
          ? SizedBox(
              height: 48,
              child: Center(child: SizedBox(height: 36, child: button)),
            )
          : SizedBox(
              width: expand && !iconOnly ? double.infinity : null,
              child: button,
            ),
    );
  }
}

class NbTextInput extends StatelessWidget {
  const NbTextInput({
    required this.label,
    this.hint,
    this.controller,
    this.errorText,
    this.keyboardType,
    this.obscureText = false,
    this.textInputAction,
    this.onChanged,
    this.enabled = true,
    this.maxLines = 1,
    this.suffix,
    super.key,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final String? errorText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final bool enabled;
  final int maxLines;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final colors = context.nbColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.nbText.caption.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          enabled: enabled,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          onChanged: onChanged,
          maxLines: maxLines,
          style: context.nbText.body,
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            suffixIcon: suffix,
            filled: true,
            fillColor: colors.surface2,
            contentPadding: const EdgeInsetsDirectional.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.nbRadii.md),
              borderSide: BorderSide(color: colors.borderSubtle),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.nbRadii.md),
              borderSide: BorderSide(color: colors.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.nbRadii.md),
              borderSide: BorderSide(color: colors.textPrimary, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(context.nbRadii.md),
              borderSide: BorderSide(color: colors.error, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class NbSearchField extends StatelessWidget {
  const NbSearchField({
    this.controller,
    this.hint,
    this.onChanged,
    this.onCancel,
    super.key,
  });

  final TextEditingController? controller;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: context.nbText.body,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search, size: 20),
        hintText: hint ?? AppLocalizations.of(context)!.searchLabel,
        filled: true,
        fillColor: context.nbColors.surface2,
        contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
        constraints: const BoxConstraints(minHeight: 44),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(context.nbRadii.pill),
          borderSide: BorderSide.none,
        ),
        suffixIcon: onCancel == null
            ? null
            : IconButton(onPressed: onCancel, icon: const Icon(Icons.close)),
      ),
    );
  }
}

class NbChip extends StatelessWidget {
  const NbChip({
    required this.label,
    this.selected = false,
    this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.nbColors;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.surface3 : colors.surface2,
        borderRadius: BorderRadius.circular(context.nbRadii.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(context.nbRadii.pill),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(context.nbRadii.pill),
              border: selected
                  ? Border.all(color: colors.textPrimary, width: 1.5)
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Icon(Icons.check, size: 16, color: colors.textPrimary),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: context.nbText.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class NbSegmentedControl<T> extends StatelessWidget {
  const NbSegmentedControl({
    required this.values,
    required this.selected,
    required this.labelBuilder,
    required this.onChanged,
    super.key,
  });

  final List<T> values;
  final T selected;
  final String Function(T) labelBuilder;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.nbColors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(context.nbRadii.pill),
      ),
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: AnimatedContainer(
                  duration: context.nbMotion.base,
                  curve: Curves.easeInOut,
                  decoration: BoxDecoration(
                    color: value == selected
                        ? colors.surface3
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(context.nbRadii.pill),
                  ),
                  child: TextButton(
                    onPressed: () => onChanged(value),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 32),
                    ),
                    child: Text(
                      labelBuilder(value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NbSwitch extends StatelessWidget {
  const NbSwitch({
    required this.value,
    required this.onChanged,
    this.semanticLabel,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    child: Switch(
      value: value,
      onChanged: onChanged,
      activeTrackColor: context.nbColors.accent,
      activeThumbColor: context.nbColors.onAccent,
      inactiveTrackColor: context.nbColors.surface3,
      inactiveThumbColor: context.nbColors.textSecondary,
    ),
  );
}

class NbAvatar extends StatelessWidget {
  const NbAvatar({
    required this.initials,
    required this.size,
    required this.semanticLabel,
    this.hasStory = false,
    this.isOnline = false,
    this.selected = false,
    super.key,
  });

  final String initials;
  final double size;
  final String semanticLabel;
  final bool hasStory;
  final bool isOnline;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.nbColors;
    return Semantics(
      image: true,
      label: semanticLabel,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? colors.textPrimary
                      : (hasStory ? colors.accent : colors.borderStrong),
                  width: selected ? 3 : (hasStory ? 2.5 : 1.5),
                ),
              ),
              padding: const EdgeInsets.all(3),
              child: CircleAvatar(
                backgroundColor: colors.surface3,
                child: Text(
                  initials,
                  style: context.nbText.caption.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
            if (isOnline)
              PositionedDirectional(
                bottom: 1,
                end: 1,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colors.success,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.bgBase, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class NbBanner extends StatelessWidget {
  const NbBanner({
    required this.message,
    this.variant = NbBannerVariant.info,
    super.key,
  });

  final String message;
  final NbBannerVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = context.nbColors;
    final color = switch (variant) {
      NbBannerVariant.info => colors.info,
      NbBannerVariant.warning => colors.warning,
      NbBannerVariant.error => colors.error,
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsetsDirectional.all(12),
        color: color.withValues(alpha: 0.14),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: context.nbText.body.copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum NbBannerVariant { info, warning, error }

class NbEmptyState extends StatelessWidget {
  const NbEmptyState({
    required this.title,
    required this.message,
    this.icon = Icons.people_outline,
    this.action,
    super.key,
  });

  final String title;
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: CircleAvatar(
              radius: 32,
              backgroundColor: context.nbColors.surface2,
              child: Icon(
                icon,
                size: 32,
                color: context.nbColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: context.nbText.h3),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.nbText.body.copyWith(
              color: context.nbColors.textSecondary,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    ),
  );
}

class NbErrorState extends StatelessWidget {
  const NbErrorState({
    required this.title,
    required this.message,
    required this.onRetry,
    super.key,
  });

  final String title;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => NbEmptyState(
    title: title,
    message: message,
    icon: Icons.error_outline,
    action: NbButton(
      label: AppLocalizations.of(context)!.tryAgain,
      onPressed: onRetry,
      variant: NbButtonVariant.secondary,
    ),
  );
}

class NbSkeleton extends StatelessWidget {
  const NbSkeleton({this.width, this.height = 16, this.radius = 8, super.key});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: context.nbColors.surface2,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class NbSpinner extends StatelessWidget {
  const NbSpinner({this.size = 24, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CircularProgressIndicator(
      strokeWidth: 2.5,
      color: context.nbColors.textSecondary,
    ),
  );
}

class NbOrbitLoader extends StatefulWidget {
  const NbOrbitLoader({this.size = 40, this.reduceMotion = false, super.key});

  final double size;
  final bool reduceMotion;

  @override
  State<NbOrbitLoader> createState() => _NbOrbitLoaderState();
}

class _NbOrbitLoaderState extends State<NbOrbitLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reduceMotion || MediaQuery.disableAnimationsOf(context)) {
      return Icon(Icons.circle, size: 8, color: context.nbColors.accent);
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => SizedBox.square(
        dimension: widget.size,
        child: Stack(
          children: [
            for (var index = 0; index < 3; index++)
              Positioned(
                left:
                    widget.size / 2 -
                    3 +
                    (widget.size / 2 - 5) * _position(index).dx,
                top:
                    widget.size / 2 -
                    3 +
                    (widget.size / 2 - 5) * _position(index).dy,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.nbColors.textSecondary,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: 6),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Offset _position(int index) {
    final angle = _controller.value * 6.28318530718 + index * 2.09439510239;
    return Offset(math.cos(angle), math.sin(angle));
  }
}

Future<T?> showNbSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.nbColors.surface1,
      barrierColor: context.nbColors.scrim,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.nbRadii.xl),
        ),
      ),
      builder: (context) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.9,
          ),
          child: child,
        ),
      ),
    );

Future<void> showNbConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required VoidCallback onConfirm,
  bool destructive = false,
}) => showDialog<void>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(title, style: context.nbText.h3),
    content: Text(message, style: context.nbText.body),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(context.nbRadii.xl),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: Text(AppLocalizations.of(context)!.cancel),
      ),
      TextButton(
        onPressed: () {
          Navigator.pop(dialogContext);
          onConfirm();
        },
        child: Text(
          confirmLabel,
          style: TextStyle(color: destructive ? context.nbColors.error : null),
        ),
      ),
    ],
  ),
);

void showNbToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: context.nbText.bodyStrong),
        behavior: SnackBarBehavior.floating,
        backgroundColor: context.nbColors.surface3,
        duration: const Duration(seconds: 3),
      ),
    );
}
