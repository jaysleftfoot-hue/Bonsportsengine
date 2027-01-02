// BON SPORTS installer, updater and starter in one small program. Built by tools/release/build.sh with the compiler that
// comes with Windows, so it stays within C# 5.
// Not installed yet: it installs. Installed: it looks for a newer release on GitHub, offers it, and starts the games.
// Only files this program put there are ever changed or deleted. Saves are not in this folder at all.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Web.Script.Serialization;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("BON SPORTS")]
[assembly: AssemblyProduct("BON SPORTS")]
[assembly: AssemblyVersion("1.0.0.0")]

/// What a release holds: parts, each one zip file with its checksum.
public class Part { public string name; public string file; public string sha256; public long size; }
public class Release { public string version; public string notes; public List<Part> parts; }
/// What is installed: the checksum of each part, its files, and how the files in mods folders looked when they came.
public class Installed
{
	public string version = "";
	public Dictionary<string, string> parts = new Dictionary<string, string>();
	public Dictionary<string, List<string>> files = new Dictionary<string, List<string>>();
	public Dictionary<string, string> mods = new Dictionary<string, string>();
}
public class Problem : Exception { public Problem(string words) : base(words) { } }

public static class Program
{
	public const string REPO = "@REPO@";
	public const string EXE = "BON SPORTS.exe";
	public const string KEY = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\BonSports";

	[STAThread]
	static int Main(string[] args)
	{
		ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072; // TLS 1.2
		var words = new Dictionary<string, string>();
		foreach (var a in args)
		{
			int cut = a.IndexOf('=');
			words[cut < 0 ? a : a.Substring(0, cut)] = cut < 0 ? "1" : a.Substring(cut + 1);
		}
		string source = "https://api.github.com/repos/" + REPO + "/releases/latest";
		// Another source is only for tests, and only from this computer.
		if (words.ContainsKey("--source") && new Uri(words["--source"]).IsLoopback) source = words["--source"];
		string here = Path.GetDirectoryName(Application.ExecutablePath);
		bool inside = File.Exists(Path.Combine(here, Store.FILE));
		string home = words.ContainsKey("--dir") ? words["--dir"] : inside ? here : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", "BON SPORTS");
		if (words.ContainsKey("--quiet")) return Quiet(new Store(home, source), words);
		bool first;
		using (new Mutex(true, "BonSportsUpdater", out first))
		{
			if (!first) return 0;
			Application.EnableVisualStyles();
			Application.SetCompatibleTextRenderingDefault(false);
			if (words.ContainsKey("--uninstall")) return Remove(new Store(here, source));
			Application.Run(new Window(new Store(home, source), inside));
		}
		return 0;
	}

	/// Without a window, for tests: installs or updates, and says what happened.
	static int Quiet(Store store, Dictionary<string, string> words)
	{
		string said;
		int code = 0;
		try
		{
			if (words.ContainsKey("--uninstall")) { store.Uninstall(); said = "removed"; }
			else
			{
				store.Finish();
				var release = store.Newest();
				var news = store.Needed(release);
				said = store.now.version == release.version && news.Count == 0 ? "up to date " + release.version : "installed " + release.version + ": " + string.Join(", ", news.Select(p => p.name));
				store.Get(release, news, (done, all, what) => { });
			}
		}
		catch (Exception e) { said = "FAILED " + (e is Problem ? e.Message : e.ToString()); code = 1; }
		if (words.ContainsKey("--log")) File.WriteAllText(words["--log"], said);
		return code;
	}

	static int Remove(Store store)
	{
		if (MessageBox.Show("Remove BON SPORTS from this computer?\n\nYour saves and your own mods are kept.", "BON SPORTS", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return 0;
		try
		{
			store.NobodyPlays();
			store.Uninstall();
			Shortcuts(store.home, false, false);
			Registry.CurrentUser.DeleteSubKeyTree(KEY, false);
			MessageBox.Show("BON SPORTS has been removed.", "BON SPORTS");
			// This program can't delete itself while it runs. The folder only goes if nothing is left in it.
			Process.Start(new ProcessStartInfo("cmd.exe", "/c ping -n 3 127.0.0.1 >nul & del \"" + Application.ExecutablePath + "\" & rmdir \"" + store.home + "\"") { CreateNoWindow = true, UseShellExecute = false, WorkingDirectory = Path.GetTempPath() });
			return 0;
		}
		catch (Exception e) { MessageBox.Show(e.Message, "BON SPORTS", MessageBoxButtons.OK, MessageBoxIcon.Warning); return 1; }
	}

	public static void Shortcuts(string home, bool start, bool desktop)
	{
		foreach (var place in new[] { Tuple.Create(Environment.SpecialFolder.Programs, start), Tuple.Create(Environment.SpecialFolder.DesktopDirectory, desktop) })
		{
			string link = Path.Combine(Environment.GetFolderPath(place.Item1), "BON SPORTS.lnk");
			if (!place.Item2) { if (File.Exists(link)) File.Delete(link); continue; }
			dynamic shell = Activator.CreateInstance(Type.GetTypeFromProgID("WScript.Shell"));
			dynamic it = shell.CreateShortcut(link);
			it.TargetPath = Path.Combine(home, EXE);
			it.WorkingDirectory = home;
			it.Save();
		}
	}

	public static void Register(Store store)
	{
		using (var key = Registry.CurrentUser.CreateSubKey(KEY))
		{
			string exe = Path.Combine(store.home, EXE);
			key.SetValue("DisplayName", "BON SPORTS");
			key.SetValue("DisplayVersion", store.now.version);
			key.SetValue("DisplayIcon", exe);
			key.SetValue("InstallLocation", store.home);
			key.SetValue("UninstallString", "\"" + exe + "\" --uninstall");
			key.SetValue("NoModify", 1);
			key.SetValue("NoRepair", 1);
		}
	}
}

/// The folder the games are in, and everything that is done to it.
public class Store
{
	public const string FILE = "installed.json";
	public readonly string home;
	readonly string source;
	public Installed now = new Installed();
	readonly JavaScriptSerializer json = new JavaScriptSerializer { MaxJsonLength = int.MaxValue };
	readonly Dictionary<string, string> links = new Dictionary<string, string>();

	string Work { get { return Path.Combine(home, "update"); } }
	string Ready { get { return Path.Combine(Work, "ready.json"); } }
	string Fresh { get { return Path.Combine(Work, "new"); } }

	public Store(string folder, string from)
	{
		home = Path.GetFullPath(folder).TrimEnd('\\');
		source = from;
		string kept = Path.Combine(home, FILE);
		if (File.Exists(kept)) now = json.Deserialize<Installed>(File.ReadAllText(kept));
	}

	/// The same source with another folder.
	public Store At(string folder) { return new Store(folder, source); }

	/// The newest release and where its files are.
	public Release Newest()
	{
		dynamic it;
		try { it = json.DeserializeObject(Encoding.UTF8.GetString(Load(source))); }
		catch (WebException e)
		{
			var answer = e.Response as HttpWebResponse;
			if (answer != null && answer.StatusCode == HttpStatusCode.NotFound) throw new Problem("There is no release to download, or it isn't open to you.");
			throw new Problem("The newest version could not be looked up. Check the internet connection.");
		}
		links.Clear();
		foreach (var asset in it["assets"]) links[(string)asset["name"]] = (string)asset["browser_download_url"];
		if (!links.ContainsKey("release.json")) throw new Problem("The newest release is not complete yet. Try again later.");
		var release = json.Deserialize<Release>(Encoding.UTF8.GetString(Load(links["release.json"])));
		foreach (var part in release.parts) if (!links.ContainsKey(part.file)) throw new Problem("The newest release is not complete yet. Try again later.");
		return release;
	}

	/// The parts that differ from what is installed.
	public List<Part> Needed(Release release)
	{
		return release.parts.Where(p => !now.parts.ContainsKey(p.name) || now.parts[p.name] != p.sha256).ToList();
	}

	static HttpWebRequest Ask(string url)
	{
		var ask = (HttpWebRequest)WebRequest.Create(url);
		ask.UserAgent = "BonSports-Updater";
		ask.Timeout = 8000;
		ask.ReadWriteTimeout = 30000;
		return ask;
	}

	static byte[] Load(string url)
	{
		using (var got = Ask(url).GetResponse())
		using (var stream = got.GetResponseStream())
		using (var all = new MemoryStream()) { stream.CopyTo(all); return all.ToArray(); }
	}

	static string Sum(string path)
	{
		using (var sha = SHA256.Create()) using (var file = File.OpenRead(path))
			return BitConverter.ToString(sha.ComputeHash(file)).Replace("-", "").ToLowerInvariant();
	}

	/// Windows lets nobody write to a program that runs, so that tells whether a game is open. It gets a few tries, because a
	/// virus scanner can hold a file for a moment too.
	public void NobodyPlays()
	{
		string folder = Path.Combine(home, "runtime");
		if (!Directory.Exists(folder)) return;
		foreach (var exe in Directory.GetFiles(folder, "*.exe"))
			for (int tries = 0; ; tries++)
			{
				try { using (File.Open(exe, FileMode.Open, FileAccess.ReadWrite, FileShare.None)) { } break; }
				catch (Exception e)
				{
					if (!(e is IOException || e is UnauthorizedAccessException)) throw;
					if (tries == 5) throw new Problem("A game is still open. Close it and try again.");
					Thread.Sleep(400);
				}
			}
	}

	/// Loads the parts, checks every one, unpacks them beside the games and only then puts them in place.
	/// If anything fails before that, the installed games are untouched.
	public void Get(Release release, List<Part> parts, Action<long, long, string> tell)
	{
		NobodyPlays();
		Directory.CreateDirectory(Work);
		long all = parts.Sum(p => p.size), done = 0;
		if (new DriveInfo(Path.GetPathRoot(home)).AvailableFreeSpace < all * 4) throw new Problem("There is not enough free space. It needs about " + all * 4 / 1000000 + " MB.");
		if (Directory.Exists(Fresh)) Directory.Delete(Fresh, true);
		foreach (var part in parts)
		{
			string zip = Inside(Work, part.file);
			if (!File.Exists(zip) || Sum(zip) != part.sha256)
			{
				long before = done;
				Fetch(links[part.file], zip, n => tell(before + n, all, "Downloading " + part.name));
				if (Sum(zip) != part.sha256) { File.Delete(zip); throw new Problem("The download of " + part.name + " was damaged. Nothing was changed. Try again."); }
			}
			done += part.size;
			tell(done, all, "Downloading " + part.name);
		}
		var next = new Installed { version = release.version };
		foreach (var part in release.parts)
		{
			next.parts[part.name] = part.sha256;
			if (!parts.Contains(part)) { next.files[part.name] = now.files[part.name]; continue; }
			tell(all, all, "Unpacking " + part.name);
			var list = next.files[part.name] = new List<string>();
			using (var zip = ZipFile.OpenRead(Inside(Work, part.file)))
				foreach (var entry in zip.Entries.Where(e => e.Name != ""))
				{
					string to = Inside(Fresh, entry.FullName);
					Directory.CreateDirectory(Path.GetDirectoryName(to));
					entry.ExtractToFile(to, true);
					list.Add(entry.FullName.Replace('\\', '/'));
				}
		}
		foreach (var list in next.files.Values) foreach (var file in list.Where(IsMod))
		{
			string fresh = Path.Combine(Fresh, file);
			if (File.Exists(fresh)) next.mods[file] = Sum(fresh); else if (now.mods.ContainsKey(file)) next.mods[file] = now.mods[file];
		}
		tell(all, all, "Putting everything in place");
		File.WriteAllText(Ready + ".part", json.Serialize(next));
		File.Move(Ready + ".part", Ready);
		Finish();
	}

	static void Fetch(string url, string to, Action<long> tell)
	{
		try
		{
			using (var got = Ask(url).GetResponse())
			using (var stream = got.GetResponseStream())
			using (var file = File.Create(to))
			{
				var some = new byte[1 << 18];
				long all = 0;
				for (int n; (n = stream.Read(some, 0, some.Length)) > 0;) { file.Write(some, 0, n); all += n; tell(all); }
			}
		}
		catch (WebException) { throw new Problem("The download stopped. Nothing was changed. Check the internet connection and try again."); }
		catch (IOException) { throw new Problem("The download stopped. Nothing was changed. Check the connection and the free space, and try again."); }
	}

	static bool IsMod(string file) { return file.Contains("/mods/"); }

	/// The path of a file in a folder, never outside it.
	static string Inside(string folder, string file)
	{
		string path = Path.GetFullPath(Path.Combine(folder, file));
		if (!path.StartsWith(Path.GetFullPath(folder).TrimEnd('\\') + "\\", StringComparison.OrdinalIgnoreCase)) throw new Problem("The download holds a file with a wrong path.");
		return path;
	}

	/// Puts an unpacked update in place. If the computer stopped halfway, the next start carries on here.
	public void Finish()
	{
		if (!File.Exists(Ready)) return;
		NobodyPlays();
		var next = json.Deserialize<Installed>(File.ReadAllText(Ready));
		foreach (var list in next.files.Values) foreach (var file in list)
		{
			string from = Inside(Fresh, file), to = Inside(home, file);
			if (!File.Exists(from)) continue;
			// A file in a mods folder that the player changed stays as it is.
			if (IsMod(file) && File.Exists(to) && !(now.mods.ContainsKey(file) && now.mods[file] == Sum(to))) { File.Delete(from); continue; }
			Directory.CreateDirectory(Path.GetDirectoryName(to));
			if (File.Exists(to))
			{
				// This program itself can't be overwritten while it runs, but it can be moved aside.
				if (string.Equals(to, Application.ExecutablePath, StringComparison.OrdinalIgnoreCase)) { Forget(to + ".old"); File.Move(to, to + ".old"); }
				else File.Delete(to);
			}
			File.Move(from, to);
		}
		var stays = new HashSet<string>(next.files.Values.SelectMany(l => l), StringComparer.OrdinalIgnoreCase);
		foreach (var file in now.files.Values.SelectMany(l => l).Where(f => !stays.Contains(f)).ToList()) Drop(file);
		string kept = Path.Combine(home, FILE);
		File.WriteAllText(kept + ".part", json.Serialize(next));
		if (File.Exists(kept)) File.Replace(kept + ".part", kept, null); else File.Move(kept + ".part", kept);
		now = next;
		Directory.Delete(Work, true);
	}

	static void Forget(string path) { try { if (File.Exists(path)) File.Delete(path); } catch (Exception) { } }

	public void Tidy() { Forget(Path.Combine(home, Program.EXE) + ".old"); }

	/// Deletes one file this program put there, unless the player changed it, and folders that are empty then.
	void Drop(string file)
	{
		string path = Inside(home, file);
		if (File.Exists(path))
		{
			if (IsMod(file) && !(now.mods.ContainsKey(file) && now.mods[file] == Sum(path))) return;
			if (string.Equals(path, Application.ExecutablePath, StringComparison.OrdinalIgnoreCase)) return;
			File.Delete(path);
		}
		for (string folder = Path.GetDirectoryName(path); folder.Length > home.Length; folder = Path.GetDirectoryName(folder))
		{
			if (!Directory.Exists(folder)) continue;
			if (Directory.EnumerateFileSystemEntries(folder).Any()) break;
			Directory.Delete(folder);
		}
	}

	public void Uninstall()
	{
		foreach (var file in now.files.Values.SelectMany(l => l).ToList()) Drop(file);
		if (Directory.Exists(Work)) Directory.Delete(Work, true);
		Forget(Path.Combine(home, FILE));
		Tidy();
	}

	public void Start()
	{
		string godot = Path.Combine(home, "runtime", "BonSports.exe");
		Process.Start(new ProcessStartInfo(godot, "--path \"" + Path.Combine(home, "launcher") + "\"") { UseShellExecute = false, WorkingDirectory = home });
	}
}

public class Window : Form
{
	static readonly Color BACK = Color.FromArgb(13, 18, 28), INK = Color.FromArgb(237, 242, 250), DIM = Color.FromArgb(158, 176, 199), BLUE = Color.FromArgb(38, 99, 166), GREY = Color.FromArgb(36, 44, 62);
	Store store;
	readonly Label head, text;
	readonly ProgressBar bar;
	readonly Button yes, no, folder;
	readonly CheckBox desktop;
	readonly bool inside;
	Action doYes, doNo;
	bool busy;

	public Window(Store its, bool installed)
	{
		store = its;
		inside = installed;
		Text = "BON SPORTS";
		Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
		AutoScaleDimensions = new SizeF(96, 96);
		AutoScaleMode = AutoScaleMode.Dpi;
		ClientSize = new Size(560, 300);
		FormBorderStyle = FormBorderStyle.FixedSingle;
		MaximizeBox = false;
		StartPosition = FormStartPosition.CenterScreen;
		BackColor = BACK;
		ForeColor = INK;
		Font = new Font("Segoe UI", 10.5f);
		head = new Label { Text = "BON SPORTS", Font = new Font("Segoe UI Semibold", 25f), Location = new Point(28, 18), AutoSize = true };
		text = new Label { Location = new Point(32, 82), Size = new Size(496, 108), ForeColor = DIM };
		bar = new ProgressBar { Location = new Point(34, 198), Size = new Size(492, 14), Maximum = 1000, Visible = false };
		desktop = new CheckBox { Text = "Put a shortcut on the desktop", Checked = true, Location = new Point(35, 194), AutoSize = true, Visible = false };
		yes = Make("", 386, BLUE);
		no = Make("", 236, GREY);
		folder = Make("Other folder...", 34, GREY);
		folder.Click += (o, e) => Choose();
		yes.Click += (o, e) => doYes();
		no.Click += (o, e) => doNo();
		Controls.AddRange(new Control[] { head, text, bar, desktop, yes, no, folder });
		AcceptButton = yes;
		FormClosing += (o, e) => { if (busy) e.Cancel = true; };
		Shown += (o, e) => { if (inside) Look(); else Offer(); };
	}

	static Button Make(string words, int x, Color color)
	{
		var it = new Button { Text = words, Location = new Point(x, 236), Size = new Size(140, 40), FlatStyle = FlatStyle.Flat, BackColor = color, ForeColor = INK, Visible = false };
		it.FlatAppearance.BorderSize = 0;
		return it;
	}

	void Say(string words, string first, Action a, string second, Action b)
	{
		text.Text = words;
		bar.Visible = desktop.Visible = folder.Visible = false;
		yes.Visible = first != null; yes.Text = first; doYes = a;
		no.Visible = second != null; no.Text = second; doNo = b;
	}

	void Offer()
	{
		Say("This installs all seven games and keeps them up to date. No administrator rights are needed.\n\nFolder: " + store.home, "Install", () => Work(true), null, null);
		desktop.Visible = folder.Visible = true;
	}

	void Choose()
	{
		using (var ask = new FolderBrowserDialog { Description = "Where should BON SPORTS go? A folder of that name is made there." })
			if (ask.ShowDialog(this) == DialogResult.OK) { store = store.At(Path.Combine(ask.SelectedPath, "BON SPORTS")); Offer(); }
	}

	void Run(Action work, Action<Exception> then)
	{
		busy = true;
		new Thread(() =>
		{
			Exception wrong = null;
			try { work(); } catch (Exception e) { wrong = e; }
			BeginInvoke((Action)(() => { busy = false; then(wrong); }));
		}) { IsBackground = true }.Start();
	}

	static string Words(Exception e) { return e is Problem ? e.Message : "Something went wrong: " + e.Message; }

	/// Installed: looks for a newer version. Without internet the games simply start.
	void Look()
	{
		Say("Looking for a new version...", null, null, null, null);
		Release release = null;
		List<Part> parts = null;
		Exception offline = null;
		Run(() =>
		{
			store.Tidy();
			store.Finish();
			try { release = store.Newest(); parts = store.Needed(release); } catch (Exception e) { offline = e; }
		}, wrong =>
		{
			if (wrong != null) { Say(Words(wrong), "Try again", Look, "Close", Close); return; }
			if (offline != null || (release.version == store.now.version && parts.Count == 0)) { Play(); return; }
			string notes = string.IsNullOrEmpty(release.notes) ? "" : "\n\n" + release.notes;
			Say("Version " + release.version + " is here (" + Math.Max(1, parts.Sum(p => p.size) / 1000000) + " MB). You have " + store.now.version + "." + notes, "Update", () => Work(false), "Play without", Play);
		});
	}

	void Work(bool fresh)
	{
		bool link = desktop.Checked;
		Say("Starting...", null, null, null, null);
		bar.Visible = true;
		int last = -1;
		string doing = "";
		Run(() =>
		{
			store.Finish();
			var release = store.Newest();
			store.Get(release, store.Needed(release), (done, all, what) =>
			{
				int now = all == 0 ? 1000 : (int)(done * 1000 / all);
				if (now == last && what == doing) return;
				last = now;
				doing = what;
				BeginInvoke((Action)(() => { bar.Value = Math.Min(1000, now); text.Text = what + "...\n\n" + done / 1000000 + " of " + all / 1000000 + " MB"; }));
			});
			Program.Register(store);
		}, wrong =>
		{
			if (wrong != null) { Say(Words(wrong), "Try again", () => Work(fresh), inside ? "Play without" : "Close", inside ? (Action)Play : Close); return; }
			if (fresh) try { Program.Shortcuts(store.home, true, link); } catch (Exception) { }
			Say(fresh ? "Everything is installed." : "You have the newest version now.", "Play", Play, "Close", Close);
		});
	}

	void Play()
	{
		try { store.Start(); Close(); }
		catch (Exception e) { Say(Words(e), "Close", Close, null, null); }
	}
}
