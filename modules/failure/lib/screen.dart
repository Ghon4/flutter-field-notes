import 'package:flutter/material.dart';

import 'app_failure.dart';

/// The screen the demo runs: one failure at a time, its sentence, and a retry
/// button only when retrying could work.
class FailureScreen extends StatefulWidget {
  const FailureScreen({required this.failure, super.key});

  final AppFailure failure;

  @override
  State<FailureScreen> createState() => _FailureScreenState();
}

class _FailureScreenState extends State<FailureScreen> {
  @override
  Widget build(BuildContext context) {
    final failure = widget.failure;
    return Scaffold(
      appBar: AppBar(title: const Text('Something went wrong')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(failure.sentence, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              if (failure.retryable)
                FilledButton(onPressed: () {}, child: const Text('Try again')),
            ],
          ),
        ),
      ),
    );
  }
}
