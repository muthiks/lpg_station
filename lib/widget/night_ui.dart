import 'package:flutter/material.dart';
import 'package:lpg_station/screens/notification_list.dart';
import 'package:lpg_station/services/notification_service.dart';
import 'package:lpg_station/theme/theme.dart';

/// Shared Night Shift building blocks for the station screens.

/// Big screen title with optional subtitle, leading back button and actions.
class ScreenHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBack;
  final List<Widget> actions;
  final EdgeInsetsGeometry padding;

  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = false,
    this.actions = const [],
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 0),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (showBack) ...[
            SquareIconButton(
              icon: Icons.chevron_left,
              tooltip: 'Back',
              onTap: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: AppTheme.screenTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          for (final a in actions) ...[const SizedBox(width: 8), a],
        ],
      ),
    );
  }
}

/// 44×44 rounded icon button on the surface colour.
class SquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final Color? color;
  final Color? background;
  final Color? borderColor;

  const SquareIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.tooltip,
    this.color,
    this.background,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final btn = Material(
      color: background ?? AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: borderColor ?? AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: color ?? AppColors.text, size: 22),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Orange "+ New" style button for headers.
class AccentButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final bool expand;

  const AccentButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 44,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        disabledBackgroundColor: AppColors.accent.withValues(alpha: 0.45),
        disabledForegroundColor: AppColors.onAccent.withValues(alpha: 0.7),
        elevation: 0,
        minimumSize: Size(0, height),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 6)],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, height: height, child: child) : SizedBox(height: height, child: child);
  }
}

/// Grey outlined secondary button.
class GhostButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final double height;
  final Color? foreground;
  final Color? background;
  final Color? borderColor;

  const GhostButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.height = 44,
    this.foreground,
    this.background,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground ?? AppColors.text,
          backgroundColor: background ?? AppColors.raised,
          side: BorderSide(color: borderColor ?? AppColors.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Two- or three-way segmented control (Receive | Balance, Tagged | Untagged | Both).
class SegmentedTabs extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  final List<int?>? badges;
  final Color background;

  const SegmentedTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.badges,
    this.background = AppColors.surface,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final on = i == selected;
          final badge = badges != null && i < badges!.length ? badges![i] : null;
          return Expanded(
            child: Semantics(
              selected: on,
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(11),
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 42,
                  decoration: BoxDecoration(
                    color: on ? AppColors.accent : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          labels[i],
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: on ? AppColors.onAccent : AppColors.textSoft,
                            fontSize: 14,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ),
                      if (badge != null && badge > 0) ...[
                        const SizedBox(width: 6),
                        CountBadge(count: badge, inverted: on),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

/// Small round count ("3") used on tabs and the bell.
class CountBadge extends StatelessWidget {
  final int count;
  final bool inverted;
  const CountBadge({super.key, required this.count, this.inverted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: inverted ? AppColors.onAccent : AppColors.accent,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TextStyle(
          color: inverted ? AppColors.accentText : AppColors.onAccent,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Filter chip row item ("All 30", "Draft 3").
class FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const FilterChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.text : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? AppColors.text : AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.background : AppColors.textSoft,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// White pill with dark text — invoice numbers, truck plates.
class IdPill extends StatelessWidget {
  final String text;
  const IdPill(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.text,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.background,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Coloured status pill for sale / return statuses.
class SaleStatusPill extends StatelessWidget {
  final String status;
  const SaleStatusPill(this.status, {super.key});

  static (Color bg, Color fg) colorsFor(String status) {
    switch (status.toLowerCase()) {
      case 'draft':
        return (AppColors.raised, AppColors.textSoft);
      case 'confirmed':
      case 'new':
      case 'pending':
        return (AppColors.raised, AppColors.info);
      case 'dispatched':
        return (AppColors.badgeBg, AppColors.warnText);
      case 'delivered':
      case 'received':
      case 'approved':
      case 'completed':
        return (AppColors.successBg, AppColors.successText);
      case 'cancelled':
      case 'rejected':
        return (AppColors.dangerBg, AppColors.dangerText);
      default:
        return (AppColors.raised, AppColors.textSoft);
    }
  }

  /// Number/accent colour that goes with a status (tab counts, amounts).
  static Color accentFor(String status) {
    switch (status.toLowerCase()) {
      case 'confirmed':
        return AppColors.info;
      case 'dispatched':
        return AppColors.accentText;
      case 'delivered':
        return AppColors.success;
      default:
        return AppColors.text;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colorsFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(
        status,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// "STOCK AT THIS STATION" style label.
class SectionLabel extends StatelessWidget {
  final String text;
  final Color color;
  final EdgeInsetsGeometry padding;
  const SectionLabel(
    this.text, {
    super.key,
    this.color = AppColors.textMuted,
    this.padding = const EdgeInsets.fromLTRB(4, 16, 4, 8),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text.toUpperCase(),
        style: AppTheme.sectionLabel.copyWith(color: color),
      ),
    );
  }
}

/// Dropdown-looking button (station picker, date picker).
class PickerButton extends StatelessWidget {
  final IconData? icon;
  final Color iconColor;
  final String label;
  final VoidCallback? onTap;
  final bool showChevron;
  final double height;

  const PickerButton({
    super.key,
    this.icon,
    this.iconColor = AppColors.textMuted,
    required this.label,
    this.onTap,
    this.showChevron = true,
    this.height = 44,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (showChevron)
                const Icon(Icons.keyboard_arrow_down, size: 20, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Centered empty / error state.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, size: 30, color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.text,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.4),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Bell with unread count; opens the notification list.
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final NotificationService _service = NotificationService();

  @override
  void initState() {
    super.initState();
    _service.addListener(_changed);
  }

  @override
  void dispose() {
    _service.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final count = _service.unreadCount;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        SquareIconButton(
          icon: Icons.notifications_none,
          tooltip: count > 0 ? 'Notifications, $count new' : 'Notifications',
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationListScreen()),
            ).then((_) => _service.fetchUnreadCount());
          },
        ),
        if (count > 0)
          Positioned(
            top: -4,
            right: -4,
            child: IgnorePointer(child: CountBadge(count: count)),
          ),
      ],
    );
  }
}

/// Rounded bottom-sheet frame: grab handle, title row with close, scrollable body.
class SheetFrame extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? footer;
  const SheetFrame({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: AppColors.borderStrong)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                ),
                SquareIconButton(
                  icon: Icons.close,
                  tooltip: 'Close',
                  background: AppColors.raised,
                  borderColor: AppColors.borderStrong,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
          Flexible(child: child),
          if (footer != null)
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SafeArea(top: false, child: footer!),
            ),
        ],
      ),
    );
  }
}

/// "Swipe to mark delivered" slider: drag the thumb to the end to confirm.
class SwipeToConfirm extends StatefulWidget {
  final String label;
  final Future<void> Function() onConfirmed;
  final Color background;
  final Color borderColor;
  final Color textColor;
  final Color thumbColor;
  final Color thumbIconColor;
  final bool enabled;

  const SwipeToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.background = AppColors.successBg,
    this.borderColor = AppColors.successBorder,
    this.textColor = AppColors.successText,
    this.thumbColor = AppColors.success,
    this.thumbIconColor = AppColors.background,
    this.enabled = true,
  });

  /// Orange version (e.g. "Swipe to dispatch").
  const SwipeToConfirm.accent({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.enabled = true,
  })  : background = AppColors.warnBg,
        borderColor = AppColors.warnBorder,
        textColor = AppColors.warnText,
        thumbColor = AppColors.accent,
        thumbIconColor = AppColors.onAccent;

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm> {
  static const double _thumb = 48;
  static const double _height = 56;
  double _dx = 0;
  bool _busy = false;

  Future<void> _release(double max) async {
    if (_dx >= max * 0.85 && !_busy) {
      setState(() {
        _dx = max;
        _busy = true;
      });
      try {
        await widget.onConfirmed();
      } finally {
        if (mounted) {
          setState(() {
            _busy = false;
            _dx = 0;
          });
        }
      }
    } else {
      setState(() => _dx = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final max = (c.maxWidth - _thumb - 8).clamp(0.0, double.infinity);
        return Semantics(
          button: true,
          label: widget.label,
          onTap: widget.enabled && !_busy ? () => widget.onConfirmed() : null,
          child: Opacity(
            opacity: widget.enabled ? 1 : 0.5,
            child: Container(
              height: _height,
              decoration: BoxDecoration(
                color: widget.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: widget.borderColor),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.only(left: _thumb),
                      child: Text(
                        widget.label,
                        style: TextStyle(color: widget.textColor, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: Duration(milliseconds: _dx == 0 ? 200 : 0),
                    left: 4 + _dx,
                    top: 3,
                    child: GestureDetector(
                      onHorizontalDragUpdate: widget.enabled && !_busy
                          ? (d) => setState(() => _dx = (_dx + d.delta.dx).clamp(0.0, max))
                          : null,
                      onHorizontalDragEnd: widget.enabled && !_busy ? (_) => _release(max) : null,
                      child: Container(
                        width: _thumb,
                        height: _height - 8,
                        decoration: BoxDecoration(
                          color: widget.thumbColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _busy
                            ? Padding(
                                padding: const EdgeInsets.all(14),
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: widget.thumbIconColor),
                              )
                            : Icon(Icons.arrow_forward, color: widget.thumbIconColor),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
