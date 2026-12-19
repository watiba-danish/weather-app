import 'dart:convert';
import 'package:http/http.dart' as http;

const String googleWeatherApiKey =
    String.fromEnvironment('GOOGLE_WEATHER_API_KEY');

class WeatherService {
  // Convert a city name into latitude and longitude.
  Future<Map<String, dynamic>> searchCity(String city) async {
    if (googleWeatherApiKey.isEmpty) {
      throw Exception('Google API key is missing.');
    }

    final encodedCity = Uri.encodeComponent(city.trim());

    final url = Uri.parse(
      'https://geocode.googleapis.com/v4/geocode/address/$encodedCity',
    );

    final response = await http.get(
      url,
      headers: {
        'X-Goog-Api-Key': googleWeatherApiKey,
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
        'City search failed: ${response.statusCode} ${response.body}',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final results = data['results'] as List<dynamic>?;

    if (results == null || results.isEmpty) {
      throw Exception('City not found. Try another city name.');
    }

    final firstResult = results.first as Map<String, dynamic>;
    final location = firstResult['location'] as Map<String, dynamic>;

    return {
      'latitude': (location['latitude'] as num).toDouble(),
      'longitude': (location['longitude'] as num).toDouble(),
      'name': firstResult['formattedAddress'] ?? city,
    };
  }

  // Get current weather for any coordinates.
  Future<Map<String, dynamic>> getCurrentWeather({
    required double latitude,
    required double longitude,
  }) async {
    if (googleWeatherApiKey.isEmpty) {
      throw Exception('Google API key is missing.');
    }

    final url = Uri.https(
      'weather.googleapis.com',
      '/v1/currentConditions:lookup',
      {
        'key': googleWeatherApiKey,
        'location.latitude': latitude.toString(),
        'location.longitude': longitude.toString(),
      },
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      return jsonDecode(response.body) as Map<String, dynamic>;
    }

    throw Exception(
      'Weather request failed: ${response.statusCode} ${response.body}',
    );
  }

  // Get the next 24 hours of weather.
  Future<List<dynamic>> getHourlyForecast({
    required double latitude,
    required double longitude,
  }) async {
    final url = Uri.https(
      'weather.googleapis.com',
      '/v1/forecast/hours:lookup',
      {
        'key': googleWeatherApiKey,
        'location.latitude': latitude.toString(),
        'location.longitude': longitude.toString(),
        'hours': '24',
        'pageSize': '24',
      },
    );

    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception('Hourly forecast failed: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['forecastHours'] as List<dynamic>? ?? [];
  }

  // Get the next seven days of weather.
  Future<List<dynamic>> getDailyForecast({
    required double latitude,
    required double longitude,
  }) async {
    final url = Uri.https(
      'weather.googleapis.com',
      '/v1/forecast/days:lookup',
      {
        'key': googleWeatherApiKey,
        'location.latitude': latitude.toString(),
        'location.longitude': longitude.toString(),
        'days': '7',
        'pageSize': '7',
      },
    );

    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception('Daily forecast failed: ${response.body}');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return data['forecastDays'] as List<dynamic>? ?? [];
  }
}
