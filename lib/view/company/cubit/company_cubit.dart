import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/base/session_bound_cubit.dart';
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/model/company_review_submission_result.dart';
import 'package:thredo/model/list_page.dart';
import 'package:thredo/model/product_list_response.dart';
import 'package:thredo/utils/shared_preference_util.dart';
import 'package:thredo/view/company/cubit/company_paging.dart';
import 'package:thredo/view/company/cubit/company_state.dart';

class CompanyCubit extends Cubit<CompanyState> with SessionBoundCubit<CompanyState> {
  CompanyCubit() : super(CompanyInitialState());

  static const int pageSize = 10;
  static const int reviewsPageSize = 10;

  CompanyStateData get dataState => state is CompanyStateData ? (state as CompanyStateData) : CompanyStateData();

  Future<ListPage> _loadPage(String url, int page, int size, Map<String, dynamic> criteria) async {
    if (!isSessionActive) throw const FormatException('Inactive session');
    final result = await DioHelper.getData(
      url: url,
      query: {'page': page, 'per_page': size, ...criteria},
      isHeader: true,
      forceRefresh: true,
    );
    if (!isSessionActive) throw const FormatException('Inactive session');
    return ListPage.read(result.statusCode, result.data, page: page, perPage: size);
  }

  CompanyPaging<CompanyListData> companies({bool shadeCardOnly = false}) => CompanyPaging(
    load: (page) => _loadPage(ApiConfig.companyListEP, page, pageSize, {
      if (shadeCardOnly) 'shade_card_enabled': true,
      if (dataState.searchText.trim().isNotEmpty) 'q': dataState.searchText.trim(),
    }),
    decode: (row) {
      final company = CompanyListData.fromJson(row);
      return shadeCardOnly && !company.canOpenShadeCards ? null : company;
    },
  );

  CompanyPaging<ProductListData> products(String? companyId) => CompanyPaging(
    load: (page) {
      final id = recordId(companyId);
      if (id == null) throw const FormatException('Missing supplier ID');
      return _loadPage(ApiConfig.productListEP, page, pageSize, {'company_id': id});
    },
    decode: (row) => ProductListData.fromJson(row),
  );

  void updateSearchText(String value) {
    if (!isSessionActive) return;
    emit(dataState.copyWith(searchText: value));
  }

  CompanyPaging<CompanyReview> reviews(String? companyId) => CompanyPaging(
    load: (page) {
      final id = recordId(companyId);
      if (id == null) throw const FormatException('Missing supplier ID');
      return _loadPage(ApiConfig.companyReviewsEP(Uri.encodeComponent(id)), page, reviewsPageSize, const {});
    },
    decode: (row) {
      final review = CompanyReview.fromJson(row);
      if (review.companyId != null && recordId(review.companyId) != recordId(companyId)) return null;
      return review.isApproved == false ? null : review;
    },
  );

  static int _reviewSessionGeneration = -1;
  static final Set<(int, String)> _reviewInFlight = {};
  static final Set<(int, String)> _reviewSubmitted = {};
  static final Set<(int, String)> _reviewOutcomeUnknown = {};

  static void _syncReviewSession() {
    final generation = SharedPreferenceUtil.generation;
    if (_reviewSessionGeneration == generation) return;
    _reviewSessionGeneration = generation;
    _reviewInFlight.clear();
    _reviewSubmitted.clear();
    _reviewOutcomeUnknown.clear();
  }

  bool hasReviewSubmission(String? companyId) {
    _syncReviewSession();
    final id = recordId(companyId);
    if (id == null) return false;
    final key = (SharedPreferenceUtil.generation, id);
    return _reviewInFlight.contains(key) || _reviewSubmitted.contains(key) || _reviewOutcomeUnknown.contains(key);
  }

  Future<CompanyReviewSubmissionResult> addCompanyReview({
    required String companyId,
    required int rating,
    required String reviewText,
  }) async {
    _syncReviewSession();
    final id = recordId(companyId);
    if (!isSessionActive || id == null || rating < 1 || rating > 5 || reviewText.trim().isEmpty) {
      return CompanyReviewSubmissionResult.rejected;
    }

    final generation = SharedPreferenceUtil.generation;
    final key = (generation, id);
    if (_reviewSubmitted.contains(key) || _reviewOutcomeUnknown.contains(key) || !_reviewInFlight.add(key)) {
      return CompanyReviewSubmissionResult.outcomeUnknown;
    }

    try {
      final result = await DioHelper.postData(
        url: ApiConfig.companyReviewsEP(Uri.encodeComponent(id)),
        data: {'rating': rating, 'review_text': reviewText.trim()},
        isHeader: true,
      );
      if (!isSessionActive || generation != SharedPreferenceUtil.generation) {
        return CompanyReviewSubmissionResult.outcomeUnknown;
      }

      final body = result.data;
      if ((result.statusCode == 200 || result.statusCode == 201) && body is Map) {
        if (body['success'] == true) {
          _reviewSubmitted.add(key);
          return CompanyReviewSubmissionResult.accepted;
        }
        if (body['success'] == false) return CompanyReviewSubmissionResult.rejected;
        _reviewOutcomeUnknown.add(key);
        return CompanyReviewSubmissionResult.outcomeUnknown;
      }

      if (result.statusCode != null && result.statusCode! >= 400 && result.statusCode! < 500) {
        if (result.statusCode == 408 || result.statusCode == 409) {
          _reviewOutcomeUnknown.add(key);
          return CompanyReviewSubmissionResult.outcomeUnknown;
        }
        return CompanyReviewSubmissionResult.rejected;
      }

      _reviewOutcomeUnknown.add(key);
      return CompanyReviewSubmissionResult.outcomeUnknown;
    } catch (_) {
      if (generation == SharedPreferenceUtil.generation) _reviewOutcomeUnknown.add(key);
      return CompanyReviewSubmissionResult.outcomeUnknown;
    } finally {
      _reviewInFlight.remove(key);
    }
  }

  Future<CompanyListData?> fetchCompanyDetails(String? companyId) async {
    final id = recordId(companyId);
    if (!isSessionActive || id == null) return null;
    final generation = SharedPreferenceUtil.generation;
    try {
      final result = await DioHelper.getData(
        url: '${ApiConfig.companyDetailEP}/${Uri.encodeComponent(id)}',
        isHeader: true,
        enableCache: false,
        forceRefresh: true,
      );
      if (!isSessionActive || generation != SharedPreferenceUtil.generation || result.statusCode != 200) return null;
      final body = result.data;
      if (body is! Map || (body.containsKey('success') && body['success'] != true) || body['data'] is! Map) {
        return null;
      }
      final refreshed = CompanyListData.fromJson(body['data']);
      return recordId(refreshed.id) == id ? refreshed : null;
    } catch (_) {
      return null;
    }
  }

  Future<CompanyShadeCardsData?> fetchCompanyShadeCards(String? companyId) async {
    final id = recordId(companyId);
    if (!isSessionActive || id == null) return null;
    final generation = SharedPreferenceUtil.generation;

    try {
      final result = await DioHelper.getData(
        url: ApiConfig.companyShadeCardsEP(Uri.encodeComponent(id)),
        isHeader: true,
        enableCache: false,
        forceRefresh: true,
      );
      if (!isSessionActive || generation != SharedPreferenceUtil.generation || result.statusCode != 200) return null;

      final response = CompanyShadeCardsResponse.fromJson(result.data);
      final data = response.data;
      if (response.success != true || data == null) return null;
      final responseCompanyId = recordId(data.companyId);
      if (responseCompanyId != null && responseCompanyId != id) return null;
      return data;
    } catch (_) {
      return null;
    }
  }
}
