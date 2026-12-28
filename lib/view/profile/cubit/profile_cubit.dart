import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/utils/app_utils.dart';
import 'package:thredo/utils/helper.dart';
import 'package:thredo/utils/shared_preference_util.dart';
import 'package:thredo/view/profile/cubit/profile_state.dart';

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit() : super(ProfileInitialState());

  final int _owner = SharedPreferenceUtil.generation;

  Future<void> logout() async {
    if (_owner != SharedPreferenceUtil.generation) return;
    if (isClosed || state is LoadingState || !SharedPreferenceUtil.isAuthenticated) return;
    final session = SharedPreferenceUtil.generation;
    emit(LoadingState());
    try {
      final response = await DioHelper.postData(url: ApiConfig.logoutEP, isHeader: true);
      if (session != SharedPreferenceUtil.generation) return;
      final body = response.data;
      if (response.statusCode != 200 || (body is Map && body.containsKey('success') && body['success'] != true)) {
        if (!isClosed) {
          emit(ErrorState());
          showMessage(message: 'Could not log out. Please try again.');
        }
        return;
      }

      // A successful server logout must revoke this session even if Profile
      // was disposed while the request was in flight.
      await AppUtils.instance.endSession(session);
      if (!isClosed && !SharedPreferenceUtil.isAuthenticated) emit(LoadedState());
    } catch (_) {
      if (!isClosed && session == SharedPreferenceUtil.generation) {
        emit(ErrorState());
        showMessage(message: 'Could not log out. Please try again.');
      }
    } finally {
      if (!isClosed && state is LoadingState) emit(ProfileInitialState());
    }
  }
}
