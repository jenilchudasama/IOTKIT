import 'package:flutter/material.dart';

import '../../core/policy/policy_text.dart';

class PoliciesScreen extends StatelessWidget {
  const PoliciesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Terms and policies')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final section in policySections) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _SectionBody(section: section),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 4),
            Text(policyFooter, style: theme.textTheme.bodySmall),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _SectionBody extends StatelessWidget {
  const _SectionBody({required this.section});

  final PolicySection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final children = <Widget>[Text(section.title, style: theme.textTheme.titleMedium), const SizedBox(height: 10)];
    var number = 0;
    for (final point in section.points) {
      if (point.startsWith('- ')) {
        children.add(Padding(
          padding: const EdgeInsets.only(left: 28, bottom: 6),
          child: Text('• ${point.substring(2)}', style: theme.textTheme.bodyMedium),
        ));
      } else {
        number++;
        children.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 24, child: Text('$number.', style: theme.textTheme.bodyMedium)),
              Expanded(child: Text(point, style: theme.textTheme.bodyMedium)),
            ],
          ),
        ));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }
}
