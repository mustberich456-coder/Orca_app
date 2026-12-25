using System.Security.Cryptography;
using System.Text.Json;

namespace OrcaPcAgent;

public sealed class AgentConfig
{
    public string DeviceUuid { get; set; } = Guid.NewGuid().ToString();
    public string DeviceToken { get; set; } = "";
    public string PcId { get; set; } = "";
    public string ApiBase { get; set; } = Environment.GetEnvironmentVariable("ORCA_API_BASE") ?? "https://orca.floatlink.online/api";
}

public sealed class AgentConfigStore
{
    private readonly string _directory;
    private readonly string _path;

    public AgentConfigStore()
    {
        var root = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        if (string.IsNullOrWhiteSpace(root)) root = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
        _directory = Path.Combine(root, "ORCA", "PCLock");
        _path = Path.Combine(_directory, "device.json");
    }

    public AgentConfig LoadOrCreate()
    {
        try
        {
            if (File.Exists(_path))
            {
                var bytes = File.ReadAllBytes(_path);
                if (OperatingSystem.IsWindows()) bytes = ProtectedData.Unprotect(bytes, null, DataProtectionScope.CurrentUser);
                var config = JsonSerializer.Deserialize<AgentConfig>(bytes);
                if (config is not null && Guid.TryParse(config.DeviceUuid, out _)) return config;
            }
        }
        catch { /* Corrupt config: generate a new identity; server-side enrollment will prevent silent re-claim. */ }

        var fresh = new AgentConfig();
        Save(fresh);
        return fresh;
    }

    public void Save(AgentConfig config)
    {
        Directory.CreateDirectory(_directory);
        var bytes = JsonSerializer.SerializeToUtf8Bytes(config);
        if (OperatingSystem.IsWindows()) bytes = ProtectedData.Protect(bytes, null, DataProtectionScope.CurrentUser);
        var temp = _path + ".tmp";
        File.WriteAllBytes(temp, bytes);
        if (!OperatingSystem.IsWindows())
        {
            File.SetUnixFileMode(_directory, UnixFileMode.UserRead | UnixFileMode.UserWrite | UnixFileMode.UserExecute);
            File.SetUnixFileMode(temp, UnixFileMode.UserRead | UnixFileMode.UserWrite);
        }
        File.Move(temp, _path, true);
        if (!OperatingSystem.IsWindows()) File.SetUnixFileMode(_path, UnixFileMode.UserRead | UnixFileMode.UserWrite);
    }
}
