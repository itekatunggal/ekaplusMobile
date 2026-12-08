import 'package:ekaplus_ekatunggal/core/data/dummy_json_loader.dart';
import 'package:ekaplus_ekatunggal/features/member/data/repositories/customer_context_resolver.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/repositories/customer_context_repository.dart';

/// Repository customer context yang dipakai aplikasi.
///
/// Loader default membaca kontrak JSON lokal. Saat endpoint backend tersedia,
/// ganti loader ini dengan pemanggilan API yang mengembalikan envelope serupa.
class CustomerContextRepositoryImpl implements CustomerContextRepository {
  CustomerContextRepositoryImpl({
    required this.profile,
    Future<Map<String, dynamic>> Function()? responseLoader,
  }) : _responseLoader = responseLoader ?? _loadLocalResponse;

  final String profile;
  final Future<Map<String, dynamic>> Function() _responseLoader;

  static Future<Map<String, dynamic>> _loadLocalResponse() =>
      DummyJsonLoader.object('customer_context.json');

  @override
  bool get isDemo => false;

  @override
  String get dataMode => 'customer-context:$profile';

  @override
  Future<CustomerContextResult> load() async {
    final envelope = await _responseLoader();
    final data = Map<String, dynamic>.from(envelope['data'] as Map);
    final profiles = Map<String, dynamic>.from(data['profiles'] as Map);
    final selected = profiles[profile] ?? profiles[data['default_profile']];
    if (selected is! Map) {
      throw FormatException('Profil customer context tidak valid: $profile');
    }
    final profileData = Map<String, dynamic>.from(selected);
    final groups = (data['group_parents'] as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
    final memberships = (profileData['member_of'] as List? ?? const [])
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList(growable: false);
    return CustomerContextResult(
      contexts: CustomerContextResolver.resolve(
        groups: groups,
        memberships: memberships,
      ),
      companies: const [],
    );
  }
}
