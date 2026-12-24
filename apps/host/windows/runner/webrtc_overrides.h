#ifndef RUNNER_WEBRTC_OVERRIDES_H_
#define RUNNER_WEBRTC_OVERRIDES_H_

// Settings of libwebrtc that the flutter_webrtc plugin doesn't pass on under Windows.
//
// CMakeLists.txt includes this file in front of every source file of the plugin. That
// keeps the plugin itself unchanged; a new version of it only has to compile.

// Some files of the plugin define this themselves, which is too late behind this file.
#define _CRT_SECURE_NO_WARNINGS

#include <libwebrtc.h>
#include <rtc_mediaconstraints.h>
#include <rtc_peerconnection.h>
#include <rtc_peerconnection_factory.h>
#include <rtc_types.h>

namespace libwebrtc {

// No TCP candidates. For each of them libwebrtc would open a listening port on every
// network, for which Windows shows a firewall question, and media never takes that way
// here: both devices share a network that carries UDP (K-04).
struct UdpOnlyConfiguration : RTCConfiguration {
  UdpOnlyConfiguration() {
    tcp_candidate_policy = TcpCandidatePolicy::kTcpCandidatePolicyDisabled;
  }
};

}  // namespace libwebrtc

// From here on the plugin uses the version above. The functions of libwebrtc were declared
// before and take it as the plain RTCConfiguration.
#define RTCConfiguration UdpOnlyConfiguration

#endif  // RUNNER_WEBRTC_OVERRIDES_H_
