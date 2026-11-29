#!/usr/bin/env python3
"""A stand-in for the Android SDK's apksigner, for exporting the game where Google's download
servers cannot be reached (the SDK is only needed by Godot to sign the APK).

Godot calls it as:
    apksigner sign --verbose --ks <keystore> --ks-pass pass:<pw> --ks-key-alias <alias> <apk>
    apksigner verify --verbose <apk>
    apksigner --version

It signs with APK Signature Scheme v2 (what Android 7 and newer check; the game needs Android 7+),
in place, with RSA and SHA-256, from a PKCS#12 keystore (what `keytool` makes by default).
`verify` checks the v2 signature it finds. Needs the `cryptography` package
(tools/dev/android/setup.sh installs it).
"""
import hashlib
import struct
import sys

V2_ID = 0x7109871A
ALGO_RSA_PKCS1_SHA256 = 0x0103
MAGIC = b"APK Sig Block 42"
CHUNK = 1024 * 1024


def lp(b: bytes) -> bytes:
    """Length-prefixed (uint32, little-endian)."""
    return struct.pack("<I", len(b)) + b


def read_lp(b: bytes, at: int):
    n = struct.unpack_from("<I", b, at)[0]
    return b[at + 4:at + 4 + n], at + 4 + n


def find_eocd(data: bytes) -> int:
    # The End Of Central Directory record: 22 bytes plus a comment of up to 65535.
    lo = max(0, len(data) - 22 - 65535)
    i = data.rfind(b"PK\x05\x06", lo)
    if i < 0:
        raise SystemExit("apksigner: not a zip file")
    return i


def sections(data: bytes):
    """(entries, central directory, eocd, cd offset); an existing signing block is left out."""
    eocd_at = find_eocd(data)
    eocd = data[eocd_at:]
    cd_size, cd_off = struct.unpack_from("<II", eocd, 12)
    entries_end = cd_off
    # Already signed? The block sits right before the central directory.
    if cd_off >= 32 and data[cd_off - 16:cd_off] == MAGIC:
        size = struct.unpack_from("<Q", data, cd_off - 24)[0]
        entries_end = cd_off - (size + 8)
    return data[:entries_end], data[cd_off:cd_off + cd_size], eocd, entries_end


def digest(entries: bytes, cd: bytes, eocd: bytes, entries_end: int) -> bytes:
    # In the EOCD the central directory's offset is taken as where the signing block starts.
    eocd = bytearray(eocd)
    struct.pack_into("<I", eocd, 16, entries_end)
    chunks = []
    for part in (entries, cd, bytes(eocd)):
        for i in range(0, len(part), CHUNK):
            c = part[i:i + CHUNK]
            chunks.append(hashlib.sha256(b"\xa5" + struct.pack("<I", len(c)) + c).digest())
    return hashlib.sha256(b"\x5a" + struct.pack("<I", len(chunks)) + b"".join(chunks)).digest()


def load_key(ks_path: str, password: str):
    from cryptography.hazmat.primitives.serialization import pkcs12
    raw = open(ks_path, "rb").read()
    key, cert, _ = pkcs12.load_key_and_certificates(raw, password.encode())
    if key is None or cert is None:
        raise SystemExit("apksigner: no key or certificate in " + ks_path)
    return key, cert


def sign(apk: str, ks: str, pw: str) -> None:
    from cryptography.hazmat.primitives import hashes, serialization
    from cryptography.hazmat.primitives.asymmetric import padding
    key, cert = load_key(ks, pw)
    data = open(apk, "rb").read()
    entries, cd, eocd, entries_end = sections(data)
    d = digest(entries, cd, eocd, entries_end)
    cert_der = cert.public_bytes(serialization.Encoding.DER)
    signed_data = (lp(lp(struct.pack("<I", ALGO_RSA_PKCS1_SHA256) + lp(d)))   # digests
                   + lp(lp(cert_der))                                         # certificates
                   + lp(b""))                                                 # additional attributes
    sig = key.sign(signed_data, padding.PKCS1v15(), hashes.SHA256())
    pub = key.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo)
    signer = lp(signed_data) + lp(lp(struct.pack("<I", ALGO_RSA_PKCS1_SHA256) + lp(sig))) + lp(pub)
    value = lp(lp(signer))
    pair = struct.pack("<I", V2_ID) + value
    pairs = struct.pack("<Q", len(pair)) + pair
    size = len(pairs) + 8 + 16
    block = struct.pack("<Q", size) + pairs + struct.pack("<Q", size) + MAGIC
    eocd2 = bytearray(eocd)
    struct.pack_into("<I", eocd2, 16, entries_end + len(block))
    with open(apk, "wb") as f:
        f.write(entries)
        f.write(block)
        f.write(cd)
        f.write(bytes(eocd2))
    print("Signed", apk, "(APK Signature Scheme v2)")


def verify(apk: str) -> bool:
    from cryptography import x509
    from cryptography.hazmat.primitives import hashes, serialization
    from cryptography.hazmat.primitives.asymmetric import padding
    data = open(apk, "rb").read()
    eocd_at = find_eocd(data)
    cd_off = struct.unpack_from("<I", data, eocd_at + 16)[0]
    if data[cd_off - 16:cd_off] != MAGIC:
        print("DOES NOT VERIFY: no APK Signing Block")
        return False
    entries, cd, eocd, entries_end = sections(data)
    size = struct.unpack_from("<Q", data, cd_off - 24)[0]
    block = data[entries_end:cd_off]
    at = 8
    value = None
    while at < len(block) - 24:
        n = struct.unpack_from("<Q", block, at)[0]
        pid = struct.unpack_from("<I", block, at + 8)[0]
        if pid == V2_ID:
            value = block[at + 12:at + 8 + n]
        at += 8 + n
    if value is None:
        print("DOES NOT VERIFY: no v2 signature")
        return False
    signers, _ = read_lp(value, 0)
    signer, _ = read_lp(signers, 0)
    signed_data, p = read_lp(signer, 0)
    sigs, p = read_lp(signer, p)
    pub_der, _ = read_lp(signer, p)
    one_sig, _ = read_lp(sigs, 0)
    algo = struct.unpack_from("<I", one_sig, 0)[0]
    sig, _ = read_lp(one_sig, 4)
    pub = serialization.load_der_public_key(pub_der)
    pub.verify(sig, signed_data, padding.PKCS1v15(), hashes.SHA256())
    digests, q = read_lp(signed_data, 0)
    certs, _ = read_lp(signed_data, q)
    one_d, _ = read_lp(digests, 0)
    want, _ = read_lp(one_d, 4)
    cert_der, _ = read_lp(certs, 0)
    cert = x509.load_der_x509_certificate(cert_der)
    if cert.public_key().public_bytes(serialization.Encoding.DER, serialization.PublicFormat.SubjectPublicKeyInfo) != pub_der:
        print("DOES NOT VERIFY: the certificate is not the signer's key")
        return False
    if algo != ALGO_RSA_PKCS1_SHA256 or want != digest(entries, cd, eocd, entries_end):
        print("DOES NOT VERIFY: the contents changed after signing")
        return False
    print("Verifies")
    print("Verified using v2 scheme (APK Signature Scheme v2): true")
    print("Signer #1 certificate DN:", cert.subject.rfc4514_string())
    return True


def main(argv) -> int:
    if not argv or argv[0] in ("--version", "version"):
        print("0.9 (Crossroads stand-in, v2 only)")
        return 0
    cmd, rest = argv[0], argv[1:]
    opts = {}
    files = []
    i = 0
    while i < len(rest):
        a = rest[i]
        if a in ("--ks", "--ks-pass", "--ks-key-alias", "--key-pass", "--min-sdk-version", "--out", "--v1-signing-enabled",
                 "--v2-signing-enabled", "--v3-signing-enabled", "--v4-signing-enabled"):
            opts[a] = rest[i + 1]
            i += 2
            continue
        if a.startswith("--"):
            i += 1
            continue
        files.append(a)
        i += 1
    if cmd == "sign":
        pw = opts.get("--ks-pass", "pass:")
        pw = pw[5:] if pw.startswith("pass:") else pw
        apk = files[-1]
        if "--out" in opts:
            open(opts["--out"], "wb").write(open(apk, "rb").read())
            apk = opts["--out"]
        sign(apk, opts["--ks"], pw)
        return 0
    if cmd == "verify":
        return 0 if verify(files[-1]) else 1
    print("apksigner stand-in: unknown command " + cmd, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
