import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/kos_provider.dart';
import '../utils/formatters.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/filter_sheet.dart';
import '../widgets/kos_card.dart';
import 'about_screen.dart';
import 'auth_screen.dart';
import 'kos_detail_screen.dart';
import 'my_kos_screen.dart';

/// Halaman awal aplikasi yang menampilkan daftar kos publik tanpa login (`US01`),
/// lengkap dengan pencarian dan filter (`US02`).
class KosListScreen extends StatefulWidget {
  const KosListScreen({super.key});

  @override
  State<KosListScreen> createState() => _KosListScreenState();
}

class _KosListScreenState extends State<KosListScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<KosProvider>().loadPublicKos();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilterSheet(KosProvider provider) async {
    final result = await FilterSheet.show(
      context,
      initialMaxPrice: provider.maxPrice,
      initialFacilities: provider.selectedFacilities,
    );
    if (result == null || !mounted) return;

    if (result.maxPrice == null && result.facilities.isEmpty) {
      provider.resetFilters(clearSearch: false);
    } else {
      provider.applyFilters(
        maxPrice: result.maxPrice,
        facilities: result.facilities,
      );
    }
  }

  void _clearSearch(KosProvider provider) {
    _searchController.clear();
    provider.setSearchQuery('');
  }

  void _resetAllFilters(KosProvider provider) {
    _searchController.clear();
    provider.resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KosProvider>();
    final isAuthenticated = context.watch<AuthProvider>().isAuthenticated;

    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          IconButton(
            tooltip: isAuthenticated ? 'Kos Saya' : 'Pemilik',
            icon: Icon(
              isAuthenticated ? Icons.person : Icons.person_outline,
            ),
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      isAuthenticated ? const MyKosScreen() : const AuthScreen(),
                ),
              );
              if (!mounted) return;
              await provider.loadPublicKos();
            },
          ),
          IconButton(
            tooltip: 'Tentang',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AboutScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: _buildBody(provider),
    );
  }

  Widget _buildBody(KosProvider provider) {
    if (provider.isLoading && !provider.hasLoaded) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.hasError) {
      return ErrorState(
        message: provider.errorMessage!,
        onRetry: provider.loadPublicKos,
      );
    }

    return Column(
      children: [
        _buildSearchAndFilterBar(provider),
        if (provider.activeFilterCount > 0) _buildActiveFilterChips(provider),
        Expanded(child: _buildContent(provider)),
      ],
    );
  }

  Widget _buildSearchAndFilterBar(KosProvider provider) {
    final activeCount = provider.activeFilterCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari nama, area, atau alamat',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: provider.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close),
                        onPressed: () => _clearSearch(provider),
                      )
                    : null,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: provider.setSearchQuery,
            ),
          ),
          const SizedBox(width: 8),
          Badge(
            isLabelVisible: activeCount > 0,
            label: Text('$activeCount'),
            child: IconButton.filledTonal(
              tooltip: 'Filter',
              icon: const Icon(Icons.tune),
              onPressed: () => _openFilterSheet(provider),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilterChips(KosProvider provider) {
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          if (provider.maxPrice != null) ...[
            Chip(
              label: Text('Maks ${formatRupiah(provider.maxPrice!)}'),
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 6),
          ],
          ...provider.selectedFacilities.map(
            (facility) => Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Chip(
                label: Text(facility),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          ActionChip(
            label: const Text('Reset Filter'),
            visualDensity: VisualDensity.compact,
            onPressed: () => provider.resetFilters(clearSearch: false),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(KosProvider provider) {
    if (provider.isEmpty) {
      return RefreshIndicator(
        onRefresh: provider.loadPublicKos,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            const EmptyState(message: 'Belum ada kos ditemukan'),
            if (provider.hasActiveFilters)
              Center(
                child: OutlinedButton.icon(
                  onPressed: () => _resetAllFilters(provider),
                  icon: const Icon(Icons.filter_alt_off_outlined),
                  label: const Text('Reset Filter'),
                ),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadPublicKos,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        itemCount: provider.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final kos = provider.items[index];
          return KosCard(
            kos: kos,
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => KosDetailScreen(kosId: kos.id),
                ),
              );
              if (!mounted) return;
              await provider.loadPublicKos();
            },
          );
        },
      ),
    );
  }
}
