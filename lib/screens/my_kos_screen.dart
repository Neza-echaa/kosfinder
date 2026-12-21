import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../models/owner_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import '../providers/my_kos_provider.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/kos_card.dart';
import 'auth_screen.dart';
import 'kos_form_screen.dart';

/// Halaman terpisah "Kos Saya" yang dilindungi sesi login untuk mengelola
/// kos milik pemilik aktif (`US04-AC2`, `US05`, `US06`, `US07`).
class MyKosScreen extends StatefulWidget {
  const MyKosScreen({super.key});

  @override
  State<MyKosScreen> createState() => _MyKosScreenState();
}

class _MyKosScreenState extends State<MyKosScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final owner = context.read<AuthProvider>().currentOwner;
      if (owner != null) {
        context.read<MyKosProvider>().loadMyKos(owner.id);
      }
    });
  }

  Future<void> _refreshPublicKos() async {
    if (!mounted) return;
    await context.read<KosProvider>().loadPublicKos();
  }

  Future<void> _refreshPublicAndDetail(String kosId) async {
    if (!mounted) return;
    final kosProvider = context.read<KosProvider>();
    await kosProvider.loadPublicKos();
    if (!mounted) return;
    if (kosProvider.selectedKos?.id == kosId) {
      await kosProvider.loadKosDetail(kosId);
    }
  }

  Future<void> _updateAvailableRooms(Kos kos, int newRooms) async {
    if (newRooms < 0) return;
    final myKosProvider = context.read<MyKosProvider>();
    if (myKosProvider.isSubmitting) return;

    final updated = await myKosProvider.updateAvailableRooms(kos.id, newRooms);
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (updated == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            myKosProvider.actionErrorMessage ??
                'Gagal memperbarui sisa kamar. Silakan coba lagi.',
          ),
          action: SnackBarAction(
            label: 'Coba Lagi',
            onPressed: () => _updateAvailableRooms(kos, newRooms),
          ),
        ),
      );
      return;
    }

    await _refreshPublicAndDetail(kos.id);
    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          updated.isFull
              ? 'Kos "${kos.name}" ditandai Penuh.'
              : 'Sisa kamar "${kos.name}" diperbarui menjadi ${updated.availableRooms}.',
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final authProvider = context.read<AuthProvider>();
    if (authProvider.isLoading) return;

    final success = await authProvider.signOut();
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (!success) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ??
                'Gagal keluar dari akun. Silakan coba lagi.',
          ),
        ),
      );
      return;
    }

    context.read<MyKosProvider>().clear();
    messenger.showSnackBar(
      const SnackBar(content: Text('Berhasil keluar dari akun.')),
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _openAddForm() async {
    final created = await Navigator.of(context).push<Kos?>(
      MaterialPageRoute(builder: (_) => const KosFormScreen()),
    );
    if (created == null || !mounted) return;
    await _refreshPublicKos();
  }

  Future<void> _openEditForm(Kos kos) async {
    final updated = await Navigator.of(context).push<Kos?>(
      MaterialPageRoute(builder: (_) => KosFormScreen(existingKos: kos)),
    );
    if (updated == null || !mounted) return;
    await _refreshPublicKos();
  }

  Future<void> _confirmAndDelete(Kos kos) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kos?'),
        content: Text(
          'Kos "${kos.name}" akan dihapus permanen dan tidak lagi tampil di daftar publik. '
          'Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    await _deleteKos(kos);
  }

  Future<void> _deleteKos(Kos kos) async {
    final myKosProvider = context.read<MyKosProvider>();
    final success = await myKosProvider.deleteKos(kos.id);
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    if (!success) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            myKosProvider.actionErrorMessage ??
                'Gagal menghapus kos. Silakan coba lagi.',
          ),
          action: SnackBarAction(
            label: 'Coba Lagi',
            onPressed: () => _deleteKos(kos),
          ),
        ),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(content: Text('Kos "${kos.name}" berhasil dihapus.')),
    );
    await _refreshPublicKos();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final owner = authProvider.currentOwner;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (owner == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Kos Saya'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 56,
                  color: colorScheme.outline,
                ),
                const SizedBox(height: 12),
                Text(
                  'Silakan masuk terlebih dahulu untuk mengakses Kos Saya.',
                  style: theme.textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const AuthScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.login),
                  label: const Text('Masuk Pemilik'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final myKosProvider = context.watch<MyKosProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kos Saya'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: authProvider.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            onPressed: authProvider.isLoading ? null : _handleLogout,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: myKosProvider.isSubmitting ? null : _openAddForm,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kos'),
      ),
      body: _buildBody(context, owner, myKosProvider),
    );
  }

  Widget _buildBody(
    BuildContext context,
    OwnerProfile owner,
    MyKosProvider myKosProvider,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (myKosProvider.isLoading && !myKosProvider.hasLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (myKosProvider.hasError) {
      return ErrorState(
        message: myKosProvider.errorMessage!,
        onRetry: () => myKosProvider.loadMyKos(owner.id),
      );
    }

    return RefreshIndicator(
      onRefresh: () => myKosProvider.loadMyKos(owner.id),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.onPrimaryContainer,
                    child: const Icon(Icons.person_outline),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Halo, ${owner.name}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${myKosProvider.items.length} kos dikelola',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (myKosProvider.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: EmptyState(
                message: 'Belum ada kos. Ketuk Tambah Kos untuk mulai.',
              ),
            )
          else
            ...myKosProvider.items.map(
              (kos) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    KosCard(
                      kos: kos,
                      onTap: () => _openEditForm(kos),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Kamar:',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Kurangi sisa kamar',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: (myKosProvider.isSubmitting ||
                                        kos.availableRooms <= 0)
                                    ? null
                                    : () => _updateAvailableRooms(
                                          kos,
                                          kos.availableRooms - 1,
                                        ),
                              ),
                              ConstrainedBox(
                                constraints: const BoxConstraints(minWidth: 20),
                                child: Text(
                                  '${kos.availableRooms}',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Tambah sisa kamar',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: myKosProvider.isSubmitting
                                    ? null
                                    : () => _updateAvailableRooms(
                                          kos,
                                          kos.availableRooms + 1,
                                        ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton.icon(
                                onPressed: myKosProvider.isSubmitting
                                    ? null
                                    : () => _openEditForm(kos),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: const Text('Edit'),
                              ),
                              const SizedBox(width: 4),
                              TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: colorScheme.error,
                                ),
                                onPressed: myKosProvider.isSubmitting
                                    ? null
                                    : () => _confirmAndDelete(kos),
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                ),
                                label: const Text('Hapus'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
