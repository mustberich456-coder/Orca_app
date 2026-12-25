using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using System.Text.Json;

namespace OrcaPcAgent;

public sealed class OrcaApiClient : IDisposable
{
    private readonly HttpClient _http;
    private static readonly JsonSerializerOptions JsonOptions = new() { PropertyNameCaseInsensitive = true };

    public OrcaApiClient(string baseUrl, string? deviceToken = null)
    {
        if (!Uri.TryCreate(baseUrl, UriKind.Absolute, out var uri) || uri.Scheme != Uri.UriSchemeHttps)
            throw new InvalidOperationException("ORCA API lazima itumie HTTPS.");
        _http = new HttpClient { BaseAddress = new Uri(baseUrl.TrimEnd('/') + "/"), Timeout = TimeSpan.FromSeconds(25) };
        _http.DefaultRequestHeaders.UserAgent.ParseAdd("ORCA-PC-Agent/2.0");
        if (!string.IsNullOrWhiteSpace(deviceToken))
            _http.DefaultRequestHeaders.Authorization = new AuthenticationHeaderValue("Bearer", deviceToken);
    }

    public async Task<EnrollmentResponse> EnrollAsync(string identifier, string deviceUuid,
        string deviceLabel, string platform, CancellationToken ct)
    {
        using var response = await _http.PostAsJsonAsync("agent/v1/enroll", new
        {
            identifier,
            deviceUuid,
            deviceLabel,
            platform,
            consentVersion = "orca-pc-agent-2.0"
        }, ct);
        await EnsureSuccess(response, ct);
        return await response.Content.ReadFromJsonAsync<EnrollmentResponse>(JsonOptions, ct)
            ?? throw new InvalidDataException("ORCA enrollment response is empty.");
    }

    public async Task<AgentState> GetStateAsync(CancellationToken ct)
    {
        using var response = await _http.GetAsync("agent/v1/state", ct);
        await EnsureSuccess(response, ct);
        return await response.Content.ReadFromJsonAsync<AgentState>(JsonOptions, ct)
            ?? throw new InvalidDataException("ORCA state response is empty.");
    }

    public async Task<PaymentResponse> StartPaymentAsync(string phoneNumber, CancellationToken ct)
    {
        using var response = await _http.PostAsJsonAsync("agent/v1/payments", new { phoneNumber }, ct);
        await EnsureSuccess(response, ct);
        return await response.Content.ReadFromJsonAsync<PaymentResponse>(JsonOptions, ct)
            ?? throw new InvalidDataException("ORCA payment response is empty.");
    }

    public async Task<PaymentStatus> GetPaymentStatusAsync(long paymentId, CancellationToken ct)
    {
        using var response = await _http.GetAsync($"agent/v1/payments/{paymentId}", ct);
        await EnsureSuccess(response, ct);
        return await response.Content.ReadFromJsonAsync<PaymentStatus>(JsonOptions, ct)
            ?? throw new InvalidDataException("ORCA payment status response is empty.");
    }

    private static async Task EnsureSuccess(HttpResponseMessage response, CancellationToken ct)
    {
        if (response.IsSuccessStatusCode) return;
        var body = await response.Content.ReadAsStringAsync(ct);
        string message = $"ORCA server error: {(int)response.StatusCode}";
        try
        {
            using var doc = JsonDocument.Parse(body);
            if (doc.RootElement.TryGetProperty("error", out var error)) message = error.GetString() ?? message;
        }
        catch { }
        if (response.StatusCode == HttpStatusCode.Unauthorized)
            throw new UnauthorizedAccessException(message);
        throw new HttpRequestException(message, null, response.StatusCode);
    }

    public void Dispose() => _http.Dispose();
}
