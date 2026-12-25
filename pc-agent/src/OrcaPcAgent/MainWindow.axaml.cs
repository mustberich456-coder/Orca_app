using Avalonia.Controls;
using Avalonia.Interactivity;
using Avalonia.Threading;
using System.Diagnostics;
using System.Security.Cryptography;

namespace OrcaPcAgent;

public partial class MainWindow : Window
{
    private readonly CancellationTokenSource _stop = new();
    private readonly SecureLeaseStore _leaseStore = new();
    private readonly AgentConfigStore _configStore = new();
    private readonly AgentConfig _config;
    private OrcaApiClient? _api;
    private LeasePayload? _currentLease;
    private LeaseEnvelope? _currentEnvelope;
    private DateTimeOffset _lastTrustedUtc;
    private bool _hasValidLease;
    private decimal _dailyAmount;
    private bool _agentLoopStarted;

    public MainWindow()
    {
        InitializeComponent();
        _config = _configStore.LoadOrCreate();
        PcIdText.Text = string.IsNullOrWhiteSpace(_config.PcId) ? "Kifaa hakijasajiliwa" : _config.PcId;
        Opened += async (_, _) => await OnWindowOpenedAsync();
        Closing += (_, _) =>
        {
            _stop.Cancel();
            _api?.Dispose();
        };
    }

    private async Task OnWindowOpenedAsync()
    {
        LoadOfflineLease();
        _ = RunClockAsync();
        if (string.IsNullOrWhiteSpace(_config.DeviceToken))
        {
            ShowRegistration("Ingiza namba ya simu au activation/control number.");
            return;
        }
        try
        {
            _api = new OrcaApiClient(_config.ApiBase, _config.DeviceToken);
            await RefreshStateAsync(_stop.Token);
            StartAgentLoop();
        }
        catch (Exception ex)
        {
            ConnectionText.Text = "OFFLINE — " + ex.Message;
            if (!_hasValidLease) SetRestricted("Hakuna lease halali iliyohifadhiwa. Unganisha internet ili kuthibitisha kifaa.");
        }
    }

    private void LoadOfflineLease()
    {
        if (string.IsNullOrWhiteSpace(_config.PcId)) return;
        var stored = _leaseStore.Load();
        if (stored is null) return;
        if (!LeaseVerifier.TryVerify(stored.Envelope, _config.PcId, _config.DeviceUuid, out var payload) || payload is null)
        {
            SetRestricted("Offline lease haijathibitishwa. Unganisha internet au wasiliana na ORCA support.");
            return;
        }
        var now = DateTimeOffset.UtcNow;
        if (now < stored.LastTrustedUtc.AddMinutes(-2))
        {
            SetRestricted("Muda wa mfumo unaonekana kurudishwa nyuma. Unganisha internet kwa uthibitisho.");
            return;
        }
        _currentLease = payload;
        _currentEnvelope = stored.Envelope;
        _lastTrustedUtc = stored.LastTrustedUtc;
        _hasValidLease = true;
        ApplyLeaseClock(now);
    }

    private async void OnEnrollClicked(object? sender, RoutedEventArgs e)
    {
        var identifier = IdentifierInput.Text?.Trim() ?? "";
        if (identifier.Length < 5)
        {
            RegistrationMessage.Text = "Weka namba sahihi ya simu au control number.";
            return;
        }
        EnrollButton.IsEnabled = false;
        RegistrationMessage.Text = "Inasajili PC kwenye ORCA server...";
        try
        {
            using var publicApi = new OrcaApiClient(_config.ApiBase);
            var enrollment = await publicApi.EnrollAsync(identifier, _config.DeviceUuid,
                Environment.MachineName, OperatingSystem.IsWindows() ? "windows" : "linux", _stop.Token);
            if (string.IsNullOrWhiteSpace(enrollment.DeviceToken) || string.IsNullOrWhiteSpace(enrollment.PcId))
                throw new InvalidDataException("Server haikurudisha device token/PC ID.");
            _config.DeviceToken = enrollment.DeviceToken;
            _config.PcId = enrollment.PcId;
            _configStore.Save(_config);
            PcIdText.Text = _config.PcId;
            _api?.Dispose();
            _api = new OrcaApiClient(_config.ApiBase, _config.DeviceToken);
            await RefreshStateAsync(_stop.Token);
            StartAgentLoop();
        }
        catch (Exception ex)
        {
            RegistrationMessage.Text = ex.Message;
        }
        finally
        {
            EnrollButton.IsEnabled = true;
        }
    }

    private async void OnPayClicked(object? sender, RoutedEventArgs e)
    {
        if (_api is null)
        {
            PaymentMessage.Text = "Kifaa hakijaunganishwa. Unganisha internet kisha sajili tena.";
            return;
        }
        var phone = PaymentPhoneInput.Text?.Trim() ?? "";
        if (phone.Length < 9)
        {
            PaymentMessage.Text = "Weka namba ya simu inayopokea mobile money.";
            return;
        }
        PayButton.IsEnabled = false;
        PaymentMessage.Text = "Inatuma ombi la malipo...";
        try
        {
            var payment = await _api.StartPaymentAsync(phone, _stop.Token);
            PaymentMessage.Text = $"Ombi limetumwa: TZS {payment.Amount:N2}. Thibitisha kwenye simu yako.";
            for (var attempt = 0; attempt < 36 && !_stop.IsCancellationRequested; attempt++)
            {
                await Task.Delay(TimeSpan.FromSeconds(5), _stop.Token);
                var status = await _api.GetPaymentStatusAsync(payment.PaymentId, _stop.Token);
                if (status.Confirmed || status.Status.Equals("confirmed", StringComparison.OrdinalIgnoreCase))
                {
                    PaymentMessage.Text = "Malipo yamethibitishwa. ORCA inafungua PC...";
                    await RefreshStateAsync(_stop.Token);
                    return;
                }
                if (status.Status.Equals("failed", StringComparison.OrdinalIgnoreCase))
                {
                    PaymentMessage.Text = "Malipo hayakufanikiwa. Jaribu tena.";
                    return;
                }
            }
            PaymentMessage.Text = "Bado tunasubiri uthibitisho. Unaweza kuacha dirisha hili wazi; ORCA itaendelea kuangalia.";
        }
        catch (OperationCanceledException) { }
        catch (Exception ex)
        {
            PaymentMessage.Text = ex.Message;
        }
        finally
        {
            PayButton.IsEnabled = true;
        }
    }

    private void OnWifiClicked(object? sender, RoutedEventArgs e)
    {
        try
        {
            if (OperatingSystem.IsWindows())
                Process.Start(new ProcessStartInfo("ms-settings:network-wifi") { UseShellExecute = true });
            else if (OperatingSystem.IsLinux())
            {
                try { Process.Start("nm-connection-editor"); }
                catch { Process.Start("gnome-control-center", "wifi"); }
            }
        }
        catch (Exception ex) { PaymentMessage.Text = "Imeshindikana kufungua Wi-Fi settings: " + ex.Message; }
    }

    private async Task RefreshStateAsync(CancellationToken ct)
    {
        if (_api is null) return;
        var state = await _api.GetStateAsync(ct);
        await Dispatcher.UIThread.InvokeAsync(() => ApplyServerState(state));
    }

    private void StartAgentLoop()
    {
        if (_agentLoopStarted) return;
        _agentLoopStarted = true;
        _ = RunAgentLoopAsync();
    }

    private async Task RunAgentLoopAsync()
    {
        while (!_stop.IsCancellationRequested)
        {
            try
            {
                await Task.Delay(TimeSpan.FromSeconds(25), _stop.Token);
                await RefreshStateAsync(_stop.Token);
            }
            catch (OperationCanceledException) when (_stop.IsCancellationRequested) { break; }
            catch (Exception ex)
            {
                await Dispatcher.UIThread.InvokeAsync(() =>
                {
                    ConnectionText.Text = "OFFLINE — lease iliyohifadhiwa inatumika";
                    if (_hasValidLease) ApplyLeaseClock(DateTimeOffset.UtcNow);
                    else SetRestricted("Hakuna ruhusa halali ya offline. Unganisha internet ili kulipia au kuthibitisha PC. " + ex.Message);
                });
            }
        }
    }

    private void ApplyServerState(AgentState state)
    {
        if (!string.IsNullOrWhiteSpace(state.PcId))
        {
            _config.PcId = state.PcId;
            PcIdText.Text = state.PcId;
            _configStore.Save(_config);
        }
        _dailyAmount = state.DailyAmount;
        DailyAmountText.Text = state.DailyAmount > 0
            ? $"Malipo ya siku: TZS {state.DailyAmount:N2} (bei ya PC ÷ siku 180)"
            : "Bei ya siku haijapatikana.";
        ConnectionText.Text = "Imeunganishwa na ORCA server";

        if (state.Lease is not null && LeaseVerifier.TryVerify(state.Lease, _config.PcId, _config.DeviceUuid, out var payload) && payload is not null)
        {
            var trustedNow = state.ServerTime ?? DateTimeOffset.UtcNow;
            _leaseStore.Save(state.Lease, trustedNow);
            _currentLease = payload;
            _currentEnvelope = state.Lease;
            _lastTrustedUtc = trustedNow;
            _hasValidLease = true;
            ShowDashboard();
            ApplyLeaseClock(DateTimeOffset.UtcNow);
            return;
        }

        if (state.Mode.Equals("restricted", StringComparison.OrdinalIgnoreCase) || state.Mode.Equals("recovery", StringComparison.OrdinalIgnoreCase))
        {
            _hasValidLease = false;
            _currentLease = null;
            _currentEnvelope = null;
            SetRestricted(state.Message);
        }
        else if (_hasValidLease)
            ApplyLeaseClock(DateTimeOffset.UtcNow);
        else
            SetRestricted(string.IsNullOrWhiteSpace(state.Message) ? "Hakuna lease halali ya matumizi." : state.Message);
    }

    private async Task RunClockAsync()
    {
        while (!_stop.IsCancellationRequested)
        {
            await Dispatcher.UIThread.InvokeAsync(() => { if (_hasValidLease) ApplyLeaseClock(DateTimeOffset.UtcNow); });
            try { await Task.Delay(1000, _stop.Token); }
            catch (OperationCanceledException) { break; }
        }
    }

    private void ApplyLeaseClock(DateTimeOffset now)
    {
        if (_currentLease is null) { SetRestricted("Hakuna lease halali."); return; }
        if (now < _lastTrustedUtc.AddMinutes(-2))
        {
            _hasValidLease = false;
            SetRestricted("Muda wa mfumo umerudishwa nyuma. Unganisha internet kwa uthibitisho.");
            return;
        }
        if (now < _currentLease.ValidFrom) { SetRestricted("Ruhusa bado haijaanza."); return; }
        var remaining = _currentLease.ExpiresAt - now;
        if (remaining <= TimeSpan.Zero)
        {
            _hasValidLease = false;
            SetRestricted("Muda wa matumizi umeisha. Tafadhali lipia kupitia ORCA.");
            return;
        }
        if (now > _lastTrustedUtc.AddSeconds(30))
        {
            _lastTrustedUtc = now;
            try { if (_currentEnvelope is not null) _leaseStore.Save(_currentEnvelope, now); } catch { }
        }
        ShowDashboard();
        HeadingText.Text = "KARIBU — ORCA";
        MessageText.Text = "Ruhusa imethibitishwa. Muda unaendelea kuhesabiwa hata bila internet.";
        RemainingText.Text = $"{(int)remaining.TotalDays}d {remaining.Hours:D2}:{remaining.Minutes:D2}:{remaining.Seconds:D2}";
        RemainingText.Foreground = Avalonia.Media.Brushes.LightGreen;
        PayButton.Content = "ONGEZA SIKU 24 / LIPIA TENA";
    }

    private void SetRestricted(string message)
    {
        _hasValidLease = false;
        ShowDashboard();
        HeadingText.Text = "ORCA — MALIPO / KIKOMO";
        MessageText.Text = string.IsNullOrWhiteSpace(message) ? "Muda umeisha au PC haijathibitishwa." : message;
        RemainingText.Text = "ACCESS RESTRICTED";
        RemainingText.Foreground = Avalonia.Media.Brushes.OrangeRed;
        PayButton.Content = "LIPIA SIKU MOJA";
    }

    private void ShowRegistration(string message)
    {
        RegistrationPanel.IsVisible = true;
        DashboardPanel.IsVisible = false;
        RegistrationMessage.Text = message;
    }

    private void ShowDashboard()
    {
        RegistrationPanel.IsVisible = false;
        DashboardPanel.IsVisible = true;
    }
}
