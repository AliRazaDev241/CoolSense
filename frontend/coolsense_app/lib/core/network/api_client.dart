
import 'package:dio/dio.dart';

import '../constants/constants.dart';
import '../../features/auth/data/jwt_storage.dart'
    show JwtStorage;

/// Uniform error shape for the whole app.
class ApiException implements Exception {
  ApiException({
    required this.statusCode,
    required this.message,
  });

  final int? statusCode;
  final String message;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isValidationError => statusCode == 422;

  @override
  String toString() => message;
}


/// Main API client.
/// Handles:
/// - Base URL
/// - JWT attachment
/// - Unauthorized handling
/// - API error conversion
class ApiClient {

  ApiClient({JwtStorage? jwtStorage})
      : _jwtStorage = jwtStorage ?? JwtStorage(),
        _dio = Dio(
          BaseOptions(
            baseUrl: ApiConstants.baseUrl,
            connectTimeout: ApiConstants.connectTimeout,
            receiveTimeout: ApiConstants.receiveTimeout,
            headers: {
              'Content-Type': 'application/json',
              'ngrok-skip-browser-warning': 'true',
            },
          ),
        ) {

    _dio.interceptors.add(
      InterceptorsWrapper(

        onRequest: (options, handler) async {

          try {

            final token = await _jwtStorage.getToken();

            if (token != null) {

              options.headers[
                  ApiConstants.authTokenHeader
              ] = token.bearerHeader;

            }

          } catch (_) {
            // Ignore token storage errors
          }

          // TEMP DEBUG - remove once the timeout issue is resolved
          print('DIO REQUEST: ${options.method} ${options.baseUrl}${options.path}');
          print('DIO REQUEST HEADERS: ${options.headers}');

          handler.next(options);
        },


        onError: (error, handler) {

          final path = error.requestOptions.path;

          // TEMP DEBUG - remove once the timeout issue is resolved
          print('DIO ERROR TYPE: ${error.type}');
          print('DIO ERROR MESSAGE: ${error.message}');
          print('DIO ERROR: $error');
          print('DIO ERROR RESPONSE: ${error.response}');


          // Only logout when token expires.
          // Do NOT logout when login credentials are wrong.
          if (error.response?.statusCode == 401 &&
              path != "/auth/login" &&
              path != "/auth/register") {

            onUnauthorized?.call();

          }


          handler.next(error);
        },

      ),
    );

  }


  final Dio _dio;
  final JwtStorage _jwtStorage;


  /// Set this from auth provider.
  void Function()? onUnauthorized;



  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {

    return _request(
      () => _dio.get(
        path,
        queryParameters: queryParameters,
      ),
    );

  }



  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
  }) {

    return _request(
      () => _dio.post(
        path,
        data: data,
      ),
    );

  }



  Future<Map<String, dynamic>> patch(
    String path, {
    Object? data,
  }) {

    return _request(
      () => _dio.patch(
        path,
        data: data,
      ),
    );

  }



  Future<Map<String, dynamic>> delete(
    String path, {
    Object? data,
  }) {

    return _request(
      () => _dio.delete(
        path,
        data: data,
      ),
    );

  }




  Future<Map<String, dynamic>> _request(
    Future<Response> Function() call,
  ) async {

    try {

      final response = await call();

      final data = response.data;


      if (data is Map<String, dynamic>) {

        return data;

      }


      return {
        'data': data
      };


    } on DioException catch(e) {

      // TEMP DEBUG - remove once the timeout issue is resolved
      print('CAUGHT DIO ERROR TYPE: ${e.type}');
      print('CAUGHT DIO ERROR MESSAGE: ${e.message}');
      print('CAUGHT DIO ERROR: $e');

      throw ApiException(
        statusCode: e.response?.statusCode,
        message: _extractMessage(e),
      );

    }

  }





  String _extractMessage(DioException e) {


    final statusCode = e.response?.statusCode;

    final data = e.response?.data;


    // Network problems

    if (e.type == DioExceptionType.connectionError) {

      return "Please check your internet connection.";

    }


    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {

      return "The server is taking too long to respond.";

    }




    String detail = "";


    if (data is Map &&
        data['detail'] != null) {

      detail = data['detail']
          .toString()
          .toLowerCase();

    }





    // AUTH

    if (detail.contains("invalid email") ||
        detail.contains("invalid password")) {

      return "Invalid email or password.";

    }



    if (detail.contains("email already registered")) {

      return "An account with this email already exists.";

    }



    if (detail.contains("username already taken")) {

      return "This username is already taken.";

    }




    // BUILDING

    if (detail.contains("invite code")) {

      return "This invite code is invalid or has expired.";

    }



    // if (detail.contains("not a member")) {

    //   return "You are not a member of this building.";

    // }





    // AC

    if (detail.contains("ac not found")) {

      return "The AC could not be found.";

    }



    if (detail.contains(
        "ac with this name already exists")) {

      return "An AC with this name already exists.";

    }





    // FLOOR

    if (detail.contains("floor not found")) {

      return "The floor could not be found.";

    }





    // SCHEDULE

    if (detail.contains("same building")) {

      return "All selected ACs must belong to the same building.";

    }



    if (detail.contains("schedule not found")) {

      return "The schedule could not be found.";

    }






    // HTTP STATUS FALLBACK

    switch(statusCode) {


      case 400:

        return "The request could not be completed.";


      case 401:

        return "Your session has expired. Please log in again.";


      case 403:

        return "You don't have permission to perform this action.";


      case 404:

        return "The requested item could not be found.";

case 422:


  if (data is Map && data['detail'] != null) {

    final detail = data['detail'];

    if (detail is List && detail.isNotEmpty) {

      // List<String> messages = [];
      final Set<String> messages = {};

      for (final error in detail) {

        final field = error['loc']?.last?.toString();
        String msg = error['msg']?.toString() ?? "";


        // Remove backend technical text
        msg = msg.replaceFirst(
          "Value error, ",
          "",
        );


        // Email validation
        if (field == "email") {

          messages.add(
            "Please enter a valid email address.",
          );

        }


        // Password validation
        else if (field == "password") {

          if (msg.toLowerCase()
              .contains("password must contain")) {

            messages.add(
              "Password must contain at least one special character.",
            );

          } 
          else {

            messages.add(
              "Please enter a valid password.",
            );

          }

        }


        // Confirm password
        else if (field == "confirm_password") {

          messages.add(
            "Passwords do not match.",
          );

        }


        // Username
   // Username
else if (field == "username") {

  messages.add(
    "Please enter a valid username.",
  );

}


// Building validation
else if (field == "name") {

  messages.add(
    "Building name is required.",
  );

}

else if (field == "address") {

  messages.add(
    "Address is required.",
  );

}

else if (field == "city") {

  messages.add(
    "City is required.",
  );

}

else if (field == "country") {

  messages.add(
    "Country is required.",
  );

}

else if (field == "type") {

  messages.add(
    "Building type is required.",
  );

}


// Anything else
else {

  messages.add(msg);

}

      }


      return messages.join("\n");

    }

  }


  return "Please check your information and try again.";
      case 500:
      case 502:
      case 503:

        return "Server is unavailable. Please try again later.";


      default:

        return "Something went wrong. Please try again.";

    }

  }

}