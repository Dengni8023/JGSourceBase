//
//  SecurityDemoKeys.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:31.
//  Modified by 梅继高 on 2026/12/17 00:31.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：演示用 RSA-2048 密钥对，仅供本地演示与验证用例使用。
//

import Foundation

/// Demo-only RSA-2048 key pair for S02 and SEC-07/SEC-08.
/// ⚠️ 演示密钥，禁止用于生产！生成的密钥对随源码公开，仅用于本地演示与验证用例。
enum SecurityDemoKeys {

    static let rsaKeyBits = 2048

    /// RSA-2048 + PKCS#1 v1.5 padding max plaintext size in bytes (256 - 11).
    static let rsaMaxPlaintextBytes = 245

    /// 演示公钥（PEM / SubjectPublicKeyInfo，随包内置，禁止用于生产）。
    static let rsaPublicKeyPEM = """
-----BEGIN PUBLIC KEY-----
MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAucWeCAyQpYFNALcrrujq
S59xQPVy8BYGUDQzrXVwGZ+uiX4C1Clrt3SpRykzTqCitt9m+HpzAXpzhMBw/xHJ
2Um3KcaeerSY4ge9FZHXg/q3bfv/ARa0+86yE9niK84BQOFx1DKhIJyT+Y69Azw8
t2pkQV3Xw5r7Y5gxm+Sk2pEbj8XmnLzbgO+WpUeo9jOjnn36tekRRvjlRKMAda5b
Abuw7vKgn82STuDPu4UEWbNgL5RsMB0GqAIGzPusSxoxzgeCzvwH+CTQ3ps1lDKH
Ztln1wS4WZAQuf9hM315lOrHubykSoyNkcnBGCuNdGsZlmD5l9z3pLDF3pNgXQ9s
cQIDAQAB
-----END PUBLIC KEY-----
"""

    /// 演示私钥（PEM / PKCS#1，随包内置，禁止用于生产）。
    static let rsaPrivateKeyPEM = """
-----BEGIN RSA PRIVATE KEY-----
MIIEowIBAAKCAQEAucWeCAyQpYFNALcrrujqS59xQPVy8BYGUDQzrXVwGZ+uiX4C
1Clrt3SpRykzTqCitt9m+HpzAXpzhMBw/xHJ2Um3KcaeerSY4ge9FZHXg/q3bfv/
ARa0+86yE9niK84BQOFx1DKhIJyT+Y69Azw8t2pkQV3Xw5r7Y5gxm+Sk2pEbj8Xm
nLzbgO+WpUeo9jOjnn36tekRRvjlRKMAda5bAbuw7vKgn82STuDPu4UEWbNgL5Rs
MB0GqAIGzPusSxoxzgeCzvwH+CTQ3ps1lDKHZtln1wS4WZAQuf9hM315lOrHubyk
SoyNkcnBGCuNdGsZlmD5l9z3pLDF3pNgXQ9scQIDAQABAoIBAAI+We1HlXfgboa6
n5aljRfuY2MTiWPcEgj5Qp8QVPZKdcrghhrY0ipmMhm4GUZRSMCWaz2nHdRTzb+g
JhrOtLPY4nMyhd7HuqfleQEkBWcvqAdWOk8kxPK2IIB4DDwA+UYgaH3PQhLh1ze1
0GNj87XRaiFst2a1kush9xMc/sI9uWW5xyVYCzoXt2KZb4XQjZkn4TqnHaIZP1Cz
5ds+wF0VHG6QUSuX0SYSdrqJcx7Pp0J43vHwoYxcpWmFJAmklS+Vu3Gfi6J616qB
XxK1Mfw5EmNvPRQjFsN86KqsmkID6oQxcq6j9aH7R93L+uf5vY8aSZ9U7HF1FWuy
HWYLuoECgYEA5CPcqaB4PitGOX3P5zmeteaEzIG950cjGowErvrx4XVwQQVGUy/T
zx4V24pXnwRGWKBoUQb0lCA43ZuroNmlAUa466wR4xkiMxOKlBVudNsJvE81cuzo
CbweWRTMq91Hi3FBhLyckhgKlOGlkChU+IjId/Cu46zFMnjytb2q8IECgYEA0HU8
/ZFQMOvdsiIk/jljt4C+pX+sddiG77XzKHktWFLbCFKU6SORESv+ZJmXXn9bQf0k
AaNBwJ2UV9sgbGqQ3vNranisshXtBiDMF6rSINQKoTkI6IP/xdNiN4N7H0JfzL7O
s1GFbuLwEMvjzoin8QxqkMq9WbymILkuaZ2Rg/ECgYB6hhwTaaBKWzla1QvcNeDb
9lKp9qAD3vumXT6CrzlKiaTg9rE/KfeKS7EXeCP4vfX90SBVK/QcvXVs5xb0yw7I
MbBMudvdaHkqjzskrqHk1mJTJQMilsNDvylZVEdbofqzk/7JB/baq1i7frhJRK/l
zqhDahqzIe3CXpyTKKrugQKBgQCaK/s9tjlO1UMTufkOJLfBQfC+Shzs04WIyFLc
PjLxPeZM03barrldr+Hn2UiAVUTTGzuEEpBQurq595CVXoNiwTlSd4mR9HFmtN79
KhNawDhUYPBbtzR1xQ7A6/cleVuM/Bm3ubUr+599bK5BVASRXJN8HtXIBqP/U7Yl
2qmCoQKBgERj9UN08rIPel0Hlq8eXPj/m/QaXG5AjlK7bvUvNluCedQdAVIVM3RW
fIb52dBflKxZ8bx1AbzWWNazBYAdjGGxxcra0vDlSpyrpsqNdHbOKlRQQ+PTCTPy
sMiKHf9oexEK8Y8SwuidjVvXNP6vUfTPgnbT3y5A5DhzdogX8C7A
-----END RSA PRIVATE KEY-----
"""
}
