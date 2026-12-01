import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:http/http.dart' as http;

import '../components/info_tile.dart';
import '../components/weather_icon.dart';
import '../constants.dart';
import '../services/networking.dart';
import '../services/weather_model.dart';

String friendlyError(Object error) {
  if (error is ApiException) {
    switch (error.statusCode) {
      case 404:
        return 'City not found. Please check the name and try again.';
      case 401:
        return 'Invalid API key.';
      default:
        return 'Server error (${error.statusCode}). Please try again.';
    }
  }
  if (error is http.ClientException) {
    return 'No internet connection.';
  }
  return error.toString().replaceFirst('Exception: ', '');
}

class LocationScreen extends StatefulWidget {
  const LocationScreen({
    super.key,
    required this.weatherModel,
    this.initialWeather,
    this.error,
  });

  final WeatherModel weatherModel;
  final WeatherData? initialWeather;
  final String? error;

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  final TextEditingController cityController = TextEditingController();

  WeatherData? weather;
  String? errorMessage;
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    weather = widget.initialWeather;
    errorMessage = weather == null
        ? (widget.error ?? 'Could not load weather data.')
        : null;
  }

  @override
  void dispose() {
    cityController.dispose();
    super.dispose();
  }

  Future<void> loadWeather(Future<WeatherData> Function() request) async {
    setState(() => isLoading = true);
    try {
      final data = await request();
      if (!mounted) return;
      setState(() {
        weather = data;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => errorMessage = friendlyError(e));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void searchCity() {
    final city = cityController.text.trim();
    if (city.isEmpty) return;
    FocusScope.of(context).unfocus();
    loadWeather(() => widget.weatherModel.getCityWeather(city));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        constraints: const BoxConstraints.expand(),
        decoration: const BoxDecoration(gradient: kBackgroundGradient),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 20),
                  _buildSearchRow(),
                  const SizedBox(height: 20),
                  if (isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 80),
                      child: SpinKitDoubleBounce(color: kPrimary, size: 60),
                    )
                  else ...[
                    if (errorMessage != null) _buildError(),
                    if (weather != null) ...[
                      _buildPlace(weather!),
                      const SizedBox(height: 16),
                      _buildWeatherPanel(weather!),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        const SizedBox(width: 48),
        const Expanded(
          child: Text(
            'Weather App',
            textAlign: TextAlign.center,
            style: kTitleStyle,
          ),
        ),
        IconButton(
          tooltip: 'My location',
          onPressed: isLoading
              ? null
              : () => loadWeather(widget.weatherModel.getLocationWeather),
          icon: const Icon(Icons.my_location, color: kPrimary),
        ),
      ],
    );
  }

  Widget _buildSearchRow() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: cityController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => searchCity(),
            style: const TextStyle(color: kTextDark),
            decoration: InputDecoration(
              hintText: 'Enter city name (e.g., London)',
              hintStyle: const TextStyle(color: kTextMuted, fontSize: 14),
              prefixIcon: const Icon(Icons.search, color: kTextMuted),
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFCFD8DC)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: kPrimary, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          height: 50,
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : searchCity,
            icon: const Icon(Icons.search, size: 18),
            label: const Text('Search'),
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        errorMessage!,
        key: const ValueKey('error'),
        textAlign: TextAlign.center,
        style: kErrorStyle,
      ),
    );
  }

  Widget _buildPlace(WeatherData data) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_on, color: kPrimary),
            const SizedBox(width: 4),
            Flexible(child: Text(data.place, style: kPlaceStyle)),
          ],
        ),
        const SizedBox(height: 4),
        Text('${data.localTimeText} local time', style: kMutedStyle),
      ],
    );
  }

  Widget _buildWeatherPanel(WeatherData data) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kWeatherPanel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const SizedBox(height: 8),
          WeatherIcon(conditionId: data.conditionId),
          const SizedBox(height: 8),
          Text(data.description, style: kDescriptionStyle),
          const SizedBox(height: 8),
          Text('${data.temperature.round()}°C', style: kTempStyle),
          Text('Feels like ${data.feelsLike.round()}°C', style: kMutedStyle),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: InfoTile(
                  icon: Icons.water_drop,
                  label: 'Humidity',
                  value: '${data.humidity}%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InfoTile(
                  icon: Icons.air,
                  label: 'Wind Speed',
                  value: '${data.windSpeed.toStringAsFixed(2)} m/s',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: InfoTile(
                  icon: Icons.thermostat,
                  label: 'Min Temp',
                  value: '${data.tempMin.round()}°C',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InfoTile(
                  icon: Icons.thermostat,
                  label: 'Max Temp',
                  value: '${data.tempMax.round()}°C',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
