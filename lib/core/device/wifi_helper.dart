import 'dart:io';

import 'package:network_info_plus/network_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class WifiHelper {
  WifiHelper._();

  static final NetworkInfo _info = NetworkInfo();

  /// The BSSID (access point MAC address) of the WiFi network this device
  /// is currently joined to, or null if it can't be read: not connected to
  /// WiFi, location permission denied, or device location services are
  /// off (Android requires location access to read WiFi identifiers since
  /// API 23 -- this is an OS restriction, not something this app can skip).
  static Future<String?> currentBssid() async {
    if (Platform.isAndroid) {
      final status = await Permission.locationWhenInUse.request();
      if (!status.isGranted) return null;
    }
    try {
      final bssid = await _info.getWifiBSSID();
      if (bssid == null || bssid.isEmpty) return null;
      // Android returns this placeholder when it has the permission but
      // location services are turned off, or on some OEM lockdowns.
      if (bssid == '02:00:00:00:00:00') return null;
      return bssid;
    } catch (_) {
      return null;
    }
  }
}
