import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/utils/shared_preference_util.dart';

/// A screen can remain mounted while the signed-out route animates in.
/// Do not start new work or apply late results from that previous session.
mixin SessionBoundCubit<S> on Cubit<S> {
  final int _sessionGeneration = SharedPreferenceUtil.generation;

  bool get isSessionActive => !isClosed && _sessionGeneration == SharedPreferenceUtil.generation;
}
