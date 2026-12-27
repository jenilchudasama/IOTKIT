import 'package:flutter/material.dart';

import '../../core/config/env.dart';
import '../../core/glass/app_backdrop.dart';

/// Letters of the app name rise in one by one (about 2.1 s), then a thin loader fades in over the last 0.75 s.
/// With reduced motion on, everything shows at once.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  static const _letterSpan = 0.7; // share of the timeline used by letters
  static const _letterLength = 0.35; // each letter's own share

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..forward();
  late final List<Animation<double>> _letters;
  late final Animation<double> _loader;

  @override
  void initState() {
    super.initState();
    final count = Env.appName.length;
    _letters = [
      for (var i = 0; i < count; i++)
        CurvedAnimation(
          parent: _controller,
          curve: Interval(
            _letterSpan * i / count,
            _letterSpan * i / count + _letterLength,
            curve: Curves.easeOutCubic,
          ),
        ),
    ];
    _loader = CurvedAnimation(parent: _controller, curve: const Interval(0.75, 1, curve: Curves.easeOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 2);
    final letters = Env.appName.split('');

    return Scaffold(
      body: AppBackdrop(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < letters.length; i++)
                    letters[i] == ' '
                        ? const SizedBox(width: 8)
                        : FadeTransition(
                            opacity: _letters[i],
                            child: SlideTransition(
                              position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(_letters[i]),
                              child: Text(letters[i], style: style),
                            ),
                          ),
                ],
              ),
              const SizedBox(height: 32),
              FadeTransition(
                opacity: _loader,
                child: SizedBox(
                  width: 120,
                  child: LinearProgressIndicator(minHeight: 3, borderRadius: BorderRadius.circular(2)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
