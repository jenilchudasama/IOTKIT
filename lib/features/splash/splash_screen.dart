import 'package:flutter/material.dart';

import '../../core/config/env.dart';
import '../../core/glass/app_backdrop.dart';
import '../../core/motion/motion.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AppBackdrop(
        child: Center(
          child: FadeSlideIn(
            index: 0,
            child: Text(
              Env.appName,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 2),
            ),
          ),
        ),
      ),
    );
  }
}
