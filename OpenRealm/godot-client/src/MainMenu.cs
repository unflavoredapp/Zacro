using Godot;
using System;

public partial class MainMenu : CanvasLayer
{
    [Signal] public delegate void PlayRequestedEventHandler(string ip, string username);

    private LineEdit _usernameInput = null!;
    private VBoxContainer _menuBox = null!;
    private Label _statusLabel = null!;

    public override void _Ready()
    {
        var panel = new Panel();
        panel.SetAnchorsPreset(Control.LayoutPreset.FullRect);
        panel.SelfModulate = new Color(0, 0, 0, 0.8f);
        AddChild(panel);

        _menuBox = new VBoxContainer();
        _menuBox.SetAnchorsPreset(Control.LayoutPreset.Center);
        _menuBox.CustomMinimumSize = new Godot.Vector2(300, 200);
        panel.AddChild(_menuBox);

        var title = new Label();
        title.Text = "OpenRealm";
        title.HorizontalAlignment = HorizontalAlignment.Center;
        title.AddThemeFontSizeOverride("font_size", 32);
        _menuBox.AddChild(title);

        var subtitle = new Label();
        subtitle.Text = "Godot multiplayer client";
        subtitle.HorizontalAlignment = HorizontalAlignment.Center;
        subtitle.Modulate = new Color(0.7f, 0.85f, 0.8f);
        _menuBox.AddChild(subtitle);

        _menuBox.AddChild(new Control { CustomMinimumSize = new Godot.Vector2(0, 20) });

        var userLabel = new Label { Text = "Username:" };
        _menuBox.AddChild(userLabel);

        _usernameInput = new LineEdit();
        _usernameInput.Text = "Wanderer_" + GD.Randi() % 1000;
        _menuBox.AddChild(_usernameInput);

        var ipLabel = new Label { Text = "Server IP:" };
        _menuBox.AddChild(ipLabel);

        var ipInput = new LineEdit();
        ipInput.Text = "127.0.0.1";
        ipInput.PlaceholderText = "127.0.0.1";
        _menuBox.AddChild(ipInput);

        _menuBox.AddChild(new Control { CustomMinimumSize = new Godot.Vector2(0, 20) });

        var btnLocal = new Button { Text = "Play" };
        btnLocal.Pressed += () =>
        {
            var ip = string.IsNullOrWhiteSpace(ipInput.Text) ? "127.0.0.1" : ipInput.Text.Trim();
            EmitSignal(SignalName.PlayRequested, ip, _usernameInput.Text);
        };
        _menuBox.AddChild(btnLocal);

        var btnEditor = new Button { Text = "Map Editor" };
        btnEditor.Pressed += () => GetTree().ChangeSceneToFile("res://scenes/MapEditor.tscn");
        _menuBox.AddChild(btnEditor);

        _statusLabel = new Label();
        _statusLabel.HorizontalAlignment = HorizontalAlignment.Center;
        _statusLabel.Modulate = Colors.Red;
        _menuBox.AddChild(_statusLabel);
    }

    public void ShowError(string error)
    {
        _statusLabel.Text = error;
        Visible = true;
    }
}
