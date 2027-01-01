// A winexe has no console of its own. Start Node without allocating one either.
using System;
using System.Diagnostics;
using System.IO;

static class Desktop {
    static int Main(string[] args) {
        if (args.Length != 3 || args[1] != "--yes") return 2;
        string node = Path.Combine(args[0], "node.exe");
        string npx = Path.Combine(args[0], "node_modules", "npm", "bin", "npx-cli.js");
        var start = new ProcessStartInfo(node, "\"" + npx + "\" --yes \"" + args[2] + "\"") {
            WorkingDirectory = AppDomain.CurrentDomain.BaseDirectory,
            UseShellExecute = false,
            CreateNoWindow = true
        };
        using (var child = Process.Start(start)) {
            return child == null ? 1 : 0;
        }
    }
}
