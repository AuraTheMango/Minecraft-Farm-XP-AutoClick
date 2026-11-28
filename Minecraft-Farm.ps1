param([switch]$Check, [switch]$SelfTest)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$source = @'
using System;
using System.Text;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Drawing;
using System.Windows.Forms;

namespace FarmXP {
public static class Native {
    public delegate bool EnumProc(IntPtr h, IntPtr p);
    [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr p);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
    [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll", SetLastError=true)] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    [DllImport("user32.dll", SetLastError=true)] public static extern bool RegisterHotKey(IntPtr h, int id, uint mods, uint key);
    [DllImport("user32.dll")] public static extern bool UnregisterHotKey(IntPtr h, int id);
    [StructLayout(LayoutKind.Sequential)] public struct Rect { public int L,T,R,B; }
    [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out Rect r);
    public static string Class(IntPtr h) { var s = new StringBuilder(256); GetClassName(h,s,256); return s.ToString(); }
}
public class Target {
    public IntPtr Handle; public uint Pid; public string ClassName; public string Title;
    public override string ToString() { return Title + "  [" + Pid + "]"; }
    public bool Valid() {
        uint p; Native.GetWindowThreadProcessId(Handle,out p);
        return Native.IsWindow(Handle) && p == Pid && Native.Class(Handle) == ClassName;
    }
}
public class MainForm : Form {
    ComboBox targets = new ComboBox(); NumericUpDown delay = new NumericUpDown();
    Button refresh = new Button(), toggle = new Button();
    Label status = new Label(), counter = new Label(), keys = new Label();
    Timer timer = new Timer(); Stopwatch clock = Stopwatch.StartNew();
    Target target; bool running, down, hotkeyOK, stopkeyOK;
    long nextClick, releaseAt, count; IntPtr position;
    public MainForm() {
        Text="Minecraft | Farm XP"; ClientSize=new Size(540,400);
        FormBorderStyle=FormBorderStyle.FixedSingle; MaximizeBox=false;
        StartPosition=FormStartPosition.CenterScreen;
        BackColor=Color.FromArgb(24,28,34); ForeColor=Color.WhiteSmoke;
        Font=new Font("Segoe UI",10); AutoScaleMode=AutoScaleMode.Dpi;
        Label title=LabelAt("FARM XP",24,20,490,36); title.Font=new Font("Segoe UI",20,FontStyle.Bold);
        LabelAt("Clic gauche en arriere-plan / Minecraft Java",26,63,490,24);
        LabelAt("Fenetre du jeu",26,101,350,22);
        targets.SetBounds(26,127,365,30); targets.DropDownStyle=ComboBoxStyle.DropDownList;
        Controls.Add(targets);
        refresh.Text="Actualiser"; refresh.SetBounds(400,125,112,32); Controls.Add(refresh);
        LabelAt("Delai entre les frappes (ms)",26,174,280,25);
        delay.SetBounds(344,173,168,30); delay.Minimum=100; delay.Maximum=10000;
        delay.Increment=50; delay.Value=800; Controls.Add(delay);
        toggle.Text="Demarrer  /  F6"; toggle.SetBounds(26,219,486,43);
        toggle.BackColor=Color.FromArgb(73,153,105); toggle.ForeColor=Color.White;
        toggle.FlatStyle=FlatStyle.Flat; Controls.Add(toggle);
        status=LabelAt("Arrete",26,277,486,26); counter=LabelAt("Frappes envoyees : 0",26,306,486,23);
        keys=LabelAt("F6 : marche/arret    |    F8 : arret",26,338,486,23);
        LabelAt("F3 + P dans le jeu ; garder sa fenetre non reduite.",26,368,490,22).Font=new Font("Segoe UI",9);
        refresh.Click += delegate { RefreshTargets(); };
        toggle.Click += delegate { Toggle(); };
        timer.Interval=20; timer.Tick += delegate { TickClicks(); };
        Shown += delegate {
            hotkeyOK=Native.RegisterHotKey(Handle,1,0x4000,0x75);
            stopkeyOK=Native.RegisterHotKey(Handle,2,0x4000,0x77);
            keys.Text=(hotkeyOK ? "F6 : marche/arret" : "F6 indisponible : utiliser le bouton") +
                (stopkeyOK ? "  |  F8 : arret" : "  |  F8 indisponible");
            RefreshTargets();
        };
        FormClosing += delegate { Stop("Arrete"); Native.UnregisterHotKey(Handle,1); Native.UnregisterHotKey(Handle,2); timer.Dispose(); };
    }
    Label LabelAt(string s,int x,int y,int w,int h) {
        var l=new Label(); l.Text=s; l.SetBounds(x,y,w,h); Controls.Add(l); return l;
    }
    void RefreshTargets() {
        targets.Items.Clear();
        Native.EnumWindows(delegate(IntPtr h,IntPtr unused) {
            string cls=Native.Class(h);
            if (!Native.IsWindowVisible(h) || (cls!="GLFW30" && cls!="LWJGL")) return true;
            uint pid; Native.GetWindowThreadProcessId(h,out pid);
            try {
                string name=Process.GetProcessById((int)pid).ProcessName;
                if (!name.Equals("javaw",StringComparison.OrdinalIgnoreCase) && !name.Equals("java",StringComparison.OrdinalIgnoreCase)) return true;
                var title=new StringBuilder(512); Native.GetWindowText(h,title,512);
                targets.Items.Add(new Target { Handle=h, Pid=pid, ClassName=cls, Title=title.ToString() });
            } catch (ArgumentException) {} catch (System.ComponentModel.Win32Exception) {}
            return true;
        },IntPtr.Zero);
        if (targets.Items.Count>0) { targets.SelectedIndex=0; status.Text="Pret - selectionne la bonne fenetre"; }
        else status.Text="Aucun jeu Java detecte. Lance Minecraft puis Actualiser.";
    }
    void Toggle() {
        if (running) { Stop("Arrete"); return; }
        target=targets.SelectedItem as Target;
        if (target==null || !target.Valid()) { status.Text="Choisis une fenetre Minecraft valide."; return; }
        if (Native.IsIconic(target.Handle)) { status.Text="Restaure la fenetre du jeu avant de demarrer."; return; }
        running=true; count=0; nextClick=clock.ElapsedMilliseconds;
        targets.Enabled=false; refresh.Enabled=false; delay.Enabled=false;
        toggle.Text="Arreter  /  F6"; status.Text="Actif - clics envoyes au jeu";
        counter.Text="Frappes envoyees : 0"; timer.Start();
    }
    bool Release() {
        if (!down) return true;
        down=false;
        return target!=null && target.Valid() && Native.PostMessage(target.Handle,0x202,IntPtr.Zero,position);
    }
    void Stop(string message) {
        timer.Stop(); running=false;
        bool released=Release();
        targets.Enabled=true; refresh.Enabled=true; delay.Enabled=true;
        toggle.Text="Demarrer  /  F6";
        status.Text=released ? message : "Relachement refuse : clique puis relache dans le jeu.";
    }
    void TickClicks() {
        if (!running) return;
        if (!target.Valid()) { Stop("Jeu ferme : arret automatique."); return; }
        if (Native.IsIconic(target.Handle)) { Stop("Fenetre reduite : arret automatique."); return; }
        long now=clock.ElapsedMilliseconds;
        if (down) {
            if (now>=releaseAt) {
                if (!Release()) { Stop("Clic refuse par Windows."); return; }
                count++; counter.Text="Frappes envoyees : " + count;
            }
            return;
        }
        if (now<nextClick) return;
        Native.Rect rect;
        if (!Native.GetClientRect(target.Handle,out rect)) { Stop("Impossible de lire la fenetre."); return; }
        int x=Math.Max(0,(rect.R-rect.L)/2), y=Math.Max(0,(rect.B-rect.T)/2);
        position=new IntPtr(((y & 0xffff)<<16) | (x & 0xffff));
        if (!Native.PostMessage(target.Handle,0x201,new IntPtr(1),position)) { Stop("Clic refuse par Windows (droits du jeu ?)."); return; }
        down=true; releaseAt=now+50; nextClick=now+(int)delay.Value;
    }
    protected override void WndProc(ref Message m) {
        if (m.Msg==0x312) {
            if (m.WParam.ToInt32()==1) Toggle();
            if (m.WParam.ToInt32()==2) Stop("Arrete avec F8");
        }
        base.WndProc(ref m);
    }
}
public class Probe : Form {
    public int Presses, Releases;
    protected override void WndProc(ref Message m) {
        if(m.Msg==0x201) { Presses++; return; }
        if(m.Msg==0x202) { Releases++; return; }
        base.WndProc(ref m);
    }
}
public static class App {
    public static void Run() { Application.EnableVisualStyles(); Application.Run(new MainForm()); }
    public static void Test() {
        using(var form=new MainForm()) { var h=form.Handle; if(h==IntPtr.Zero) throw new Exception("UI handle missing"); }
        using(var probe=new Probe()) {
            var h=probe.Handle; IntPtr before=Native.GetForegroundWindow();
            if(!Native.PostMessage(h,0x201,new IntPtr(1),IntPtr.Zero)) throw new Exception("Down failed");
            Application.DoEvents();
            if(!Native.PostMessage(h,0x202,IntPtr.Zero,IntPtr.Zero)) throw new Exception("Up failed");
            Application.DoEvents();
            if(probe.Presses!=1 || probe.Releases!=1) throw new Exception("Messages not received");
            if(before!=Native.GetForegroundWindow()) throw new Exception("Focus changed");
        }
    }
}
}
'@
Add-Type -TypeDefinition $source -ReferencedAssemblies System.Windows.Forms,System.Drawing
if ($Check) { Write-Output 'Compilation OK'; exit 0 }
if ($SelfTest) { [FarmXP.App]::Test(); Write-Output 'UI and background mouse messages OK; foreground unchanged'; exit 0 }
[FarmXP.App]::Run()
