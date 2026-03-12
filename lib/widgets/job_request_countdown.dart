import 'dart:async';
import 'package:flutter/material.dart';

class JobRequestCountdown extends StatefulWidget {
  final Duration allocatedDuration;
  final DateTime sessionStart;
  final bool isSignedIn;
  final TextStyle? textStyle;

  const JobRequestCountdown({
    Key? key,
    required this.allocatedDuration,
    required this.sessionStart,
    this.isSignedIn = false,
    this.textStyle,
  }) : super(key: key);

  @override
  _JobRequestCountdownState createState() => _JobRequestCountdownState();
}

class _JobRequestCountdownState extends State<JobRequestCountdown> {
  Timer? _timer;
  late Duration _remainingTime;

  @override
  void initState() {
    super.initState();
    _calculateRemainingTime();
    if (widget.isSignedIn) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) {
          setState(() {
            _calculateRemainingTime();
          });
        }
      });
    }
  }

  void _calculateRemainingTime() {
    final elapsedDuration = DateTime.now().difference(widget.sessionStart);
    final remaining = widget.allocatedDuration - elapsedDuration;

    if (remaining.isNegative) {
      _remainingTime = Duration.zero;
      _timer?.cancel(); // Stop countdown at zero
    } else {
      _remainingTime = remaining;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _formatDuration(_remainingTime),
      style: widget.textStyle ??
          const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.teal,
          ),
    );
  }
}
