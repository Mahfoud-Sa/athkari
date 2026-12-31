import 'package:athkari/app/features/hadeethenc/domain/entities/hadeethenc_entities.dart';
import 'package:athkari/app/features/hadeethenc/presentation/cubit/hadeethenc_cubit.dart';
import 'package:athkari/app/features/hadeethenc/presentation/cubit/hadeethenc_state.dart';
import 'package:athkari/app/features/hadeethenc/presentation/pages/hadeethenc_list_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Displays HadeethEnc root categories or subcategories of [parentCategory],
/// with a language switcher in the app bar.
class HadeethEncCategoriesPage extends StatelessWidget {
  final HadeethCategoryEntity? parentCategory;

  const HadeethEncCategoriesPage({super.key, this.parentCategory});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          parentCategory?.title ?? 'موسوعة الأحاديث النبوية',
          style: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          BlocBuilder<HadeethEncCubit, HadeethEncState>(
            builder: (context, state) {
              return TextButton.icon(
                onPressed: () => _showLanguagePicker(context, state),
                icon: const Icon(Icons.language, size: 20),
                label: Text(
                  state.selectedLanguage.toUpperCase(),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<HadeethEncCubit, HadeethEncState>(
        builder: (context, state) {
          if (state.isLoadingCategories && state.allCategories.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.errorMessage != null && state.allCategories.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      state.errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context
                          .read<HadeethEncCubit>()
                          .loadCategories(forceRefresh: true),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }

          final categories = parentCategory == null
              ? state.rootCategories
              : state.subcategoriesOf(parentCategory!.id);

          return RefreshIndicator(
            onRefresh: () => context
                .read<HadeethEncCubit>()
                .loadCategories(forceRefresh: true),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount:
                  categories.length + (parentCategory != null ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (parentCategory != null && index == 0) {
                  return _CategoryCard(
                    title: 'عرض جميع أحاديث: ${parentCategory!.title}',
                    count: parentCategory!.hadeethsCount,
                    isHighlighted: true,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            HadeethEncListPage(category: parentCategory!),
                      ),
                    ),
                  );
                }

                final cat =
                    categories[parentCategory != null ? index - 1 : index];
                final hasChildren = state.subcategoriesOf(cat.id).isNotEmpty;

                return _CategoryCard(
                  title: cat.title,
                  count: cat.hadeethsCount,
                  hasChildren: hasChildren,
                  onTap: () {
                    if (hasChildren) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              HadeethEncCategoriesPage(parentCategory: cat),
                        ),
                      );
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => HadeethEncListPage(category: cat),
                        ),
                      );
                    }
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _showLanguagePicker(BuildContext context, HadeethEncState state) {
    final cubit = context.read<HadeethEncCubit>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, setState) {
            final filtered = state.languages
                .where((l) =>
                    l.nativeName.toLowerCase().contains(query.toLowerCase()) ||
                    l.code.toLowerCase().contains(query.toLowerCase()))
                .toList();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.7,
              maxChildSize: 0.9,
              builder: (_, scrollController) => Column(
                children: [
                  const SizedBox(height: 12),
                  const Text(
                    'اختر اللغة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'بحث عن لغة...',
                        prefixIcon: Icon(Icons.search),
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (val) => setState(() => query = val),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollController,
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final lang = filtered[i];
                        final selected = lang.code == state.selectedLanguage;
                        return ListTile(
                          title: Text(lang.nativeName),
                          subtitle: Text(lang.code),
                          trailing: selected
                              ? const Icon(Icons.check, color: Color(0xFF5D898A))
                              : null,
                          onTap: () {
                            Navigator.pop(ctx);
                            cubit.changeLanguage(lang.code);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final String title;
  final int count;
  final bool hasChildren;
  final bool isHighlighted;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.title,
    required this.count,
    required this.onTap,
    this.hasChildren = false,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: isHighlighted
              ? const LinearGradient(
                  colors: [Color(0xFF5D898A), Color(0xFF80BCBD)],
                )
              : null,
          color: isHighlighted ? null : Colors.white,
          border: Border.all(
            color: const Color(0xFF80BCBD).withValues(alpha: 0.4),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              hasChildren ? Icons.folder_outlined : Icons.menu_book_outlined,
              color: isHighlighted ? Colors.white : const Color(0xFF5D898A),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isHighlighted ? Colors.white : Colors.black87,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isHighlighted
                    ? Colors.white.withValues(alpha: 0.25)
                    : const Color(0xFF80BCBD).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isHighlighted ? Colors.white : const Color(0xFF5D898A),
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right,
              color: isHighlighted ? Colors.white : Colors.black38,
            ),
          ],
        ),
      ),
    );
  }
}
