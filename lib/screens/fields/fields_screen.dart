import 'package:booking_futsal/core/theme/app_colors.dart';
import 'package:booking_futsal/core/theme/app_spacing.dart';
import 'package:booking_futsal/models/field_model.dart';
import 'package:booking_futsal/providers/field_provider.dart';
import 'package:booking_futsal/widgets/app_button.dart';
import 'package:booking_futsal/widgets/app_card.dart';
import 'package:booking_futsal/widgets/app_text_field.dart';
import 'package:booking_futsal/widgets/empty_state.dart';
import 'package:booking_futsal/widgets/error_state.dart';
import 'package:booking_futsal/widgets/loading_state.dart';
import 'package:booking_futsal/widgets/status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FieldsScreen extends ConsumerWidget {
  const FieldsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fieldsAsync = ref.watch(fieldsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Lapangan')),
      body: SafeArea(
        child: fieldsAsync.when(
          loading: () => const LoadingState(message: 'Memuat data lapangan...'),
          error: (error, _) => ErrorState(
            message: error.toString(),
            onRetry: () => ref.invalidate(fieldsProvider),
          ),
          data: (fields) {
            if (fields.isEmpty) {
              return EmptyState(
                icon: Icons.stadium_outlined,
                title: 'Belum ada lapangan',
                subtitle:
                    'Tambahkan lapangan terlebih dahulu agar dapat membuat jadwal booking.',
                actionLabel: 'Tambah Lapangan',
                onAction: () => _showFieldDialog(context, ref),
              );
            }

            return Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: fields.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final field = fields[index];
                      return AppCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    field.name,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  StatusBadge(
                                    label: field.grassType,
                                    type: StatusBadgeType.primary,
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Ubah lapangan',
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: AppColors.primary,
                              ),
                              onPressed: () =>
                                  _showFieldDialog(context, ref, field: field),
                            ),
                            IconButton(
                              tooltip: 'Hapus lapangan',
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.danger,
                              ),
                              onPressed: () =>
                                  _confirmDeleteField(context, ref, field),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: PrimaryButton(
                    label: 'Tambah Lapangan',
                    icon: Icons.add,
                    onPressed: () => _showFieldDialog(context, ref),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _showFieldDialog(
    BuildContext context,
    WidgetRef ref, {
    FieldModel? field,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _FieldFormDialog(field: field),
    );
  }

  Future<void> _confirmDeleteField(
    BuildContext context,
    WidgetRef ref,
    FieldModel field,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Lapangan'),
        content: Text(
          'Yakin ingin menghapus "${field.name}"? Lapangan dengan riwayat booking apa pun tidak dapat dihapus.',
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Batal',
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PrimaryButton(
                  label: 'Hapus',
                  backgroundColor: AppColors.danger,
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed != true || field.id == null || !context.mounted) return;

    try {
      await ref.read(fieldsProvider.notifier).deleteField(field.id!);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lapangan "${field.name}" berhasil dihapus.')),
        );
      }
    } on StateError catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.danger,
            content: Text(e.message),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.danger,
            content: Text('Gagal menghapus lapangan: $e'),
          ),
        );
      }
    }
  }
}

class _FieldFormDialog extends ConsumerStatefulWidget {
  const _FieldFormDialog({this.field});

  final FieldModel? field;

  @override
  ConsumerState<_FieldFormDialog> createState() => _FieldFormDialogState();
}

class _FieldFormDialogState extends ConsumerState<_FieldFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _selectedGrassType;
  bool _isSaving = false;

  bool get _isEditing => widget.field != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.field?.name ?? '');
    final initialGrass = widget.field?.grassType;
    _selectedGrassType =
        initialGrass != null && fieldGrassTypes.contains(initialGrass)
        ? initialGrass
        : fieldGrassTypes.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final notifier = ref.read(fieldsProvider.notifier);
      if (!_isEditing) {
        await notifier.addField(
          name: _nameController.text,
          grassType: _selectedGrassType,
        );
      } else {
        await notifier.updateField(
          widget.field!.copyWith(
            name: _nameController.text,
            grassType: _selectedGrassType,
          ),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text(e.toString()),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Ubah Lapangan' : 'Tambah Lapangan'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              label: 'Nama Lapangan',
              hint: 'Contoh: Lapangan A',
              controller: _nameController,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Nama lapangan wajib diisi';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Jenis Rumput',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              value: _selectedGrassType,
              items: fieldGrassTypes
                  .map(
                    (type) => DropdownMenuItem(
                      value: type,
                      child: Text(type),
                    ),
                  )
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedGrassType = value);
                      }
                    },
            ),
          ],
        ),
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Batal',
                onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: PrimaryButton(
                label: 'Simpan',
                isLoading: _isSaving,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
