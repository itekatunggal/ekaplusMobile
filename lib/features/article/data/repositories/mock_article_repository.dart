import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:ekaplus_ekatunggal/features/article/data/models/article_model.dart';
import 'package:ekaplus_ekatunggal/features/article/domain/entities/article.dart';
import 'package:ekaplus_ekatunggal/features/article/domain/repositories/article_repository.dart';

class MockArticleRepository implements ArticleRepository {
  Future<List<Article>> _loadFixtures() async => (await DummyJsonLoader.rows(
    'article.json',
  )).map(ArticleModel.fromJson).toList(growable: false);

  @override
  Future<List<Article>> getArticles({String? query, String? category}) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final normalizedQuery = query?.trim().toLowerCase() ?? '';
    final normalizedCategory = category?.trim().toLowerCase() ?? '';
    final rows = (await _loadFixtures())
        .where((article) {
          final published = article.status.toLowerCase() == 'published';
          final categoryMatches =
              normalizedCategory.isEmpty ||
              article.category.toLowerCase() == normalizedCategory;
          final queryMatches =
              normalizedQuery.isEmpty ||
              article.title.toLowerCase().contains(normalizedQuery) ||
              article.summary.toLowerCase().contains(normalizedQuery);
          return published && categoryMatches && queryMatches;
        })
        .toList(growable: false);
    rows.sort(
      (a, b) => (b.publishedAt ?? DateTime(1970)).compareTo(
        a.publishedAt ?? DateTime(1970),
      ),
    );
    return rows;
  }

  @override
  Future<Article?> getArticleById(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    for (final article in (await _loadFixtures())) {
      if (article.id == id && article.status.toLowerCase() == 'published') {
        return article;
      }
    }
    return null;
  }
}
