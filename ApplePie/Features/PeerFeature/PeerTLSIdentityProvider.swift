import Foundation
import Network
import Security

protocol PeerTLSIdentityProviding {
    func loadIdentity() -> SecIdentity?
}

final class KeychainPeerTLSIdentityProvider: PeerTLSIdentityProviding {
    private let label: String

    init(label: String = "academy.applepie.peer-tls") {
        self.label = label
    }

    func loadIdentity() -> SecIdentity? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassIdentity,
            kSecAttrLabel as String: label,
            kSecReturnRef as String: true
        ]
        var item: CFTypeRef?

        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess else {
            return nil
        }

        return (item as! SecIdentity)
    }
}

enum PeerTLSConfigurationError: LocalizedError {
    case missingIdentity

    var errorDescription: String? {
        switch self {
        case .missingIdentity:
            return "근거리 교환용 TLS 인증서를 찾을 수 없습니다."
        }
    }
}

enum PeerTLSParametersFactory {
    static func make(
        using identityProvider: any PeerTLSIdentityProviding,
        role: PeerTLSRole
    ) throws -> NWParameters {
        guard let secIdentity = identityProvider.loadIdentity(),
              let identity = sec_identity_create(secIdentity) else {
            throw PeerTLSConfigurationError.missingIdentity
        }

        let tlsOptions = NWProtocolTLS.Options()
        let securityOptions = tlsOptions.securityProtocolOptions
        sec_protocol_options_set_min_tls_protocol_version(securityOptions, .TLSv12)
        sec_protocol_options_set_local_identity(securityOptions, identity)
        if role == .listener {
            sec_protocol_options_set_peer_authentication_required(securityOptions, true)
        }
        sec_protocol_options_set_verify_block(securityOptions, { _, trust, complete in
            let trustReference = sec_trust_copy_ref(trust).takeRetainedValue()
            SecTrustSetPolicies(trustReference, SecPolicyCreateBasicX509())
            var verificationError: CFError?
            complete(SecTrustEvaluateWithError(trustReference, &verificationError))
        }, DispatchQueue.global(qos: .userInitiated))

        let parameters = NWParameters(tls: tlsOptions, tcp: NWProtocolTCP.Options())
        parameters.includePeerToPeer = true
        parameters.acceptLocalOnly = true
        parameters.prohibitExpensivePaths = true
        return parameters
    }
}

enum PeerTLSRole {
    case listener
    case connector
}
