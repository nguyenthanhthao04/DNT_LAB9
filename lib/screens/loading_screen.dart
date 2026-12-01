import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import '../constants.dart';
import '../services/weather_model.dart';
import 'location_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key, this.weatherModel});

  final WeatherModel? weatherModel;

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  late final WeatherModel weather = widget.weatherModel ?? WeatherModel();

  @override
  void initState() {
    super.initState();
    getLocationData();
  }

  Future<void> getLocationData() async {
    WeatherData? data;
    String? error;
    try {
      data = await weather.getLocationWeather();
    } catch (e) {
      error = friendlyError(e);
    }
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => LocationScreen(
          weatherModel: weather,
          initialWeather: data,
          error: error,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: kBackgroundGradient),
        child: const Center(
          child: SpinKitDoubleBounce(color: kPrimary, size: 100),
        ),
      ),
    );
  }
}
