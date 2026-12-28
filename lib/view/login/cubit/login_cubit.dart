import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/model/login_response.dart';
import 'package:thredo/utils/helper.dart';
import 'package:thredo/utils/shared_preference_util.dart';
import 'package:thredo/view/login/cubit/login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit() : super(LoginInitialState());

  final mobileNumberController = TextEditingController();

  Future<void> sendOtp() async {
    if (isClosed || state is LoadingState || SharedPreferenceUtil.isAuthenticated) return;
    final session = SharedPreferenceUtil.generation;
    final phoneNumber = mobileNumberController.text.trim();

    if (phoneNumber.isEmpty) {
      const errorMessage = 'Please enter mobile number';
      showMessage(message: errorMessage);
      emit(ErrorState(message: errorMessage));
      return;
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(phoneNumber)) {
      const errorMessage = 'Please enter a valid mobile number';
      showMessage(message: errorMessage);
      emit(ErrorState(message: errorMessage));
      return;
    }

    emit(LoadingState());

    var accepted = false;
    var throttled = false;
    try {
      final response = await DioHelper.postData(url: ApiConfig.sendOtpEP, data: {'phone': phoneNumber});
      throttled = response.statusCode == 429;
      accepted = LoginResponse.otpSent(response.statusCode, response.data);
    } catch (error) {
      debugPrint('OTP request failed (${error.runtimeType}).');
    }

    if (isClosed) return;
    if (session != SharedPreferenceUtil.generation || mobileNumberController.text.trim() != phoneNumber) {
      emit(LoginInitialState());
    } else if (accepted) {
      emit(SuccessState(phoneNumber));
      showMessage(message: 'OTP sent successfully.', type: 'success');
    } else {
      final message = throttled ? LoginResponse.otpThrottled : 'Could not send OTP. Please try again.';
      emit(ErrorState(message: message));
      showMessage(message: message);
    }
  }

  @override
  Future<void> close() {
    mobileNumberController.dispose();
    return super.close();
  }
}
