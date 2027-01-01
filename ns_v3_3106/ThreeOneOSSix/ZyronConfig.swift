// Configuracion pre-rellenada por ZyronAuth para tu aplicacion iOS.
// NUNCA incrustes tu App Secret ni Seller Key en el IPA/dylib: usa solo APP_KEY + firma RSA-3072.
import Foundation

public enum ZyronConfig {
    public static let baseUrl = "https://zyronauth.com/api/v1"
    public static let appKey = "d31dwhlu82ucmwpajgz37vdgvbd9gc1q"
    public static let version = "2.0.1"
    public static let clientSignatureRequired = false
    public static let requireSignedResponses = true
    public static let rsaPublicKeyPem = """
-----BEGIN PUBLIC KEY-----
MIIBojANBgkqhkiG9w0BAQEFAAOCAY8AMIIBigKCAYEAurxamaiK1QrlYkKFjaRG
vXYnc2ZS2uMp/JwbrJq8f8hH7xBeVRCk8fRqRL1c2VkjIDZ6MNty6JKsUjay+6q4
7XNfgcrj23XjCl5zAkOPCZ+61VljHlmVqwyct9N2RaL2cCCPs/EiTvjeH6NM41sN
ipZsxN5jvUV0EqOUk0ODDaMeXB8l2l7oVZlLzYUKRwB0kWuwnMdgUs5HBaSGJxak
651eqMRHmC5aJB3ibcBca4PH/MsfssEtY7BL5pxfEBQ0RzaAzzlaOM5GczMlAf5g
FRqouKNtTB5sfna5FjXGAdm2aLakmzSCIVpuZ9GhG31V9SA8AMSj9t41+qZ8Dcwd
Gm3L3Pw6KFEdKCdHcQaefK/6KK2tmAdI9ENktAb5FdGzeHLv+gzMbhnoumpkE3Fz
zho4bpMU8GYz4RDHYb3vzogGvCqeP9m7Kguq/jNhbe/7nOPbM7PEBy/6YKd+xtkY
qFMk+uOI9QrWpspwZaHgqTIzHXjuK49Xl0ifdRtNMQ9rAgMBAAE=
-----END PUBLIC KEY-----
"""
}
