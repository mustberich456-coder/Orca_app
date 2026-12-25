using System.Security.Cryptography;
using System.Text.Json;

namespace OrcaPcAgent;

public sealed class SecureLeaseStore
{
    private readonly string _directory;
    private readonly string _path;

    public SecureLeaseStore()
    {
        var root = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
        if (string.IsNullOrWhiteSpace(root)) root = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
        _directory = Path.Combine(root, "ORCA", "PCLock");
        _path = Path.Combine(_directory, "lease.dat");
    }

    public StoredLease? Load()
    {
        try
        {
            if (!File.Exists(_path)) return null;
            var bytes = File.ReadAllBytes(_path);
            if (OperatingSystem.IsWindows())
                bytes = ProtectedData.Unprotect(bytes, null, DataProtectionScope.CurrentUser);
            return JsonSerializer.Deserialize<StoredLease>(bytes);
        }
        catch { return null; }
    }

    public void Save(LeaseEnvelope envelope, DateTimeOffset lastTrustedUtc)
    {
        Directory.CreateDirectory(_directory);
        var bytes = JsonSerializer.SerializeToUtf8Bytes(new StoredLease
        {
            Envelope = envelope,
            LastTrustedUtc = lastTrustedUtc
        });
        if (OperatingSystem.IsWindows())
            bytes = ProtectedData.Protect(bytes, null, DataProtectionScope.CurrentUser);
        var temp = _path + ".tmp";
        File.WriteAllBytes(temp, bytes);
        if (!OperatingSystem.IsWindows())
        {
            File.SetUnixFileMode(_directory, UnixFileMode.UserRead | UnixFileMode.UserWrite | UnixFileMode.UserExecute);
            File.SetUnixFileMode(temp, UnixFileMode.UserRead | UnixFileMode.UserWrite);
        }
        File.Move(temp, _path, true);
        if (!OperatingSystem.IsWindows())
            File.SetUnixFileMode(_path, UnixFileMode.UserRead | UnixFileMode.UserWrite);
    }
}

public sealed class StoredLease
{
    public LeaseEnvelope Envelope { get; set; } = new();
    public DateTimeOffset LastTrustedUtc { get; set; }
}
