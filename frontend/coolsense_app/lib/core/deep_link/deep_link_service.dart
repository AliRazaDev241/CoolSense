import 'dart:async';

import 'package:app_links/app_links.dart';

class DeepLinkService {
  final AppLinks _appLinks = AppLinks();

  StreamSubscription<Uri>? _subscription;

  Future<void> init({
    required Function(String token) onResetPassword,
  }) async {

    // When app is completely closed and opened from link
    final initialUri = await _appLinks.getInitialLink();

    if (initialUri != null) {
      _handleUri(
        initialUri,
        onResetPassword,
      );
    }


    // When app is already running/background
    _subscription = _appLinks.uriLinkStream.listen(
      (uri) {
        _handleUri(
          uri,
          onResetPassword,
        );
      },
    );
  }


  // void _handleUri(
  //   Uri uri,
  //   Function(String token) onResetPassword,
  // ) {

  //   print("Received deep link: $uri");


  //   if (uri.scheme == "smarac" &&
  //       uri.host == "reset-password") {

  //     final token = uri.queryParameters["token"];


  //     if (token != null && token.isNotEmpty) {

  //       onResetPassword(token);

  //     }
  //   }
  // }
// void _handleUri(
//   Uri uri,
//   Function(String token) onResetPassword,
// ) {

//   print("Received deep link: $uri");

//   if (uri.path == "/reset-password") {

//     final token = uri.queryParameters["token"];

//     if (token != null && token.isNotEmpty) {

//       onResetPassword(token);

//     }
//   }
// }


void _handleUri(
  Uri uri,
  Function(String token) onResetPassword,
) {
  print("Received deep link: $uri");

  if (uri.scheme == "coolsense" && uri.host == "reset-password") {
    final token = uri.queryParameters["token"];
    if (token != null && token.isNotEmpty) {
      onResetPassword(token);
    }
  }
}

  void dispose() {
    _subscription?.cancel();
  }
}