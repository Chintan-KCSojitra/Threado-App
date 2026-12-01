import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/utils/helper.dart';
import 'package:thredo/view/login/cubit/login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit() : super(LoginInitialState());

  TextEditingController mobileNumberController = TextEditingController();

  Future<void> sendOtp() async {
    final phoneNumber = mobileNumberController.text.trim();

    if (phoneNumber.isEmpty) {
      const errorMessage = 'Please enter mobile number';
      showMessage(message: errorMessage);
      emit(ErrorState(message: errorMessage));
      return;
    }

    if (phoneNumber.length < 10) {
      const errorMessage = 'Please enter a valid mobile number';
      showMessage(message: errorMessage);
      emit(ErrorState(message: errorMessage));
      return;
    }

    emit(LoadingState());

    final requestParam = {
      'phone': phoneNumber,
    };
    try {
      final response = await DioHelper.postData(url: ApiConfig.sendOtpEP, data: requestParam);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final message = response.data is Map<String, dynamic>
            ? (response.data['message']?.toString() ?? response.data['data']?.toString() ?? 'OTP sent successfully.')
            : 'OTP sent successfully.';
        showMessage(message: message, type: 'success');
        emit(SuccessState());
      } else {
        final message = response.data is Map<String, dynamic>
            ? (response.data['detail']?.toString() ?? response.data['message']?.toString() ?? 'Failed to send OTP')
            : 'Failed to send OTP';
        showMessage(message: message);
        emit(ErrorState(message: message));
      }
    } catch (error) {
      showMessage(message: error.toString());
      emit(ErrorState(message: error.toString()));
    }
  }

  @override
  Future<void> close() {
    mobileNumberController.dispose();
    return super.close();
  }
}
