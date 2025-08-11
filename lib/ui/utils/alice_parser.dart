import 'dart:convert';

class AliceParser {
  static const String _emptyBody = "Body is empty";
  static const String _unknownContentType = "Unknown";
  static const String _jsonContentTypeSmall = "content-type";
  static const String _jsonContentTypeBig = "Content-Type";
  static const String _stream = "Stream";
  static const String _applicationJson = "application/json";
  static const String _parseFailedText = "Failed to parse ";
  static final JsonEncoder encoder = new JsonEncoder.withIndent('  ');

  static String? _parseJson(dynamic json) {
    try {
      return encoder.convert(json);
    } catch (exception) {
      return json;
    }
  }

  static dynamic _decodeJson(dynamic body) {
    try {
      return json.decode(body);
    } catch (exception) {
      return body;
    }
  }

  /// Format headers to handle various _ContentType in header json
  static String? formatHeaders(Map<String, dynamic> headers) {
    try {
      final String headersString = encoder.convert(headers);
      return headersString;
    } catch (e) {
      print('$e');
    }

    try {
      final String headersString = headers.toString();
      final String fixedJson = _fixJson(headersString);
      final dynamic decodedJson = _decodeJson(fixedJson);
      return _parseJson(decodedJson);
    } catch (e) {
      print('$e');
      return headers.toString();
    }
  }

  static String _fixJson(String jsonString) {
    // Regex to find keys and values, including numbers, strings, and nested objects/arrays.
    // The pattern matches:
    // 1. A key separator: '{' or ','
    // 2. The key itself: one or more word characters and '-' character
    // 3. The colon and whitespace
    // 4. The value:
    //    - A number
    //    - A nested array
    //    - A nested object
    //    - A string value
    final pattern =
        RegExp(r'([{,]\s*)([\w-]+)(\s*:\s*)(\d+|\[.*?\]|{.*?}|[^,{}\[\]]+)');

    return jsonString.replaceAllMapped(pattern, (match) {
      final separator = match.group(1)!;
      final key = match.group(2)!;
      var value = match.group(4)!.trim();

      // Check the value type and format accordingly.
      if (RegExp(r'^\d+(\.\d+)?$').hasMatch(value)) {
        // It's an integer, don't add quotes.
        return '$separator"$key": $value';
      } else if (value.startsWith('{')) {
        // It's a nested object, recursively fix it.
        value = _fixJson(value);
        return '$separator"$key": $value';
      } else if (value.startsWith('[')) {
        // It's a nested array, process its contents.
        // We remove the brackets, fix the content, and then add brackets back.
        final arrayContent = value.substring(1, value.length - 1);
        final fixedArrayContent = _fixJson(arrayContent);
        value = '[$fixedArrayContent]';
        return '$separator"$key": $value';
      } else {
        // It's a string, add quotes.
        return '$separator"$key": "$value"';
      }
    });
  }

  static String? formatBody(dynamic body, String? contentType) {
    try {
      if (body == null) {
        return _emptyBody;
      }

      String? bodyContent = _emptyBody;

      if (contentType == null ||
          !contentType.toLowerCase().contains(_applicationJson)) {
        var bodyTemp = body.toString();

        if (bodyTemp.length > 0) {
          bodyContent = bodyTemp;
        }
      } else {
        if (body is String && body.contains("\n")) {
          bodyContent = body;
        } else {
          if (body is String) {
            if (body.length != 0) {
              //body is minified json, so decode it to a map and let the encoder pretty print this map
              bodyContent = _parseJson(_decodeJson(body));
            }
          } else if (body is Stream) {
            bodyContent = _stream;
          } else {
            bodyContent = _parseJson(body);
          }
        }
      }

      return bodyContent;
    } catch (exception) {
      return _parseFailedText + body.toString();
    }
  }

  static String? getContentType(Map<String, dynamic>? headers) {
    if (headers != null) {
      if (headers.containsKey(_jsonContentTypeSmall)) {
        return headers[_jsonContentTypeSmall];
      }
      if (headers.containsKey(_jsonContentTypeBig)) {
        return headers[_jsonContentTypeBig];
      }
    }
    return _unknownContentType;
  }
}
