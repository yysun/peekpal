// Built with the Windows .NET Framework compiler. Emit metadata only, using ASCII
// transport so Godot need not guess the console code page for Unicode paths.
using System;
using System.IO;
using System.Security.AccessControl;
using System.Text;
using System.Runtime.InteropServices;
using System.Security.Principal;
using Microsoft.Win32.SafeHandles;

static class Inventory {
    [StructLayout(LayoutKind.Sequential)]
    struct Info {
        public uint attributes;
        public System.Runtime.InteropServices.ComTypes.FILETIME created, accessed, written;
        public uint volume, sizeHigh, sizeLow, links, indexHigh, indexLow;
    }

    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool GetFileInformationByHandle(SafeFileHandle handle, out Info info);

    static readonly SecurityIdentifier user = WindowsIdentity.GetCurrent().User;

    static void Visit(string folder, string mode) {
        foreach (string path in Directory.EnumerateFileSystemEntries(folder)) {
            try {
                FileAttributes flags = File.GetAttributes(path);
                if ((flags & FileAttributes.ReparsePoint) != 0) continue;
                if ((flags & FileAttributes.Directory) != 0) { if (mode == "codex") Visit(path, mode); continue; }
                if (mode == "readme") {
                    if (!Path.GetFileName(path).StartsWith("README",StringComparison.OrdinalIgnoreCase)) continue;
                } else if (!path.EndsWith(".jsonl", StringComparison.OrdinalIgnoreCase)) continue;
                using (var file = new FileStream(path, FileMode.Open, FileAccess.Read,
                                                FileShare.ReadWrite | FileShare.Delete)) {
                    Info info;
                    if (!GetFileInformationByHandle(file.SafeFileHandle, out info)) throw new IOException();
                    if (info.links != 1) continue;
                    if (mode == "readme") {
                        Console.WriteLine(Convert.ToBase64String(Encoding.UTF8.GetBytes(path.Replace('\\','/'))));
                        continue;
                    }
                    if (!user.Equals(file.GetAccessControl().GetOwner(typeof(SecurityIdentifier)))) continue;
                    long write = ((long)info.written.dwHighDateTime << 32) | (uint)info.written.dwLowDateTime;
                    string id = info.volume + "-" + info.indexHigh + "-" + info.indexLow;
                    Console.WriteLine("{0} {1} {2} {3}", id, file.Length, write,
                        Convert.ToBase64String(System.Text.Encoding.UTF8.GetBytes(path.Replace('\\','/'))));
                }
            } catch (FileNotFoundException) {
                // A session was archived during enumeration.
            } catch (DirectoryNotFoundException) { }
        }
    }

    // Existing folders are never repaired by broadening or rewriting their ACL.
    static bool Private(FileSystemSecurity acl) {
        if (!user.Equals(acl.GetOwner(typeof(SecurityIdentifier)))) return false;
        bool allowed = false;
        foreach (FileSystemAccessRule rule in acl.GetAccessRules(true,true,typeof(SecurityIdentifier))) {
            if (rule.AccessControlType != AccessControlType.Allow) continue;
            SecurityIdentifier sid = (SecurityIdentifier)rule.IdentityReference;
            if (sid.Equals(user)) allowed = true;
            else if (!sid.IsWellKnown(WellKnownSidType.LocalSystemSid) &&
                     !sid.IsWellKnown(WellKnownSidType.BuiltinAdministratorsSid)) return false;
        }
        return allowed;
    }

    static void CheckParents(DirectoryInfo dir) {
        for (; dir != null; dir = dir.Parent) {
            try {
                if ((File.GetAttributes(dir.FullName) & FileAttributes.ReparsePoint) != 0)
                    throw new UnauthorizedAccessException();
            } catch (FileNotFoundException) { }
              catch (DirectoryNotFoundException) { }
        }
    }

    // Windows ships SQLite. Open the optional server story database read-only.
    const string Sqlite = "winsqlite3.dll";
    [DllImport(Sqlite)] static extern int sqlite3_open_v2(byte[] path, out IntPtr db, int flags, IntPtr vfs);
    [DllImport(Sqlite)] static extern int sqlite3_close(IntPtr db);
    [DllImport(Sqlite)] static extern int sqlite3_exec(IntPtr db, byte[] sql, Row callback, IntPtr arg, IntPtr error);
    delegate int Row(IntPtr data, int count, IntPtr values, IntPtr names);
    static int Story(string path, string sql) {
        IntPtr db;
        int rc = sqlite3_open_v2(Encoding.UTF8.GetBytes(path + "\0"), out db, 1, IntPtr.Zero);
        try {
            if (rc != 0) return 1;
            return sqlite3_exec(db,Encoding.UTF8.GetBytes(sql + "\0"),delegate(IntPtr data,int n,IntPtr values,IntPtr names) {
                if (n == 1) Console.Write(Marshal.PtrToStringAnsi(Marshal.ReadIntPtr(values)));
                return 0;
            },IntPtr.Zero,IntPtr.Zero);
        } finally { sqlite3_close(db); }
    }

    static string Decode(string data) { return Encoding.UTF8.GetString(Convert.FromBase64String(data)); }

    static bool PrivateFile(string path) {
        CheckParents(new DirectoryInfo(path));
        using (var file = new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite)) {
            Info info;
            return GetFileInformationByHandle(file.SafeFileHandle,out info) && info.links == 1 &&
                   Private(file.GetAccessControl());
        }
    }

    static int Main(string[] args) {
        try {
            string mode = args[0], path = Decode(args[1]);
            if (path.Length < 3 || path.Substring(1,2) != ":/" ||
                new DriveInfo(path.Substring(0,1)).DriveType != DriveType.Fixed) return 1;
            var dir = new DirectoryInfo(path);
            CheckParents(dir);
            if (mode == "codex" || mode == "claude" || mode == "readme") {
                try { File.GetAttributes(path); }
                catch (FileNotFoundException) { return 0; }
                catch (DirectoryNotFoundException) { return 0; }
                Visit(path,mode);
                return 0;
            }
            if (mode == "mkdir") {
                var acl = new DirectorySecurity();
                acl.SetAccessRuleProtection(true,false);
                acl.AddAccessRule(new FileSystemAccessRule(user,FileSystemRights.FullControl,
                    InheritanceFlags.ContainerInherit | InheritanceFlags.ObjectInherit,
                    PropagationFlags.None,AccessControlType.Allow));
                if (!dir.Exists) dir.Create(acl);
            }
            if (mode == "mkdir" || mode == "directory") {
                if (!Private(dir.GetAccessControl())) return 1;
                if (mode == "mkdir") {
                    string temp = Path.Combine(path,Path.GetRandomFileName());
                    using (var file = new FileStream(temp,FileMode.CreateNew,FileAccess.Write)) {
                        if (!Private(file.GetAccessControl())) return 1;
                    }
                    Console.Write(Path.GetFileName(temp));
                }
                return 0;
            }
            if (mode == "replace") {
                string temp = Decode(args[2]);
                if (Path.GetDirectoryName(temp) != Path.GetDirectoryName(path) ||
                    !Private(dir.Parent.GetAccessControl()) || !PrivateFile(temp)) return 1;
                if (File.Exists(path)) {
                    if (!PrivateFile(path)) return 1;
                    File.Replace(temp,path,null);
                } else File.Move(temp,path);
                return 0;
            }
            if (!PrivateFile(path)) return 1;
            if (mode == "story") return Story(path,Decode(args[2]));
            return mode == "file" ? 0 : 1;
        } catch (Exception) { return 1; }
    }
}
