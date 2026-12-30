import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import '../repositories/profile_repository.dart';

class GetProfileUseCase {
  final ProfileRepository repository;

  GetProfileUseCase(this.repository);

  Future<UserProfile?> call(
    String userId, {
    String? profileType,
    bool filterActive = true,
    String? profileId,
  }) async {
    final result = await repository.getProfile(
      userId,
      profileType: profileType,
      filterActive: filterActive,
      profileId: profileId,
    );
    return result.fold(
      // Unreachable is not "not found": the page needs to know which.
      (failure) => isConnectionError(failure) ? throw failure : null,
      (profile) => profile,
    );
  }
}
