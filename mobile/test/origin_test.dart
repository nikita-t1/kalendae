import 'package:flutter_test/flutter_test.dart';
import 'package:kalendae/store.dart';

void main() {
  test('Only private IPv4 origins can opt into HTTP', () {
    expect(
      serverOrigin('https://test.example/').origin,
      'https://test.example',
    );
    for (final host in [
      '10.0.2.2',
      '192.168.1.10',
      '172.16.0.1',
      '172.31.0.1',
      '127.0.0.1',
    ]) {
      final url = 'http://$host:3000';
      expect(() => serverOrigin(url), throwsFormatException);
      expect(serverOrigin(url, allowLan: true).origin, url);
    }
    for (final host in [
      '172.32.0.1',
      '192.168.1.10.example.org',
      'example.org',
      'user@10.0.0.1',
      '10.0.0.1/path',
      '10.0.0.1?query',
      '8.8.8.8',
    ]) {
      expect(
        () => serverOrigin('http://$host', allowLan: true),
        throwsFormatException,
      );
    }
  });
}
