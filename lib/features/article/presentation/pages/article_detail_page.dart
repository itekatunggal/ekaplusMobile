import 'package:ekaplus_ekatunggal/core/shared_widgets/app_loading.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/page_refresh.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:ekaplus_ekatunggal/constant.dart';
import 'package:ekaplus_ekatunggal/core/shared_widgets/custom_header.dart';
import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/features/article/domain/entities/article.dart';
import 'package:ekaplus_ekatunggal/features/article/domain/repositories/article_repository.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ArticleDetailResolverPage extends StatefulWidget {
  const ArticleDetailResolverPage({
    super.key,
    required this.id,
    required this.repository,
    this.initial,
  });

  final String id;
  final ArticleRepository repository;
  final Article? initial;

  @override
  State<ArticleDetailResolverPage> createState() =>
      _ArticleDetailResolverPageState();
}

class _ArticleDetailResolverPageState extends State<ArticleDetailResolverPage> {
  late Future<Article?> _article = widget.initial == null
      ? widget.repository.getArticleById(widget.id)
      : Future.value(widget.initial);

  @override
  void didUpdateWidget(ArticleDetailResolverPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.id != oldWidget.id) {
      _article = widget.repository.getArticleById(widget.id);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _article = widget.repository.getArticleById(widget.id);
    });
    try {
      await _article;
    } catch (_) {
      // FutureBuilder displays the unavailable state.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Article?>(
      future: _article,
      builder: (context, snapshot) {
        if (!snapshot.hasData &&
            snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: AppPageLoading(label: 'Memuat artikel')),
          );
        }
        return snapshot.data == null
            ? Scaffold(
                body: AppRefresh(
                  onRefresh: _refresh,
                  child: const RefreshViewport(
                    child: Center(child: Text('Artikel tidak tersedia')),
                  ),
                ),
              )
            : AppRefresh(
                onRefresh: _refresh,
                child: ArticleDetailPage(article: snapshot.data!),
              );
      },
    );
  }
}

class ArticleDetailPage extends StatelessWidget {
  const ArticleDetailPage({super.key, required this.article});

  final Article article;

  @override
  Widget build(BuildContext context) => CustomHeaderScaffold(
    title: 'Detail Artikel',
    showBackButton: true,
    backgroundColor: const Color(0xFFF6F7F9),
    body: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        _ArticleCover(coverImage: article.coverImage),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _detailDecoration,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                article.isDemo
                    ? 'KONTEN DEMO • ${article.category.toUpperCase()}'
                    : article.category.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primaryColor,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                article.title,
                style: const TextStyle(
                  color: Color(0xFF1E293B),
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (article.publishedAt != null || article.author != null) ...[
                const SizedBox(height: 8),
                Text(
                  [
                    if (article.author != null) article.author!,
                    if (article.publishedAt != null)
                      DateFormat(
                        'd MMMM yyyy',
                        'id_ID',
                      ).format(article.publishedAt!),
                  ].join(' • '),
                  style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                article.summary,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 11,
                  height: 1.45,
                ),
              ),
              const Divider(height: 28),
              Text(
                article.content,
                style: const TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 11,
                  height: 1.6,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ArticleCover extends StatelessWidget {
  const _ArticleCover({required this.coverImage});

  final String? coverImage;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      height: 190,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF334155), Color(0xFF64748B)],
        ),
      ),
      alignment: Alignment.center,
      child: const Icon(Icons.article_outlined, color: Colors.white, size: 54),
    );
    final imageUrl = ApiConfig.getImageUrl(coverImage);
    if (imageUrl.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        height: 190,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      ),
    );
  }
}

const _detailDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(18)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xFFF1F5F9))),
  boxShadow: [
    BoxShadow(color: Color(0x120F172A), blurRadius: 20, offset: Offset(0, 6)),
  ],
);
