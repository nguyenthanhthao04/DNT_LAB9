import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:clima/components/weather_icon.dart';
import 'package:clima/screens/location_screen.dart';
import 'package:clima/services/networking.dart';
import 'package:clima/services/weather_model.dart';

/// JSON mẫu giống định dạng OpenWeatherMap trả về.
Map<String, dynamic> sample({
  String city = 'Hanoi',
  String country = 'VN',
  double temp = 22.4,
  int id = 804,
  String desc = 'overcast clouds',
}) => {
  'name': city,
  'sys': {'country': country},
  // 16:24 UTC + 7 giờ = 11:24 PM giờ Hà Nội
  'dt': DateTime.utc(2026, 12, 1, 16, 24).millisecondsSinceEpoch ~/ 1000,
  'timezone': 7 * 3600,
  'main': {
    'temp': temp,
    'feels_like': temp - 0.4,
    'temp_min': temp - 0.4,
    'temp_max': temp + 0.3,
    'humidity': 84,
  },
  'wind': {'speed': 1.24},
  'weather': [
    {'id': id, 'description': desc},
  ],
};

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// API giả của OpenWeatherMap: Geocoding trả toạ độ + tên chuẩn theo tên
/// thành phố, API thời tiết trả JSON theo toạ độ. [log] ghi lại các URL đã gọi.
MockClient fakeOwm(Map<String, Map<String, dynamic>> cities, {List<Uri>? log}) {
  return MockClient((request) async {
    log?.add(request.url);
    final q = request.url.queryParameters;
    switch (request.url.path) {
      case '/geo/1.0/direct':
        final c = cities[q['q']!.toLowerCase()];
        return jsonResponse([
          if (c != null)
            {
              'name': c['geoName'],
              'country': c['country'],
              'lat': c['lat'],
              'lon': c['lon'],
            },
        ]);
      case '/data/2.5/weather':
        final c = cities.values.firstWhere(
          (c) => c['lat'].toString() == q['lat'],
        );
        return jsonResponse(c['weather'] as Object);
    }
    return jsonResponse({'message': 'not found'}, 404);
  });
}

/// Đà Nẵng: API thời tiết gọi là "Turan", Geocoding trả tên chuẩn "Đà Nẵng".
final Map<String, dynamic> daNang = {
  'geoName': 'Đà Nẵng',
  'country': 'VN',
  'lat': 16.068,
  'lon': 108.212,
  'weather': sample(city: 'Turan', temp: 26, id: 802, desc: 'scattered clouds'),
};

final Map<String, dynamic> london = {
  'geoName': 'London',
  'country': 'GB',
  'lat': 51.507,
  'lon': -0.128,
  'weather': sample(
    city: 'London',
    country: 'GB',
    temp: 15,
    id: 801,
    desc: 'few clouds',
  ),
};

/// Kích thước màn hình điện thoại để test giống thực tế.
void usePhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
}

void main() {
  // Test không đọc file .env thật: dùng key giả.
  setUpAll(() => dotenv.loadFromString(envString: 'apiKey=test-key'));

  group('WeatherModel / WeatherData', () {
    test(
      'Tìm "danang": Geocoding -> toạ độ -> thời tiết, hiện tên chuẩn',
      () async {
        final calls = <Uri>[];
        final model = WeatherModel(
          client: fakeOwm({'danang': daNang}, log: calls),
        );

        final data = await model.getCityWeather('danang');

        // Gọi Geocoding trước, rồi API thời tiết theo toạ độ.
        expect(calls.map((u) => u.path), [
          '/geo/1.0/direct',
          '/data/2.5/weather',
        ]);
        expect(calls[0].queryParameters['q'], 'danang');
        expect(calls[0].queryParameters['appid'], apiKey);
        expect(calls[1].queryParameters['lat'], '16.068');
        expect(calls[1].queryParameters['lon'], '108.212');
        expect(calls[1].queryParameters['units'], 'metric');

        // Tên lấy từ Geocoding ("Đà Nẵng"), không phải "Turan".
        expect(data.place, 'Đà Nẵng, VN');
        expect(data.localTimeText, '11:24 PM');
        expect(data.humidity, 84);
        expect(data.windSpeed, 1.24);
        expect(data.temperature.round(), 26);
      },
    );

    test(
      'Tên không có thật: ném ApiException 404, câu báo lỗi dễ hiểu',
      () async {
        final model = WeatherModel(client: fakeOwm({'danang': daNang}));
        await expectLater(
          model.getCityWeather('xyzabc'),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 404)),
        );
        expect(
          friendlyError(ApiException(404, '')),
          contains('City not found'),
        );
      },
    );
  });

  testWidgets('Biểu tượng thay đổi theo mã thời tiết', (tester) async {
    Future<void> show(int id) =>
        tester.pumpWidget(MaterialApp(home: WeatherIcon(conditionId: id)));

    await show(800);
    expect(find.byIcon(Icons.wb_sunny), findsOneWidget);
    expect(find.byIcon(Icons.cloud), findsNothing);

    await show(801); // ít mây: mặt trời + mây
    expect(find.byIcon(Icons.wb_sunny), findsOneWidget);
    expect(find.byIcon(Icons.cloud), findsOneWidget);

    await show(804);
    expect(find.byIcon(Icons.cloud), findsOneWidget);
    expect(find.byIcon(Icons.wb_sunny), findsNothing);

    await show(500); // mưa: mây + 3 giọt nước
    expect(find.byIcon(Icons.cloud), findsOneWidget);
    expect(find.byIcon(Icons.water_drop), findsNWidgets(3));
  });

  testWidgets('Hiển thị đủ thông tin, tìm thành phố cập nhật giao diện', (
    tester,
  ) async {
    usePhoneSize(tester);
    final model = WeatherModel(client: fakeOwm({'london': london}));

    await tester.pumpWidget(
      MaterialApp(
        home: LocationScreen(
          weatherModel: model,
          initialWeather: WeatherData.fromJson(sample()),
        ),
      ),
    );

    expect(find.text('Weather App'), findsOneWidget);
    expect(find.text('Hanoi, VN'), findsOneWidget);
    expect(find.text('11:24 PM local time'), findsOneWidget);
    expect(find.text('overcast clouds'), findsOneWidget);
    expect(find.text('22°C'), findsWidgets);
    expect(find.text('Feels like 22°C'), findsOneWidget);
    expect(find.text('84%'), findsOneWidget);
    expect(find.text('1.24 m/s'), findsOneWidget);
    expect(find.text('Min Temp'), findsOneWidget);
    expect(find.text('Max Temp'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'London');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.text('London, GB'), findsOneWidget);
    expect(find.text('few clouds'), findsOneWidget);
    expect(find.text('15°C'), findsWidgets);
  });

  testWidgets('Không tìm thấy thành phố thì hiện thông báo lỗi', (
    tester,
  ) async {
    usePhoneSize(tester);
    final model = WeatherModel(client: fakeOwm({'london': london}));
    await tester.pumpWidget(
      MaterialApp(
        home: LocationScreen(
          weatherModel: model,
          initialWeather: WeatherData.fromJson(sample()),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'xyzabc');
    await tester.tap(find.text('Search'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('error')), findsOneWidget);
    expect(find.textContaining('City not found'), findsOneWidget);
  });
}
