import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/base/session_bound_cubit.dart';
import 'package:thredo/model/thread_match_response.dart';
import 'package:thredo/view/threadMatch/cubit/thread_match_state.dart';

class ThreadMatchCubit extends Cubit<ThreadMatchState> with SessionBoundCubit<ThreadMatchState> {
  ThreadMatchCubit() : super(ThreadMatchInitialState());

  final ImagePicker _picker = ImagePicker();
  int _scanGeneration = 0;

  bool _ownsScan(int generation) => isSessionActive && generation == _scanGeneration;

  ThreadMatchStateData get _dataState =>
      state is ThreadMatchStateData ? (state as ThreadMatchStateData) : ThreadMatchStateData();

  void _safeEmit(ThreadMatchState newState) {
    if (isSessionActive) emit(newState);
  }

  // ── Pick from gallery ────────────────────────────────────────────────────

  Future<void> pickFromGallery({String? categoryId, String? companyId}) async {
    if (!isSessionActive) return;
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (!isSessionActive || file == null) return;
      final generation = ++_scanGeneration;
      _safeEmit(
        _dataState.copyWith(
          pickedImagePath: file.path,
          products: [],
          matches: [],
          clearDetectedColor: true,
          hasResult: false,
          clearErrorMessage: true,
        ),
      );
      await scanImage(imagePath: file.path, categoryId: categoryId, companyId: companyId, generation: generation);
    } catch (_) {
      _safeEmit(
        _dataState.copyWith(
          isScanning: false,
          hasResult: true,
          errorMessage: 'Unable to pick image from gallery. Please check permissions and try again.',
        ),
      );
    }
  }

  // ── Pick from camera ─────────────────────────────────────────────────────

  Future<void> pickFromCamera({String? categoryId, String? companyId}) async {
    if (!isSessionActive) return;
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (!isSessionActive || file == null) return;
      final generation = ++_scanGeneration;
      _safeEmit(
        _dataState.copyWith(
          pickedImagePath: file.path,
          products: [],
          matches: [],
          clearDetectedColor: true,
          hasResult: false,
          clearErrorMessage: true,
        ),
      );
      await scanImage(imagePath: file.path, categoryId: categoryId, companyId: companyId, generation: generation);
    } catch (_) {
      _safeEmit(
        _dataState.copyWith(
          isScanning: false,
          hasResult: true,
          errorMessage: 'Unable to capture image from camera. Please check permissions and try again.',
        ),
      );
    }
  }

  // ── Reset ────────────────────────────────────────────────────────────────

  void reset() {
    _scanGeneration++;
    _safeEmit(ThreadMatchInitialState());
  }

  // ── Scan image ───────────────────────────────────────────────────────────

  Future<void> scanImage({required String imagePath, String? categoryId, String? companyId, int? generation}) async {
    final requestGeneration = generation ?? ++_scanGeneration;
    if (!_ownsScan(requestGeneration)) return;
    _safeEmit(
      _dataState.copyWith(
        products: const [],
        matches: const [],
        clearDetectedColor: true,
        isScanning: true,
        hasResult: false,
        clearErrorMessage: true,
      ),
    );
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(imagePath, filename: imagePath.split('/').last),
      });

      if (!_ownsScan(requestGeneration)) return;
      var url = '${ApiConfig.matchThreadEP}?include_scores=true';
      if (categoryId != null && categoryId.isNotEmpty) {
        url += '&category_id=$categoryId';
      }
      if (companyId != null && companyId.isNotEmpty) {
        url += '&company_id=$companyId';
      }

      final result = await DioHelper.postData(url: url, formData: formData, isHeader: true);
      if (!_ownsScan(requestGeneration)) return;

      if (result.statusCode == 200) {
        final response = ThreadMatchResponse.fromJson(result.data);
        final products = response.products ?? [];
        final matches = response.matches ?? [];
        final detectedColor = response.detectedColor;

        _safeEmit(
          _dataState.copyWith(
            products: products,
            matches: matches,
            detectedColor: detectedColor,
            isScanning: false,
            hasResult: true,
            clearErrorMessage: true,
          ),
        );
      } else {
        final rawData = result.data;
        String message = 'Scan failed';
        if (rawData is Map<String, dynamic>) {
          message = rawData['detail']?.toString() ?? rawData['message']?.toString() ?? 'Scan failed';
        }
        _safeEmit(_dataState.copyWith(isScanning: false, hasResult: true, errorMessage: message));
      }
    } on DioException catch (e) {
      if (!_ownsScan(requestGeneration)) return;
      String msg = 'Something went wrong. Please try again.';
      if (e.response?.data is Map<String, dynamic>) {
        final data = e.response!.data as Map<String, dynamic>;
        msg = data['detail']?.toString() ?? data['message']?.toString() ?? msg;
      }
      _safeEmit(_dataState.copyWith(isScanning: false, hasResult: true, errorMessage: msg));
    } catch (e) {
      if (!_ownsScan(requestGeneration)) return;
      _safeEmit(
        _dataState.copyWith(
          isScanning: false,
          hasResult: true,
          errorMessage: 'Something went wrong. Please try again.',
        ),
      );
    }
  }
}
