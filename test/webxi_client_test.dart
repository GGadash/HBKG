import 'package:flutter_test/flutter_test.dart';
import 'package:hbkg/core/models/slm_state.dart';
import 'package:hbkg/core/network/webxi_client.dart';

void main() {
  group('WebXiClient & Protocol Specification Tests', () {
    test('Host and URL endpoints match Web-XI specification', () {
      final client = WebXiClient();
      client.setEndpoint('192.168.137.178', port: 80);

      expect(client.host, equals('192.168.137.178'));
      expect(client.port, equals(80));
      expect(client.baseUrl, equals('http://192.168.137.178:80'));

      client.setEndpoint('http://192.168.1.1:8080/display');
      expect(client.host, equals('192.168.1.1:8080'));
    });

    test('Disconnected device info contains truthful empty values', () {
      const empty = SlmDeviceInfo.empty;
      expect(empty.model, equals('No Instrument Connected'));
      expect(empty.serialNumber, equals('None'));
      expect(empty.ipAddress, equals('0.0.0.0'));
      expect(empty.batteryPercent, equals(0));
    });
  });
}
