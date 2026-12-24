/// Version carried by every signaling envelope. Peers reject any other value.
const int kProtocolVersion = 1;

/// Address of the relay server in the `from` and `to` fields of an envelope.
const String kServerAddress = 'server';

/// Prefix of the address used while the two devices don't know each other yet.
const String kPairAddressPrefix = 'pair:';
