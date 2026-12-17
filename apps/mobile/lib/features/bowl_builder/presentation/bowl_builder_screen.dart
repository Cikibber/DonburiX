import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/bowl_models.dart';
import '../domain/bowl_validation.dart';
import '../state/bowl_providers.dart';
import '../../cart/presentation/cart_button.dart';
import 'widgets/bowl_hero.dart';
import 'widgets/builder_skeleton.dart';
import 'widgets/ingredient_field.dart';
import 'widgets/portion_field.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth/state/session_provider.dart';

class BowlBuilderScreen extends ConsumerStatefulWidget {
  const BowlBuilderScreen({super.key});

  @override
  ConsumerState<BowlBuilderScreen> createState() => _BowlBuilderScreenState();
}

class _BowlBuilderScreenState extends ConsumerState<BowlBuilderScreen> {
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(ingredientCatalogProvider);
    final builder = ref.watch(bowlBuilderProvider);
    return Scaffold(
      appBar: customerAppBar(),
      body: catalog.when(
        skipLoadingOnRefresh: false,
        loading: () => const BuilderSkeleton(),
        error: (error, stackTrace) => MessageCard(
          icon: Icons.error_outline,
          isError: true,
          title: 'Bahan belum dapat dimuat',
          description: error is BowlFailure
              ? error.message
              : 'Periksa koneksi Anda, lalu muat ulang daftar bahan.',
          actionLabel: 'Coba Lagi',
          onAction: () => ref.invalidate(ingredientCatalogProvider),
        ),
        data: (ingredients) => ingredients.isEmpty
            ? MessageCard(
                icon: Icons.rice_bowl_outlined,
                title: 'Belum ada pilihan bahan',
                description:
                    'Dapur belum menyediakan bahan untuk diracik. Periksa kembali nanti.',
                actionLabel: 'Muat Ulang',
                onAction: () => ref.invalidate(ingredientCatalogProvider),
              )
            : Column(
                children: [
                  Expanded(child: _buildForm(context, ingredients, builder)),
                  _buildActionBar(context, builder),
                ],
              ),
      ),
    );
  }

  void _submit() {
    final invalid = _formKey.currentState!.validateGranularly();
    if (invalid.isEmpty) {
      ref.read(bowlBuilderProvider.notifier).submit();
      return;
    }
    // The button is pinned, so the rejected field may be off screen.
    Scrollable.ensureVisible(
      invalid.first.context,
      alignment: 0.5,
      duration: const Duration(milliseconds: 200),
    );
  }

  Widget _buildActionBar(BuildContext context, BowlBuilderState builder) {
    final error = builder.submitError;
    final success = builder.successMessage;
    return StickyBar(
      notice: error != null
          ? _feedback(error, true)
          : success != null
          ? _feedback(success, false)
          : null,
      label: 'Total racikan',
      value: Text(
        formatRupiah(ref.watch(bowlTotalProvider)),
        key: const Key('bowl-total'),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      action: FilledButton(
        key: const Key('submit-button'),
        onPressed: builder.isSubmitting ? null : _submit,
        child: builder.isSubmitting
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  key: Key('submit-loading'),
                  strokeWidth: 2,
                  semanticsLabel: 'Menambahkan',
                ),
              )
            : const Text('Tambahkan ke Keranjang', textAlign: TextAlign.center),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    List<Ingredient> ingredients,
    BowlBuilderState builder,
  ) {
    final notifier = ref.read(bowlBuilderProvider.notifier);
    final text = Theme.of(context).textTheme;
    final quantity = int.tryParse(builder.quantityText.trim()) ?? 1;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Space.page,
        Space.md,
        Space.page,
        Space.lg,
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BowlHero(
              chosen: ingredients
                  .where((i) => builder.selectedIds[i.category] == i.id)
                  .toList(),
            ),
            const SizedBox(height: Space.md),
            Text('Racik bowl Anda', style: text.headlineMedium),
            const SizedBox(height: Space.xs),
            Text(
              ref.watch(authGatewayProvider) == null
                  ? 'Mode demo: pesanan tersimpan di perangkat ini.'
                  : 'Pilih yang Anda mau, minimal satu bahan. Ketuk lagi untuk batal.',
              style: const TextStyle(color: Palette.inkSoft),
            ),
            const SizedBox(height: Space.lg),
            for (final (step, category)
                in IngredientCategory.values.indexed) ...[
              IngredientField(
                step: step + 1,
                category: category,
                ingredients: ingredients,
                selectedId: builder.selectedIds[category],
                quantity: quantity,
                enabled: !builder.isSubmitting,
                onSelected: (id) => notifier.select(category, id),
              ),
              const SizedBox(height: Space.lg),
            ],
            PortionField(
              initialText: builder.quantityText,
              enabled: !builder.isSubmitting,
              onChanged: notifier.setQuantity,
            ),
            const SizedBox(height: Space.md),
            Text('Catatan untuk dapur (opsional)', style: text.labelMedium),
            const SizedBox(height: Space.sm),
            TextFormField(
              key: const Key('note-input'),
              initialValue: builder.note,
              enabled: !builder.isSubmitting,
              minLines: 1,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Contoh: sambal dipisah',
                helperText: 'Maksimal 120 karakter',
              ),
              validator: BowlValidation.note,
              onChanged: notifier.setNote,
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedback(String message, bool isError) => Notice(
    key: Key(isError ? 'submit-error' : 'submit-success'),
    message: message,
    tone: isError ? NoticeTone.error : NoticeTone.success,
  );
}
