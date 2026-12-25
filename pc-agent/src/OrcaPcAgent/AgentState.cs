using System.Text.Json.Serialization;

namespace OrcaPcAgent;

public sealed class AgentState
{
    [JsonPropertyName("pcId")] public string PcId { get; set; } = "";
    [JsonPropertyName("deviceUuid")] public string DeviceUuid { get; set; } = "";
    [JsonPropertyName("mode")] public string Mode { get; set; } = "restricted";
    [JsonPropertyName("loanStatus")] public string LoanStatus { get; set; } = "unknown";
    [JsonPropertyName("dailyAmount")] public decimal DailyAmount { get; set; }
    [JsonPropertyName("currency")] public string Currency { get; set; } = "TZS";
    [JsonPropertyName("demoUsed")] public bool DemoUsed { get; set; }
    [JsonPropertyName("passExpiresAt")] public DateTimeOffset? PassExpiresAt { get; set; }
    [JsonPropertyName("serverTime")] public DateTimeOffset? ServerTime { get; set; }
    [JsonPropertyName("lease")] public LeaseEnvelope? Lease { get; set; }
    [JsonPropertyName("message")] public string Message { get; set; } = "";
}

public sealed class LeaseEnvelope
{
    [JsonPropertyName("payloadJson")] public string PayloadJson { get; set; } = "";
    [JsonPropertyName("signature")] public string Signature { get; set; } = "";
    [JsonPropertyName("signingKeyId")] public string SigningKeyId { get; set; } = "";
}

public sealed class LeasePayload
{
    [JsonPropertyName("version")] public int Version { get; set; }
    [JsonPropertyName("passId")] public string PassId { get; set; } = "";
    [JsonPropertyName("pcId")] public string PcId { get; set; } = "";
    [JsonPropertyName("deviceUuid")] public string DeviceUuid { get; set; } = "";
    [JsonPropertyName("issuedAt")] public DateTimeOffset IssuedAt { get; set; }
    [JsonPropertyName("validFrom")] public DateTimeOffset ValidFrom { get; set; }
    [JsonPropertyName("expiresAt")] public DateTimeOffset ExpiresAt { get; set; }
}

public sealed class EnrollmentResponse
{
    [JsonPropertyName("deviceToken")] public string DeviceToken { get; set; } = "";
    [JsonPropertyName("pcId")] public string PcId { get; set; } = "";
    [JsonPropertyName("deviceUuid")] public string DeviceUuid { get; set; } = "";
    [JsonPropertyName("message")] public string Message { get; set; } = "";
}

public sealed class PaymentResponse
{
    [JsonPropertyName("paymentId")] public long PaymentId { get; set; }
    [JsonPropertyName("reference")] public string Reference { get; set; } = "";
    [JsonPropertyName("amount")] public decimal Amount { get; set; }
    [JsonPropertyName("currency")] public string Currency { get; set; } = "TZS";
    [JsonPropertyName("status")] public string Status { get; set; } = "pending";
    [JsonPropertyName("message")] public string Message { get; set; } = "";
}

public sealed class PaymentStatus
{
    [JsonPropertyName("id")] public long Id { get; set; }
    [JsonPropertyName("status")] public string Status { get; set; } = "pending";
    [JsonPropertyName("confirmed")] public bool Confirmed { get; set; }
}
