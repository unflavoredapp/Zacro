using System;
using System.Collections.Generic;

namespace LastLight.Common;

/// <summary>
/// Static map document — OpenRealm map-editor port format.
/// Tiles are row-major TileType ints. Coordinates for placements are tile indices.
/// </summary>
public class MapDocument
{
    public string Id { get; set; } = "";
    public string Name { get; set; } = "";
    public int Width { get; set; } = 32;
    public int Height { get; set; } = 32;
    public int TileSize { get; set; } = 32;
    /// <summary>Height rows, each Width ints (TileType).</summary>
    public int[][] Tiles { get; set; } = Array.Empty<int[]>();
    public List<MapPoint> PlayerSpawns { get; set; } = new();
    public List<EnemySpawnPoint> EnemySpawns { get; set; } = new();
    public List<PortalPoint> StaticPortals { get; set; } = new();
    public List<MapPoint> SpawnerPlacements { get; set; } = new();
    public string[] AllowedEnemies { get; set; } = Array.Empty<string>();

    public static MapDocument CreateBlank(string id, string name, int width, int height, TileType fill = TileType.Grass)
    {
        var tiles = new int[height][];
        for (int y = 0; y < height; y++)
        {
            tiles[y] = new int[width];
            for (int x = 0; x < width; x++)
            {
                bool border = x == 0 || y == 0 || x == width - 1 || y == height - 1;
                tiles[y][x] = (int)(border ? TileType.Wall : fill);
            }
        }
        return new MapDocument
        {
            Id = id,
            Name = name,
            Width = width,
            Height = height,
            Tiles = tiles,
            PlayerSpawns = new List<MapPoint> { new() { X = width / 2, Y = height / 2 } },
        };
    }

    public TileType[,] ToTileGrid()
    {
        var grid = new TileType[Width, Height];
        for (int y = 0; y < Height; y++)
        {
            var row = (Tiles != null && y < Tiles.Length) ? Tiles[y] : null;
            for (int x = 0; x < Width; x++)
            {
                int v = (row != null && x < row.Length) ? row[x] : (int)TileType.Grass;
                grid[x, y] = IsValidTile(v) ? (TileType)v : TileType.Grass;
            }
        }
        return grid;
    }

    public void SetTile(int x, int y, TileType type)
    {
        if (x < 0 || y < 0 || x >= Width || y >= Height) return;
        EnsureTiles();
        Tiles[y][x] = (int)type;
    }

    public TileType GetTile(int x, int y)
    {
        if (x < 0 || y < 0 || x >= Width || y >= Height) return TileType.Wall;
        EnsureTiles();
        int v = Tiles[y][x];
        return IsValidTile(v) ? (TileType)v : TileType.Grass;
    }

    private static bool IsValidTile(int v) => v >= 0 && v <= (int)TileType.Sand;

    public void Resize(int newW, int newH, TileType fill = TileType.Grass)
    {
        var next = new int[newH][];
        for (int y = 0; y < newH; y++)
        {
            next[y] = new int[newW];
            for (int x = 0; x < newW; x++)
            {
                if (Tiles != null && y < Tiles.Length && Tiles[y] != null && x < Tiles[y].Length)
                    next[y][x] = Tiles[y][x];
                else
                    next[y][x] = (int)fill;
            }
        }
        Width = newW;
        Height = newH;
        Tiles = next;
    }

    private void EnsureTiles()
    {
        if (Tiles == null || Tiles.Length != Height)
        {
            var blank = CreateBlank(Id, Name, Width, Height);
            Tiles = blank.Tiles;
            return;
        }
        for (int y = 0; y < Height; y++)
        {
            if (Tiles[y] == null || Tiles[y].Length != Width)
            {
                var row = new int[Width];
                for (int x = 0; x < Width; x++)
                    row[x] = (Tiles[y] != null && x < Tiles[y].Length) ? Tiles[y][x] : (int)TileType.Grass;
                Tiles[y] = row;
            }
        }
    }
}

public class MapPoint
{
    public int X { get; set; }
    public int Y { get; set; }
}

public class EnemySpawnPoint
{
    public int X { get; set; }
    public int Y { get; set; }
    public string EnemyId { get; set; } = "enemy_goblin";
}

public class PortalPoint
{
    public int X { get; set; }
    public int Y { get; set; }
    public string TargetRoomId { get; set; } = "room_nexus";
    public string Name { get; set; } = "Portal";
}
