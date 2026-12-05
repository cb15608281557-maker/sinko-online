using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

namespace SinkoOnline
{
    internal struct PixelRect
    {
        public int X, Y, W, H;
        public bool IsCutout;
        public PixelRect(int x, int y, int w, int h, bool cutout)
        {
            X = x; Y = y; W = w; H = h; IsCutout = cutout;
        }
    }

    internal struct Obstacle
    {
        public float X;
        public int Width;
        public int Height;
        public bool IsFiles;
    }

    internal struct GroundDot
    {
        public float X;
        public float YOffset;
        public float Width;
    }

    internal static class NativeMethods
    {
        public const int WS_EX_LAYERED = 0x00080000;
        public const int WS_EX_TOPMOST = 0x00000008;
        public const int WS_EX_TOOLWINDOW = 0x00000080;
        public const byte AC_SRC_OVER = 0x00;
        public const byte AC_SRC_ALPHA = 0x01;
        public const int ULW_ALPHA = 0x00000002;
        public static readonly IntPtr HWND_BROADCAST = new IntPtr(0xFFFF);

        [StructLayout(LayoutKind.Sequential)]
        public struct POINT { public int x; public int y; }

        [StructLayout(LayoutKind.Sequential)]
        public struct SIZE { public int cx; public int cy; }

        [StructLayout(LayoutKind.Sequential, Pack = 1)]
        public struct BLENDFUNCTION
        {
            public byte BlendOp;
            public byte BlendFlags;
            public byte SourceConstantAlpha;
            public byte AlphaFormat;
        }

        [DllImport("user32.dll", SetLastError = true)]
        public static extern bool UpdateLayeredWindow(
            IntPtr hwnd, IntPtr hdcDst, ref POINT pptDst, ref SIZE psize,
            IntPtr hdcSrc, ref POINT pprSrc, int crKey, ref BLENDFUNCTION pblend, int dwFlags);

        [DllImport("user32.dll", SetLastError = true)]
        public static extern IntPtr GetDC(IntPtr hWnd);

        [DllImport("user32.dll", SetLastError = true)]
        public static extern int ReleaseDC(IntPtr hWnd, IntPtr hDC);

        [DllImport("gdi32.dll", SetLastError = true)]
        public static extern IntPtr CreateCompatibleDC(IntPtr hDC);

        [DllImport("gdi32.dll", SetLastError = true)]
        public static extern bool DeleteDC(IntPtr hdc);

        [DllImport("gdi32.dll", SetLastError = true)]
        public static extern IntPtr SelectObject(IntPtr hDC, IntPtr hObject);

        [DllImport("gdi32.dll", SetLastError = true)]
        public static extern bool DeleteObject(IntPtr hObject);

        [DllImport("gdi32.dll")]
        public static extern uint GetPixel(IntPtr hdc, int nXPos, int nYPos);

        [DllImport("user32.dll", CharSet = CharSet.Auto)]
        public static extern int RegisterWindowMessage(string lpString);

        [DllImport("user32.dll", CharSet = CharSet.Auto)]
        public static extern bool PostMessage(IntPtr hwnd, int msg, IntPtr wparam, IntPtr lparam);

        [DllImport("user32.dll")]
        public static extern bool SetProcessDPIAware();

        public static void ApplyBitmap(Form form, Bitmap bmp)
        {
            if (form.IsDisposed || !form.IsHandleCreated) return;
            IntPtr screenDc = GetDC(IntPtr.Zero);
            IntPtr memDc = CreateCompatibleDC(screenDc);
            IntPtr hBitmap = IntPtr.Zero;
            IntPtr oldBitmap = IntPtr.Zero;
            try
            {
                hBitmap = bmp.GetHbitmap(Color.FromArgb(0));
                oldBitmap = SelectObject(memDc, hBitmap);
                SIZE size = new SIZE { cx = bmp.Width, cy = bmp.Height };
                POINT pointSource = new POINT { x = 0, y = 0 };
                POINT topPos = new POINT { x = form.Left, y = form.Top };
                BLENDFUNCTION blend = new BLENDFUNCTION
                {
                    BlendOp = AC_SRC_OVER,
                    BlendFlags = 0,
                    SourceConstantAlpha = 255,
                    AlphaFormat = AC_SRC_ALPHA
                };
                UpdateLayeredWindow(form.Handle, screenDc, ref topPos, ref size, memDc, ref pointSource, 0, ref blend, ULW_ALPHA);
            }
            finally
            {
                ReleaseDC(IntPtr.Zero, screenDc);
                if (hBitmap != IntPtr.Zero)
                {
                    SelectObject(memDc, oldBitmap);
                    DeleteObject(hBitmap);
                }
                DeleteDC(memDc);
            }
        }

        public static bool SamplePixelRgb(int x, int y, out float r, out float g, out float b)
        {
            r = 0.14f; g = 0.18f; b = 0.14f;
            IntPtr hdc = GetDC(IntPtr.Zero);
            if (hdc == IntPtr.Zero) return false;
            try
            {
                uint c = GetPixel(hdc, x, y);
                if (c == 0xFFFFFFFF) return false;
                r = (c & 0xFF) / 255.0f;
                g = ((c >> 8) & 0xFF) / 255.0f;
                b = ((c >> 16) & 0xFF) / 255.0f;
                return true;
            }
            finally
            {
                ReleaseDC(IntPtr.Zero, hdc);
            }
        }
    }

    internal static class Sprites
    {
        public static readonly PixelRect[] Frame1 = new PixelRect[]
        {
            new PixelRect(26, 0, 2, 4, false), new PixelRect(28, 2, 2, 2, false),
            new PixelRect(38, 0, 2, 4, false), new PixelRect(36, 2, 2, 2, false),
            new PixelRect(24, 5, 2, 2, false),
            new PixelRect(26, 4, 12, 8, false),
            new PixelRect(38, 6, 4, 6, false),
            new PixelRect(41, 11, 2, 2, false), new PixelRect(39, 12, 2, 2, false),
            new PixelRect(22, 9, 6, 6, false),
            new PixelRect(8, 13, 18, 9, false),
            new PixelRect(6, 15, 2, 6, false),
            new PixelRect(4, 13, 3, 2, false), new PixelRect(2, 15, 3, 3, false), new PixelRect(0, 18, 3, 4, false),
            new PixelRect(8, 22, 3, 5, false), new PixelRect(6, 27, 3, 5, false), new PixelRect(4, 32, 3, 4, false),
            new PixelRect(13, 22, 2, 6, false), new PixelRect(14, 28, 3, 4, false),
            new PixelRect(21, 22, 3, 5, false), new PixelRect(24, 27, 3, 5, false), new PixelRect(26, 32, 3, 4, false),
            new PixelRect(18, 22, 2, 6, false), new PixelRect(19, 28, 2, 4, false),
            new PixelRect(34, 6, 2, 2, true),
            new PixelRect(39, 8, 1, 2, true)
        };

        public static readonly PixelRect[] Frame2 = new PixelRect[]
        {
            new PixelRect(26, 1, 2, 4, false), new PixelRect(28, 3, 2, 2, false),
            new PixelRect(38, 1, 2, 4, false), new PixelRect(36, 3, 2, 2, false),
            new PixelRect(24, 6, 2, 2, false),
            new PixelRect(26, 5, 12, 8, false),
            new PixelRect(38, 7, 4, 6, false),
            new PixelRect(41, 12, 2, 2, false), new PixelRect(39, 13, 2, 2, false),
            new PixelRect(22, 10, 6, 6, false),
            new PixelRect(8, 14, 18, 9, false),
            new PixelRect(6, 16, 2, 6, false),
            new PixelRect(4, 14, 3, 2, false), new PixelRect(1, 13, 3, 3, false), new PixelRect(0, 16, 2, 3, false),
            new PixelRect(10, 23, 3, 6, false), new PixelRect(12, 29, 3, 6, false),
            new PixelRect(20, 23, 3, 6, false), new PixelRect(18, 29, 3, 6, false),
            new PixelRect(34, 7, 2, 2, true),
            new PixelRect(39, 9, 1, 2, true)
        };
    }

    internal class ScoreBadgeForm : Form
    {
        private readonly RunnerForm ownerRunner;
        private readonly Font badgeFont = new Font("Microsoft YaHei UI", 9.5f, FontStyle.Regular, GraphicsUnit.Point);

        public ScoreBadgeForm(RunnerForm runner)
        {
            ownerRunner = runner;
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            TopMost = true;
            StartPosition = FormStartPosition.Manual;
            Size = new Size(92, 24);
            Rectangle wa = Screen.PrimaryScreen.WorkingArea;
            Location = new Point(wa.Right - Width - 6, wa.Bottom - Height - 2);

            MouseDown += delegate(object s, MouseEventArgs e)
            {
                if (e.Button == MouseButtons.Left) ownerRunner.ToggleFold();
            };
            KeyDown += delegate(object s, KeyEventArgs e)
            {
                if (e.KeyCode == Keys.Enter) { e.Handled = true; ownerRunner.ToggleFold(); }
                else if (e.KeyCode == Keys.Space) { e.Handled = true; ownerRunner.Jump(); }
                else if (e.KeyCode == Keys.Escape) { e.Handled = true; ownerRunner.HandleEscape(); }
            };
        }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= NativeMethods.WS_EX_LAYERED | NativeMethods.WS_EX_TOPMOST | NativeMethods.WS_EX_TOOLWINDOW;
                return cp;
            }
        }

        public void RenderBadge(int score, Color ink, Color edge)
        {
            if (IsDisposed || !IsHandleCreated) return;
            using (Bitmap bmp = new Bitmap(Width, Height, PixelFormat.Format32bppPArgb))
            using (Graphics g = Graphics.FromImage(bmp))
            {
                g.Clear(Color.FromArgb(1, 0, 0, 0));
                g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;

                string text = string.Format("\uFF08{0}\uFF09", score);
                StringFormat sf = new StringFormat();
                sf.Alignment = StringAlignment.Far;
                sf.LineAlignment = StringAlignment.Center;
                RectangleF rect = new RectangleF(0, 0, Width - 4, Height);

                using (SolidBrush edgeBrush = new SolidBrush(Color.FromArgb(Math.Min(80, (int)edge.A), edge.R, edge.G, edge.B)))
                {
                    g.DrawString(text, badgeFont, edgeBrush, new RectangleF(rect.X + 1, rect.Y + 1, rect.Width, rect.Height), sf);
                }
                using (SolidBrush inkBrush = new SolidBrush(ink))
                {
                    g.DrawString(text, badgeFont, inkBrush, rect, sf);
                }
                NativeMethods.ApplyBitmap(this, bmp);
            }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing) badgeFont.Dispose();
            base.Dispose(disposing);
        }
    }

    internal class ControlPanelForm : Form
    {
        public ControlPanelForm(RunnerForm runner)
        {
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            TopMost = true;
            StartPosition = FormStartPosition.Manual;
            BackColor = Color.FromArgb(248, 250, 252);
            Opacity = 0.94;
            Size = new Size(340, 76);

            Panel border = new Panel();
            border.Dock = DockStyle.Fill;
            border.BackColor = Color.FromArgb(248, 250, 252);
            border.Paint += delegate(object s, PaintEventArgs e)
            {
                ControlPaint.DrawBorder(e.Graphics, border.ClientRectangle, Color.FromArgb(203, 213, 225), ButtonBorderStyle.Solid);
            };
            Controls.Add(border);

            Font uiFont = new Font("Microsoft YaHei UI", 8.5f);
            Font monoFont = new Font("Consolas", 8.5f);

            // Row 1: Width
            Label lblW = new Label();
            lblW.Text = "\u5BBD\u5EA6";
            lblW.Font = uiFont;
            lblW.ForeColor = Color.FromArgb(30, 41, 59);
            lblW.Bounds = new Rectangle(10, 12, 34, 18);
            border.Controls.Add(lblW);

            Label lblWVal = new Label();
            lblWVal.Text = runner.WidgetWidth.ToString();
            lblWVal.Font = monoFont;
            lblWVal.ForeColor = Color.FromArgb(51, 65, 85);
            lblWVal.Bounds = new Rectangle(202, 12, 34, 18);
            border.Controls.Add(lblWVal);

            TrackBar tbW = new TrackBar();
            tbW.Minimum = 220;
            tbW.Maximum = 640;
            tbW.TickStyle = TickStyle.None;
            tbW.Value = Math.Max(220, Math.Min(640, runner.WidgetWidth));
            tbW.Bounds = new Rectangle(46, 8, 152, 24);
            tbW.Scroll += delegate(object s, EventArgs e)
            {
                runner.SetWidgetWidth(tbW.Value);
                lblWVal.Text = tbW.Value.ToString();
            };
            border.Controls.Add(tbW);

            Button btnQuit = new Button();
            btnQuit.Text = "\u9000\u51FA";
            btnQuit.Font = uiFont;
            btnQuit.FlatStyle = FlatStyle.Flat;
            btnQuit.FlatAppearance.BorderColor = Color.FromArgb(203, 213, 225);
            btnQuit.Bounds = new Rectangle(246, 8, 56, 24);
            btnQuit.Click += delegate(object s, EventArgs e) { Application.Exit(); };
            border.Controls.Add(btnQuit);

            Button btnClose = new Button();
            btnClose.Text = "\u2715";
            btnClose.Font = uiFont;
            btnClose.FlatStyle = FlatStyle.Flat;
            btnClose.FlatAppearance.BorderSize = 0;
            btnClose.Bounds = new Rectangle(306, 8, 24, 24);
            btnClose.Click += delegate(object s, EventArgs e) { runner.HidePanel(); };
            border.Controls.Add(btnClose);

            // Row 2: Contrast & Mode
            Label lblC = new Label();
            lblC.Text = "\u5BF9\u6BD4";
            lblC.Font = uiFont;
            lblC.ForeColor = Color.FromArgb(30, 41, 59);
            lblC.Bounds = new Rectangle(10, 44, 34, 18);
            border.Controls.Add(lblC);

            Label lblCVal = new Label();
            lblCVal.Text = string.Format("{0}%", (int)Math.Round(runner.Contrast * 100));
            lblCVal.Font = monoFont;
            lblCVal.ForeColor = Color.FromArgb(51, 65, 85);
            lblCVal.Bounds = new Rectangle(202, 44, 38, 18);
            border.Controls.Add(lblCVal);

            TrackBar tbC = new TrackBar();
            tbC.Minimum = 15;
            tbC.Maximum = 65;
            tbC.TickStyle = TickStyle.None;
            tbC.Value = Math.Max(15, Math.Min(65, (int)Math.Round(runner.Contrast * 100)));
            tbC.Bounds = new Rectangle(46, 40, 152, 24);
            tbC.Scroll += delegate(object s, EventArgs e)
            {
                runner.SetContrast(tbC.Value / 100.0f);
                lblCVal.Text = string.Format("{0}%", tbC.Value);
            };
            border.Controls.Add(tbC);

            Button btnMode = new Button();
            btnMode.Text = runner.GetModeTitle();
            btnMode.Font = uiFont;
            btnMode.FlatStyle = FlatStyle.Flat;
            btnMode.FlatAppearance.BorderColor = Color.FromArgb(203, 213, 225);
            btnMode.Bounds = new Rectangle(246, 40, 84, 24);
            btnMode.Click += delegate(object s, EventArgs e)
            {
                runner.CycleMode();
                btnMode.Text = runner.GetModeTitle();
            };
            border.Controls.Add(btnMode);

            KeyPreview = true;
            KeyDown += delegate(object s, KeyEventArgs e)
            {
                if (e.KeyCode == Keys.Escape) { e.Handled = true; runner.HidePanel(); }
            };
        }
    }

    internal class RunnerForm : Form
    {
        public static readonly int WM_SINKO_RESTART = NativeMethods.RegisterWindowMessage("SINKO_ONLINE_RESTART_MSG");

        public int WidgetWidth = 360;
        public readonly int WidgetHeight = 104;
        private readonly int groundY = 88;
        private readonly int playerX = 26;
        private readonly int playerBaseY = 52;

        public float Contrast = 0.36f;
        private int mode = 0; // 0: auto, 1: dark, 2: light
        private float bgR = 0.14f, bgG = 0.18f, bgB = 0.14f;

        private bool isRunning = true;
        private bool isFolded = false;
        private bool isGameOver = false;
        private int score = 0;
        private int scoreTick = 0;
        private float speed = 2.8f;
        private int animTick = 0;
        private int spawnTick = 45;
        private float playerY = 52f;
        private float velY = 0f;
        private int jumpsLeft = 2;
        private bool useFrame2 = false;

        private readonly Random rng = new Random();
        private readonly List<Obstacle> obstacles = new List<Obstacle>();
        private readonly List<GroundDot> dots = new List<GroundDot>();
        private readonly Font overFont = new Font("Microsoft YaHei UI", 9.0f, FontStyle.Regular, GraphicsUnit.Point);

        private bool rightDown = false;
        private bool hasDragged = false;
        private bool showDragBorder = false;
        private Point dragStartScreen;
        private Point initialOrigin;
        private System.Windows.Forms.Timer longPressTimer;
        private System.Windows.Forms.Timer gameTimer;

        private ScoreBadgeForm scoreForm;
        private ControlPanelForm panelForm;

        public RunnerForm()
        {
            Text = "Sinko Online";
            FormBorderStyle = FormBorderStyle.None;
            ShowInTaskbar = false;
            TopMost = true;
            StartPosition = FormStartPosition.Manual;
            Size = new Size(WidgetWidth, WidgetHeight);

            Rectangle wa = Screen.PrimaryScreen.WorkingArea;
            Location = new Point(Math.Max(0, wa.Right - WidgetWidth - 20), Math.Max(0, wa.Bottom - WidgetHeight - 28));

            for (int i = 0; i < 16; i++)
            {
                dots.Add(new GroundDot
                {
                    X = (float)(rng.NextDouble() * WidgetWidth),
                    YOffset = 3f + (float)(rng.NextDouble() * 6.0),
                    Width = 1.5f + (float)(rng.NextDouble() * 2.5)
                });
            }

            longPressTimer = new System.Windows.Forms.Timer();
            longPressTimer.Interval = 420;
            longPressTimer.Tick += delegate(object s, EventArgs e)
            {
                longPressTimer.Stop();
                if (rightDown && !hasDragged) ShowPanel();
            };

            gameTimer = new System.Windows.Forms.Timer();
            gameTimer.Interval = 16;
            gameTimer.Tick += delegate(object s, EventArgs e) { TickGame(); };

            MouseDown += OnRunnerMouseDown;
            MouseMove += OnRunnerMouseMove;
            MouseUp += OnRunnerMouseUp;
            KeyDown += OnRunnerKeyDown;

            Shown += delegate(object s, EventArgs e)
            {
                scoreForm = new ScoreBadgeForm(this);
                scoreForm.Show();
                SampleBackground();
                RenderFrame();
                Activate();
                gameTimer.Start();
            };
        }

        protected override CreateParams CreateParams
        {
            get
            {
                CreateParams cp = base.CreateParams;
                cp.ExStyle |= NativeMethods.WS_EX_LAYERED | NativeMethods.WS_EX_TOPMOST | NativeMethods.WS_EX_TOOLWINDOW;
                return cp;
            }
        }

        protected override void WndProc(ref Message m)
        {
            if (m.Msg == WM_SINKO_RESTART)
            {
                RestartGame();
                return;
            }
            base.WndProc(ref m);
        }

        public string GetModeTitle()
        {
            if (mode == 1) return "\u6DF1\u5E95\u54D1\u7070"; // 深底哑灰
            if (mode == 2) return "\u6D45\u5E95\u6DE1\u7070"; // 浅底淡灰
            return "\u81EA\u52A8\u878D\u8272";                 // 自动融色
        }

        public void SetWidgetWidth(int w)
        {
            int nw = Math.Max(220, Math.Min(640, w));
            int delta = nw - WidgetWidth;
            Rectangle wa = Screen.PrimaryScreen.WorkingArea;
            int nx = Math.Max(wa.Left, Math.Min(wa.Right - nw, Left - delta));
            WidgetWidth = nw;
            Bounds = new Rectangle(nx, Top, nw, WidgetHeight);
            RenderFrame();
        }

        public void SetContrast(float c)
        {
            Contrast = Math.Max(0.15f, Math.Min(0.65f, c));
            RenderFrame();
        }

        public void CycleMode()
        {
            mode = (mode + 1) % 3;
            if (mode == 0) SampleBackground();
            RenderFrame();
        }

        public void SampleBackground()
        {
            int sy = Math.Max(0, Top - 4);
            int[] xs = new int[] { Left + 16, Left + WidgetWidth / 2, Left + WidgetWidth - 16 };
            float sr = 0, sg = 0, sb = 0;
            int count = 0;
            for (int i = 0; i < xs.Length; i++)
            {
                float r, g, b;
                if (NativeMethods.SamplePixelRgb(xs[i], sy, out r, out g, out b))
                {
                    sr += r; sg += g; sb += b; count++;
                }
            }
            if (count > 0)
            {
                bgR = sr / count;
                bgG = sg / count;
                bgB = sb / count;
            }
        }

        private void ComputeColors(out Color ink, out Color edge, out Color cut)
        {
            float c = Math.Max(0.15f, Math.Min(0.65f, Contrast));
            int alpha = Math.Min(192, (int)Math.Round((0.28f + c * 0.68f) * 255f));

            if (mode == 2)
            {
                ink = Color.FromArgb(alpha, 46, 52, 64);
                edge = Color.FromArgb(56, 255, 255, 255);
                cut = Color.FromArgb(145, 232, 236, 242);
                return;
            }
            if (mode == 1)
            {
                ink = Color.FromArgb(alpha, 184, 190, 200);
                edge = Color.FromArgb(72, 0, 0, 0);
                cut = Color.FromArgb(165, 28, 34, 44);
                return;
            }

            float luma = 0.299f * bgR + 0.587f * bgG + 0.114f * bgB;
            float mr = luma * 0.82f + bgR * 0.18f;
            float mg = luma * 0.82f + bgG * 0.18f;
            float mb = luma * 0.82f + bgB * 0.18f;

            bool isDark = luma < 0.52f;
            float target = isDark ? 0.76f : 0.16f;
            float shift = Math.Min(0.75f, 0.32f + c * 0.55f);

            int nr = ClampByte((mr + (target - mr) * shift) * 255f);
            int ng = ClampByte((mg + (target - mg) * shift) * 255f);
            int nb = ClampByte((mb + (target - mb) * shift) * 255f);

            ink = Color.FromArgb(alpha, nr, ng, nb);
            edge = isDark ? Color.FromArgb(66, 0, 0, 0) : Color.FromArgb(66, 255, 255, 255);
            cut = Color.FromArgb(180, ClampByte(mr * 178f), ClampByte(mg * 178f), ClampByte(mb * 178f));
        }

        private static int ClampByte(float v)
        {
            int iv = (int)Math.Round(v);
            if (iv < 0) return 0;
            if (iv > 255) return 255;
            return iv;
        }

        public void RestartGame()
        {
            SampleBackground();
            isGameOver = false;
            isFolded = false;
            isRunning = true;
            score = 0;
            scoreTick = 0;
            speed = 2.8f;
            spawnTick = 45;
            playerY = playerBaseY;
            velY = 0f;
            jumpsLeft = 2;
            obstacles.Clear();
            HidePanel();
            Show();
            Activate();
            if (scoreForm != null) scoreForm.Show();
            RenderFrame();
        }

        public void ToggleFold()
        {
            if (isGameOver) { RestartGame(); return; }
            isFolded = !isFolded;
            if (isFolded)
            {
                isRunning = false;
                HidePanel();
                Hide();
                if (scoreForm != null)
                {
                    scoreForm.Show();
                    scoreForm.Activate();
                }
            }
            else
            {
                isRunning = true;
                Show();
                Activate();
            }
            RenderFrame();
        }

        public void Jump()
        {
            if (isFolded) return;
            if (isGameOver) { RestartGame(); return; }
            if (jumpsLeft > 0)
            {
                velY = (jumpsLeft == 2) ? -7.2f : -6.4f;
                jumpsLeft--;
            }
        }

        public void HandleEscape()
        {
            if (panelForm != null && !panelForm.IsDisposed && panelForm.Visible) HidePanel();
            else Application.Exit();
        }

        private void ShowPanel()
        {
            HidePanel();
            panelForm = new ControlPanelForm(this);
            Rectangle wa = Screen.PrimaryScreen.WorkingArea;
            int px = Math.Max(wa.Left + 8, Math.Min(wa.Right - panelForm.Width - 8, Right - panelForm.Width));
            int py = Math.Max(wa.Top + 8, Top - panelForm.Height - 6);
            panelForm.Location = new Point(px, py);
            panelForm.Show();
            panelForm.Activate();
        }

        public void HidePanel()
        {
            if (panelForm != null && !panelForm.IsDisposed)
            {
                panelForm.Close();
                panelForm.Dispose();
            }
            panelForm = null;
        }

        private void OnRunnerMouseDown(object sender, MouseEventArgs e)
        {
            Activate();
            if (e.Button == MouseButtons.Left)
            {
                Jump();
            }
            else if (e.Button == MouseButtons.Right)
            {
                rightDown = true;
                hasDragged = false;
                showDragBorder = true;
                dragStartScreen = Cursor.Position;
                initialOrigin = Location;
                longPressTimer.Stop();
                longPressTimer.Start();
                RenderFrame();
            }
        }

        private void OnRunnerMouseMove(object sender, MouseEventArgs e)
        {
            if (!rightDown) return;
            Point cur = Cursor.Position;
            int dx = cur.X - dragStartScreen.X;
            int dy = cur.Y - dragStartScreen.Y;
            if (Math.Sqrt(dx * dx + dy * dy) > 4.0)
            {
                hasDragged = true;
                longPressTimer.Stop();
                HidePanel();
                Rectangle wa = Screen.PrimaryScreen.WorkingArea;
                int nx = Math.Max(wa.Left, Math.Min(wa.Right - WidgetWidth, initialOrigin.X + dx));
                int ny = Math.Max(wa.Top, Math.Min(wa.Bottom - WidgetHeight, initialOrigin.Y + dy));
                Location = new Point(nx, ny);
                RenderFrame();
            }
        }

        private void OnRunnerMouseUp(object sender, MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Right)
            {
                rightDown = false;
                showDragBorder = false;
                longPressTimer.Stop();
                if (hasDragged) SampleBackground();
                RenderFrame();
            }
        }

        private void OnRunnerKeyDown(object sender, KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Space) { e.Handled = true; Jump(); }
            else if (e.KeyCode == Keys.Enter) { e.Handled = true; ToggleFold(); }
            else if (e.KeyCode == Keys.Escape) { e.Handled = true; HandleEscape(); }
        }

        private void TickGame()
        {
            if (!isRunning || isGameOver || isFolded) return;

            animTick++;
            speed = Math.Min(9.0f, 2.8f + score * 0.0045f);

            scoreTick++;
            if (scoreTick >= 6)
            {
                scoreTick = 0;
                score++;
            }

            playerY += velY;
            if (playerY < playerBaseY) velY += 0.43f;
            else { playerY = playerBaseY; velY = 0f; jumpsLeft = 2; }

            if (playerY < playerBaseY) useFrame2 = false;
            else if (animTick % 7 == 0) useFrame2 = !useFrame2;

            for (int i = 0; i < dots.Count; i++)
            {
                GroundDot d = dots[i];
                d.X -= speed;
                if (d.X < -6f) d.X = WidgetWidth + (float)(rng.NextDouble() * 22.0);
                dots[i] = d;
            }

            spawnTick--;
            if (spawnTick <= 0)
            {
                int h = rng.Next(17, 32);
                bool files = rng.Next(2) == 0;
                obstacles.Add(new Obstacle { X = WidgetWidth + 12f, Width = files ? 14 : 13, Height = h, IsFiles = files });
                float minGap = Math.Max(38f, 88f - speed * 5.0f);
                spawnTick = (int)(minGap + rng.NextDouble() * 46.0);
            }

            float px1 = playerX + 8f, px2 = playerX + 36f;
            float py1 = playerY + 6f, py2 = playerY + 33f;

            for (int i = obstacles.Count - 1; i >= 0; i--)
            {
                Obstacle ob = obstacles[i];
                ob.X -= speed;
                obstacles[i] = ob;
                if (ob.X < -24f) { obstacles.RemoveAt(i); continue; }
                float oy = groundY - ob.Height;
                if (px2 > ob.X + 2f && px1 < ob.X + ob.Width - 2f && py2 > oy + 3f && py1 < groundY)
                {
                    isGameOver = true;
                    break;
                }
            }

            RenderFrame();
        }

        private void RenderFrame()
        {
            Color ink, edge, cut;
            ComputeColors(out ink, out edge, out cut);

            if (scoreForm != null) scoreForm.RenderBadge(score, ink, edge);
            if (isFolded || IsDisposed || !IsHandleCreated) return;

            using (Bitmap bmp = new Bitmap(WidgetWidth, WidgetHeight, PixelFormat.Format32bppPArgb))
            using (Graphics g = Graphics.FromImage(bmp))
            {
                // Alpha = 1/255：肉眼完全不可见，绝无容器感，但保持右键拖动命中
                g.Clear(Color.FromArgb(1, 0, 0, 0));
                g.SmoothingMode = SmoothingMode.None;
                g.PixelOffsetMode = PixelOffsetMode.Half;

                if (showDragBorder)
                {
                    using (Pen dp = new Pen(Color.FromArgb(Math.Min(96, (int)ink.A), ink.R, ink.G, ink.B), 1f))
                    {
                        dp.DashPattern = new float[] { 4f, 3f };
                        g.DrawRectangle(dp, 1, 1, WidgetWidth - 3, WidgetHeight - 3);
                    }
                }

                // 地面细线
                using (Pen ep = new Pen(edge, 1f))
                using (Pen gp = new Pen(Color.FromArgb((int)(ink.A * 0.78f), ink.R, ink.G, ink.B), 1.2f))
                {
                    g.DrawLine(ep, 0, groundY + 1, WidgetWidth, groundY + 1);
                    g.DrawLine(gp, 0, groundY, WidgetWidth, groundY);
                }

                // 地面滚动细点
                using (SolidBrush db = new SolidBrush(Color.FromArgb((int)(ink.A * 0.45f), ink.R, ink.G, ink.B)))
                {
                    for (int i = 0; i < dots.Count; i++)
                    {
                        GroundDot d = dots[i];
                        g.FillRectangle(db, d.X, groundY + d.YOffset, d.Width, 1.3f);
                    }
                }

                // 障碍物 + 1px 微对比边
                using (SolidBrush eb = new SolidBrush(edge))
                using (SolidBrush ib = new SolidBrush(ink))
                using (SolidBrush cb = new SolidBrush(cut))
                {
                    for (int i = 0; i < obstacles.Count; i++)
                    {
                        Obstacle ob = obstacles[i];
                        float oy = groundY - ob.Height;
                        if (ob.IsFiles)
                        {
                            g.FillRectangle(eb, ob.X + 1, oy + 1, ob.Width, ob.Height);
                            g.FillRectangle(ib, ob.X, oy, ob.Width, ob.Height);
                            g.FillRectangle(cb, ob.X + 2, oy + 4, ob.Width - 4, 2);
                            if (ob.Height > 16) g.FillRectangle(cb, ob.X + 2, oy + 9, ob.Width - 6, 2);
                        }
                        else
                        {
                            g.FillRectangle(eb, ob.X + 5, oy + 1, 5, ob.Height);
                            g.FillRectangle(ib, ob.X + 4, oy, 5, ob.Height);
                            g.FillRectangle(ib, ob.X, oy + 5, 4, 3);
                            g.FillRectangle(ib, ob.X, oy + 2, 2, 5);
                            g.FillRectangle(ib, ob.X + 9, oy + 8, 4, 3);
                            g.FillRectangle(ib, ob.X + 11, oy + 5, 2, 5);
                        }
                    }

                    // 像素「马身牛头（牛马）」
                    PixelRect[] frames = useFrame2 ? Sprites.Frame2 : Sprites.Frame1;
                    float py = playerY;
                    for (int i = 0; i < frames.Length; i++)
                    {
                        PixelRect r = frames[i];
                        if (!r.IsCutout) g.FillRectangle(eb, playerX + r.X + 1, py + r.Y + 1, r.W, r.H);
                    }
                    for (int i = 0; i < frames.Length; i++)
                    {
                        PixelRect r = frames[i];
                        g.FillRectangle(r.IsCutout ? cb : ib, playerX + r.X, py + r.Y, r.W, r.H);
                    }
                }

                if (isGameOver)
                {
                    g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
                    string msg = "\u6309\u7A7A\u683C\u91CD\u5F00 \u00B7 \u70B9 Sinko Online \u91CD\u5F00";
                    StringFormat sf = new StringFormat();
                    sf.Alignment = StringAlignment.Center;
                    using (SolidBrush eb = new SolidBrush(edge))
                    using (SolidBrush ib = new SolidBrush(ink))
                    {
                        g.DrawString(msg, overFont, eb, WidgetWidth / 2f + 1f, 25f, sf);
                        g.DrawString(msg, overFont, ib, WidgetWidth / 2f, 24f, sf);
                    }
                }

                NativeMethods.ApplyBitmap(this, bmp);
            }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                if (gameTimer != null) gameTimer.Dispose();
                if (longPressTimer != null) longPressTimer.Dispose();
                if (overFont != null) overFont.Dispose();
                if (scoreForm != null) scoreForm.Dispose();
                HidePanel();
            }
            base.Dispose(disposing);
        }
    }

    internal static class Program
    {
        [STAThread]
        private static void Main(string[] args)
        {
            bool createdNew;
            using (Mutex mutex = new Mutex(true, "Local\\SinkoOnlineDesktopRunnerMutex", out createdNew))
            {
                if (!createdNew)
                {
                    // 已有实例在运行：通知它立刻归零重开并退出，绝不多开窗口
                    NativeMethods.PostMessage(NativeMethods.HWND_BROADCAST, RunnerForm.WM_SINKO_RESTART, IntPtr.Zero, IntPtr.Zero);
                    return;
                }

                NativeMethods.SetProcessDPIAware();
                Application.EnableVisualStyles();
                Application.SetCompatibleTextRenderingDefault(false);
                Application.Run(new RunnerForm());
            }
        }
    }
}
