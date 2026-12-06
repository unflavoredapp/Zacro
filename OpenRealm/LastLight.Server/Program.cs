using System.Diagnostics;
using LastLight.Server;
using LastLight.Common;

string dataPath = ResolveDataPath();
Console.WriteLine($"[Server] Loading game data from {dataPath}");
GameDataManager.Load(dataPath);
DatabaseManager.Initialize();

var server = new ServerNetworking(5000);
server.Start();

Console.WriteLine("[Server] Running... (Press Ctrl+C to stop)");

bool isRunning = true;
Console.CancelKeyPress += (s, e) => { e.Cancel = true; isRunning = false; };
AppDomain.CurrentDomain.ProcessExit += (s, e) => isRunning = false;

Globals.Stopwatch.Start();

while (isRunning)
{
    float dt = (float)Globals.Stopwatch.Elapsed.TotalSeconds;
    server.PollEvents();
    server.Update(dt - Globals.LastTime);
    Globals.LastTime = dt;
    Thread.Sleep(5); 
}

server.Stop();
Console.WriteLine("[Server] Stopped.");

static string ResolveDataPath()
{
    string[] candidates =
    {
        "Data",
        Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "Data"),
        Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "..", "..", "..", "LastLight.Common", "Data")),
        Path.GetFullPath(Path.Combine(AppContext.BaseDirectory, "..", "..", "..", "..", "godot-client", "Data")),
        Path.GetFullPath(Path.Combine(Directory.GetCurrentDirectory(), "..", "LastLight.Common", "Data")),
        Path.GetFullPath(Path.Combine(Directory.GetCurrentDirectory(), "..", "godot-client", "Data")),
    };
    foreach (var c in candidates)
    {
        if (Directory.Exists(c) && File.Exists(Path.Combine(c, "Rooms.json")))
            return c;
    }
    return "Data";
}

namespace LastLight.Server {
    public static class Globals {
        public static Stopwatch Stopwatch = new Stopwatch();
        public static float LastTime = 0f;
    }
}
