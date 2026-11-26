import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/utils/json_utils.dart';
import '../../auth/presentation/auth_controller.dart';
import 'category_models.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return CategoryRepository(ref.watch(dioProvider));
});

/// Kategori default sistem + kategori kustom pengguna.
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  ref.watch(currentUserIdProvider);
  return ref.watch(categoryRepositoryProvider).fetch();
});

class CategoryRepository {
  CategoryRepository(this._dio);

  final Dio _dio;

  Future<List<Category>> fetch() async {
    try {
      final res = await _dio.get<dynamic>(ApiConstants.categories);
      return asMapList(res.data).map(Category.fromJson).toList();
    } catch (e) {
      throw ApiException.from(e);
    }
  }

  Future<Category> create({
    required String name,
    required String type,
    required String icon,
    String? colorHex,
  }) async {
    try {
      final res = await _dio.post<dynamic>(ApiConstants.categories, data: {
        'name': name,
        'type': type,
        'icon': icon,
        if (colorHex != null) 'colorHex': colorHex,
      });
      return Category.fromJson(asMap(res.data));
    } catch (e) {
      throw ApiException.from(e);
    }
  }
}
