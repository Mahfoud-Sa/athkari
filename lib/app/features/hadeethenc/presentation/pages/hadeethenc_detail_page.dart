import 'package:athkari/app/features/hadeethenc/domain/entities/hadeethenc_entities.dart';
import 'package:athkari/app/features/hadeethenc/presentation/cubit/hadeethenc_cubit.dart';
import 'package:athkari/app/features/hadeethenc/presentation/cubit/hadeethenc_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

/// Displays full HadeethEnc details: Arabic/localized text, attribution, grade,
/// explanation, hints, word meanings, and references.
class HadeethEncDetailPage extends StatefulWidget {
  final String hadeethId;
  final String initialTitle;

  const HadeethEncDetailPage({
    super.key,
    required this.hadeethId,
    required this.initialTitle,
  });

  @override
  State<HadeethEncDetailPage> createState() => _HadeethEncDetailPageState();
}

class _HadeethEncDetailPageState extends State<HadeethEncDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<HadeethEncCubit>().loadHadeethDetail(widget.hadeethId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'تفاصيل الحديث',
          style: TextStyle(
            fontFamily: 'IBMPlexSansArabic',
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          BlocBuilder<HadeethEncCubit, HadeethEncState>(
            builder: (context, state) {
              final detail = state.selectedHadeeth;
              if (detail == null || detail.id != widget.hadeethId) {
                return const SizedBox.shrink();
              }
              return Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.copy_outlined),
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: _formatForShare(detail)),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم نسخ الحديث')),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () =>
                        SharePlus.instance.share(
                          ShareParams(text: _formatForShare(detail)),
                        ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<HadeethEncCubit, HadeethEncState>(
        builder: (context, state) {
          if (state.isLoadingDetail) {
            return const Center(child: CircularProgressIndicator());
          }

          final detail = state.selectedHadeeth;
          if (detail == null || detail.id != widget.hadeethId) {
            return Center(
              child: ElevatedButton(
                onPressed: () => context
                    .read<HadeethEncCubit>()
                    .loadHadeethDetail(widget.hadeethId, forceRefresh: true),
                child: const Text('إعادة التحميل'),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  detail.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5D898A),
                  ),
                ),
                const SizedBox(height: 12),
                if (detail.attribution != null || detail.grade != null)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (detail.attribution != null &&
                          detail.attribution!.isNotEmpty)
                        _Badge(
                          label: detail.attribution!,
                          color: const Color(0xFF5D898A),
                        ),
                      if (detail.grade != null && detail.grade!.isNotEmpty)
                        _Badge(
                          label: detail.grade!,
                          color: const Color(0xFF4CAF50),
                        ),
                    ],
                  ),
                const SizedBox(height: 16),
                if (detail.hadeeth != null && detail.hadeeth!.isNotEmpty)
                  _SectionCard(
                    title: 'نص الحديث',
                    child: SelectableText(
                      detail.hadeeth!,
                      style: const TextStyle(
                        fontSize: 17,
                        height: 1.8,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                if (detail.hadeethAr != null &&
                    detail.hadeethAr!.isNotEmpty &&
                    detail.language != 'ar') ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'النص العربي الأصلي',
                    child: SelectableText(
                      detail.hadeethAr!,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontSize: 17,
                        height: 1.8,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
                if (detail.explanation != null &&
                    detail.explanation!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'الشرح',
                    child: Text(
                      detail.explanation!,
                      style: const TextStyle(
                        fontSize: 15,
                        height: 1.7,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
                if (detail.hints.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'الفوائد المستخلصة',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: detail.hints
                          .map((h) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '• $h',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.6,
                                    color: Colors.black87,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ],
                if (detail.wordsMeanings.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'معاني الكلمات',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: detail.wordsMeanings
                          .map((w) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '${w.word}: ${w.meaning}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.6,
                                    color: Colors.black87,
                                  ),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ],
                if (detail.reference != null &&
                    detail.reference!.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SectionCard(
                    title: 'المراجع',
                    child: Text(
                      detail.reference!,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatForShare(HadeethEntity detail) {
    final buffer = StringBuffer();
    if (detail.hadeeth != null) buffer.writeln(detail.hadeeth);
    if (detail.attribution != null || detail.grade != null) {
      buffer.writeln(
        '\n[${detail.attribution ?? ''} - ${detail.grade ?? ''}]',
      );
    }
    if (detail.explanation != null && detail.explanation!.isNotEmpty) {
      buffer.writeln('\nالشرح:\n${detail.explanation}');
    }
    return buffer.toString().trim();
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF80BCBD).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Color(0xFF5D898A),
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}
