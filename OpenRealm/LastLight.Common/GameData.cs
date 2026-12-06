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

    public static void Load(string dataDirectory) {
        var options = new JsonSerializerOptions { PropertyNameCaseInsensitive = true };
        options.Converters.Add(new JsonStringEnumConverter());

        // Fallback for 'dotnet run' which might set the working directory to the project root
        string resolvedPath = dataDirectory;
        if (!Directory.Exists(resolvedPath)) {
            resolvedPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, dataDirectory);
        }

        Items.Clear();
        Enemies.Clear();
        Rooms.Clear();
        Classes.Clear();

        if (File.Exists(Path.Combine(resolvedPath, "Items.json"))) {
            var itemsList = JsonSerializer.Deserialize<List<ItemData>>(File.ReadAllText(Path.Combine(resolvedPath, "Items.json")), options);
            if (itemsList != null) foreach (var item in itemsList) Items[item.Id] = item;
        }
        if (File.Exists(Path.Combine(resolvedPath, "Enemies.json"))) {
            var enemiesList = JsonSerializer.Deserialize<List<EnemyData>>(File.ReadAllText(Path.Combine(resolvedPath, "Enemies.json")), options);
            if (enemiesList != null) foreach (var enemy in enemiesList) Enemies[enemy.Id] = enemy;
        }
        if (File.Exists(Path.Combine(resolvedPath, "Rooms.json"))) {
            var roomsList = JsonSerializer.Deserialize<List<RoomData>>(File.ReadAllText(Path.Combine(resolvedPath, "Rooms.json")), options);
            if (roomsList != null) foreach (var room in roomsList) Rooms[room.Id] = room;
        }
        if (File.Exists(Path.Combine(resolvedPath, "Classes.json"))) {
            var classesList = JsonSerializer.Deserialize<List<ClassData>>(File.ReadAllText(Path.Combine(resolvedPath, "Classes.json")), options);
            if (classesList != null) foreach (var cls in classesList) Classes[cls.Id] = cls;
        }

        Console.WriteLine($"[GameDataManager] Loaded {Items.Count} items, {Enemies.Count} enemies, {Rooms.Count} rooms, {Classes.Count} classes. (Path: {resolvedPath})");
    }
}