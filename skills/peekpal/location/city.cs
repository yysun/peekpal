using System;
using System.Device.Location;
using System.Globalization;

class City {
    static int Main() {
        using (var watcher = new GeoCoordinateWatcher(GeoPositionAccuracy.Default)) {
            if (!watcher.TryStart(false, TimeSpan.FromSeconds(45)) ||
                watcher.Permission != GeoPositionPermission.Granted) return 1;
            var fix = watcher.Position;
            var point = fix.Location;
            if (point.IsUnknown || !(point.HorizontalAccuracy <= 20000) ||
                (DateTimeOffset.UtcNow - fix.Timestamp).Duration().TotalMinutes > 5) return 1;
            Console.WriteLine(string.Format(CultureInfo.InvariantCulture, "{0:F1} {1:F1}", point.Latitude, point.Longitude));
            return 0;
        }
    }
}
