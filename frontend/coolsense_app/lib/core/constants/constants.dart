// /// App-wide constants. Domain enums live in core/models/enums.dart —
// /// this file is only for config values and raw numeric/string constants.
// library;

// class ApiConstants {
//   ApiConstants._();
//   static const String baseUrl = 'http://127.0.0.1:8000';
//   static const Duration connectTimeout = Duration(seconds: 10);
//   static const Duration receiveTimeout = Duration(seconds: 10);

//   static const String authTokenHeader = 'Authorization';
//   static const String bearerPrefix = 'Bearer ';
// }

// class AcConstants {
//   AcConstants._();

//   // From api.md PATCH /ACsettings/bulk constraints.
//   static const double minTemperature = 16.0;
//   static const double maxTemperature = 32.0;
//   static const double temperatureStep = 1.0;
// }

// class AppSpacing {
//   AppSpacing._();

//   static const double xs = 4.0;
//   static const double sm = 8.0;
//   static const double md = 16.0;
//   static const double lg = 24.0;
//   static const double xl = 32.0;

//   static const double cardRadius = 12.0;
//   static const double buttonRadius = 12.0;
//   static const double inputHeight = 48.0;
//   static const double buttonHeight = 48.0;

//   static const double topBarHeight = 56.0;
// }


/// App-wide constants. Domain enums live in core/models/enums.dart —
/// this file is only for config values and raw numeric/string constants.
library;

class ApiConstants {
  ApiConstants._();

  // static const String baseUrl = 'http://10.45.191.96:8000';
  static const String baseUrl = 'http://127.0.0.1:8000';
  // static const String baseUrl = 'https://your-deployed-api.example.com';

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 10);

  static const String authTokenHeader = 'Authorization';
  static const String bearerPrefix = 'Bearer ';
}

class AcConstants {
  AcConstants._();

  // From api.md PATCH /ACsettings/bulk constraints.
  static const double minTemperature = 16.0;
  static const double maxTemperature = 32.0;
  static const double temperatureStep = 1.0;
}

class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;

  static const double cardRadius = 12.0;
  static const double buttonRadius = 12.0;
  static const double inputHeight = 48.0;
  static const double buttonHeight = 48.0;

  static const double topBarHeight = 56.0;
}