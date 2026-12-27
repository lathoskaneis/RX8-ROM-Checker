using System.Text.Json;
using System.Text.Json.Serialization;
using Avalonia;

namespace Rx8.RomChecker;

internal static class Program
{
    [STAThread]
    public static int Main(string[] args)
    {
        if (args.Length == 2 && args[0] == "--inspect-json")
        {
            try
            {
                if (Directory.Exists(args[1]))
                    throw new ArgumentException("Choose a regular file, not a folder.");
                using var input = File.OpenRead(args[1]);
                var result = RomInspector.InspectAsync(input, Path.GetFileName(args[1])).GetAwaiter().GetResult();
                Console.WriteLine(JsonSerializer.Serialize(result, new JsonSerializerOptions(JsonSerializerDefaults.Web)
                {
                    DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
                }));
                return 0;
            }
            catch (Exception ex) when (ex is IOException or InvalidDataException or UnauthorizedAccessException or ArgumentException)
            {
                Console.Error.WriteLine($"Error: {ex.Message}");
                return 1;
            }
        }

        BuildAvaloniaApp().StartWithClassicDesktopLifetime(args);
        return 0;
    }

    public static AppBuilder BuildAvaloniaApp() => AppBuilder.Configure<App>().UsePlatformDetect().LogToTrace();
}
