using Godot;
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using LastLight.Common;
using Vector2 = Godot.Vector2;

/// <summary>
/// Godot port of the OpenRealm web map editor (paint tiles, spawns, portals, save JSON).
/// </summary>
public partial class MapEditor : Node2D
{
	private enum Tool
	{
		Paint,
		Erase,
		PlayerSpawn,
		EnemySpawn,
		Portal,
		Spawner,
		Fill,
		Pan,
	}

	private World _world = null!;
	private Node2D _markers = null!;
	private Camera2D _camera = null!;
	private CanvasLayer _ui = null!;
	private ItemList _mapList = null!;
	private Label _status = null!;
	private Label _brushLabel = null!;
	private OptionButton _tilePicker = null!;
	private OptionButton _enemyPicker = null!;
	private OptionButton _portalTargetPicker = null!;
	private SpinBox _brushSize = null!;
	private LineEdit _nameEdit = null!;
	private SpinBox _widthSpin = null!;
	private SpinBox _heightSpin = null!;

	private MapDocument _doc = MapDocument.CreateBlank("map_new", "New Map", 32, 32);
	private Tool _tool = Tool.Paint;
	private TileType _brushTile = TileType.Grass;
	private bool _painting;
	private bool _panning;
	private Godot.Vector2 _panLast;
	private string _dataPath = "";
	private readonly Dictionary<string, MapDocument> _maps = new();
	private bool _dirty;

	public override void _Ready()
	{
		_dataPath = ProjectSettings.GlobalizePath("res://Data");
		GameDataManager.Load(_dataPath);
		foreach (var kv in GameDataManager.Maps)
			_maps[kv.Key] = kv.Value;

		_world = new World { Name = "World" };
		AddChild(_world);

		_markers = new Node2D { Name = "Markers", ZIndex = 10 };
		AddChild(_markers);

		_camera = new Camera2D
		{
			Name = "Camera",
			Position = new Vector2(512, 512),
			Zoom = new Vector2(0.75f, 0.75f),
		};
		AddChild(_camera);
		_camera.MakeCurrent();

		BuildUi();
		RefreshMapList();
		if (_maps.Count > 0)
			LoadDocument(_maps.Values.First());
		else
			NewMap();
	}

	public override void _UnhandledInput(InputEvent @event)
	{
		if (@event is InputEventMouseButton mb)
		{
			if (mb.ButtonIndex == MouseButton.Middle || (_tool == Tool.Pan && mb.ButtonIndex == MouseButton.Left))
			{
				_panning = mb.Pressed;
				_panLast = mb.Position;
				GetViewport().SetInputAsHandled();
				return;
			}

			if (mb.ButtonIndex == MouseButton.WheelUp && mb.Pressed)
			{
				_camera.Zoom *= 1.1f;
				GetViewport().SetInputAsHandled();
				return;
			}
			if (mb.ButtonIndex == MouseButton.WheelDown && mb.Pressed)
			{
				_camera.Zoom *= 0.9f;
				GetViewport().SetInputAsHandled();
				return;
			}

			if (mb.ButtonIndex == MouseButton.Left)
			{
				_painting = mb.Pressed;
				if (mb.Pressed)
					ApplyToolAtMouse();
				GetViewport().SetInputAsHandled();
			}
		}
		else if (@event is InputEventMouseMotion mm)
		{
			if (_panning)
			{
				var delta = (mm.Position - _panLast) / _camera.Zoom;
				_camera.Position -= delta;
				_panLast = mm.Position;
				GetViewport().SetInputAsHandled();
			}
			else if (_painting && (_tool == Tool.Paint || _tool == Tool.Erase))
			{
				ApplyToolAtMouse();
			}
		}
		else if (@event is InputEventKey key && key.Pressed && !key.Echo)
		{
			if (key.Keycode == Key.S && key.CtrlPressed) { SaveCurrent(); GetViewport().SetInputAsHandled(); }
			if (key.Keycode == Key.G) { SetTool(Tool.Paint); GetViewport().SetInputAsHandled(); }
			if (key.Keycode == Key.E) { SetTool(Tool.Erase); GetViewport().SetInputAsHandled(); }
			if (key.Keycode == Key.F) { SetTool(Tool.Fill); GetViewport().SetInputAsHandled(); }
			if (key.Keycode == Key.Space) { SetTool(Tool.Pan); GetViewport().SetInputAsHandled(); }
		}
	}

	private void BuildUi()
	{
		_ui = new CanvasLayer { Name = "UI" };
		AddChild(_ui);

		var root = new MarginContainer();
		root.SetAnchorsPreset(Control.LayoutPreset.FullRect);
		root.AddThemeConstantOverride("margin_left", 8);
		root.AddThemeConstantOverride("margin_top", 8);
		root.AddThemeConstantOverride("margin_right", 8);
		root.AddThemeConstantOverride("margin_bottom", 8);
		_ui.AddChild(root);

		var hbox = new HBoxContainer();
		hbox.SetAnchorsPreset(Control.LayoutPreset.FullRect);
		root.AddChild(hbox);

		var left = new VBoxContainer { CustomMinimumSize = new Vector2(260, 0) };
		hbox.AddChild(left);

		var title = new Label { Text = "Map Editor" };
		title.AddThemeFontSizeOverride("font_size", 22);
		left.AddChild(title);
		left.AddChild(new Label { Text = "OpenRealm → Godot port", Modulate = new Color(0.7f, 0.85f, 0.8f) });

		_mapList = new ItemList { CustomMinimumSize = new Vector2(0, 160), SizeFlagsVertical = Control.SizeFlags.ExpandFill };
		_mapList.ItemSelected += OnMapSelected;
		left.AddChild(_mapList);

		var mapBtns = new HBoxContainer();
		left.AddChild(mapBtns);
		AddButton(mapBtns, "New", NewMap);
		AddButton(mapBtns, "Save", SaveCurrent);
		AddButton(mapBtns, "Delete", DeleteCurrent);

		left.AddChild(new Label { Text = "Name" });
		_nameEdit = new LineEdit();
		_nameEdit.TextChanged += (t) => { _doc.Name = t; _dirty = true; };
		left.AddChild(_nameEdit);

		var sizeRow = new HBoxContainer();
		left.AddChild(sizeRow);
		sizeRow.AddChild(new Label { Text = "W" });
		_widthSpin = new SpinBox { MinValue = 8, MaxValue = 256, Value = 32, Rounded = true };
		sizeRow.AddChild(_widthSpin);
		sizeRow.AddChild(new Label { Text = "H" });
		_heightSpin = new SpinBox { MinValue = 8, MaxValue = 256, Value = 32, Rounded = true };
		sizeRow.AddChild(_heightSpin);
		AddButton(sizeRow, "Resize", () =>
		{
			_doc.Resize((int)_widthSpin.Value, (int)_heightSpin.Value);
			_dirty = true;
			RedrawAll();
			SetStatus($"Resized to {_doc.Width}x{_doc.Height}");
		});

		left.AddChild(new HSeparator());
		left.AddChild(new Label { Text = "Brush tile" });
		_tilePicker = new OptionButton();
		foreach (TileType t in Enum.GetValues(typeof(TileType)))
			_tilePicker.AddItem(t.ToString(), (int)t);
		_tilePicker.ItemSelected += (idx) => _brushTile = (TileType)_tilePicker.GetItemId((int)idx);
		left.AddChild(_tilePicker);

		var brushRow = new HBoxContainer();
		left.AddChild(brushRow);
		brushRow.AddChild(new Label { Text = "Size" });
		_brushSize = new SpinBox { MinValue = 1, MaxValue = 10, Value = 1, Rounded = true };
		brushRow.AddChild(_brushSize);

		left.AddChild(new Label { Text = "Tools" });
		var tools = new GridContainer { Columns = 2 };
		left.AddChild(tools);
		AddButton(tools, "Paint (G)", () => SetTool(Tool.Paint));
		AddButton(tools, "Erase (E)", () => SetTool(Tool.Erase));
		AddButton(tools, "Fill (F)", () => SetTool(Tool.Fill));
		AddButton(tools, "Pan (Space)", () => SetTool(Tool.Pan));
		AddButton(tools, "Player Spawn", () => SetTool(Tool.PlayerSpawn));
		AddButton(tools, "Enemy Spawn", () => SetTool(Tool.EnemySpawn));
		AddButton(tools, "Portal", () => SetTool(Tool.Portal));
		AddButton(tools, "Spawner", () => SetTool(Tool.Spawner));

		left.AddChild(new Label { Text = "Enemy brush" });
		_enemyPicker = new OptionButton();
		foreach (var e in GameDataManager.Enemies.Values)
			_enemyPicker.AddItem(e.Name, _enemyPicker.ItemCount);
		if (_enemyPicker.ItemCount == 0)
			_enemyPicker.AddItem("enemy_goblin");
		left.AddChild(_enemyPicker);

		left.AddChild(new Label { Text = "Portal target room" });
		_portalTargetPicker = new OptionButton();
		foreach (var room in GameDataManager.Rooms.Values)
			_portalTargetPicker.AddItem($"{room.Name} ({room.Id})");
		if (_portalTargetPicker.ItemCount == 0)
		{
			_portalTargetPicker.AddItem("room_nexus");
			_portalTargetPicker.AddItem("room_forest");
			_portalTargetPicker.AddItem("room_dungeon");
		}
		left.AddChild(_portalTargetPicker);

		_brushLabel = new Label { Text = "Tool: Paint" };
		left.AddChild(_brushLabel);
		_status = new Label { Text = "Ready", AutowrapMode = TextServer.AutowrapMode.Word };
		left.AddChild(_status);

		AddButton(left, "Register as Room", RegisterAsRoom);
		AddButton(left, "Back to Menu", () => GetTree().ChangeSceneToFile("res://scenes/Main.tscn"));

		// Spacer so map canvas gets the rest of the screen (clicks pass through empty area)
		var canvasPad = new Control { MouseFilter = Control.MouseFilterEnum.Ignore, SizeFlagsHorizontal = Control.SizeFlags.ExpandFill };
		hbox.AddChild(canvasPad);
	}

	private static void AddButton(Node parent, string text, Action action)
	{
		var b = new Button { Text = text, SizeFlagsHorizontal = Control.SizeFlags.ExpandFill };
		b.Pressed += action;
		parent.AddChild(b);
	}

	private void SetTool(Tool tool)
	{
		_tool = tool;
		_brushLabel.Text = $"Tool: {tool} | Tile: {_brushTile}";
	}

	private void SetStatus(string msg) => _status.Text = msg;

	private void RefreshMapList()
	{
		_mapList.Clear();
		foreach (var id in _maps.Keys.OrderBy(k => k))
			_mapList.AddItem(id);
	}

	private void OnMapSelected(long index)
	{
		var id = _mapList.GetItemText((int)index);
		if (_maps.TryGetValue(id, out var map))
			LoadDocument(CloneMap(map));
	}

	private void NewMap()
	{
		string id = $"map_{DateTime.UtcNow:yyyyMMdd_HHmmss}";
		LoadDocument(MapDocument.CreateBlank(id, "New Map", 32, 32));
		_dirty = true;
		SetStatus($"Created {id}");
	}

	private void LoadDocument(MapDocument doc)
	{
		_doc = doc;
		_nameEdit.Text = doc.Name;
		_widthSpin.Value = doc.Width;
		_heightSpin.Value = doc.Height;
		_dirty = false;
		RedrawAll();
		_camera.Position = new Vector2(doc.Width * 16f, doc.Height * 16f);
		SetStatus($"Loaded {doc.Id} ({doc.Width}x{doc.Height})");
	}

	private void RedrawAll()
	{
		var wm = new WorldManager();
		wm.LoadStatic(_doc);
		_world.Generate(wm, _doc.Width, _doc.Height);
		RedrawMarkers();
	}

	private void RedrawMarkers()
	{
		foreach (var child in _markers.GetChildren())
			child.QueueFree();

		int tile = _doc.TileSize > 0 ? _doc.TileSize : 32;
		foreach (var p in _doc.PlayerSpawns)
			AddMarker(p.X, p.Y, tile, new Color(0.2f, 0.6f, 1f), "P");
		foreach (var e in _doc.EnemySpawns)
			AddMarker(e.X, e.Y, tile, new Color(0.9f, 0.25f, 0.25f), "E");
		foreach (var p in _doc.StaticPortals)
			AddMarker(p.X, p.Y, tile, new Color(0.2f, 0.9f, 0.75f), "O");
		foreach (var s in _doc.SpawnerPlacements)
			AddMarker(s.X, s.Y, tile, new Color(0.95f, 0.75f, 0.2f), "S");
	}

	private void AddMarker(int x, int y, int tile, Color color, string label)
	{
		var node = new Node2D { Position = new Vector2(x * tile + tile / 2f, y * tile + tile / 2f) };
		var poly = new Polygon2D
		{
			Polygon = new Vector2[]
			{
				new(-8, -8), new(8, -8), new(8, 8), new(-8, 8)
			},
			Color = color,
		};
		node.AddChild(poly);
		var text = new Label
		{
			Text = label,
			Position = new Vector2(-5, -8),
			Modulate = Colors.Black,
		};
		node.AddChild(text);
		_markers.AddChild(node);
	}

	private Vector2I MouseTile()
	{
		var world = GetGlobalMousePosition();
		int tile = _doc.TileSize > 0 ? _doc.TileSize : 32;
		return new Vector2I(Mathf.FloorToInt(world.X / tile), Mathf.FloorToInt(world.Y / tile));
	}

	private void ApplyToolAtMouse()
	{
		var cell = MouseTile();
		if (cell.X < 0 || cell.Y < 0 || cell.X >= _doc.Width || cell.Y >= _doc.Height)
			return;

		switch (_tool)
		{
			case Tool.Paint:
				PaintBrush(cell, _brushTile);
				break;
			case Tool.Erase:
				PaintBrush(cell, TileType.Grass);
				break;
			case Tool.Fill:
				FloodFill(cell, _doc.GetTile(cell.X, cell.Y), _brushTile);
				RedrawAll();
				_dirty = true;
				break;
			case Tool.PlayerSpawn:
				_doc.PlayerSpawns.RemoveAll(p => p.X == cell.X && p.Y == cell.Y);
				_doc.PlayerSpawns.Add(new MapPoint { X = cell.X, Y = cell.Y });
				_dirty = true;
				RedrawMarkers();
				break;
			case Tool.EnemySpawn:
				_doc.EnemySpawns.RemoveAll(p => p.X == cell.X && p.Y == cell.Y);
				_doc.EnemySpawns.Add(new EnemySpawnPoint
				{
					X = cell.X,
					Y = cell.Y,
					EnemyId = SelectedEnemyId(),
				});
				_dirty = true;
				RedrawMarkers();
				break;
			case Tool.Portal:
				_doc.StaticPortals.RemoveAll(p => p.X == cell.X && p.Y == cell.Y);
				_doc.StaticPortals.Add(new PortalPoint
				{
					X = cell.X,
					Y = cell.Y,
					TargetRoomId = SelectedPortalTarget(),
					Name = SelectedPortalTarget(),
				});
				_dirty = true;
				RedrawMarkers();
				break;
			case Tool.Spawner:
				_doc.SpawnerPlacements.RemoveAll(p => p.X == cell.X && p.Y == cell.Y);
				_doc.SpawnerPlacements.Add(new MapPoint { X = cell.X, Y = cell.Y });
				_dirty = true;
				RedrawMarkers();
				break;
		}
	}

	private void PaintBrush(Vector2I center, TileType type)
	{
		int r = Math.Max(1, (int)_brushSize.Value);
		for (int dy = -r + 1; dy < r; dy++)
		for (int dx = -r + 1; dx < r; dx++)
		{
			if (dx * dx + dy * dy > (r - 1) * (r - 1)) continue;
			int x = center.X + dx;
			int y = center.Y + dy;
			if (x < 0 || y < 0 || x >= _doc.Width || y >= _doc.Height) continue;
			_doc.SetTile(x, y, type);
			_world.SetCellFromType(new Vector2I(x, y), type);
		}
		_dirty = true;
	}

	private void FloodFill(Vector2I start, TileType from, TileType to)
	{
		if (from == to) return;
		var q = new Queue<Vector2I>();
		q.Enqueue(start);
		var seen = new HashSet<Vector2I> { start };
		while (q.Count > 0)
		{
			var c = q.Dequeue();
			if (_doc.GetTile(c.X, c.Y) != from) continue;
			_doc.SetTile(c.X, c.Y, to);
			foreach (var n in new[] { c + Vector2I.Left, c + Vector2I.Right, c + Vector2I.Up, c + Vector2I.Down })
			{
				if (n.X < 0 || n.Y < 0 || n.X >= _doc.Width || n.Y >= _doc.Height) continue;
				if (seen.Add(n)) q.Enqueue(n);
			}
		}
	}

	private string SelectedEnemyId()
	{
		int idx = _enemyPicker.Selected;
		if (idx < 0) return "enemy_goblin";
		var name = _enemyPicker.GetItemText(idx);
		var match = GameDataManager.Enemies.Values.FirstOrDefault(e => e.Name == name);
		return match?.Id ?? name;
	}

	private string SelectedPortalTarget()
	{
		int idx = _portalTargetPicker.Selected;
		if (idx < 0) return "room_nexus";
		var text = _portalTargetPicker.GetItemText(idx);
		int l = text.LastIndexOf('(');
		int r = text.LastIndexOf(')');
		if (l >= 0 && r > l) return text.Substring(l + 1, r - l - 1);
		return text;
	}

	private void SaveCurrent()
	{
		_doc.Name = _nameEdit.Text;
		_doc.Width = (int)_widthSpin.Value;
		_doc.Height = (int)_heightSpin.Value;
		if (string.IsNullOrWhiteSpace(_doc.Id))
			_doc.Id = $"map_{DateTime.UtcNow:yyyyMMdd_HHmmss}";

		var mapsDir = Path.Combine(_dataPath, "Maps");
		Directory.CreateDirectory(mapsDir);
		var path = Path.Combine(mapsDir, $"{_doc.Id}.json");
		File.WriteAllText(path, JsonSerializer.Serialize(_doc, GameDataManager.JsonOptions));

		// Keep Common Data in sync when running from the repo checkout.
		var commonMaps = Path.GetFullPath(Path.Combine(_dataPath, "..", "..", "LastLight.Common", "Data", "Maps"));
		if (Directory.Exists(Path.GetDirectoryName(commonMaps)!))
		{
			Directory.CreateDirectory(commonMaps);
			File.Copy(path, Path.Combine(commonMaps, $"{_doc.Id}.json"), true);
		}

		_maps[_doc.Id] = CloneMap(_doc);
		GameDataManager.Maps[_doc.Id] = CloneMap(_doc);
		_dirty = false;
		RefreshMapList();
		SetStatus($"Saved {_doc.Id} → {path}");
	}

	private void DeleteCurrent()
	{
		if (string.IsNullOrWhiteSpace(_doc.Id)) return;
		_maps.Remove(_doc.Id);
		GameDataManager.Maps.Remove(_doc.Id);
		var path = Path.Combine(_dataPath, "Maps", $"{_doc.Id}.json");
		if (File.Exists(path)) File.Delete(path);
		RefreshMapList();
		if (_maps.Count > 0) LoadDocument(CloneMap(_maps.Values.First()));
		else NewMap();
		SetStatus("Deleted map");
	}

	private void RegisterAsRoom()
	{
		SaveCurrent();
		var room = new RoomData
		{
			Id = _doc.Id.StartsWith("room_") ? _doc.Id : $"room_{_doc.Id}",
			Name = _doc.Name,
			Width = _doc.Width,
			Height = _doc.Height,
			Style = WorldManager.GenerationStyle.Static,
			MapId = _doc.Id,
			AllowedEnemies = _doc.AllowedEnemies?.Length > 0
				? _doc.AllowedEnemies
				: _doc.EnemySpawns.Select(e => e.EnemyId).Distinct().ToArray(),
			SpawnerCount = _doc.SpawnerPlacements.Count,
		};
		GameDataManager.Rooms[room.Id] = room;
		GameDataManager.SaveRooms(_dataPath);

		var commonRooms = Path.GetFullPath(Path.Combine(_dataPath, "..", "..", "LastLight.Common", "Data", "Rooms.json"));
		if (File.Exists(Path.Combine(_dataPath, "Rooms.json")) && Directory.Exists(Path.GetDirectoryName(commonRooms)!))
			File.Copy(Path.Combine(_dataPath, "Rooms.json"), commonRooms, true);

		// Refresh portal target list
		_portalTargetPicker.Clear();
		foreach (var r in GameDataManager.Rooms.Values)
			_portalTargetPicker.AddItem($"{r.Name} ({r.Id})");

		SetStatus($"Registered room {room.Id} (Static → Map {_doc.Id})");
	}

	private static MapDocument CloneMap(MapDocument src)
	{
		var json = JsonSerializer.Serialize(src, GameDataManager.JsonOptions);
		return JsonSerializer.Deserialize<MapDocument>(json, GameDataManager.JsonOptions)!;
	}
}
