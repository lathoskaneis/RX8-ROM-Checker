using Avalonia.Controls;
using Avalonia.Input;
using Avalonia.Interactivity;
using Avalonia.Platform.Storage;

namespace Rx8.RomChecker;

public partial class MainWindow : Window
{
    private int _request;

    public MainWindow()
    {
        InitializeComponent();
        ChooseButton.Click += ChooseFile;
        DropArea.AddHandler(DragDrop.DragOverEvent, DragOver);
        DropArea.AddHandler(DragDrop.DropEvent, Drop);
    }

    private async void ChooseFile(object? sender, RoutedEventArgs e)
    {
        try
        {
            var files = await StorageProvider.OpenFilePickerAsync(new FilePickerOpenOptions
            {
                Title = "Choose a ROM file",
                AllowMultiple = false,
                FileTypeFilter = [new FilePickerFileType("ROM files") { Patterns = ["*.bin", "*.BIN"] },
                                  FilePickerFileTypes.All]
            });
            if (files.Count == 1) await ShowFileAsync(files[0]);
        }
        catch (Exception ex) when (ex is IOException or UnauthorizedAccessException or InvalidOperationException)
        {
            ShowError(ex.Message);
        }
    }

    private void DragOver(object? sender, DragEventArgs e)
    {
        var items = e.DataTransfer.TryGetFiles();
        e.DragEffects = items is { Length: 1 } && items[0] is IStorageFile
            ? DragDropEffects.Copy : DragDropEffects.None;
        e.Handled = true;
    }

    private async void Drop(object? sender, DragEventArgs e)
    {
        e.Handled = true;
        var items = e.DataTransfer.TryGetFiles();
        if (items is not { Length: 1 } || items[0] is not IStorageFile file)
        {
            ShowError("Drop one file at a time.");
            return;
        }
        await ShowFileAsync(file);
    }

    private async Task ShowFileAsync(IStorageFile file)
    {
        int request = ++_request;
        try
        {
            await using var stream = await file.OpenReadAsync();
            var rom = await RomInspector.InspectAsync(stream, file.Name);
            if (request != _request) return;
            string size = rom.ExpectedSize ? "512 KiB (expected size)" : "unexpected size; expected 512 KiB";
            string cal = rom.CalibrationIDs.Count == 0 ? "Not found" : string.Join(", ", rom.CalibrationIDs);
            Result.Text = $"File:             {rom.FileName}\n" +
                          $"Size:             {rom.SizeBytes} bytes — {size}\n" +
                          $"Strategy ID:      {rom.StrategyID ?? "Not found"}\n" +
                          $"Calibration ID:   {cal}\n" +
                          $"SHA-256:          {rom.Sha256}";
            var warnings = new List<string> { "Offline and read-only. Checksum is not checked." };
            if (!rom.ExpectedSize) warnings.Add("IDs on an unexpected-size file may be unrelated.");
            if (rom.CalibrationIDs.Count > 1) warnings.Add("Multiple calibration IDs found; verify manually.");
            if (rom.InvalidCalibrationMarkers > 0) warnings.Add("Malformed or incomplete calibration marker found.");
            warnings.Add("Identification does not confirm ECU compatibility or flash safety.");
            Status.Text = string.Join("\n", warnings);
        }
        catch (Exception ex) when (ex is IOException or InvalidDataException or UnauthorizedAccessException or ArgumentException)
        {
            if (request == _request) ShowError(ex.Message);
        }
    }

    private void ShowError(string message)
    {
        _request++;
        Result.Text = $"Unable to inspect file:\n{message}";
        Status.Text = "Offline and read-only. Checksum is not checked.";
    }
}
