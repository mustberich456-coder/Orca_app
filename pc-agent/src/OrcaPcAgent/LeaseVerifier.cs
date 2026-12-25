using NSec.Cryptography;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;

namespace OrcaPcAgent;

public static class LeaseVerifier
{
    private static readonly byte[] PublicKeyRaw = Convert.FromBase64String(LeasePublicKey.RawBase64);
    private static readonly SignatureAlgorithm Algorithm = SignatureAlgorithm.Ed25519;

    public static bool TryVerify(LeaseEnvelope envelope, string expectedPcId,
        string expectedDeviceUuid, out LeasePayload? payload)
    {
        payload = null;
        try
        {
            if (string.IsNullOrWhiteSpace(envelope.PayloadJson) ||
                string.IsNullOrWhiteSpace(envelope.Signature) ||
                !string.Equals(envelope.SigningKeyId, LeasePublicKey.KeyId, StringComparison.Ordinal) ||
                PublicKeyRaw.Length != 32)
                return false;

            var signature = Convert.FromBase64String(envelope.Signature);
            if (signature.Length != 64) return false;

            var publicKey = PublicKey.Import(
                Algorithm, PublicKeyRaw, KeyBlobFormat.RawPublicKey);

            // Node.js crypto.sign(null, Buffer.from(payloadJson, 'utf8'), Ed25519 privateKey)
            // signs the exact UTF-8 bytes of the original JSON string (no re-serialization).
            var valid = Algorithm.Verify(
                publicKey,
                Encoding.UTF8.GetBytes(envelope.PayloadJson),
                signature);
            if (!valid) return false;

            payload = JsonSerializer.Deserialize<LeasePayload>(envelope.PayloadJson,
                new JsonSerializerOptions { PropertyNameCaseInsensitive = true });
            return payload is not null && payload.Version == 1 &&
                   string.Equals(payload.PcId, expectedPcId, StringComparison.OrdinalIgnoreCase) &&
                   string.Equals(payload.DeviceUuid, expectedDeviceUuid, StringComparison.Ordinal) &&
                   payload.ExpiresAt > payload.ValidFrom && payload.IssuedAt <= payload.ExpiresAt;
        }
        catch (Exception ex) when (ex is FormatException or JsonException or ArgumentException or CryptographicException)
        {
            return false;
        }
    }
}
