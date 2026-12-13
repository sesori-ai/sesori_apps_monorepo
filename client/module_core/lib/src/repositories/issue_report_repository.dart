import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/installed_app_build_api.dart";
import "../api/issue_report_api.dart";
import "../capabilities/issue_report/issue_report_submit_request.dart";

@lazySingleton
class IssueReportRepository({
  required final IssueReportApi _api,
  required final InstalledAppBuildApi _installedAppBuildApi,
  required final OAuthDeviceDescriptorProvider _deviceDescriptorProvider,
}) {
  DevicePlatform get devicePlatform => _installedAppBuildApi.devicePlatform;

  /// This app's version and its device's operating system, the versions a
  /// report from Settings attaches.
  Future<IssueReportVersionsAttachment> readAppVersions() async {
    final appVersion = await _installedAppBuildApi.readVersion();
    // The descriptor never throws; a device it cannot read has no OS version.
    final descriptor = await _deviceDescriptorProvider.describe();
    return IssueReportVersionsAttachment(
      appVersion: appVersion,
      os: descriptor.device.osVersion ?? devicePlatform.name,
      bridgeVersion: null,
      harness: null,
      harnessVersion: null,
    );
  }

  Future<IssueReportSubmitResponse> submit({required IssueReportSubmitRequest request}) =>
      _api.submit(request: request);
}
