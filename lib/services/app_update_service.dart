import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_in_store_app_version_checker/flutter_in_store_app_version_checker.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:thredo/l10n/app_localizations.dart';
import 'package:thredo/main.dart';
import 'package:thredo/res/color.dart';
import 'package:thredo/res/strings.dart';
import 'package:thredo/res/style.dart';
import 'package:thredo/widget/common_button.dart';
import 'package:thredo/widget/common_widgets.dart';
import 'package:thredo/widget/text_widget.dart';
import 'package:url_launcher/url_launcher.dart';

class AppUpdateModel {
  final String currentVersion;
  final String latestVersion;
  final bool forceUpdate;
  final String? title;
  final String? message;
  final String? androidUrl;
  final String? iosUrl;
  final String? androidPackageName;

  const AppUpdateModel({
    required this.currentVersion,
    required this.latestVersion,
    this.forceUpdate = false,
    this.title,
    this.message,
    this.androidUrl,
    this.iosUrl,
    this.androidPackageName,
  });
}

class AppUpdateService {
  AppUpdateService._();

  static bool _dialogOpen = false;
  static StreamSubscription<InstallStatus>? _installSubscription;
  static String? _cachedIosTrackViewUrl;

  static final Dio _lookupDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  // The installed package is authoritative, including internal test builds.
  static String? _resolveAndroidPackageId(PackageInfo info, String? expected) {
    final installed = info.packageName.trim();
    if (installed.isEmpty) return null;
    final requested = expected?.trim();
    if (requested != null && requested.isNotEmpty && requested != installed) return null;
    return installed;
  }

  static String _resolveStoreUrl({
    String? updateUrl,
    required String androidPackageId,
    String? iosAppId,
  }) {
    final trimmed = updateUrl?.trim() ?? '';
    if (Platform.isIOS) {
      if (trimmed.isNotEmpty) return trimmed;
      if (_cachedIosTrackViewUrl != null && _cachedIosTrackViewUrl!.isNotEmpty) {
        return _cachedIosTrackViewUrl!;
      }
      if (iosAppId != null && iosAppId.trim().isNotEmpty) {
        return 'https://apps.apple.com/app/id${iosAppId.trim()}';
      }
      return 'https://apps.apple.com/search?term=${Uri.encodeComponent(strAppName)}';
    }
    return Uri.https('play.google.com', '/store/apps/details', {'id': androidPackageId}).toString();
  }

  static Future<bool> _checkPlayInAppUpdate() async {
    if (!Platform.isAndroid) return false;
    try {
      final info = await InAppUpdate.checkForUpdate().timeout(const Duration(seconds: 4));
      if (info.installStatus == InstallStatus.downloaded) {
        await InAppUpdate.completeFlexibleUpdate();
        return false;
      }
      if (info.updateAvailability == UpdateAvailability.developerTriggeredUpdateInProgress &&
          info.immediateUpdateAllowed) {
        await InAppUpdate.performImmediateUpdate();
        return false;
      }
      return info.updateAvailability == UpdateAvailability.updateAvailable;
    } catch (e) {
      debugPrint('AppUpdateService: Play InAppUpdate check unavailable -> ${e.runtimeType}');
      return false;
    }
  }

  static Future<bool> _performUpdate({
    required String storeUrl,
    required String androidPackageId,
    required bool forceUpdate,
    VoidCallback? closeDialog,
    String? fallbackErrorMessage,
  }) async {
    if (Platform.isAndroid) {
      try {
        final info = await InAppUpdate.checkForUpdate();
        if (info.installStatus == InstallStatus.downloaded) {
          await InAppUpdate.completeFlexibleUpdate();
          closeDialog?.call();
          return true;
        }

        if (info.updateAvailability == UpdateAvailability.updateAvailable ||
            info.updateAvailability == UpdateAvailability.developerTriggeredUpdateInProgress) {
          if (forceUpdate && info.immediateUpdateAllowed) {
            final result = await InAppUpdate.performImmediateUpdate();
            if (result == AppUpdateResult.success) {
              closeDialog?.call();
              return true;
            }
            if (result == AppUpdateResult.userDeniedUpdate) {
              return false;
            }
          } else if (!forceUpdate && info.flexibleUpdateAllowed) {
            await _installSubscription?.cancel();
            _installSubscription = InAppUpdate.installUpdateListener.listen((status) async {
              if (status == InstallStatus.downloaded) {
                try {
                  await InAppUpdate.completeFlexibleUpdate();
                } catch (e) {
                  debugPrint('AppUpdateService: completeFlexibleUpdate error -> ${e.runtimeType}');
                }
              }
              if (status == InstallStatus.installed ||
                  status == InstallStatus.failed ||
                  status == InstallStatus.canceled) {
                await _installSubscription?.cancel();
                _installSubscription = null;
              }
            });

            final result = await InAppUpdate.startFlexibleUpdate();
            if (result == AppUpdateResult.success) {
              try {
                await InAppUpdate.completeFlexibleUpdate();
              } catch (_) {}
              closeDialog?.call();
              return true;
            }
            if (result == AppUpdateResult.userDeniedUpdate) {
              await _installSubscription?.cancel();
              _installSubscription = null;
              return false;
            }
          } else if (info.immediateUpdateAllowed) {
            final result = await InAppUpdate.performImmediateUpdate();
            if (result == AppUpdateResult.success) {
              closeDialog?.call();
              return true;
            }
            if (result == AppUpdateResult.userDeniedUpdate) {
              return false;
            }
          }
        }
      } catch (e) {
        debugPrint('AppUpdateService: InAppUpdate failed, falling back to store -> ${e.runtimeType}');
      }
    }

    final launched = await _openStoreUrl(
      storeUrl: storeUrl,
      androidPackageName: androidPackageId,
      fallbackErrorMessage: fallbackErrorMessage,
    );
    if (launched && !forceUpdate) {
      closeDialog?.call();
    }
    return launched;
  }

  static Future<bool> _openStoreUrl({
    required String storeUrl,
    required String androidPackageName,
    String? fallbackErrorMessage,
  }) async {
    final trimmed = storeUrl.trim();
    final List<Uri> candidates = [];

    if (Platform.isAndroid) {
      if (androidPackageName.isNotEmpty) {
        final query = {'id': androidPackageName};
        candidates.add(Uri(scheme: 'market', host: 'details', queryParameters: query));
        candidates.add(Uri.https('play.google.com', '/store/apps/details', query));
      }
    } else if (trimmed.isNotEmpty) {
      final parsed = Uri.tryParse(trimmed);
      if (parsed != null) {
        candidates.add(parsed);
      }
    }

    for (final candidate in candidates) {
      try {
        final launched = await launchUrl(candidate, mode: LaunchMode.externalApplication);
        if (launched) {
          return true;
        }
      } catch (e) {
        debugPrint('AppUpdateService: Store launch fallback error -> ${e.runtimeType}');
      }
    }

    if (fallbackErrorMessage != null && fallbackErrorMessage.isNotEmpty) {
      showMessage(message: fallbackErrorMessage);
    }
    return false;
  }

  /// Fetches the latest published version directly from Google Play Store or Apple App Store.
  static Future<String?> getStoreVersion({
    required String currentVersion,
    String? androidPackageName,
    String? iosBundleId,
    String? iosAppId,
  }) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      if (Platform.isAndroid) {
        final appId = _resolveAndroidPackageId(packageInfo, androidPackageName);
        if (appId == null) return null;
        final result = await InStoreAppVersionChecker.instance
            .checkUpdate(
              InStoreAppVersionCheckerParams(
                packageName: appId,
                currentVersion: currentVersion,
                locale: 'en',
              ),
            )
            .timeout(const Duration(seconds: 5));
        if (result.isSuccess && result.newVersion != null && result.newVersion!.isNotEmpty) {
          debugPrint('AppUpdateService: Store version fetched from Play Store');
          return result.newVersion!.trim();
        }
      } else if (Platform.isIOS) {
        final bundleId = (iosBundleId != null && iosBundleId.isNotEmpty) ? iosBundleId : packageInfo.packageName;
        final response = await _lookupDio.get<dynamic>(
          'https://itunes.apple.com/lookup',
          queryParameters: {'bundleId': bundleId},
        );
        final extracted = _extractItunesVersion(response.data);
        if (extracted != null) {
          debugPrint('AppUpdateService: Store version fetched from App Store');
          return extracted;
        }

        if (iosAppId != null && iosAppId.trim().isNotEmpty) {
          final fallbackResponse = await _lookupDio.get<dynamic>(
            'https://itunes.apple.com/lookup',
            queryParameters: {'id': iosAppId.trim()},
          );
          final fallbackExtracted = _extractItunesVersion(fallbackResponse.data);
          if (fallbackExtracted != null) {
            debugPrint('AppUpdateService: Store version fetched from App Store via trackId');
            return fallbackExtracted;
          }
        }
      }
    } catch (e) {
      debugPrint('AppUpdateService: Direct store version lookup error -> ${e.runtimeType}');
    }
    return null;
  }

  static String? _extractItunesVersion(dynamic data) {
    if (data is Map<String, dynamic> && data['results'] is List && (data['results'] as List).isNotEmpty) {
      final first = (data['results'] as List).first;
      if (first is Map) {
        final trackViewUrl = first['trackViewUrl']?.toString().trim();
        if (trackViewUrl != null && trackViewUrl.isNotEmpty) {
          _cachedIosTrackViewUrl = trackViewUrl;
        }
        final version = first['version']?.toString().trim();
        if (version != null && version.isNotEmpty) {
          return version;
        }
      }
    }
    return null;
  }

  /// Checks whether a newer version is available on Play Store / App Store
  /// (and optionally via [latestVersion] / [minAppVersion]) without displaying UI.
  static Future<AppUpdateModel?> fetchPendingUpdate({
    String? latestVersion,
    String? minAppVersion,
    bool forceUpdate = false,
    String? title,
    String? message,
    String? updateUrl,
    String? androidPackageName,
    String? iosBundleId,
    String? iosAppId,
  }) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;
      final androidPackageId = Platform.isAndroid
          ? _resolveAndroidPackageId(packageInfo, androidPackageName)
          : '';
      if (androidPackageId == null) return null;

      final results = await Future.wait<dynamic>([
        _checkPlayInAppUpdate(),
        getStoreVersion(
          currentVersion: currentVersion,
          androidPackageName: androidPackageId,
          iosBundleId: iosBundleId ?? packageInfo.packageName,
          iosAppId: iosAppId,
        ),
      ]);

      final bool playUpdateAvailable = results[0] as bool;
      String? resolvedLatestVersion = results[1] as String?;

      if (resolvedLatestVersion == null || resolvedLatestVersion.isEmpty) {
        resolvedLatestVersion = latestVersion?.trim();
      }

      final bool versionUpdateAvailable = resolvedLatestVersion != null &&
          resolvedLatestVersion.isNotEmpty &&
          _isUpdateAvailable(
            currentVersion: currentVersion,
            latestVersion: resolvedLatestVersion,
          );

      final bool needUpdate = playUpdateAvailable || versionUpdateAvailable;

      final bool belowMinVersion = minAppVersion != null &&
          minAppVersion.trim().isNotEmpty &&
          _isUpdateAvailable(
            currentVersion: currentVersion,
            latestVersion: minAppVersion.trim(),
          );

      final bool effectiveForceUpdate = forceUpdate || belowMinVersion;

      debugPrint(
        'AppUpdateService: Is update available -> ${needUpdate ? 'YES' : 'NO'} '
        '(current=$currentVersion, latest=$resolvedLatestVersion, '
        'playAvailable=$playUpdateAvailable, forceUpdate=$effectiveForceUpdate)',
      );

      if (!needUpdate) {
        return null;
      }

      final storeUrl = _resolveStoreUrl(
        updateUrl: updateUrl,
        androidPackageId: androidPackageId,
        iosAppId: iosAppId,
      );

      final displayLatest =
          (resolvedLatestVersion != null && resolvedLatestVersion.isNotEmpty) ? resolvedLatestVersion : '';

      return AppUpdateModel(
        currentVersion: currentVersion,
        latestVersion: displayLatest,
        forceUpdate: effectiveForceUpdate,
        title: title,
        message: message,
        androidUrl: Platform.isAndroid ? storeUrl : null,
        iosUrl: Platform.isIOS ? storeUrl : null,
        androidPackageName: androidPackageId,
      );
    } catch (e) {
      debugPrint('AppUpdateService: Error checking update -> ${e.runtimeType}');
      return null;
    }
  }

  /// Checks for an app update and shows the update dialog if an update is available.
  /// Returns `true` if an update is available (and dialog was shown/open), `false` otherwise.
  static Future<bool> checkForUpdate({
    BuildContext? context,
    String? latestVersion,
    String? minAppVersion,
    bool forceUpdate = false,
    String? title,
    String? message,
    String? updateUrl,
    String? androidPackageName,
    String? iosBundleId,
    String? iosAppId,
  }) async {
    final pendingUpdate = await fetchPendingUpdate(
      latestVersion: latestVersion,
      minAppVersion: minAppVersion,
      forceUpdate: forceUpdate,
      title: title,
      message: message,
      updateUrl: updateUrl,
      androidPackageName: androidPackageName,
      iosBundleId: iosBundleId,
      iosAppId: iosAppId,
    );

    if (pendingUpdate == null) {
      return false;
    }

    if (context != null && !context.mounted) {
      return false;
    }

    await showUpdateDialog(pendingUpdate, context: context);
    return true;
  }

  static bool _isUpdateAvailable({
    required String currentVersion,
    required String latestVersion,
  }) {
    try {
      final cleanCurrent = currentVersion.split('+')[0].split('-')[0].trim();
      final cleanLatest = latestVersion.split('+')[0].split('-')[0].trim();

      final currentParts = cleanCurrent.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final latestParts = cleanLatest.split('.').map((e) => int.tryParse(e) ?? 0).toList();

      final maxLen = currentParts.length > latestParts.length ? currentParts.length : latestParts.length;
      for (int i = 0; i < maxLen; i++) {
        final currentPart = i < currentParts.length ? currentParts[i] : 0;
        final latestPart = i < latestParts.length ? latestParts[i] : 0;

        if (latestPart > currentPart) {
          return true;
        } else if (latestPart < currentPart) {
          return false;
        }
      }
      return false;
    } catch (_) {
      return currentVersion != latestVersion;
    }
  }

  static String _stripHtml(String raw) {
    return raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'</li\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&#160;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .trim();
  }

  static Future<void> showUpdateDialog(
    AppUpdateModel response, {
    BuildContext? context,
  }) async {
    if (_dialogOpen) return;

    if (Platform.isAndroid) {
      try {
        final installed = await PackageInfo.fromPlatform();
        if (response.androidPackageName != installed.packageName || installed.packageName.isEmpty) return;
      } on Exception {
        return;
      }
      if (_dialogOpen || (context != null && !context.mounted)) return;
    }
    final targetContext = context ?? rootNavigatorKey.currentContext;
    if (targetContext == null || !targetContext.mounted) return;

    _dialogOpen = true;
    try {
      final String storeUrl = Platform.isIOS ? (response.iosUrl ?? '') : (response.androidUrl ?? '');
      final androidPackageId = response.androidPackageName ?? '';

      await showDialog<void>(
        context: targetContext,
        useRootNavigator: true,
        barrierDismissible: !response.forceUpdate,
        barrierColor: colorBlack.withValues(alpha: 0.45),
        builder: (dialogContext) {
          final l10n = AppLocalizations.of(dialogContext);
          final rawMessage = response.message?.trim();
          final cleanedMessage = rawMessage != null && rawMessage.isNotEmpty ? _stripHtml(rawMessage) : '';
          final displayMessage = cleanedMessage.isNotEmpty ? cleanedMessage : l10n.appUpdateMessage;
          final displayLatest =
              response.latestVersion.isNotEmpty ? 'v${response.latestVersion}' : l10n.latestVersion;

          return PopScope(
            canPop: !response.forceUpdate,
            child: Center(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: MediaQuery.sizeOf(dialogContext).width * 0.86,
                  constraints: BoxConstraints(maxWidth: 380.w),
                  decoration: BoxDecoration(
                    color: colorWhite,
                    borderRadius: BorderRadius.circular(24.r),
                    boxShadow: [
                      BoxShadow(
                        color: colorBlack.withValues(alpha: 0.16),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // ── Warm Threado Header Strip + Floating Icon Badge ──────
                      SizedBox(
                        height: 120.h,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.topCenter,
                          children: [
                            Container(
                              height: 92.h,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: colorE7E3DA.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
                              ),
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: -18.w,
                                    top: -18.h,
                                    child: Container(
                                      width: 82.w,
                                      height: 82.w,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: colorCEAB8D.withValues(alpha: 0.16),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 26.w,
                                    bottom: -24.h,
                                    child: Container(
                                      width: 64.w,
                                      height: 64.w,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: colorCEAB8D.withValues(alpha: 0.14),
                                      ),
                                    ),
                                  ),
                                  if (!response.forceUpdate)
                                    Positioned(
                                      top: 14.h,
                                      right: 14.w,
                                      child: GestureDetector(
                                        onTap: () => Navigator.of(dialogContext).pop(),
                                        child: Container(
                                          width: 28.w,
                                          height: 28.w,
                                          decoration: BoxDecoration(
                                            color: colorWhite.withValues(alpha: 0.85),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: color09064A.withValues(alpha: 0.7)),
                                          ),
                                          child: Icon(Icons.close, size: 17.sp, color: color09064A),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Positioned(
                              top: 40.h,
                              child: Container(
                                width: 78.w,
                                height: 78.w,
                                decoration: BoxDecoration(
                                  color: colorWhite,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: colorE7E3DA, width: 2.5.w),
                                  boxShadow: [
                                    BoxShadow(
                                      color: colorCEAB8D.withValues(alpha: 0.30),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Container(
                                    width: 58.w,
                                    height: 58.w,
                                    decoration: BoxDecoration(
                                      color: colorCEAB8D.withValues(alpha: 0.16),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.system_update_rounded,
                                      size: 32.sp,
                                      color: color09064A,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // ── Content Body ─────────────────────────────────────────
                      Padding(
                        padding: EdgeInsets.fromLTRB(22.w, 8.h, 22.w, 22.h),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextWidget(
                              text: (response.title != null && response.title!.trim().isNotEmpty)
                                  ? response.title!.trim()
                                  : l10n.appUpdateTitle,
                              textAlign: TextAlign.center,
                              textStyle: BaseTextStyle.text700.copyWith(
                                fontSize: 20.sp,
                                color: color09064A,
                              ),
                            ),
                            heightBox(8.h),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: 160.h),
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: TextWidget(
                                  text: displayMessage,
                                  textAlign: TextAlign.center,
                                  textStyle: BaseTextStyle.text400.copyWith(
                                    fontSize: 13.5.sp,
                                    color: color79747E,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            heightBox(18.h),

                            // ── Version Comparison Card ────────────────────────
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                              decoration: BoxDecoration(
                                color: colorE7E3DA.withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(16.r),
                                border: Border.all(
                                  color: colorCEAB8D.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  _buildVersionColumn(
                                    label: l10n.currentVersion,
                                    version: 'v${response.currentVersion}',
                                    isHighlight: false,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                  ),
                                  Container(
                                    width: 28.w,
                                    height: 28.w,
                                    margin: EdgeInsets.symmetric(horizontal: 8.w),
                                    decoration: BoxDecoration(
                                      color: colorWhite,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: colorCEAB8D.withValues(alpha: 0.45)),
                                    ),
                                    child: Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 15.sp,
                                      color: colorCEAB8D,
                                    ),
                                  ),
                                  _buildVersionColumn(
                                    label: l10n.latestVersion,
                                    version: displayLatest,
                                    isHighlight: true,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                  ),
                                ],
                              ),
                            ),
                            heightBox(22.h),

                            // ── Action Buttons ─────────────────────────────────
                            Row(
                              children: [
                                if (!response.forceUpdate) ...[
                                  Expanded(
                                    child: CommonButton(
                                      text: l10n.later,
                                      height: 48.h,
                                      borderRadius: 14,
                                      backgroundColor: colorF3F3F3,
                                      textColor: color79747E,
                                      fontSize: 14.sp,
                                      fontWeight: FontWeight.w600,
                                      onTap: () => Navigator.of(dialogContext).pop(),
                                    ),
                                  ),
                                  widthBox(12.w),
                                ],
                                Expanded(
                                  flex: response.forceUpdate ? 1 : 2,
                                  child: Builder(
                                    builder: (context) {
                                      bool isUpdating = false;
                                      return StatefulBuilder(
                                        builder: (buttonContext, setButtonState) {
                                          return CommonButton(
                                            text: l10n.updateNow,
                                            height: 48.h,
                                            borderRadius: 14,
                                            backgroundColor: color09064A,
                                            textColor: colorWhite,
                                            progressColor: colorWhite,
                                            fontSize: 14.sp,
                                            fontWeight: FontWeight.w700,
                                            showLoading: isUpdating,
                                            onTap: () async {
                                              if (isUpdating) return;
                                              setButtonState(() => isUpdating = true);
                                              try {
                                                await _performUpdate(
                                                  storeUrl: storeUrl,
                                                  androidPackageId: androidPackageId,
                                                  forceUpdate: response.forceUpdate,
                                                  fallbackErrorMessage: l10n.couldNotOpenStore,
                                                  closeDialog: () {
                                                    if (dialogContext.mounted) {
                                                      Navigator.of(dialogContext).pop();
                                                    }
                                                  },
                                                );
                                              } finally {
                                                if (buttonContext.mounted) {
                                                  setButtonState(() => isUpdating = false);
                                                }
                                              }
                                            },
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(duration: 220.ms)
                    .scale(
                      begin: const Offset(0.92, 0.92),
                      end: const Offset(1, 1),
                      duration: 240.ms,
                      curve: Curves.easeOutBack,
                    ),
              ),
            ),
          );
        },
      );
    } finally {
      _dialogOpen = false;
    }
  }

  static Widget _buildVersionColumn({
    required String label,
    required String version,
    required bool isHighlight,
    required CrossAxisAlignment crossAxisAlignment,
  }) {
    return Expanded(
      child: Column(
        crossAxisAlignment: crossAxisAlignment,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextWidget(
            text: label,
            textStyle: BaseTextStyle.text500.copyWith(
              fontSize: 11.5.sp,
              color: color79747E,
            ),
          ),
          heightBox(2.h),
          TextWidget(
            text: version,
            maxLines: 1,
            textOverflow: TextOverflow.ellipsis,
            textStyle: BaseTextStyle.text700.copyWith(
              fontSize: 15.sp,
              color: isHighlight ? color09064A : color010103,
            ),
          ),
        ],
      ),
    );
  }
}
