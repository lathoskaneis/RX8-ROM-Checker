using System.Security.Cryptography;
using System.Text;

namespace Rx8.RomChecker;

internal sealed record RomInspection(
    string FileName,
    int SizeBytes,
    bool ExpectedSize,
    string? StrategyID,
    IReadOnlyList<string> CalibrationIDs,
    int InvalidCalibrationMarkers,
    string Sha256);

internal static class RomInspector
{
    private const int ExpectedRomSize = 512 * 1024;
    private const int MaxFileSize = 32 * 1024 * 1024;
    private static readonly byte[] Marker = Encoding.ASCII.GetBytes("Copr.DENSO2000SSW-");

    public static async Task<RomInspection> InspectAsync(Stream input, string fileName)
    {
        using var buffer = new MemoryStream();
        var chunk = new byte[81920];
        int read;
        while ((read = await input.ReadAsync(chunk)) != 0)
        {
            if (buffer.Length + read > MaxFileSize)
                throw new InvalidDataException("The file exceeds the 32 MB limit.");
            await buffer.WriteAsync(chunk.AsMemory(0, read));
        }
        if (buffer.Length == 0)
            throw new InvalidDataException("The selected file is empty.");
        return Inspect(buffer.ToArray(), fileName);
    }

    private static RomInspection Inspect(byte[] data, string fileName)
    {
        string? Identifier(int offset, int length)
        {
            if (offset > data.Length - length) return null;
            var value = data.AsSpan(offset, length);
            foreach (byte b in value)
                if (!((b >= '0' && b <= '9') || (b >= 'A' && b <= 'Z'))) return null;
            return Encoding.ASCII.GetString(value);
        }

        var strategy = Identifier(0x2000, 8);
        var ids = new List<string>();
        var invalid = 0;
        for (int i = 0; i <= data.Length - Marker.Length; i++)
        {
            if (!data.AsSpan(i, Marker.Length).SequenceEqual(Marker)) continue;
            string? id = Identifier(i + Marker.Length, 9);
            if (id is null) invalid++;
            else if (!ids.Contains(id)) ids.Add(id);
        }
        return new RomInspection(fileName, data.Length, data.Length == ExpectedRomSize,
            strategy, ids, invalid, Convert.ToHexString(SHA256.HashData(data)).ToLowerInvariant());
    }
}
