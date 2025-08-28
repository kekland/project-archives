
import 'package:flutter/material.dart';

class SliderTile extends StatelessWidget {
  const SliderTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
    required this.min,
    required this.max,
    this.divisions,
    this.resetValue = 1.0,
  });

  final String title;
  final String? subtitle;

  final double value;
  final ValueChanged<double> onChanged;

  final double min;
  final double max;

  final int? divisions;

  final double resetValue;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ListTile(
          title: Text(title),
          contentPadding: const EdgeInsets.only(left: 16.0, right: 8.0),
          trailing: TextButton(
            onPressed: () {
              onChanged(resetValue);
            },
            child: const Text('RESET'),
          ),
          subtitle: subtitle != null ? Text(subtitle!) : null,
        ),
        SliderTheme(
          data: const SliderThemeData(
            showValueIndicator: ShowValueIndicator.always,
          ),
          child: Slider(
            min: min,
            max: max,
            value: value,
            label: value.toStringAsFixed(2),
            divisions: divisions,
            onChanged: (value) {
              onChanged(value);
            },
          ),
        ),
      ],
    );
  }
}
