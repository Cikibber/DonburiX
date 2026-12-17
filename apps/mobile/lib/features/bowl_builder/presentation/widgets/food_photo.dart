import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme.dart';
import '../../domain/bowl_models.dart';

/// Photo from `assets/food/<name>.webp`. Shows [fallback] while the file does
/// not exist, so photos can be added later without code changes.
class FoodPhoto extends StatelessWidget {
  const FoodPhoto(this.name, {super.key, this.fallback = Icons.rice_bowl});

  FoodPhoto.ingredient(Ingredient item, {super.key})
    : name = item.id,
      fallback = switch (item.category) {
        IngredientCategory.base => Icons.rice_bowl,
        IngredientCategory.protein => Icons.kebab_dining,
        IngredientCategory.sauce => Icons.water_drop,
        IngredientCategory.addon => Icons.egg_alt,
      };

  final String name;
  final IconData fallback;

  /// Bundled files, so a photo that is not there yet is never requested.
  static final _loading = AssetManifest.loadFromAssetBundle(
    rootBundle,
  ).then((manifest) => _bundled = manifest.listAssets().toSet());

  /// Set once loaded, so later photos do not flash the icon for a frame.
  static Set<String>? _bundled;

  @override
  Widget build(BuildContext context) {
    final path = 'assets/food/$name.webp';
    return FutureBuilder(
      future: _loading,
      initialData: _bundled,
      builder: (context, bundled) => bundled.data?.contains(path) ?? false
          ? Image.asset(
              path,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => _placeholder(),
            )
          : _placeholder(),
    );
  }

  Widget _placeholder() => ColoredBox(
    color: Palette.paperDeep,
    child: Center(
      child: FractionallySizedBox(
        widthFactor: 0.4,
        heightFactor: 0.4,
        child: FittedBox(child: Icon(fallback, color: Palette.inkSoft)),
      ),
    ),
  );
}

/// The bowl as it is built: one tile per chosen ingredient (at most four).
class BowlPhoto extends StatelessWidget {
  const BowlPhoto(this.ingredients, {super.key});

  final List<Ingredient> ingredients;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      for (final item in ingredients.take(4))
        Expanded(child: FoodPhoto.ingredient(item)),
    ];
    if (tiles.isEmpty) {
      return const ColoredBox(
        color: Palette.paperDeep,
        child: Center(
          child: Icon(
            Icons.rice_bowl_outlined,
            size: 56,
            color: Palette.inkSoft,
          ),
        ),
      );
    }
    Widget row(List<Widget> children) => Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: children,
    );
    return ColoredBox(
      color: Palette.paper,
      child: tiles.length < 3
          ? row(tiles)
          : Column(
              spacing: 2,
              children: [
                Expanded(child: row(tiles.sublist(0, 2))),
                Expanded(child: row(tiles.sublist(2))),
              ],
            ),
    );
  }
}
