import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_exception.dart';
import '../data/auth_models.dart';
import '../data/auth_repository.dart';

/// State sesi: `null` = belum login, `AuthUser` = sudah login.
final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthUser?>(AuthController.new);

/// ID pengguna aktif. Provider data menontonnya agar cache otomatis
/// dibuang ketika pengguna berganti atau logout.
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authControllerProvider).valueOrNull?.id;
});

class AuthController extends AsyncNotifier<AuthUser?> {
  @override
  Future<AuthUser?> build() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.loadTokens();
    if (!repo.hasTokens) return null;
    try {
      return await repo.fetchMe();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await repo.clearTokens();
        return null;
      }
      // Gangguan jaringan: tampilkan layar error dengan tombol coba lagi.
      rethrow;
    }
  }

  Future<void> login({required String email, required String password}) async {
    final repo = ref.read(authRepositoryProvider);
    final user = await repo.login(email: email, password: password);
    state = AsyncData(user);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    required int paydayDate,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final user = await repo.register(
      fullName: fullName,
      email: email,
      password: password,
      paydayDate: paydayDate,
    );
    state = AsyncData(user);
  }

  Future<void> updateProfile({String? fullName, int? paydayDate}) async {
    final repo = ref.read(authRepositoryProvider);
    final user = await repo.updateMe(fullName: fullName, paydayDate: paydayDate);
    state = AsyncData(user);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).clearTokens();
    state = const AsyncData(null);
  }

  /// Dipanggil interceptor Dio ketika refresh token gagal.
  void forceLogout() {
    // Saat build() masih berjalan, hasil build sendiri yang menentukan state.
    if (state.isLoading) return;
    state = const AsyncData(null);
  }

  Future<void> retry() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }
}
