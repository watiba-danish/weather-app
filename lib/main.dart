
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'services/weather_service.dart';

void main() {
  runApp(const WeatherWalyApp());
}

const Color black = Color(0xFF101010);
const Color cardColor = Color(0xFF242424);
const Color yellow = Color(0xFFFFD400);
const Color muted = Color(0xFFAAAAAA);

class WeatherWalyApp extends StatelessWidget {
  const WeatherWalyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WeatherWaly',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: black,
        colorScheme: const ColorScheme.dark(
          primary: yellow,
          surface: cardColor,
        ),
      ),
      home: const WeatherHomePage(),
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final WeatherService weatherService = WeatherService();
  final TextEditingController searchController = TextEditingController();

  bool isLoading = false;
  String cityName = 'Islamabad, Pakistan';
  String? errorMessage;
  Map<String, dynamic>? weather;

  double latitude = 33.6844;
  double longitude = 73.0479;

  @override
  void initState() {
    super.initState();

    // Start with Islamabad while attempting to detect the user's location.
    _loadWeather(latitude, longitude, cityName);
    _loadMyLocation(silent: true);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWeather(
      double lat,
      double lon,
      String locationName,
      ) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await weatherService.getCurrentWeather(
        latitude: lat,
        longitude: lon,
      );

      if (!mounted) return;

      setState(() {
        latitude = lat;
        longitude = lon;
        cityName = locationName;
        weather = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  Future<void> _searchCity() async {
    final city = searchController.text.trim();

    if (city.isEmpty) {
      _showMessage('Please enter a city name.');
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final location = await weatherService.searchCity(city);

      await _loadWeather(
        location['latitude'] as double,
        location['longitude'] as double,
        location['name'] as String,
      );

      if (mounted) {
        searchController.clear();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });

      _showMessage('Could not find that city. Please try again.');
    }
  }

  Future<void> _loadMyLocation({bool silent = false}) async {
    try {
      final serviceEnabled =
      await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        if (!silent) {
          _showMessage('Please enable location services.');
        }
        return;
      }

      LocationPermission permission =
      await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!silent) {
          _showMessage('Location permission was not granted.');
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );

      if (!mounted) return;

      await _loadWeather(
        position.latitude,
        position.longitude,
        'My Current Location',
      );
    } catch (e) {
      if (!silent && mounted) {
        _showMessage('Unable to detect your location: $e');
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: cardColor,
      ),
    );
  }

  String _temperature(String key) {
    final value = weather?[key]?['degrees'];
    if (value == null) return '--°';
    return '${(value as num).round()}°';
  }

  String get _condition {
    return weather?['weatherCondition']?['description']?['text']
        ?.toString() ??
        'Weather unavailable';
  }

  String get _conditionType {
    return weather?['weatherCondition']?['type']
        ?.toString()
        .toUpperCase() ??
        '';
  }

  IconData get _weatherIcon {
    switch (_conditionType) {
      case 'CLEAR':
        return Icons.wb_sunny_rounded;
      case 'MOSTLY_CLEAR':
      case 'PARTLY_CLOUDY':
        return Icons.wb_cloudy_rounded;
      case 'CLOUDY':
      case 'MOSTLY_CLOUDY':
        return Icons.cloud_rounded;
      case 'RAIN':
      case 'LIGHT_RAIN':
        return Icons.grain_rounded;
      case 'SNOW':
        return Icons.ac_unit_rounded;
      case 'THUNDERSTORM':
        return Icons.thunderstorm_rounded;
      case 'FOG':
        return Icons.foggy;
      default:
        return Icons.cloud_rounded;
    }
  }

  String _detailValue(String key, String suffix) {
    final value = weather?[key];
    if (value == null) return '--';

    if (value is num) {
      return '${value.round()}$suffix';
    }

    if (value is Map && value['value'] != null) {
      return '${(value['value'] as num).round()}$suffix';
    }

    return '--';
  }

  @override
  Widget build(BuildContext context) {
    final description = weather == null
        ? 'Loading weather...'
        : _condition;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // HEADER
                  Row(
                    children: [
                      const Icon(
                        Icons.cloud,
                        color: yellow,
                        size: 35,
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'WeatherWaly',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'LIVE WEATHER',
                        style: TextStyle(
                          color: yellow,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // CITY SEARCH
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: searchController,
                          style: const TextStyle(color: Colors.white),
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _searchCity(),
                          decoration: InputDecoration(
                            hintText: 'Search city e.g. Lahore...',
                            hintStyle: const TextStyle(color: muted),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: yellow,
                            ),
                            filled: true,
                            fillColor: cardColor,
                            contentPadding:
                            const EdgeInsets.all(18),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        onPressed: isLoading ? null : _searchCity,
                        icon: const Icon(
                          Icons.arrow_forward_rounded,
                          color: black,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: yellow,
                          padding: const EdgeInsets.all(17),
                        ),
                        tooltip: 'Search city',
                      ),
                      const SizedBox(width: 5),
                      IconButton(
                        onPressed:
                        isLoading ? null : () => _loadMyLocation(),
                        icon: const Icon(
                          Icons.my_location,
                          color: yellow,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: cardColor,
                          padding: const EdgeInsets.all(17),
                        ),
                        tooltip: 'Use my location',
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  // MAIN WEATHER CARD
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: yellow.withOpacity(0.25),
                      ),
                    ),
                    child: isLoading && weather == null
                        ? const Center(
                      child: CircularProgressIndicator(
                        color: yellow,
                      ),
                    )
                        : Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: yellow,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                cityName.toUpperCase(),
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isSmall =
                                constraints.maxWidth < 450;

                            final weatherInfo = Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _temperature('temperature'),
                                  style: const TextStyle(
                                    color: yellow,
                                    fontSize: 90,
                                    fontWeight: FontWeight.w300,
                                    height: 1,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  description,
                                  style: const TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Feels like ${_temperature('feelsLikeTemperature')}',
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            );

                            final icon = Icon(
                              _weatherIcon,
                              color: yellow,
                              size: 115,
                            );

                            return isSmall
                                ? Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [icon, weatherInfo],
                            )
                                : Row(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceBetween,
                              children: [weatherInfo, icon],
                            );
                          },
                        ),
                        if (isLoading)
                          const Padding(
                            padding: EdgeInsets.only(top: 15),
                            child: LinearProgressIndicator(
                              color: yellow,
                              backgroundColor: black,
                            ),
                          ),
                      ],
                    ),
                  ),

                  if (errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMessage!,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ],

                  const SizedBox(height: 30),

                  const Text(
                    'Weather Details',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 15),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns =
                      constraints.maxWidth < 500 ? 2 : 4;

                      return GridView.count(
                        crossAxisCount: columns,
                        shrinkWrap: true,
                        physics:
                        const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.4,
                        children: [
                          DetailCard(
                            icon: Icons.water_drop,
                            title: 'Humidity',
                            value: _detailValue(
                              'relativeHumidity',
                              '%',
                            ),
                          ),
                          DetailCard(
                            icon: Icons.air,
                            title: 'Wind Speed',
                            value: weather?['wind']?['speed']?['value']
                                ?.toString() ??
                                '--',
                          ),
                          DetailCard(
                            icon: Icons.visibility,
                            title: 'Visibility',
                            value: _detailValue(
                              'visibility',
                              ' m',
                            ),
                          ),
                          DetailCard(
                            icon: Icons.compress,
                            title: 'Pressure',
                            value: weather?['airPressure']?[
                            'meanSeaLevelHpa']
                                ?.toString() ??
                                '--',
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 35),

                  const Center(
                    child: Text(
                      'WeatherWaly • Powered by Google Weather API',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DetailCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const DetailCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: yellow, size: 25),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
