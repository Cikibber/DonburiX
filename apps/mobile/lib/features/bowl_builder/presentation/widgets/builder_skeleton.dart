import 'package:flutter/material.dart';

import '../../../../core/theme.dart';
import '../../../../core/widgets.dart';

/// Still placeholder of the builder while ingredients load.
class BuilderSkeleton extends StatelessWidget {
  const BuilderSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const Key('initial-loading'),
      label: 'Memuat bahan',
      liveRegion: true,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(Space.page),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(Space.md),
                      child: Column(
                        children: [
                          _Block(width: 224, height: 224, radius: 112),
                          SizedBox(height: 12),
                          _Block(height: 48),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  const _Block(width: 192, height: 32),
                  const SizedBox(height: Space.sm),
                  const _Block(height: 16),
                  for (var i = 0; i < 2; i++) ...[
                    const SizedBox(height: Space.lg),
                    const _Block(width: 116, height: 28),
                    const SizedBox(height: 12),
                    const Row(
                      spacing: 12,
                      children: [
                        Expanded(child: _CardBlock()),
                        Expanded(child: _CardBlock()),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const StickyBar(
            label: ' ',
            value: _Block(width: 96, height: 24),
            action: FilledButton(onPressed: null, child: Text('Memuat bahan…')),
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({
    this.width = double.infinity,
    required this.height,
    this.radius = Space.radiusSm,
  });

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: Palette.paperDeep,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

class _CardBlock extends StatelessWidget {
  const _CardBlock();

  @override
  Widget build(BuildContext context) => const Card(
    child: Padding(
      padding: EdgeInsets.all(Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Space.sm,
        children: [
          AspectRatio(aspectRatio: 1, child: _Block(height: 0)),
          _Block(width: 96, height: 16),
          _Block(width: 72, height: 16),
        ],
      ),
    ),
  );
}
