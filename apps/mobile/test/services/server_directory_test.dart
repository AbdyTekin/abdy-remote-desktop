import 'package:ard_mobile/src/data/database.dart';
import 'package:ard_mobile/src/data/host_repository.dart';
import 'package:ard_mobile/src/services/server_directory.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

void main() {
  final otherServer = Uri.parse('https://other.example.ts.net');
  late AppDatabase db;
  late FakeHost laptop;
  late FakeHost office;
  late ServerDirectory directory;
  late Map<String, FakeSignaling> ports;

  setUp(() async {
    db = testDatabase();
    laptop = await testHost();
    office = await testHost(name: 'Ofis');
    await addHost(db, laptop);
    await addHost(db, office, server: otherServer);
    ports = {};
    directory = ServerDirectory(
      identity: await DeviceIdentity.generate(),
      deviceName: 'Telefon',
      hosts: HostRepository(db),
      connect: ({required identity, required server, required deviceName, required keyFor}) =>
          ports['$server'] = FakeSignaling(
            identity: identity,
            hosts: [server == otherServer ? office : laptop],
          ),
    )..start();
    addTearDown(directory.dispose);
    await waitFor(() => directory.state.peers.length == 2);
    await settle();
  });

  Future<HostRow> row(FakeHost host) async => (await HostRepository(db).byId(host.id))!;

  test('only the server a PC was paired through can end its pairing', () async {
    ports['$otherServer']!.revoke(laptop.id);
    await settle(60);
    expect((await row(laptop)).revoked, isFalse);
    expect(directory.state.isHostOnline(await row(laptop)), isTrue);

    ports['$testServer']!.revoke(laptop.id);
    await settle(60);
    expect((await row(laptop)).revoked, isTrue);
    expect((await row(office)).revoked, isFalse);
  });

  test('another server cannot change the state of a PC either', () async {
    ports['$otherServer']!.report(
      PresenceUpdate([
        PeerPresence(deviceId: laptop.id, name: 'Sahte ad', kind: DeviceKind.host, online: false),
      ]),
    );
    await settle(60);
    expect(directory.state.isHostOnline(await row(laptop)), isTrue);
    expect((await row(laptop)).name, 'Dizüstü');
  });
}
