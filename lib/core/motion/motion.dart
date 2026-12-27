import 'package:flutter/material.dart';

/// Shared timing. Keep every animation between 150 and 400 ms.
class Motion {
  Motion._();

  static const fast = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 280);
  static const curve = Curves.easeOutCubic;
  static const staggerStep = Duration(milliseconds: 40);
  static const maxStaggered = 6;
}

/// Fades and rises a child in once. Items past [maxStaggered] appear at once,
/// so long lists do not wait. Respects the system reduce-motion setting.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> {
  bool _shown = false;
  bool _scheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scheduled) return;
    _scheduled = true;
    if (MediaQuery.disableAnimationsOf(context) || widget.index >= Motion.maxStaggered) {
      _shown = true;
      return;
    }
    Future<void>.delayed(Motion.staggerStep * widget.index, () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _shown ? 1 : 0,
      duration: Motion.standard,
      curve: Motion.curve,
      child: AnimatedSlide(
        offset: _shown ? Offset.zero : const Offset(0, 0.04),
        duration: Motion.standard,
        curve: Motion.curve,
        child: widget.child,
      ),
    );
  }
}

/// Page transition: short fade. Off when the system asks for reduced motion.
class QuietFadeTransitionsBuilder extends PageTransitionsBuilder {
  const QuietFadeTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
      child: child,
    );
  }
}
