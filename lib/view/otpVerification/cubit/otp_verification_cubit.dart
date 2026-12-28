import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/model/login_response.dart';
import 'package:thredo/utils/helper.dart';
import 'package:thredo/utils/shared_preference_util.dart';
import 'package:thredo/view/otpVerification/cubit/otp_verification_state.dart';

class OtpVerificationCubit extends Cubit<OtpVerificationState> {
  OtpVerificationCubit({required this.phoneNumber}) : super(OtpVerificationStateData()) {
    _startResendTimer();
  }

  final String phoneNumber;
  final int _initialGeneration = SharedPreferenceUtil.generation;
  int? _signedInGeneration;

  bool get ownsSession =>
      _signedInGeneration == SharedPreferenceUtil.generation && SharedPreferenceUtil.isAuthenticated;
  bool get _canAuthenticate =>
      !isClosed && !SharedPreferenceUtil.isAuthenticated && _initialGeneration == SharedPreferenceUtil.generation;

  final PinInputController otpController = PinInputController();
  Timer? _timer;

  OtpVerificationStateData get _stateData => state as OtpVerificationStateData;

  void _safeEmit(OtpVerificationState newState) {
    if (!isClosed) emit(newState);
  }

  void _startResendTimer() {
    _timer?.cancel();
    final elapsed = Stopwatch()..start();
    _safeEmit(_stateData.copyWith(secondsLeft: 60));
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      final seconds = 60 - elapsed.elapsed.inSeconds;
      if (seconds <= 0) timer.cancel();
      _safeEmit(_stateData.copyWith(secondsLeft: seconds > 0 ? seconds : 0));
    });
  }

  Future<void> resendOtp() async {
    if (!_canAuthenticate || !_stateData.canResend) return;
    _safeEmit(_stateData.copyWith(isResending: true));
    try {
      final response = await DioHelper.postData(url: ApiConfig.resendOtpEP, data: {'phone': phoneNumber});
      if (!_canAuthenticate) return;
      if (LoginResponse.otpSent(response.statusCode, response.data)) {
        _startResendTimer();
        showMessage(message: 'OTP sent successfully.', type: 'success');
      } else if (response.statusCode == 429) {
        showMessage(message: LoginResponse.otpThrottled);
      } else {
        showMessage(message: 'Could not resend OTP. Please try again.');
      }
    } catch (_) {
      if (_canAuthenticate) showMessage(message: 'Could not resend OTP. Please try again.');
    } finally {
      if (!isClosed) _safeEmit(_stateData.copyWith(isResending: false));
    }
  }

  Future<bool> verifyOtp({bool Function()? isCurrent}) async {
    bool active() => _canAuthenticate && (isCurrent?.call() ?? true);
    if (!active() || _stateData.isVerifying || _stateData.isResending) return false;
    final otp = otpController.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(otp)) {
      showMessage(message: 'Please enter a valid 6-digit OTP');
      return false;
    }

    _safeEmit(_stateData.copyWith(isVerifying: true));
    try {
      final response = await DioHelper.postData(url: ApiConfig.verifyOtpEP, data: {'phone': phoneNumber, 'otp': otp});
      if (!active()) return false;
      final result = LoginResponse.fromJson(response.data);
      final user = result.data;
      if ((response.statusCode != 200 && response.statusCode != 201) ||
          result.success != true ||
          user == null ||
          !user.hasUsableSession) {
        showMessage(message: 'OTP verification failed. Please try again.');
        return false;
      }

      final committed = await SharedPreferenceUtil.commitSession(
        user,
        expectedGeneration: _initialGeneration,
        active: active,
      );
      if (!committed ||
          isClosed ||
          !SharedPreferenceUtil.isAuthenticated ||
          SharedPreferenceUtil.generation != _initialGeneration + 1) {
        return false;
      }
      _signedInGeneration = SharedPreferenceUtil.generation;
      return true;
    } catch (_) {
      if (active()) showMessage(message: 'Could not sign in securely. Please try again.');
      return false;
    } finally {
      if (!isClosed) _safeEmit(_stateData.copyWith(isVerifying: false));
    }
  }

  String get resendTimerLabel {
    final seconds = _stateData.secondsLeft;
    final minutesPart = (seconds ~/ 60).toString().padLeft(2, '0');
    final secondsPart = (seconds % 60).toString().padLeft(2, '0');
    return '$minutesPart:$secondsPart';
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    otpController.dispose();
    return super.close();
  }
}
