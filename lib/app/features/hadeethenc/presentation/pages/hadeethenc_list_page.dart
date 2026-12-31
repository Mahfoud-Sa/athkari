import 'package:athkari/app/features/hadeethenc/domain/entities/hadeethenc_entities.dart';
import 'package:athkari/app/features/hadeethenc/presentation/cubit/hadeethenc_cubit.dart';
import 'package:athkari/app/features/hadeethenc/presentation/cubit/hadeethenc_state.dart';
import 'package:athkari/app/features/hadeethenc/presentation/pages/hadeethenc_detail_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Displays paginated hadith titles for a given HadeethEnc [category].
class HadeethEncListPage extends StatefulWidget {
  final HadeethCategoryEntity category;

  const HadeethEncListPage({super.key, required this.category});

  @override
  State<HadeethEncListPage> createState() => _HadeethEncListPageState();
}

class _HadeethEncListPageState extends State<HadeethEncListPage> {
  @override
  void initState() {
    super.initState();
    context.read<HadeethEncCubit>().loadHadeethsByCategory(
          widget.category.id,
          page: 1,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.category.title,
          style: const TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: BlocBuilder<HadeethEncCubit, HadeethEncState>(
        builder: (context, state) {
          if (state.isLoadingHadeeths && state.hadeeths.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.errorMessage != null && state.hadeeths.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(state.errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () => context
                          .read<HadeethEncCubit>()
                          .loadHadeethsByCategory(
                            widget.category.id,
                            page: 1,
                            forceRefresh: true,
                          ),
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state.hadeeths.isEmpty) {
            return const Center(
              child: Text('لا توجد أحاديث في هذا التصنيف'),
            );
          }

          return RefreshIndicator(
            onRefresh: () => context
                .read<HadeethEncCubit>()
                .loadHadeethsByCategory(
                  widget.category.id,
                  page: 1,
                  forceRefresh: true,
                ),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount:
                  state.hadeeths.length + (state.hasMoreHadeeths ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (index >= state.hadeeths.length) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: state.isLoadingHadeeths
                          ? const CircularProgressIndicator()
                          : OutlinedButton(
                              onPressed: () => context
                                  .read<HadeethEncCubit>()
                                  .loadHadeethsByCategory(
                                    widget.category.id,
                                    page: state.currentPage + 1,
                                  ),
                              child: const Text('تحميل المزيد'),
                            ),
                    ),
                  );
                }

                final hadeeth = state.hadeeths[index];
                return InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HadeethEncDetailPage(
                        hadeethId: hadeeth.id,
                        initialTitle: hadeeth.title,
                      ),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF80BCBD).withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              const Color(0xFF80BCBD).withValues(alpha: 0.15),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF5D898A),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            hadeeth.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.black38),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
