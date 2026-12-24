import 'dart:typed_data';

import 'package:ard_mobile/src/services/api_client.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('an endless answer is given up instead of filling the memory', () async {
    const chunk = 1024 * 1024;
    var sent = 0;
    Stream<List<int>> body() async* {
      while (sent < 4 * HttpServerApi.maxAnswerBytes) {
        sent += chunk;
        yield Uint8List(chunk);
      }
    }

    final api = HttpServerApi(
      server: Uri.parse('https://ard.example.ts.net'),
      identity: await DeviceIdentity.generate(),
      client: MockClient.streaming((_, _) async => http.StreamedResponse(body(), 200)),
    );
    await expectLater(
      api.pullChanges(0),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'bad_answer')),
    );
    expect(sent, lessThanOrEqualTo(HttpServerApi.maxAnswerBytes + chunk));
  });
}
