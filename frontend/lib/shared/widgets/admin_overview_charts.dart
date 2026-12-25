/// ORCA Financing - Shared Widget: AdminOverviewCharts
///
/// Custom-paint scatter plot for admin dashboard metrics.
library orca_frontend.shared.widgets.admin_overview_charts;

import 'package:flutter/material.dart';
import 'package:orca_frontend/core/constants/app_constants.dart';
import 'package:orca_frontend/core/localization/language_notifier.dart';
import 'package:orca_frontend/shared/widgets/orca_card.dart';

/// Admin overview charts widget.
class AdminOverviewCharts extends StatelessWidget {
  final double users;
  final double devices;
  final double loans;
  final double payments;
  final double outstanding;

  const AdminOverviewCharts({
    super.key,
    required this.users,
    required this.devices,
    required this.loans,
    required this.payments,
    required this.outstanding,
  });

  @override
  Widget build(BuildContext context) {
    final metrics = [
      _ScatterMetric(tr('Watumiaji', 'Users'), users),
      _ScatterMetric(tr('Vifaa', 'Devices'), devices),
      _ScatterMetric(tr('Mikopo', 'Loans'), loans),
      _ScatterMetric(tr('Malipo (TZS)', 'Payments (TZS)'), payments),
      _ScatterMetric(
          tr('Deni lililosalia (TZS)', 'Outstanding (TZS)'), outstanding),
    ];
    final maxValue = metrics.fold<double>(
      1,
      (largest, metric) => largest > metric.value ? largest : metric.value,
    );

    return OrcaCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('UCHAMBUZI WA TAKWIMU ZA MFUMO', 'SYSTEM METRICS ANALYSIS'),
            style: TextStyle(
              color: orcaMuted,
              fontSize: 11,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr(
              'Ulinganisho wa takwimu kwa kipimo kikubwa zaidi',
              'Snapshot comparison relative to the largest metric',
            ),
            style: const TextStyle(color: orcaMuted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 190,
            child: CustomPaint(
              painter: _ScatterPlotPainter(metrics, maxValue),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final metric in metrics)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: orcaSurface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${metric.label}: ${metric.value.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScatterMetric {
  final String label;
  final double value;

  const _ScatterMetric(this.label, this.value);
}

class _ScatterPlotPainter extends CustomPainter {
  final List<_ScatterMetric> metrics;
  final double maxValue;

  const _ScatterPlotPainter(this.metrics, this.maxValue);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 38.0;
    const right = 10.0;
    const top = 8.0;
    const bottom = 8.0;
    final plotWidth = size.width - left - right;
    final plotHeight = size.height - top - bottom;
    final gridPaint = Paint()
      ..color = const Color(0xFF303944)
      ..strokeWidth = 1;
    final dotPaint = Paint()..color = orcaRed;

    for (var index = 0; index <= 4; index++) {
      final ratio = index / 4;
      final y = top + plotHeight * (1 - ratio);
      canvas.drawLine(
          Offset(left, y), Offset(size.width - right, y), gridPaint);
      final label = TextPainter(
        text: TextSpan(
          text: '${(ratio * 100).round()}',
          style: const TextStyle(color: orcaMuted, fontSize: 9),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(0, y - label.height / 2));
    }

    if (metrics.isEmpty) return;
    for (var index = 0; index < metrics.length; index++) {
      final xRatio = metrics.length == 1 ? 0.5 : index / (metrics.length - 1);
      final yRatio = (metrics[index].value / maxValue).clamp(0.0, 1.0);
      final point = Offset(
        left + plotWidth * xRatio,
        top + plotHeight * (1 - yRatio),
      );
      canvas.drawCircle(
          point, 7, dotPaint..color = orcaRed.withValues(alpha: 0.18));
      canvas.drawCircle(point, 4, dotPaint..color = orcaRed);
    }
  }

  @override
  bool shouldRepaint(covariant _ScatterPlotPainter oldDelegate) {
    return oldDelegate.maxValue != maxValue ||
        oldDelegate.metrics.length != metrics.length ||
        oldDelegate.metrics.asMap().entries.any(
              (entry) =>
                  entry.value.label != oldDelegate.metrics[entry.key].label ||
                  entry.value.value != oldDelegate.metrics[entry.key].value,
            );
  }
}
