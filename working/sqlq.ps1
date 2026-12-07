# Runs a SQL file against working/brightloop.db (read-only) using Windows' built-in winsqlite3.dll.
# Usage: powershell -File working\sqlq.ps1 path\to\query.sql
param([Parameter(Mandatory=$true)][string]$SqlFile,
      [string]$DbPath)
# PowerShell 5.1 leaves $PSScriptRoot empty inside param defaults, so set the default here.
if (-not $DbPath) { $DbPath = Join-Path $PSScriptRoot 'brightloop.db' }

Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Text;
public static class SqlQ {
  [DllImport("winsqlite3.dll")] static extern int sqlite3_open_v2(byte[] f, out IntPtr db, int flags, IntPtr vfs);
  [DllImport("winsqlite3.dll")] static extern int sqlite3_prepare_v2(IntPtr db, byte[] sql, int n, out IntPtr st, IntPtr tail);
  [DllImport("winsqlite3.dll")] static extern int sqlite3_step(IntPtr st);
  [DllImport("winsqlite3.dll")] static extern int sqlite3_column_count(IntPtr st);
  [DllImport("winsqlite3.dll")] static extern IntPtr sqlite3_column_name(IntPtr st, int i);
  [DllImport("winsqlite3.dll")] static extern IntPtr sqlite3_column_text(IntPtr st, int i);
  [DllImport("winsqlite3.dll")] static extern IntPtr sqlite3_errmsg(IntPtr db);
  [DllImport("winsqlite3.dll")] static extern int sqlite3_finalize(IntPtr st);
  [DllImport("winsqlite3.dll")] static extern int sqlite3_close(IntPtr db);
  static byte[] Z(string s) { return Encoding.UTF8.GetBytes(s + "\0"); }
  static string S(IntPtr p) { if (p == IntPtr.Zero) return ""; int n = 0; while (Marshal.ReadByte(p, n) != 0) n++; var b = new byte[n]; Marshal.Copy(p, b, 0, n); return Encoding.UTF8.GetString(b); }
  public static string Run(string file, string sql) {
    IntPtr db; if (sqlite3_open_v2(Z(file), out db, 1 /* READONLY */, IntPtr.Zero) != 0) throw new Exception("cannot open " + file);
    try {
      IntPtr st; if (sqlite3_prepare_v2(db, Z(sql), -1, out st, IntPtr.Zero) != 0) throw new Exception(S(sqlite3_errmsg(db)));
      var sb = new StringBuilder(); int c = sqlite3_column_count(st);
      for (int i = 0; i < c; i++) sb.Append(i > 0 ? "\t" : "").Append(S(sqlite3_column_name(st, i)));
      sb.Append("\n");
      int rc; while ((rc = sqlite3_step(st)) == 100) { for (int i = 0; i < c; i++) sb.Append(i > 0 ? "\t" : "").Append(S(sqlite3_column_text(st, i))); sb.Append("\n"); }
      sqlite3_finalize(st); if (rc != 101) throw new Exception(S(sqlite3_errmsg(db)));
      return sb.ToString();
    } finally { sqlite3_close(db); }
  }
}
'@
[SqlQ]::Run((Resolve-Path $DbPath).Path, (Get-Content -Raw -Encoding UTF8 $SqlFile))
