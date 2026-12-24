import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

/// Checks the files in infra/ against "nothing on the public internet" (K-03, NFR-05).
void main() {
  final infra = _findInfra();
  YamlMap read(String name) => loadYaml(File('${infra.path}/$name').readAsStringSync()) as YamlMap;

  test('the home server publishes nothing', () {
    expect(openings(read('compose.yaml')), isEmpty);
  });

  test('only Tailscale has a way out, and it does not reach the database', () {
    final compose = read('compose.yaml');
    final networks = compose['networks'] as YamlMap;
    final internal = {
      for (final MapEntry(:key, :value) in networks.entries)
        if (value is YamlMap && value['internal'] == true) key,
    };
    expect(internal, {'relay', 'data'});
    for (final MapEntry(:key, :value) in (compose['services'] as YamlMap).entries) {
      final joined = ((value as YamlMap)['networks'] as YamlList).toSet();
      expect(joined.difference(internal), key == 'tailscale' ? {'outside'} : isEmpty);
      if (key == 'tailscale') expect(joined, isNot(contains('data')));
    }
  });

  test('the local server listens on this computer only, unless asked', () {
    final services = read('compose.local.yaml')['services'] as YamlMap;
    final ports = [
      for (final service in services.values)
        ...?((service as YamlMap)['ports'] as YamlList?)?.cast<String>(),
    ];
    expect(ports, isNotEmpty);
    expect(ports, everyElement(startsWith(r'${ARD_LOCAL_BIND:-127.0.0.1}:')));
  });

  test('the check finds each kind of opening', () {
    String compose({String service = '', String serve = '{"TCP": {"443": {"HTTPS": true}}}'}) =>
        '''
services:
  server:
    image: x
    ${service.isEmpty ? 'init: true' : service}
configs:
  tailscale-serve:
    content: '$serve'
''';
    expect(openings(loadYaml(compose()) as YamlMap), isEmpty);
    for (final bad in [
      compose(service: 'ports: ["8080:8080"]'),
      compose(service: 'ports: ["127.0.0.1:8080:8080"]'),
      compose(service: 'network_mode: host'),
      compose(service: 'environment: {TS_EXTRA_ARGS: "--funnel"}'),
      compose(serve: '{"TCP": {"443": {"HTTPS": true}}, "AllowFunnel": {"a:443": true}}'),
      compose(serve: '{"TCP": {"443": {"HTTPS": true}, "5432": {"TCPForward": "db:5432"}}}'),
    ]) {
      expect(openings(loadYaml(bad) as YamlMap), isNotEmpty, reason: bad);
    }
  });

  test('the example for .env can be used as it is', () {
    final line = RegExp(r'^(#.*|[A-Z_]+=\S*)?$');
    for (final (i, text) in File('${infra.path}/.env.example').readAsLinesSync().indexed) {
      expect(line.hasMatch(text), isTrue, reason: 'line ${i + 1}: $text');
    }
  });
}

/// Everything in [compose] that would make a service reachable without Tailscale Serve.
List<String> openings(YamlMap compose) {
  final found = <String>[];
  for (final MapEntry(:key, :value) in (compose['services'] as YamlMap).entries) {
    final service = value as YamlMap;
    if (service.containsKey('ports')) found.add('$key publishes ports');
    if (service.containsKey('network_mode')) found.add('$key leaves its networks');
    if ('${service['environment']} ${service['command']}'.toLowerCase().contains('funnel')) {
      found.add('$key mentions Funnel');
    }
  }
  final serve = ((compose['configs'] as YamlMap)['tailscale-serve'] as YamlMap)['content'];
  final config = jsonDecode(serve as String) as Map<String, Object?>;
  if (config.keys.any((key) => key.toLowerCase().contains('funnel'))) found.add('Funnel is on');
  final ports = (config['TCP']! as Map<String, Object?>).keys.toList();
  if (ports.length != 1 || ports.single != '443') found.add('Serve offers ports $ports');
  return found;
}

Directory _findInfra() {
  for (var folder = Directory.current; ; folder = folder.parent) {
    if (File('${folder.path}/infra/compose.yaml').existsSync()) {
      return Directory('${folder.path}/infra');
    }
    if (folder.path == folder.parent.path) throw StateError('infra/ was not found');
  }
}
