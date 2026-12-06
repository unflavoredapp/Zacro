using System;
using System.Collections.Generic;
using System.IO;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace LastLight.Common;

public class ItemData {
    public string Id { get; set; } = "";
    public ItemCategory Category { get; set; }
    public string Name { get; set; } = "";
    public int StatBonus { get; set; }
    public WeaponType WeaponType { get; set; }
}

public class EnemyData {
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public int MaxHealth { get; set; }
    public int BaseDamage { get; set; }
    public float Speed { get; set; }
    public string SpecialAbility { get; set; } = "";
}

public class RoomData {
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public int Width { get; set; }
    public int Height { get; set; }
    public WorldManager.GenerationStyle Style { get; set; }
    public string[] AllowedEnemies { get; set; } = Array.Empty<string>();
    public int SpawnerCount { get; set; } = 15;
    /// <summary>When Style is Static, load tiles/placements from Maps/{MapId}.json (defaults to Id).</summary>
    public string MapId { get; set; } = "";
}

public class ClassStats {
    public int Hp { get; set; }
    public int Mp { get; set; }
    public int Str { get; set; }
    public int Dex { get; set; }
    public int Spd { get; set; }
    public int Vit { get; set; }
    public int Wis { get; set; }
    public int Def { get; set; }
}

public class ClassData {
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public string Description { get; set; } = "";
    public ClassStats BaseStats { get; set; } = new();
    public string StartingWeapon { get; set; } = "";
    public string StartingArmor { get; set; } = "";
}

public static class GameDataManager {
    public static Dictionary<string, ItemData> Items { get; private set; } = new();
    public static Dictionary<string, EnemyData> Enemies { get; private set; } = new();
    public static Dictionary<string, RoomData> Rooms { get; private set; } = new();
    public static Dictionary<string, ClassData> Classes { get; private set; } = new();
    public static Dictionary<string, MapDocument> Maps { get; private set; } = new();
    public static string DataDirectory { get; private set; } = "";

    public static JsonSerializerOptions JsonOptions { get; } = CreateJsonOptions();

    private static JsonSerializerOptions CreateJsonOptions()
    {
        var options = new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true,
            WriteIndented = true,
            DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
        };
        options.Converters.Add(new JsonStringEnumConverter());
        return options;
    }

    public static void Load(string dataDirectory) {
        // Fallback for 'dotnet run' which might set the working directory to the project root
        string resolvedPath = dataDirectory;
        if (!Directory.Exists(resolvedPath)) {
            resolvedPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, dataDirectory);
        }
        DataDirectory = resolvedPath;

        Items.Clear();
        Enemies.Clear();
        Rooms.Clear();
        Classes.Clear();
        Maps.Clear();

        if (File.Exists(Path.Combine(resolvedPath, "Items.json"))) {
            var itemsList = JsonSerializer.Deserialize<List<ItemData>>(File.ReadAllText(Path.Combine(resolvedPath, "Items.json")), JsonOptions);
            if (itemsList != null) foreach (var item in itemsList) Items[item.Id] = item;
        }
        if (File.Exists(Path.Combine(resolvedPath, "Enemies.json"))) {
            var enemiesList = JsonSerializer.Deserialize<List<EnemyData>>(File.ReadAllText(Path.Combine(resolvedPath, "Enemies.json")), JsonOptions);
            if (enemiesList != null) foreach (var enemy in enemiesList) Enemies[enemy.Id] = enemy;
        }
        if (File.Exists(Path.Combine(resolvedPath, "Rooms.json"))) {
            var roomsList = JsonSerializer.Deserialize<List<RoomData>>(File.ReadAllText(Path.Combine(resolvedPath, "Rooms.json")), JsonOptions);
            if (roomsList != null) foreach (var room in roomsList) Rooms[room.Id] = room;
        }
        if (File.Exists(Path.Combine(resolvedPath, "Classes.json"))) {
            var classesList = JsonSerializer.Deserialize<List<ClassData>>(File.ReadAllText(Path.Combine(resolvedPath, "Classes.json")), JsonOptions);
            if (classesList != null) foreach (var cls in classesList) Classes[cls.Id] = cls;
        }

        LoadMaps(resolvedPath);

        Console.WriteLine($"[GameDataManager] Loaded {Items.Count} items, {Enemies.Count} enemies, {Rooms.Count} rooms, {Classes.Count} classes, {Maps.Count} maps. (Path: {resolvedPath})");
    }

    public static void LoadMaps(string resolvedPath)
    {
        Maps.Clear();
        var mapsDir = Path.Combine(resolvedPath, "Maps");
        if (!Directory.Exists(mapsDir)) return;
        foreach (var file in Directory.GetFiles(mapsDir, "*.json"))
        {
            try
            {
                var map = JsonSerializer.Deserialize<MapDocument>(File.ReadAllText(file), JsonOptions);
                if (map == null || string.IsNullOrWhiteSpace(map.Id)) continue;
                Maps[map.Id] = map;
            }
            catch (Exception ex)
            {
                Console.WriteLine($"[GameDataManager] Failed to load map {file}: {ex.Message}");
            }
        }
    }

    public static MapDocument? GetMapForRoom(RoomData room)
    {
        var mapId = string.IsNullOrWhiteSpace(room.MapId) ? room.Id : room.MapId;
        return Maps.TryGetValue(mapId, out var map) ? map : null;
    }

    public static void SaveMap(MapDocument map, string? resolvedPath = null)
    {
        var root = resolvedPath ?? DataDirectory;
        if (string.IsNullOrWhiteSpace(root))
            throw new InvalidOperationException("GameDataManager has no data directory set.");
        var mapsDir = Path.Combine(root, "Maps");
        Directory.CreateDirectory(mapsDir);
        var path = Path.Combine(mapsDir, $"{map.Id}.json");
        File.WriteAllText(path, JsonSerializer.Serialize(map, JsonOptions));
        Maps[map.Id] = map;
    }

    public static void SaveRooms(string? resolvedPath = null)
    {
        var root = resolvedPath ?? DataDirectory;
        var path = Path.Combine(root, "Rooms.json");
        var list = new List<RoomData>(Rooms.Values);
        File.WriteAllText(path, JsonSerializer.Serialize(list, JsonOptions));
    }
}