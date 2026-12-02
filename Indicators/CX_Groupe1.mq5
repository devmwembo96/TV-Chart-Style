//+------------------------------------------------------------------+
//| CX_Groupe1.mq5                                                   |
//| CX Groupe 1 · Liquidité de session (version MT5, modèle CX)      |
//| Portage de Pine/CX_Groupe1.pine (reproductions CX, d'après leurs |
//| descriptions publiques, des indicateurs de Milana Trades) :      |
//|  A. Key Liquidity Levels & Confirmation : niveaux (sessions, PDH/ |
//|     PDL, PWH/PWL, PMH/PML, ATH/ATL), sweeps avec fenêtre de      |
//|     grâce, FVG / IFVG, CISD / MSS, signaux BUY / SELL            |
//|  B. Session Liquidity & Profile : boîtes de session, liquidité,  |
//|     profil Volume / TPO (bougies M1), POC / VAH / VAL            |
//|  C. Average Range Projection (ADR / AWR / AMR)                   |
//|  D. SMT Divergence + PSP / PCP (actif corrélé), signaux          |
//| Calcul sur bougies clôturées ; dessin CCanvas épuré ; heure de   |
//| New York. Indicateur seul : aucun ordre.                         |
//+------------------------------------------------------------------+
#property copyright   "CX Groupe 1"
#property version     "1.00"
#property description "CX Groupe 1 : niveaux de liquidité + sweeps + FVG / IFVG + CISD / MSS, sessions et profils, ADR / AWR / AMR, SMT + PSP / PCP, signaux BUY / SELL avec SL et TP."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#include <Canvas\Canvas.mqh>

enum ENUM_LS    { sLsSol = 0,   // Solid
                  sLsDsh = 1,   // Dashed
                  sLsDot = 2    // Dotted
                };
enum ENUM_SWM   { SwBox = 0,    // Box
                  SwWick = 1,   // Wick
                  SwNone = 2    // None (moteur coupé)
                };
enum ENUM_SHOWN { ShFirst = 0,  // Only First After Sweep
                  ShAll = 1     // All
                };
enum ENUM_FVM   { FvFvg = 0,    // FVG
                  FvIfvg = 1    // IFVG
                };
enum ENUM_INV   { InvClose = 0, // Close
                  InvWick = 1   // Wick
                };
enum ENUM_CONF  { ConfBody = 0, // Body (CISD)
                  ConfWick = 1  // Wick (MSS)
                };
enum ENUM_PROF  { PrVolume = 0, // Volume
                  PrTpo = 1     // TPO
                };

input group "0. Modules"
input bool   ModKeyOn   = true;              // A. Key Liquidity Levels & Confirmation
input bool   ModSessOn  = true;              // B. Session Liquidity & Profile
input bool   ModAdrOn   = true;              // C. ADR / AWR / AMR
input bool   ModSmtOn   = true;              // D. SMT Divergence + PSP / PCP
input bool   InpSrvUsDst = true;             // Le courtier suit l'heure d'été US (GMT+2 / GMT+3)

input group "A. Levels (heure de New York)"
input bool   ShowAsia   = true;              // Asia
input string AsiaT      = "2000-0000";       // Asia : horaire
input color  ColAsia    = C'255,152,0';      // Asia : couleur
input bool   ShowLon    = true;              // London
input string LonT       = "0200-0500";       // London : horaire
input color  ColLon     = C'41,98,255';      // London : couleur
input bool   ShowNy     = true;              // New York
input string NyT        = "0930-1600";       // New York : horaire
input color  ColNy      = C'156,39,176';     // New York : couleur
input bool   ShowD      = true;              // PDH / PDL
input color  ColD       = C'76,175,80';      // PDH / PDL : couleur
input bool   ShowW      = true;              // PWH / PWL
input color  ColW       = C'0,188,212';      // PWH / PWL : couleur
input bool   ShowM      = true;              // PMH / PML
input color  ColM       = C'233,30,99';      // PMH / PML : couleur
input bool   ShowAT     = true;              // ATH / ATL
input color  ColAT      = C'255,193,7';      // ATH / ATL : couleur
input bool   Tiered     = true;              // Hierarchy « Tiered » (niveaux importants plus marqués)
input ENUM_LS LStyleIn  = sLsSol;            // Line style
input int    LWidth     = 1;                 // Line width
input bool   ExtUnbr    = true;              // Extend unbroken levels
input bool   ShowLvlLbl = true;              // Labels

input group "A. Liquidity Sweeps"
input ENUM_SWM SwMarker = SwBox;             // Sweep marker
input int    Grace      = 3;                 // Grace window (bars)

input group "A. FVG / IFVG"
input bool   FvOn       = true;              // Show FVG / IFVG
input ENUM_FVM FvMode   = FvFvg;             // Display mode
input ENUM_SHOWN FvShown = ShFirst;          // Zones shown
input double FvMinAtr   = 0.0;               // Min gap size (× ATR 14)
input ENUM_INV FvInval  = InvClose;          // Invalidation
input bool   FvLbl      = true;              // Labels
input bool   FvHist     = false;             // Keep mitigated zones (faded history)
input color  FvBull     = C'8,153,129';      // Bullish
input color  FvBear     = C'242,54,69';      // Bearish

input group "A. CISD / MSS"
input bool   CsOn       = true;              // Show CISD / MSS
input ENUM_SHOWN CsShown = ShFirst;          // Breaks shown
input ENUM_CONF CsConf  = ConfBody;          // Confirmation
input int    CsLen      = 3;                 // Swing sensitivity
input color  CsBull     = C'8,153,129';      // Bullish
input color  CsBear     = C'242,54,69';      // Bearish

input group "A. Signaux BUY / SELL (CISD / MSS après sweep)"
input bool   SgKeyOn    = true;              // Afficher les signaux
input double SgBufAtr   = 0.1;               // Marge du SL (× ATR 14)
input double SgRR       = 2.0;               // TP (× risque)
input int    SgHorizon  = 100;               // Fin du plan sans TP ni SL (bougies)
input int    SgPlans    = 3;                 // Plans de trade dessinés
input int    SgTags     = 6;                 // Étiquettes BUY / SELL
input color  SgBull     = C'0,230,168';      // Haussier / TP
input color  SgBear     = C'255,59,105';     // Baissier / SL

input group "B. Sessions (heure de New York)"
input bool   S1On      = true;              // Asia
input string S1T       = "2000-0000";       // Asia : horaire
input color  S1C       = C'255,152,0';   // Asia : couleur
input bool   S2On      = true;              // London
input string S2T       = "0200-0500";       // London : horaire
input color  S2C       = C'41,98,255';   // London : couleur
input bool   S3On      = true;              // NY AM
input string S3T       = "0930-1100";       // NY AM : horaire
input color  S3C       = C'156,39,176';   // NY AM : couleur
input bool   S4On      = true;              // NY Lunch
input string S4T       = "1200-1300";       // NY Lunch : horaire
input color  S4C       = C'120,123,134';   // NY Lunch : couleur
input bool   S5On      = true;              // NY PM
input string S5T       = "1330-1600";       // NY PM : horaire
input color  S5C       = C'0,137,123';   // NY PM : couleur
input int    BoxTr      = 92;                // Fill transparency
input bool   BoxBd      = true;              // Border
input bool   SNames     = true;              // Names
input bool   SMid       = false;             // Midpoint (50 %)
input int    DaysShow   = 3;                 // Days to show
input bool   LiqOn      = true;              // Extend session high / low until taken
input ENUM_LS LiqStyleIn = sLsDsh;           // Liquidity line style
input bool   ProfOn     = true;              // Show profile (M1 à M5)
input ENUM_PROF ProfType = PrVolume;         // Profile type
input bool   PocOn      = true;              // POC
input bool   VaOn       = true;              // VAH / VAL
input int    RowTicks   = 0;                 // Ticks per row (0 = Auto, ~60 lignes)
input bool   TpoLet     = true;              // TPO letters (latest session)
input int    ProfSess   = 3;                 // Profiles drawn (latest sessions)
input bool   AlStart    = true;              // Alert : session start
input bool   AlTaken    = true;              // Alert : session high / low taken

input group "C. Average Range Projection"
input ENUM_TIMEFRAMES ArTf = PERIOD_D1;      // Timeframe (D1 = ADR, W1 = AWR, MN1 = AMR)
input int    ArLen      = 14;                // Average of last
input bool   ArCandles  = true;              // View : candles + projection (sinon lignes seules)
input bool   Ar50       = false;             // 50% levels
input bool   ArPrev     = true;              // Previous high / low
input bool   ArNames    = true;              // Level names
input bool   ArPct      = true;              // % on candles
input bool   ArHist     = false;             // Show history
input int    ArN        = 5;                 // Number of HTF candles
input int    ArOff      = 10;                // Distance from price (bars)
input int    ArW        = 3;                 // Candle width (bars)
input color  ArLvlC     = C'41,98,255';      // AR levels
input color  ArPrevC    = C'120,123,134';    // Previous high / low
input color  ArUp       = C'8,153,129';      // Candles up
input color  ArDn       = C'242,54,69';      // Candles down

input group "D. SMT Divergence + PSP / PCP"
input string RefSym     = "";                // Reference symbol (vide = auto : NDX > SPX500 / US500…)
input int    SmtLen     = 5;                 // Pivot lookback
input bool   SmtOn      = true;              // Show SMT
input color  SmtBull    = C'8,153,129';      // +SMT
input color  SmtBear    = C'242,54,69';      // -SMT
input bool   PspOn      = true;              // Show PSP
input bool   PcpOn      = true;              // Show PCP
input int    PspLen     = 2;                 // Swing lookback (PSP / PCP)
input color  PBull      = C'41,98,255';      // PSP / PCP bullish
input color  PBear      = C'255,152,0';      // PSP / PCP bearish
input int    CorrLen    = 50;                // Correlation length
input bool   SgSmtOn    = true;              // Signaux « SMT » (PCP)
input bool   NeedSmt    = true;              // Exiger un SMT récent dans le même sens
input int    SmtBars    = 20;                // SMT au plus N bougies avant

input group "Alertes et calcul"
input bool   AlPopup    = true;              // Fenêtre et son MT5
input bool   AlPush     = true;              // Notification mobile (MetaQuotes ID)
input int    InpMaxBars = 3000;              // Bougies calculées

string gShort = "CX G1";

//+------------------------------------------------------------------+
//| MOTEUR CX (commun aux deux groupes)                              |
//|  Objets dessinés (lignes, boîtes, étiquettes) indexés par bougie |
//|  locale ; calcul sur bougies clôturées ; dessin CCanvas épuré.   |
//+------------------------------------------------------------------+
#define NA        EMPTY_VALUE
#define NAI       -1
#define MAXOBJ    6000

enum ENUM_LSTYLE { sol = 0, dsh = 1, dot = 2 };
enum ENUM_LBL    { LB_UP = 0,      // sous le point (pointe vers le haut)
                   LB_DOWN = 1,    // au-dessus du point
                   LB_RIGHT = 2,   // à droite du point
                   LB_CENTER = 3,  // centré sur le point
                   LB_LEFT = 4     // à gauche du point
                 };

struct OLine { double x1, y1, x2, y2; uint c; int st; int w; bool alive; };
struct OBox  { double x1, x2, top, bot; uint bg, bd; int bst; bool alive; string txt; uint tc; };
struct OLbl  { double x, y; string txt; uint tc, bg; int st; int sz; bool alive; };

OLine gLn[];
OBox  gBx[];
OLbl  gLb[];

template<typename T> void Push(T &a[], const T &v) { int n = ArraySize(a); ArrayResize(a, n + 1, 256); a[n] = v; }
void PushS(string &a[], string v) { int n = ArraySize(a); ArrayResize(a, n + 1, 16); a[n] = v; }
void PushD(double &a[], double v) { int n = ArraySize(a); ArrayResize(a, n + 1, 16); a[n] = v; }
void PushI(int &a[], int v)       { int n = ArraySize(a); ArrayResize(a, n + 1, 16); a[n] = v; }
void PushU(uint &a[], uint v)     { int n = ArraySize(a); ArrayResize(a, n + 1, 16); a[n] = v; }

int LNew(double x1, double y1, double x2, double y2, uint c, int st, int w)
  {
   OLine o; o.x1 = x1; o.y1 = y1; o.x2 = x2; o.y2 = y2; o.c = c; o.st = st; o.w = w; o.alive = true;
   Push(gLn, o);
   int n = ArraySize(gLn);
   if(n > MAXOBJ) gLn[n - MAXOBJ - 1].alive = false;
   return n - 1;
  }
void LX2(int i, double x)            { if(i >= 0 && i < ArraySize(gLn)) gLn[i].x2 = x; }
void LCol(int i, uint c)             { if(i >= 0 && i < ArraySize(gLn)) gLn[i].c = c; }
void LDel(int i)                     { if(i >= 0 && i < ArraySize(gLn)) gLn[i].alive = false; }
void LY(int i, double y)             { if(i >= 0 && i < ArraySize(gLn)) { gLn[i].y1 = y; gLn[i].y2 = y; } }

int BNew(double x1, double top, double x2, double bot, uint bg, uint bd, int bst, string txt, uint tc)
  {
   OBox o; o.x1 = x1; o.x2 = x2; o.top = top; o.bot = bot; o.bg = bg; o.bd = bd; o.bst = bst; o.alive = true; o.txt = txt; o.tc = tc;
   Push(gBx, o);
   int n = ArraySize(gBx);
   if(n > MAXOBJ) gBx[n - MAXOBJ - 1].alive = false;
   return n - 1;
  }
void BX2(int i, double x)            { if(i >= 0 && i < ArraySize(gBx)) gBx[i].x2 = x; }
void BTB(int i, double t, double b)  { if(i >= 0 && i < ArraySize(gBx)) { gBx[i].top = t; gBx[i].bot = b; } }
void BCol(int i, uint bg, uint bd)   { if(i >= 0 && i < ArraySize(gBx)) { gBx[i].bg = bg; gBx[i].bd = bd; } }
void BTxt(int i, string t)           { if(i >= 0 && i < ArraySize(gBx)) gBx[i].txt = t; }
void BDel(int i)                     { if(i >= 0 && i < ArraySize(gBx)) gBx[i].alive = false; }

int TNew(double x, double y, string txt, uint tc, uint bg, int st, int sz)
  {
   OLbl o; o.x = x; o.y = y; o.txt = txt; o.tc = tc; o.bg = bg; o.st = st; o.sz = sz; o.alive = true;
   Push(gLb, o);
   int n = ArraySize(gLb);
   if(n > MAXOBJ) gLb[n - MAXOBJ - 1].alive = false;
   return n - 1;
  }
void TX(int i, double x)             { if(i >= 0 && i < ArraySize(gLb)) gLb[i].x = x; }
void TY(int i, double y)             { if(i >= 0 && i < ArraySize(gLb)) gLb[i].y = y; }
void TTxt(int i, string t)           { if(i >= 0 && i < ArraySize(gLb)) gLb[i].txt = t; }
void TCol(int i, uint c)             { if(i >= 0 && i < ArraySize(gLb)) gLb[i].tc = c; }
void TDel(int i)                     { if(i >= 0 && i < ArraySize(gLb)) gLb[i].alive = false; }

void ObjReset() { ArrayFree(gLn); ArrayFree(gBx); ArrayFree(gLb); }

//--- données du graphique (indice 0 = la plus ancienne)
double   gO[], gH[], gL[], gC[], gV[];
datetime gT[];
int      gN = 0, gBase = 0, gTotal = 0, gProcessed = -1, gPer = 60;
double   gDpi = 1.0;
long     gSrvOffNow = 0;
string   gUp, gDn, gOk, gKo, gX;

//--- canvas
CCanvas  gCv;
string   gName;
bool     gCvOk = false;
int      gW = 0, gHh = 0;
uint     gLastRender = 0;
bool     gDirty = false;
bool     gAlertLive = false;
string   gAlertBuf = "";
double   gX0 = 0, gSp = 1, gY0 = 0, gKy = 0, gPMax = 0;
int      gT0 = 0;
bool     gDark = false;

int    Px(double v)  { return (int)MathRound(v * gDpi); }
double XofBar(double b) { return gX0 + (b - gT0) * gSp; }
double YofPrice(double p) { return gY0 + (gPMax - p) * gKy; }

//--- bougie locale contenant l'instant t (dernière bougie dont l'ouverture ≤ t)
int BarAt(datetime t)
  {
   int lo = 0, hi = gN - 1, r = 0;
   while(lo <= hi)
     {
      int m = (lo + hi) / 2;
      if(gT[m] <= t) { r = m; lo = m + 1; }
      else hi = m - 1;
     }
   return r;
  }

//--- dernière bougie d'unité supérieure dont l'ouverture ≤ T
int RateAt(const MqlRates &r[], datetime T)
  {
   int lo = 0, hi = ArraySize(r) - 1, k = -1;
   while(lo <= hi)
     {
      int m = (lo + hi) / 2;
      if(r[m].time <= T) { k = m; lo = m + 1; }
      else hi = m - 1;
     }
   return k;
  }

//--- minutes NY de la bougie t, jour de semaine NY, jour du mois NY
int NyMin(int t)   { MqlDateTime d; TimeToStruct(ToNy(gT[t]), d); return d.hour * 60 + d.min; }
int NyDow(int t)   { MqlDateTime d; TimeToStruct(ToNy(gT[t]), d); return d.day_of_week; }
int NyDay(int t)   { MqlDateTime d; TimeToStruct(ToNy(gT[t]), d); return d.day; }
//--- journée de trading (commence à 18:00 NY), semaine (du dimanche 18:00), mois
long TDay(int t)   { return (long)((ToNy(gT[t]) + 6 * 3600) / 86400); }
long TWeek(int t)  { return (TDay(t) + 3) / 7; }
long TMonth(int t) { MqlDateTime d; TimeToStruct(ToNy(gT[t]) + 6 * 3600, d); return d.year * 12 + d.mon; }

//--- « HHMM-HHMM » → minutes ; dans la plage (gère le passage de minuit)
int  HhmmToMin(string s) { return (int)StringToInteger(StringSubstr(s, 0, 2)) * 60 + (int)StringToInteger(StringSubstr(s, 2, 2)); }
bool InSess(int mins, string sess)
  {
   int a = HhmmToMin(StringSubstr(sess, 0, 4)), b = HhmmToMin(StringSubstr(sess, 5, 4));
   if(a == b) return true;
   return a < b ? (mins >= a && mins < b) : (mins >= a || mins < b);
  }

double Atr14(int t)
  {
   if(t < 1) return gH[t] - gL[t];
   double s = 0; int n = 0;
   for(int i = MathMax(1, t - 13); i <= t; i++) { s += MathMax(gH[i], gC[i - 1]) - MathMin(gL[i], gC[i - 1]); n++; }
   return n > 0 ? s / n : 0;
  }

//--- alertes : regroupées par bougie clôturée en direct
void Ev(bool on, string msg)
  {
   if(!on || !gAlertLive) return;
   if(StringFind(gAlertBuf, msg) >= 0) return;
   gAlertBuf += (gAlertBuf == "" ? "" : " · ") + msg;
  }
void SendAlert(string msg, datetime bar)
  {
   string tf = gPer < 3600 ? "M" + IntegerToString(gPer / 60) : gPer < 86400 ? "H" + IntegerToString(gPer / 3600) : "D1";
   string txt = gShort + " " + _Symbol + " " + tf + " : " + msg;
   if(AlPopup) Alert(txt);
   if(AlPush)  SendNotification(StringSubstr(txt, 0, 255));
  }

//+------------------------------------------------------------------+
//| Dessin                                                           |
//+------------------------------------------------------------------+
void SetFontSz(int sz, bool bold = false) { gCv.FontSet("Segoe UI Symbol", sz == 0 ? -65 : sz == 1 ? -75 : -90, bold ? FW_BOLD : FW_NORMAL); }

void DrawLbl(const OLbl &o)
  {
   double ax = XofBar(o.x), ay = YofPrice(o.y);
   if(ax < -400 || ax > gW + 400 || ay < -100 || ay > gHh + 100) return;
   SetFontSz(o.sz, ((o.bg >> 24) & 0xFF) > 0);
   int tw = 0, th = 0;
   gCv.TextSize(o.txt, tw, th);
   int padX = Px(4), padY = Px(1), ph = Px(4);
   int w = tw + 2 * padX, h = th + 2 * padY;
   int iy = (int)MathRound(ay), ix = (int)MathRound(ax);
   int x1, top;
   bool bub = ((o.bg >> 24) & 0xFF) > 0;
   if(o.st == LB_RIGHT)       { x1 = ix + Px(3); top = iy - h / 2; }
   else if(o.st == LB_LEFT)   { x1 = ix - Px(3) - w; top = iy - h / 2; }
   else if(o.st == LB_CENTER) { x1 = ix - w / 2; top = iy - h / 2; }
   else
     {
      x1 = ix - w / 2;
      top = o.st == LB_UP ? iy + ph : iy - ph - h;
      if(bub) FillPointer(ax, iy, ph + 1, ph, o.st == LB_UP ? 1 : -1, o.bg);
     }
   if(bub) FillRoundRect(x1, top, x1 + w, top + h, 2.0 * gDpi, o.bg);
   gCv.TextOut(x1 + w / 2, top + h / 2, o.txt, o.tc, TA_CENTER | TA_VCENTER);
  }

void DrawBoxObj(const OBox &o)
  {
   int a = (int)MathRound(XofBar(o.x1)), b = (int)MathRound(XofBar(o.x2));
   if(b < a) { int s = a; a = b; b = s; }
   if(b < 0 || a > gW) return;
   int y1 = (int)MathRound(YofPrice(MathMax(o.top, o.bot))), y2 = (int)MathRound(YofPrice(MathMin(o.top, o.bot)));
   if(y2 < -5 || y1 > gHh + 5) return;
   if(((o.bg >> 24) & 0xFF) > 0) FillRect(a, y1, b, y2, o.bg);
   if(((o.bd >> 24) & 0xFF) > 0)
     {
      DrawLine(a, y1, b, y1, o.bst, 1, o.bd);
      DrawLine(a, y2, b, y2, o.bst, 1, o.bd);
      DrawLine(a, y1, a, y2, o.bst, 1, o.bd);
      DrawLine(b, y1, b, y2, o.bst, 1, o.bd);
     }
   if(o.txt != "")
     {
      SetFontSz(0);
      gCv.TextOut(b - Px(3), (y1 + y2) / 2, o.txt, o.tc, TA_RIGHT | TA_VCENTER);
     }
  }

//--- tableau à grille (comme les tableaux TradingView) ; corner 0 HD, 1 HG, 2 BD, 3 BG
void DrawGrid(int corner, int nC, int nR, string &cells[], uint &fg[], uint &bg[], int yOff)
  {
   if(nC <= 0 || nR <= 0) return;
   uint grid = gDark ? ColorToARGB(clrWhite, 40) : ColorToARGB(C'19,23,34', 40);
   int cw[]; ArrayResize(cw, nC); ArrayInitialize(cw, 0);
   int th = 0, tw = 0, tth = 0;
   SetFontSz(0);
   for(int r = 0; r < nR; r++)
      for(int c = 0; c < nC; c++)
        {
         gCv.TextSize(cells[r * nC + c], tw, tth);
         cw[c] = MathMax(cw[c], tw + Px(12));
         th = MathMax(th, tth);
        }
   int rowH = th + Px(6), w = 0;
   for(int c = 0; c < nC; c++) w += cw[c];
   int h = nR * rowH, m = Px(8);
   int x0 = (corner == 1 || corner == 3) ? m : gW - w - m - Px(60);
   int y0 = (corner == 2 || corner == 3) ? gHh - h - m - Px(20) - yOff : m + yOff;
   for(int r = 0; r < nR; r++)
     {
      int x = x0;
      for(int c = 0; c < nC; c++)
        {
         int k = r * nC + c;
         FillRect(x, y0 + r * rowH, x + cw[c], y0 + (r + 1) * rowH, bg[k]);
         gCv.TextOut(x + cw[c] / 2, y0 + r * rowH + rowH / 2, cells[k], fg[k], TA_CENTER | TA_VCENTER);
         x += cw[c];
        }
     }
   for(int r = 0; r <= nR; r++) FillRect(x0, y0 + r * rowH, x0 + w, y0 + r * rowH, grid);
   int x = x0;
   for(int c = 0; c <= nC; c++) { FillRect(x, y0, x, y0 + h, grid); if(c < nC) x += cw[c]; }
  }

//+------------------------------------------------------------------+
//| Plans de trade BUY / SELL (affichage façon CX Signal)            |
//+------------------------------------------------------------------+
struct Plan { int dir; int x0; int x1; double entry, sl, tp, tpR, sigY, res; int status; string tag; };
Plan gPl[];

void PlanNew(int dir, int x0, double entry, double sl, double tp, double sigY, string tag)
  {
   Plan p; p.dir = dir; p.x0 = x0; p.x1 = NAI; p.entry = entry; p.sl = sl; p.tp = tp;
   double rk = MathMax(MathAbs(entry - sl), _Point);
   p.tpR = MathAbs(tp - entry) / rk; p.sigY = sigY; p.res = 0; p.status = 0; p.tag = tag;
   Push(gPl, p);
   if(ArraySize(gPl) > 80) ArrayRemove(gPl, 0, 1);
   Ev(true, tag + (dir == 1 ? " BUY " : " SELL ") + Px2(entry) + " · SL " + Px2(sl) + " · TP " + Px2(tp));
  }

//--- TP / SL sur la bougie clôturée t (même bougie touchant les deux : SL)
void PlanStep(int t, int horizon)
  {
   int n = ArraySize(gPl);
   for(int i = MathMax(0, n - 12); i < n; i++)
     {
      if(gPl[i].status != 0 || t <= gPl[i].x0) continue;
      bool hs = gPl[i].dir == 1 ? gL[t] <= gPl[i].sl : gH[t] >= gPl[i].sl;
      bool ht = gPl[i].dir == 1 ? gH[t] >= gPl[i].tp : gL[t] <= gPl[i].tp;
      if(hs)      { gPl[i].status = 2; gPl[i].res = -1; gPl[i].x1 = t; Ev(true, gPl[i].tag + " SL touché " + Px2(gPl[i].sl)); }
      else if(ht) { gPl[i].status = 1; gPl[i].res = gPl[i].tpR; gPl[i].x1 = t; Ev(true, gPl[i].tag + " TP atteint " + Px2(gPl[i].tp)); }
      else if(horizon > 0 && t - gPl[i].x0 >= horizon)
        {
         gPl[i].status = 3; gPl[i].x1 = t;
         gPl[i].res = (gC[t] - gPl[i].entry) * gPl[i].dir / MathMax(MathAbs(gPl[i].entry - gPl[i].sl), _Point);
        }
     }
  }

string R1(double v) { string s = DoubleToString(MathRound(v * 10) / 10.0, 1); if(StringSubstr(s, StringLen(s) - 2) == ".0") s = StringSubstr(s, 0, StringLen(s) - 2); return s; }

void PlanRender(int nPlans, int nTags, color bull, color bear, string tpName)
  {
   int tot = ArraySize(gPl);
   if(tot == 0) return;
   uint fg = gDark ? ColorToARGB(C'209,212,220', 255) : ColorToARGB(C'19,23,34', 255);
   uint bgc = gDark ? ColorToARGB(C'19,23,34', 200) : ColorToARGB(clrWhite, 200);
   for(int i = MathMax(0, tot - nPlans); i < tot && nPlans > 0; i++)
     {
      Plan p = gPl[i];
      double x1 = p.x0 + 1, x2 = MathMax(p.status == 0 ? gN - 1 + 6 : p.x1, x1 + 1);
      OBox b;
      b.x1 = x1; b.x2 = x2; b.top = MathMax(p.entry, p.sl); b.bot = MathMin(p.entry, p.sl); b.bg = A(bear, 90); b.bd = A(bear, 70); b.bst = sol; b.txt = ""; b.tc = 0;
      DrawBoxObj(b);
      b.top = MathMax(p.entry, p.tp); b.bot = MathMin(p.entry, p.tp); b.bg = A(bull, 92); b.bd = A(bull, 70);
      DrawBoxObj(b);
      double xa = XofBar(x1), xb = XofBar(x2);
      DrawLine(xa, MathRound(YofPrice(p.entry)), xb, MathRound(YofPrice(p.entry)), sol, 1, A(clrGray, 20));
      DrawLine(xa, MathRound(YofPrice(p.sl)), xb, MathRound(YofPrice(p.sl)), sol, 1, A(bear, 20));
      DrawLine(xa, MathRound(YofPrice(p.tp)), xb, MathRound(YofPrice(p.tp)), sol, 1, A(bull, 15));
      if(i == tot - 1)
        {
         OLbl l; l.st = LB_RIGHT; l.sz = 0; l.alive = true; l.x = x2; l.tc = fg;
         string fin = p.status == 3 ? "  FIN " + (p.res >= 0 ? "+" : "") + R1(p.res) + "R" : "";
         l.y = p.entry; l.txt = "ENTRY  " + Px2(p.entry) + fin; l.bg = bgc; DrawLbl(l);
         l.y = p.sl; l.txt = "SL  " + Px2(p.sl) + (p.status == 2 ? " " + gKo : " (-1R)"); l.bg = A(bear, p.status == 2 ? 20 : 75); DrawLbl(l);
         l.y = p.tp; l.txt = "TP" + tpName + "  " + Px2(p.tp) + " (" + R1(p.tpR) + "R)" + (p.status == 1 ? " " + gOk : ""); l.bg = A(bull, p.status == 1 ? 20 : 78); DrawLbl(l);
        }
     }
   for(int i = MathMax(0, tot - nTags); i < tot && nTags > 0; i++)
     {
      Plan p = gPl[i];
      string st = p.status == 1 ? " " + gOk : p.status == 2 ? " " + gKo : p.status == 3 ? " " + (p.res >= 0 ? "+" : "") + R1(p.res) + "R" : "";
      OLbl l; l.x = p.x0; l.y = p.sigY; l.txt = (p.dir == 1 ? "BUY" : "SELL") + (p.tag != "" ? " " + p.tag : "") + st;
      l.tc = ColorToARGB(C'11,14,20', 255); l.bg = A(p.dir == 1 ? bull : bear, i == tot - 1 ? 5 : 25);
      l.st = p.dir == 1 ? LB_UP : LB_DOWN; l.sz = 0; l.alive = true;
      DrawLbl(l);
     }
  }

//+------------------------------------------------------------------+
//| Cycle MT5                                                        |
//+------------------------------------------------------------------+
int OnInit()
  {
   if(InpMaxBars < 500) return INIT_PARAMETERS_INCORRECT;
   gUp = ShortToString(0x25B2); gDn = ShortToString(0x25BC); gOk = ShortToString(0x2713);
   gKo = ShortToString(0x2717); gX = ShortToString(0x2715);
   gDpi = MathMax(1.0, TerminalInfoInteger(TERMINAL_SCREEN_DPI) / 96.0);
   gName = gShort + "_" + IntegerToString(ChartID()) + "_" + IntegerToString(GetTickCount());
   IndicatorSetString(INDICATOR_SHORTNAME, gShort);
   gProcessed = -1;
   EventSetMillisecondTimer(150);
   return INIT_SUCCEEDED;
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
   if(gCvOk) gCv.Destroy();
   gCvOk = false;
   ChartRedraw();
  }

int OnCalculate(const int rates_total, const int prev_calculated, const datetime &time[],
                const double &open[], const double &high[], const double &low[], const double &close[],
                const long &tick_volume[], const long &volume[], const int &spread[])
  {
   if(rates_total < 100) return 0;
   gPer = PeriodSeconds(PERIOD_CURRENT);
   bool full = prev_calculated == 0 || gProcessed == -1 || rates_total < gTotal || rates_total - gTotal > 1;
   int from = 0;
   if(full) { gBase = MathMax(0, rates_total - InpMaxBars); gN = rates_total - gBase; }
   else     { from = gN - 1; gN = rates_total - gBase; }
   ArrayResize(gO, gN); ArrayResize(gH, gN); ArrayResize(gL, gN); ArrayResize(gC, gN); ArrayResize(gV, gN); ArrayResize(gT, gN);
   for(int i = from; i < gN; i++)
     {
      gO[i] = open[gBase + i]; gH[i] = high[gBase + i]; gL[i] = low[gBase + i]; gC[i] = close[gBase + i];
      gV[i] = (double)tick_volume[gBase + i]; gT[i] = time[gBase + i];
     }
   gTotal = rates_total;
   bool newBar = full || gProcessed < gN - 1;
   if(newBar)
     {
      gSrvOffNow = (long)MathRound((double)(TimeTradeServer() - TimeGMT()) / 1800.0) * 1800;
      if(!ModLoad()) { gProcessed = -1; return 0; }      // historique d'une autre UT pas encore prêt
     }
   if(full)
     {
      ObjReset();
      ArrayFree(gPl);
      ModReset();
      gProcessed = 0;
     }
   while(gProcessed < gN - 1)
     {
      gAlertLive = !full && gProcessed >= gN - 3;
      gAlertBuf = "";
      ModBar(gProcessed);
      gAlertLive = false;
      if(gAlertBuf != "") SendAlert(gAlertBuf, gT[gProcessed]);
      gProcessed++;
     }
   if(newBar || GetTickCount() - gLastRender >= 1000) Render();
   return rates_total;
  }

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id != CHARTEVENT_CHART_CHANGE || gN <= 0 || gProcessed < 0) return;
   gDirty = true;
   if(GetTickCount() - gLastRender >= 40) Render();
  }

void OnTimer()
  {
   if(gDirty && gProcessed >= 0) Render();
  }

void Render()
  {
   int W = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int H = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS, 0);
   if(W <= 0 || H <= 0 || gN < 2) return;
   if(!gCvOk)
     {
      if(!gCv.CreateBitmapLabel(0, 0, gName, 0, 0, W, H, COLOR_FORMAT_ARGB_NORMALIZE)) return;
      gCvOk = true;
      ObjectSetInteger(0, gName, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, gName, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, gName, OBJPROP_BACK, false);
     }
   else if(gCv.Width() != W || gCv.Height() != H)
      gCv.Resize(W, H);
   gW = W; gHh = H;
   gCv.Erase(0);
   gLastRender = GetTickCount();
   gDirty = false;
   long bgl = ChartGetInteger(0, CHART_COLOR_BACKGROUND);
   gDark = ((int)(bgl & 0xFF) * 299 + (int)((bgl >> 8) & 0xFF) * 587 + (int)((bgl >> 16) & 0xFF) * 114) / 1000 < 128;
   int firstShift = (int)ChartGetInteger(0, CHART_FIRST_VISIBLE_BAR);
   int bars = Bars(_Symbol, PERIOD_CURRENT);
   firstShift = MathMax(1, MathMin(firstShift, bars - 1));
   double pMax = ChartGetDouble(0, CHART_PRICE_MAX, 0), pMin = ChartGetDouble(0, CHART_PRICE_MIN, 0);
   int xa, ya, xb, yb;
   if(pMax <= pMin || !ChartTimePriceToXY(0, 0, iTime(_Symbol, PERIOD_CURRENT, firstShift), pMax, xa, ya)
      || !ChartTimePriceToXY(0, 0, iTime(_Symbol, PERIOD_CURRENT, firstShift - 1), pMin, xb, yb))
     { gCv.Update(true); return; }
   gT0 = (gN - 1) - firstShift;
   gX0 = xa;
   gSp = xb - xa;
   if(gSp <= 0) gSp = 1 << (int)ChartGetInteger(0, CHART_SCALE);
   gPMax = pMax; gY0 = ya; gKy = (double)(yb - ya) / (pMax - pMin);
   for(int i = 0; i < ArraySize(gBx); i++) if(gBx[i].alive) DrawBoxObj(gBx[i]);
   for(int i = 0; i < ArraySize(gLn); i++)
     {
      if(!gLn[i].alive) continue;
      double y1 = MathRound(YofPrice(gLn[i].y1)), y2 = MathRound(YofPrice(gLn[i].y2));
      if((y1 < -50 && y2 < -50) || (y1 > H + 50 && y2 > H + 50)) continue;
      DrawLine(MathRound(XofBar(gLn[i].x1)), y1, MathRound(XofBar(gLn[i].x2)), y2, gLn[i].st, MathMax(1, (int)MathFloor(gLn[i].w * gDpi)), gLn[i].c);
     }
   for(int i = 0; i < ArraySize(gLb); i++) if(gLb[i].alive) DrawLbl(gLb[i]);
   ModRender();
   gCv.Update(true);
  }
uint A(const color c, const int transp)
  {
   return ColorToARGB(c, (uchar)MathRound(255.0 * (100 - MathMax(0, MathMin(100, transp))) / 100.0));
  }

datetime NthSunday(int y, int m, int n)
  {
   MqlDateTime d; ZeroMemory(d);
   d.year = y; d.mon = m; d.day = 1;
   datetime t = StructToTime(d);
   TimeToStruct(t, d);
   int first = (7 - d.day_of_week) % 7;            // jours jusqu'au 1er dimanche
   return t + (datetime)((first + 7 * (n - 1)) * 86400);
  }

bool UsDst(datetime utc)
  {
   MqlDateTime d; TimeToStruct(utc, d);
   datetime s = NthSunday(d.year, 3, 2) + 7 * 3600;
   datetime e = NthSunday(d.year, 11, 1) + 6 * 3600;
   return utc >= s && utc < e;
  }

datetime ToUtc(datetime srv)
  {
   long off = gSrvOffNow;
   if(InpSrvUsDst)
      off += (UsDst(srv) ? 3600 : 0) - (UsDst(TimeGMT()) ? 3600 : 0);
   return (datetime)(srv - off);
  }

datetime ToNy(datetime srv)
  {
   datetime u = ToUtc(srv);
   return u - (UsDst(u) ? 4 : 5) * 3600;
  }

bool PivotHigh(const double &h[], int t, int len)
  {
   int c = t - len;
   if(c - len < 0) return false;
   for(int i = 1; i <= len; i++)
      if(h[c - i] >= h[c] || h[c + i] > h[c]) return false;
   return true;
  }

bool PivotLow(const double &l[], int t, int len)
  {
   int c = t - len;
   if(c - len < 0) return false;
   for(int i = 1; i <= len; i++)
      if(l[c - i] <= l[c] || l[c + i] < l[c]) return false;
   return true;
  }

string Px2(double p) { return DoubleToString(p, _Digits); }

void BlendPx(int x, int y, uint c, double cov)
  {
   if(x < 0 || y < 0 || x >= gW || y >= gHh) return;
   uint sa = (uint)(((c >> 24) & 0xFF) * (cov >= 1.0 ? 1.0 : cov));
   if(sa == 0) return;
   uint d = gCv.PixelGet(x, y);
   uint da = (d >> 24) & 0xFF;
   if(sa >= 255 || da == 0) { gCv.PixelSet(x, y, (sa << 24) | (c & 0xFFFFFF)); return; }
   uint k  = da * (255 - sa) / 255;
   uint oa = sa + k;
   uint r = ((((c >> 16) & 0xFF) * sa) + (((d >> 16) & 0xFF) * k)) / oa;
   uint g = ((((c >> 8) & 0xFF) * sa) + (((d >> 8) & 0xFF) * k)) / oa;
   uint b = (((c & 0xFF) * sa) + ((d & 0xFF) * k)) / oa;
   gCv.PixelSet(x, y, (oa << 24) | (r << 16) | (g << 8) | b);
  }

void FillRect(int x1, int y1, int x2, int y2, uint c)
  {
   int xa = MathMax(MathMin(x1, x2), 0), xb = MathMin(MathMax(x1, x2), gW - 1);
   int ya = MathMax(MathMin(y1, y2), 0), yb = MathMin(MathMax(y1, y2), gHh - 1);
   for(int y = ya; y <= yb; y++)
      for(int x = xa; x <= xb; x++)
         BlendPx(x, y, c, 1.0);
  }

void FillRoundRect(int x1, int y1, int x2, int y2, double rad, uint c)
  {
   for(int y = MathMax(y1, 0); y < MathMin(y2, gHh); y++)
      for(int x = MathMax(x1, 0); x < MathMin(x2, gW); x++)
        {
         double px = x + 0.5, py = y + 0.5;
         double qx = MathMax(MathMax(x1 + rad - px, px - (x2 - rad)), 0.0);
         double qy = MathMax(MathMax(y1 + rad - py, py - (y2 - rad)), 0.0);
         double cov = 1.0;
         if(qx > 0.0 && qy > 0.0) cov = MathMax(0.0, MathMin(1.0, rad + 0.5 - MathSqrt(qx * qx + qy * qy)));
         if(cov > 0.0) BlendPx(x, y, c, cov);
        }
  }

void DrawLine(double x1, double y1, double x2, double y2, int style, int w, uint c)
  {
   double m = 2000;
   if(MathMax(x1, x2) < -m || MathMin(x1, x2) > gW + m) return;
   double len = MathSqrt((x2 - x1) * (x2 - x1) + (y2 - y1) * (y2 - y1));
   int on = 0, off = 0;
   if(style == dsh) { on = Px(4); off = Px(4); }
   if(style == dot) { on = MathMax(w, 1); off = MathMax(w, 1) * 2; }
   if(len < 1.0) { BlendPx((int)MathRound(x1), (int)MathRound(y1), c, 1.0); return; }
   double s0 = 0, s1 = len;
   if(x2 != x1)
     {
      double ta = (0 - x1) / (x2 - x1) * len, tb = (gW - x1) / (x2 - x1) * len;
      s0 = MathMax(0.0, MathMin(ta, tb) - 2); s1 = MathMin(len, MathMax(ta, tb) + 2);
     }
   int lx = -100000, ly = -100000;
   for(double s = s0; s <= s1; s += 1.0)
     {
      if(style != sol && ((int)s % (on + off)) >= on) continue;
      int x = (int)MathRound(x1 + (x2 - x1) * s / len), y = (int)MathRound(y1 + (y2 - y1) * s / len);
      if(x == lx && y == ly) continue;
      lx = x; ly = y;
      for(int k = 0; k < w; k++)
        {
         if(MathAbs(x2 - x1) >= MathAbs(y2 - y1)) BlendPx(x, y - (w - 1) / 2 + k, c, 1.0);
         else BlendPx(x - (w - 1) / 2 + k, y, c, 1.0);
        }
     }
  }

void FillPointer(double ax, int ay, int h, double halfW, int dir, uint c)
  {
   for(int j = 0; j < h; j++)
     {
      double half = halfW * (j + 0.5) / h;
      int y = ay + dir * j - (dir < 0 ? 1 : 0);
      for(int x = (int)MathFloor(ax - half - 1); x <= (int)MathCeil(ax + half + 1); x++)
        {
         double cov = MathMax(0.0, MathMin(1.0, half + 0.5 - MathAbs(x + 0.5 - ax)));
         if(cov > 0.0) BlendPx(x, y, c, cov);
        }
     }
  }

//+------------------------------------------------------------------+
//| A. KEY LIQUIDITY LEVELS & CONFIRMATION                           |
//+------------------------------------------------------------------+
struct Lvl
  {
   double price;
   bool   isHigh;
   int    tier;            // 1 session, 2 jour, 3 semaine, 4 mois, 5 historique
   string name;
   color  col;
   int    x0, ln, lb;
   int    beyond, pushStart, extBar;
   double ext;
  };
struct Trk { bool in; double hi, lo; int st; long key; };
struct Gap { double top, bot; int dir, xL; bool inverted; int bx; bool tracked; double armLvl; int armDir; };

Lvl    gLv[];
Trk    gKs[3], gKd, gKw, gKm;
Gap    gGp[];
double gMx6, gMn6;
int    swDir, swBar, swTier;
double swLvl, swExt;
color  swCol;
bool   fvArmed;
double sHiLvl, sLoLvl;
int    sHiBar, sLoBar, delivery, csArmDir;
bool   csArmed;

uint LvlCol(int tier, color c)
  {
   int tr = Tiered ? (tier == 1 ? 45 : tier == 2 ? 20 : 0) : 15;
   return A(c, tr);
  }
int LvlW(int tier) { return Tiered && tier >= 3 ? LWidth + 1 : LWidth; }

void AddLevel(double price, bool isHigh, int tier, string name, color col, int x0, int t)
  {
   for(int i = 0; i < ArraySize(gLv); i++)
      if(gLv[i].isHigh == isHigh && MathAbs(gLv[i].price - price) <= _Point)
        {
         gLv[i].name = gLv[i].name + " · " + name;
         if(tier > gLv[i].tier)
           {
            gLv[i].tier = tier; gLv[i].col = col;
            LCol(gLv[i].ln, LvlCol(tier, col));
            if(gLv[i].ln >= 0) gLn[gLv[i].ln].w = LvlW(tier);
            TCol(gLv[i].lb, LvlCol(tier, col));
           }
         TTxt(gLv[i].lb, gLv[i].name);
         return;
        }
   Lvl v;
   v.price = price; v.isHigh = isHigh; v.tier = tier; v.name = name; v.col = col; v.x0 = x0;
   v.ln = LNew(x0, price, t, price, LvlCol(tier, col), (int)LStyleIn, LvlW(tier));
   v.lb = ShowLvlLbl ? TNew(t, price, name, LvlCol(tier, col), 0, LB_RIGHT, 0) : NAI;
   v.beyond = 0; v.pushStart = NAI; v.ext = NA; v.extBar = NAI;
   Push(gLv, v);
   if(ArraySize(gLv) > 150) ArrayRemove(gLv, 0, 1);
  }

//--- session terminée ? (hi, lo, départ)
bool TrkSess(Trk &k, bool in, int t, double &eh, double &el, int &es)
  {
   bool ended = false;
   if(!in && k.in && k.hi != NA) { ended = true; eh = k.hi; el = k.lo; es = k.st; }
   if(in && !k.in) { k.hi = gH[t]; k.lo = gL[t]; k.st = t; }
   else if(in)     { k.hi = MathMax(k.hi, gH[t]); k.lo = MathMin(k.lo, gL[t]); }
   k.in = in;
   return ended;
  }
//--- période (jour / semaine / mois) terminée ?
bool TrkPer(Trk &k, long key, int t, double &eh, double &el, int &es)
  {
   bool ended = false;
   if(key != k.key)
     {
      if(k.hi != NA) { ended = true; eh = k.hi; el = k.lo; es = k.st; }
      k.key = key; k.hi = gH[t]; k.lo = gL[t]; k.st = t;
     }
   else { k.hi = MathMax(k.hi, gH[t]); k.lo = MathMin(k.lo, gL[t]); }
   return ended;
  }

void KeyReset()
  {
   ArrayFree(gLv); ArrayFree(gGp);
   for(int i = 0; i < 3; i++) { gKs[i].in = false; gKs[i].hi = NA; gKs[i].lo = NA; gKs[i].st = 0; gKs[i].key = -1; }
   gKd.in = false; gKd.hi = NA; gKd.key = -1; gKw = gKd; gKm = gKd;
   gMx6 = -DBL_MAX; gMn6 = DBL_MAX;
   swDir = 0; swBar = NAI; swTier = 0; swLvl = NA; swExt = NA; swCol = clrGray;
   fvArmed = false;
   sHiLvl = NA; sLoLvl = NA; sHiBar = NAI; sLoBar = NAI; delivery = 0; csArmed = false; csArmDir = 0;
  }

void KeyBar(int t)
  {
   bool on = ModKeyOn;
   int  mins = NyMin(t);
   bool intra = gPer < 86400;
   double eh = 0, el = 0; int es = 0;
   //------------------------------------------------ niveaux (périodes terminées seulement)
   if(TrkSess(gKs[0], InSess(mins, AsiaT), t, eh, el, es) && on && intra && ShowAsia) { AddLevel(eh, true, 1, "Asia H", ColAsia, es, t); AddLevel(el, false, 1, "Asia L", ColAsia, es, t); }
   if(TrkSess(gKs[1], InSess(mins, LonT), t, eh, el, es) && on && intra && ShowLon)   { AddLevel(eh, true, 1, "London H", ColLon, es, t); AddLevel(el, false, 1, "London L", ColLon, es, t); }
   if(TrkSess(gKs[2], InSess(mins, NyT), t, eh, el, es) && on && intra && ShowNy)     { AddLevel(eh, true, 1, "NY H", ColNy, es, t); AddLevel(el, false, 1, "NY L", ColNy, es, t); }
   if(TrkPer(gKd, TDay(t), t, eh, el, es) && on && ShowD && gPer < 86400)   { AddLevel(eh, true, 2, "PDH", ColD, es, t); AddLevel(el, false, 2, "PDL", ColD, es, t); }
   if(TrkPer(gKw, TWeek(t), t, eh, el, es) && on && ShowW && gPer < 604800) { AddLevel(eh, true, 3, "PWH", ColW, es, t); AddLevel(el, false, 3, "PWL", ColW, es, t); }
   if(TrkPer(gKm, TMonth(t), t, eh, el, es) && on && ShowM)                 { AddLevel(eh, true, 4, "PMH", ColM, es, t); AddLevel(el, false, 4, "PML", ColM, es, t); }
   //--- plus haut / bas historique : swing 5/5 au-delà de tout ce qui précède
   if(t >= 6) { gMx6 = MathMax(gMx6, gH[t - 6]); gMn6 = MathMin(gMn6, gL[t - 6]); }
   if(on && ShowAT && PivotHigh(gH, t, 5) && gH[t - 5] > gMx6) AddLevel(gH[t - 5], true, 5, "ATH", ColAT, t - 5, t);
   if(on && ShowAT && PivotLow(gL, t, 5) && gL[t - 5] < gMn6)  AddLevel(gL[t - 5], false, 5, "ATL", ColAT, t - 5, t);

   //------------------------------------------------ sweeps
   bool sweepOn = on && SwMarker != SwNone;
   for(int i = ArraySize(gLv) - 1; i >= 0; i--)
     {
      if(gLv[i].x0 >= t) continue;
      bool hiS = gLv[i].isHigh;
      bool beyondNow = hiS ? gH[t] > gLv[i].price : gL[t] < gLv[i].price;
      bool closedBack = hiS ? gC[t] <= gLv[i].price : gC[t] >= gLv[i].price;
      bool swept = false, done = false;
      if(gLv[i].beyond == 0)
        {
         if(beyondNow)
           {
            gLv[i].pushStart = t; gLv[i].ext = hiS ? gH[t] : gL[t]; gLv[i].extBar = t;
            if(closedBack) swept = true; else gLv[i].beyond = 1;
           }
        }
      else
        {
         if(hiS ? gH[t] > gLv[i].ext : gL[t] < gLv[i].ext) { gLv[i].ext = hiS ? gH[t] : gL[t]; gLv[i].extBar = t; }
         if(closedBack) swept = true;
         else { gLv[i].beyond++; if(gLv[i].beyond > Grace) done = true; }
        }
      if(swept || done)
        {
         int xEnd = done ? gLv[i].pushStart : t;
         LX2(gLv[i].ln, xEnd); TX(gLv[i].lb, xEnd);
         if(done) LCol(gLv[i].ln, A(gLv[i].col, 70));
        }
      if(swept && sweepOn)
        {
         if(SwMarker == SwBox) BNew(gLv[i].pushStart, MathMax(gLv[i].price, gLv[i].ext), t, MathMin(gLv[i].price, gLv[i].ext), A(gLv[i].col, 80), A(gLv[i].col, 40), sol, "", 0);
         else LNew(gLv[i].extBar, gLv[i].price, gLv[i].extBar, gLv[i].ext, A(gLv[i].col, 0), sol, 4);
         if(swBar != t || gLv[i].tier >= swTier)
           {
            swTier = gLv[i].tier; swDir = hiS ? -1 : 1; swLvl = gLv[i].price; swExt = gLv[i].ext; swBar = t; swCol = gLv[i].col;
           }
         Ev(true, "Sweep " + gLv[i].name + " " + Px2(gLv[i].price));
        }
      if(swept || done) ArrayRemove(gLv, i, 1);
      else if(ExtUnbr) { LX2(gLv[i].ln, t + 3); TX(gLv[i].lb, t + 3); }
     }

   //------------------------------------------------ FVG / IFVG (graphique)
   if(sweepOn && swBar == t) fvArmed = true;
   double atr = Atr14(t);
   bool bullG = on && FvOn && t >= 2 && gL[t] > gH[t - 2] && gC[t - 1] > gH[t - 2] && gL[t] - gH[t - 2] >= FvMinAtr * atr;
   bool bearG = on && FvOn && t >= 2 && gH[t] < gL[t - 2] && gC[t - 1] < gL[t - 2] && gL[t - 2] - gH[t] >= FvMinAtr * atr;
   if(bullG || bearG)
     {
      Gap g; g.top = bullG ? gL[t] : gL[t - 2]; g.bot = bullG ? gH[t - 2] : gH[t]; g.dir = bullG ? 1 : -1; g.xL = t - 2;
      g.inverted = false; g.bx = NAI; g.tracked = false; g.armLvl = NA; g.armDir = 0;
      if(FvMode == FvFvg)
        {
         if(FvShown == ShAll) { color c = g.dir == 1 ? FvBull : FvBear; g.bx = BNew(g.xL, g.top, t, g.bot, A(c, 80), A(c, 40), sol, FvLbl ? "FVG" : "", A(c, 0)); }
         else if(fvArmed && sweepOn && g.dir == swDir)
           {
            g.tracked = true; g.armLvl = swLvl; g.armDir = swDir;
            g.bx = BNew(g.xL, g.top, t, g.bot, A(swCol, 80), A(swCol, 40), sol, FvLbl ? "FVG" : "", A(swCol, 0));
            fvArmed = false;
            Ev(true, "Première FVG après sweep");
           }
        }
      Push(gGp, g);
      if(ArraySize(gGp) > 80) { if(!FvHist) BDel(gGp[0].bx); ArrayRemove(gGp, 0, 1); }
     }
   for(int i = ArraySize(gGp) - 1; i >= 0; i--)
     {
      if((bullG || bearG) && i == ArraySize(gGp) - 1) continue;
      bool drawn = gGp[i].bx != NAI;
      bool invBear = !gGp[i].inverted && gGp[i].dir == 1 && gC[t] < gGp[i].bot;
      bool invBull = !gGp[i].inverted && gGp[i].dir == -1 && gC[t] > gGp[i].top;
      if(FvMode == FvIfvg && (invBear || invBull))
        {
         gGp[i].inverted = true;
         int nd = invBear ? -1 : 1;
         if(FvShown == ShAll) { color c = nd == 1 ? FvBull : FvBear; gGp[i].bx = BNew(gGp[i].xL, gGp[i].top, t, gGp[i].bot, A(c, 80), A(c, 40), sol, FvLbl ? "IFVG" : "", A(c, 0)); }
         else if(fvArmed && sweepOn && nd == swDir)
           {
            gGp[i].tracked = true; gGp[i].armLvl = swLvl; gGp[i].armDir = swDir;
            gGp[i].bx = BNew(gGp[i].xL, gGp[i].top, t, gGp[i].bot, A(swCol, 80), A(swCol, 40), sol, FvLbl ? "IFVG" : "", A(swCol, 0));
            fvArmed = false;
            Ev(true, "Première IFVG après sweep");
           }
         continue;
        }
      if(!drawn) { if(invBear || invBull || gGp[i].inverted) ArrayRemove(gGp, i, 1); continue; }
      int  zDir  = FvMode == FvIfvg ? -gGp[i].dir : gGp[i].dir;
      bool armBk = gGp[i].tracked && (gGp[i].armDir == -1 ? gC[t] > gGp[i].armLvl : gC[t] < gGp[i].armLvl);
      bool mitig = zDir == 1 ? (FvInval == InvClose ? gC[t] < gGp[i].bot : gL[t] < gGp[i].bot) : (FvInval == InvClose ? gC[t] > gGp[i].top : gH[t] > gGp[i].top);
      if(armBk || mitig)
        {
         BX2(gGp[i].bx, t);
         if(FvHist) { BCol(gGp[i].bx, A(clrGray, 92), A(clrGray, 80)); gBx[gGp[i].bx].tc = A(clrGray, 60); }
         else BDel(gGp[i].bx);
         ArrayRemove(gGp, i, 1);
        }
      else BX2(gGp[i].bx, t + 3);
     }

   //------------------------------------------------ CISD / MSS
   bool body = CsConf == ConfBody;
   int  L = CsLen;
   if(PivotHigh(gH, t, L)) { sHiLvl = body ? MathMax(gO[t - L], gC[t - L]) : gH[t - L]; sHiBar = t - L; }
   if(PivotLow(gL, t, L))  { sLoLvl = body ? MathMin(gO[t - L], gC[t - L]) : gL[t - L]; sLoBar = t - L; }
   if(sweepOn && swBar == t) { csArmed = true; csArmDir = swDir; }
   int brk = 0, bx = NAI; double by = NA;
   if(sHiLvl != NA && gC[t] > sHiLvl)      { brk = 1;  bx = sHiBar; by = sHiLvl; sHiLvl = NA; }
   else if(sLoLvl != NA && gC[t] < sLoLvl) { brk = -1; bx = sLoBar; by = sLoLvl; sLoLvl = NA; }
   bool after = false;
   if(brk != 0)
     {
      bool tied = csArmed && sweepOn && brk == csArmDir;
      if(tied) { after = true; csArmed = false; Ev(true, (body ? "CISD" : "MSS") + " après sweep"); }
      bool draw = on && CsOn && ((CsShown == ShAll && brk != delivery) || (CsShown == ShFirst && tied));
      if(draw)
        {
         color c = brk == 1 ? CsBull : CsBear;
         LNew(bx, by, t, by, A(c, 0), dsh, 1);
         TNew((bx + t) / 2.0, by, body ? "CISD" : "MSS", A(c, 0), 0, brk == 1 ? LB_DOWN : LB_UP, 0);
        }
      delivery = brk;
     }
   //------------------------------------------------ signal : premier CISD / MSS de retournement après un sweep
   if(after && on && SgKeyOn && swExt != NA)
     {
      double sl = swExt - brk * SgBufAtr * atr;
      double rk = MathAbs(gC[t] - sl);
      if(rk > 0) PlanNew(brk, t, gC[t], sl, gC[t] + brk * SgRR * rk, brk == 1 ? gL[t] : gH[t], "");
     }
  }

//+------------------------------------------------------------------+
//| B. SESSION LIQUIDITY & PROFILE                                   |
//+------------------------------------------------------------------+
struct Sess
  {
   string name;
   color  col;
   int    x0, x1, hiBar, loBar, bx, mid, lb, hiLn, loLn;
   datetime t0;
   double hi, lo;
   bool   done, hiOpen, loOpen, hasProf;
  };
Sess   gSs[];
bool   gSIn[5];
int    gSCur[5];
int    gPObj[];      // objets des profils : indice d'objet
int    gPOwn[];      // … session propriétaire (indice dans gSs, décalé si suppression)
int    gPKind[];     // 0 boîte, 1 ligne

string SName(int k) { return k == 0 ? "Asia" : k == 1 ? "London" : k == 2 ? "NY AM" : k == 3 ? "NY Lunch" : "NY PM"; }
string STime(int k) { return k == 0 ? S1T : k == 1 ? S2T : k == 2 ? S3T : k == 3 ? S4T : S5T; }
color  SCol(int k)  { return k == 0 ? S1C : k == 1 ? S2C : k == 2 ? S3C : k == 3 ? S4C : S5C; }
bool   SOn(int k)   { return k == 0 ? S1On : k == 1 ? S2On : k == 2 ? S3On : k == 3 ? S4On : S5On; }

void SessReset()
  {
   ArrayFree(gSs); ArrayFree(gPObj); ArrayFree(gPOwn); ArrayFree(gPKind);
   for(int k = 0; k < 5; k++) { gSIn[k] = false; gSCur[k] = -1; }
  }

void ClearProfile(int s)
  {
   for(int i = ArraySize(gPObj) - 1; i >= 0; i--)
      if(gPOwn[i] == s)
        {
         if(gPKind[i] == 0) BDel(gPObj[i]); else LDel(gPObj[i]);
         ArrayRemove(gPObj, i, 1); ArrayRemove(gPOwn, i, 1); ArrayRemove(gPKind, i, 1);
        }
   if(s >= 0 && s < ArraySize(gSs)) gSs[s].hasProf = false;
  }
void AddPObj(int obj, int owner, int kind) { PushI(gPObj, obj); PushI(gPOwn, owner); PushI(gPKind, kind); }

double NiceRow(double rng)
  {
   double raw = MathMax(rng / 60.0, _Point);
   double mag = MathPow(10, MathFloor(MathLog10(raw)));
   double r = raw / mag;
   double m = r <= 1 ? 1 : r <= 2 ? 2 : r <= 2.5 ? 2.5 : r <= 5 ? 5 : 10;
   return MathMax(m * mag, _Point);
  }

//--- profil Volume / TPO d'une session à partir des bougies M1
void BuildProfile(int s, bool latest)
  {
   ClearProfile(s);
   Sess S = gSs[s];
   double rng = S.hi - S.lo;
   if(rng <= 0) return;
   MqlRates m[];
   int n = CopyRates(_Symbol, PERIOD_M1, S.t0, gT[S.x1] + gPer - 1, m);
   if(n <= 0) return;
   double rs = RowTicks > 0 ? RowTicks * _Point : NiceRow(rng);
   double base = MathFloor(S.lo / rs) * rs;
   int nr = (int)MathMin(MathMax(MathCeil((S.hi - base) / rs), 1), 150);
   int wBars = MathMax(S.x1 - S.x0 + 1, 3);
   int maxW = MathMax(wBars / 3, 1);
   double prof[]; ArrayResize(prof, nr); ArrayInitialize(prof, 0);
   int c1[], c2[], c3[]; ArrayResize(c1, nr); ArrayResize(c2, nr); ArrayResize(c3, nr);
   ArrayInitialize(c1, 0); ArrayInitialize(c2, 0); ArrayInitialize(c3, 0);
   string lets[]; ArrayResize(lets, nr);
   for(int r = 0; r < nr; r++) lets[r] = "";
   if(ProfType == PrVolume)
     {
      double totV = 0;
      for(int k = 0; k < n; k++) totV += (double)m[k].tick_volume;
      for(int k = 0; k < n; k++)
        {
         double bT = MathMax(m[k].open, m[k].close), bB = MathMin(m[k].open, m[k].close);
         int r1 = (int)MathMax(MathFloor((m[k].low - base) / rs), 0), r2 = (int)MathMin(MathFloor((m[k].high - base) / rs), nr - 1);
         if(r2 < r1) continue;
         double ws = 0;
         for(int r = r1; r <= r2; r++) { double lo = base + r * rs; ws += (lo + rs > bB && lo <= bT) ? 2.0 : 1.0; }
         double v = totV > 0 ? (double)m[k].tick_volume : 1.0;
         for(int r = r1; r <= r2; r++) { double lo = base + r * rs; prof[r] += v * ((lo + rs > bB && lo <= bT) ? 2.0 : 1.0) / ws; }
        }
      double sm[]; ArrayCopy(sm, prof);
      for(int r = 0; r < nr; r++)
        {
         double a = r > 0 ? prof[r - 1] : prof[r], c = r < nr - 1 ? prof[r + 1] : prof[r];
         sm[r] = (a + 2 * prof[r] + c) / 4.0;
        }
      ArrayCopy(prof, sm);
     }
   else
     {
      //--- TPO : période = p bougies du graphique pour tenir dans ~1/3 de la boîte
      int p = (int)MathMax(MathCeil(wBars / (double)maxW), 1);
      int nPer = (int)MathCeil(wBars / (double)p);
      string abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
      for(int j = 0; j < nPer; j++)
        {
         double pH = -DBL_MAX, pL = DBL_MAX;
         for(int x = S.x0 + j * p; x < S.x0 + (j + 1) * p && x <= S.x1; x++) { pH = MathMax(pH, gH[x]); pL = MathMin(pL, gL[x]); }
         if(pH == -DBL_MAX) continue;
         int r1 = (int)MathMax(MathFloor((pL - base) / rs), 0), r2 = (int)MathMin(MathFloor((pH - base) / rs), nr - 1);
         int third = (int)MathFloor(j * 3.0 / MathMax(nPer, 1));
         for(int r = r1; r <= r2; r++)
           {
            prof[r] += 1;
            if(third == 0) c1[r]++; else if(third == 1) c2[r]++; else c3[r]++;
            if(latest && TpoLet) lets[r] += StringSubstr(abc, j % 52, 1);
           }
        }
     }
   double tot = 0, mx = 0; int poc = 0;
   for(int r = 0; r < nr; r++) { tot += prof[r]; if(prof[r] > mx) { mx = prof[r]; poc = r; } }
   if(mx <= 0) return;
   int vaLo = poc, vaHi = poc; double acc = mx;
   while(acc < tot * 0.7 && (vaLo > 0 || vaHi < nr - 1))
     {
      double up = vaHi < nr - 1 ? prof[vaHi + 1] : -1, dn = vaLo > 0 ? prof[vaLo - 1] : -1;
      if(up >= dn) { vaHi++; acc += up; } else { vaLo--; acc += dn; }
     }
   for(int r = 0; r < nr; r++)
     {
      if(prof[r] <= 0) continue;
      double yLo = base + r * rs, yHi = yLo + rs;
      int tr = r == poc ? 35 : (r >= vaLo && r <= vaHi) ? 60 : 82;
      if(ProfType == PrVolume)
        {
         int len = (int)MathMax(MathRound(prof[r] / mx * maxW), 1);
         AddPObj(BNew(S.x0, yHi, S.x0 + len, yLo, A(S.col, tr), 0, sol, "", 0), s, 0);
        }
      else
        {
         int x = S.x0, last = NAI;
         int cs[3]; cs[0] = c1[r]; cs[1] = c2[r]; cs[2] = c3[r];
         int trs[3]; trs[0] = MathMax(tr - 25, 10); trs[1] = tr; trs[2] = MathMin(tr + 10, 92);
         for(int q = 0; q < 3; q++)
            if(cs[q] > 0) { last = BNew(x, yHi, x + cs[q], yLo, A(S.col, trs[q]), 0, sol, "", 0); AddPObj(last, s, 0); x += cs[q]; }
         if(latest && TpoLet && last != NAI) { BTxt(last, lets[r]); gBx[last].tc = A(clrGray, 0); }
        }
     }
   if(PocOn) AddPObj(LNew(S.x0, base + poc * rs + rs / 2, S.x1, base + poc * rs + rs / 2, A(S.col, 0), sol, 2), s, 1);
   if(VaOn)
     {
      AddPObj(LNew(S.x0, base + (vaHi + 1) * rs, S.x1, base + (vaHi + 1) * rs, A(S.col, 30), dot, 1), s, 1);
      AddPObj(LNew(S.x0, base + vaLo * rs, S.x1, base + vaLo * rs, A(S.col, 30), dot, 1), s, 1);
     }
   gSs[s].hasProf = true;
  }

void SessDelete(int s)
  {
   ClearProfile(s);
   BDel(gSs[s].bx); LDel(gSs[s].mid); TDel(gSs[s].lb); LDel(gSs[s].hiLn); LDel(gSs[s].loLn);
   ArrayRemove(gSs, s, 1);
   for(int i = 0; i < ArraySize(gPOwn); i++) if(gPOwn[i] > s) gPOwn[i]--;
   for(int k = 0; k < 5; k++) { if(gSCur[k] == s) gSCur[k] = -1; else if(gSCur[k] > s) gSCur[k]--; }
  }

void SessBar(int t)
  {
   bool ok = ModSessOn && gPer <= 3600;
   bool profTf = ProfOn && gPer <= 300;
   int  mins = NyMin(t);
   for(int k = 0; k < 5; k++)
     {
      bool in = ok && SOn(k) && InSess(mins, STime(k));
      bool started = in && !gSIn[k];
      bool ended = !in && gSIn[k] && gSCur[k] >= 0;
      if(ended)
        {
         int s = gSCur[k];
         gSs[s].done = true;
         if(LiqOn)
           {
            gSs[s].hiLn = LNew(gSs[s].hiBar, gSs[s].hi, t, gSs[s].hi, A(gSs[s].col, 0), (int)LiqStyleIn, 1);
            gSs[s].loLn = LNew(gSs[s].loBar, gSs[s].lo, t, gSs[s].lo, A(gSs[s].col, 0), (int)LiqStyleIn, 1);
            gSs[s].hiOpen = true; gSs[s].loOpen = true;
           }
         if(profTf && gSs[s].t0 >= TimeCurrent() - (DaysShow + 1) * 86400) BuildProfile(s, false);
         gSCur[k] = -1;
        }
      if(started)
        {
         Sess S;
         S.name = SName(k); S.col = SCol(k); S.x0 = t; S.x1 = t; S.t0 = gT[t]; S.hi = gH[t]; S.lo = gL[t];
         S.hiBar = t; S.loBar = t; S.done = false; S.hiOpen = false; S.loOpen = false; S.hasProf = false;
         S.bx = BNew(t, gH[t], t, gL[t], A(S.col, BoxTr), BoxBd ? A(S.col, 40) : 0, sol, "", 0);
         S.mid = SMid ? LNew(t, (gH[t] + gL[t]) / 2, t, (gH[t] + gL[t]) / 2, A(S.col, 30), dot, 1) : NAI;
         S.lb = SNames ? TNew(t, gH[t], S.name, A(S.col, 0), 0, LB_DOWN, 0) : NAI;
         S.hiLn = NAI; S.loLn = NAI;
         Push(gSs, S);
         gSCur[k] = ArraySize(gSs) - 1;
         Ev(AlStart, "Début de la session " + S.name);
        }
      if(in && gSCur[k] >= 0)
        {
         int s = gSCur[k];
         if(gH[t] > gSs[s].hi) { gSs[s].hi = gH[t]; gSs[s].hiBar = t; }
         if(gL[t] < gSs[s].lo) { gSs[s].lo = gL[t]; gSs[s].loBar = t; }
         gSs[s].x1 = t;
         BTB(gSs[s].bx, gSs[s].hi, gSs[s].lo); BX2(gSs[s].bx, t);
         if(gSs[s].mid != NAI) { LY(gSs[s].mid, (gSs[s].hi + gSs[s].lo) / 2); LX2(gSs[s].mid, t); }
         TY(gSs[s].lb, gSs[s].hi);
         //--- profil en direct de la session en cours (dernière bougie clôturée seulement)
         if(profTf && t >= gN - 2) BuildProfile(s, true);
        }
      gSIn[k] = in;
     }
   //--- liquidité et ménage
   datetime cutoff = gT[t] - DaysShow * 86400;
   for(int s = ArraySize(gSs) - 1; s >= 0; s--)
     {
      if(gSs[s].done && gSs[s].t0 < cutoff) { SessDelete(s); continue; }
      if(!gSs[s].done || gSs[s].x1 >= t) continue;
      if(gSs[s].hiOpen)
        {
         if(gH[t] > gSs[s].hi) { LX2(gSs[s].hiLn, t); gSs[s].hiOpen = false; Ev(AlTaken, "Haut de " + gSs[s].name + " pris " + Px2(gSs[s].hi)); }
         else LX2(gSs[s].hiLn, t + 3);
        }
      if(gSs[s].loOpen)
        {
         if(gL[t] < gSs[s].lo) { LX2(gSs[s].loLn, t); gSs[s].loOpen = false; Ev(AlTaken, "Bas de " + gSs[s].name + " pris " + Px2(gSs[s].lo)); }
         else LX2(gSs[s].loLn, t + 3);
        }
     }
   //--- seulement les ProfSess derniers profils
   int cnt = 0;
   for(int s = ArraySize(gSs) - 1; s >= 0; s--)
      if(gSs[s].hasProf) { cnt++; if(cnt > ProfSess) ClearProfile(s); }
  }

//+------------------------------------------------------------------+
//| C. AVERAGE RANGE PROJECTION (ADR / AWR / AMR)                    |
//+------------------------------------------------------------------+
MqlRates gAr[];
int      arK = -1, arX = 0;
datetime arT = 0;            // ouverture de la bougie de l'UT en cours (les indices de gAr changent au rechargement)
double   arO, arH, arL, arAR;
bool     ar50Done, ar100Done;

double ArAt(int k)
  {
   if(k - ArLen < 0) return NA;
   double s = 0;
   for(int i = k - ArLen; i < k; i++) s += gAr[i].high - gAr[i].low;
   return s / ArLen;
  }
string ArName() { return ArTf == PERIOD_W1 ? "AWR" : ArTf == PERIOD_MN1 ? "AMR" : "ADR"; }
string ArPH()   { return ArTf == PERIOD_W1 ? "PWH" : ArTf == PERIOD_MN1 ? "PMH" : "PDH"; }
string ArPL()   { return ArTf == PERIOD_W1 ? "PWL" : ArTf == PERIOD_MN1 ? "PML" : "PDL"; }
bool   ArOk()   { return ModAdrOn && gPer < PeriodSeconds(ArTf); }

void AdrReset() { arK = -1; arT = 0; arX = 0; arO = arH = arL = NA; arAR = NA; ar50Done = ar100Done = false; }

void AdrBar(int t)
  {
   if(!ArOk()) return;
   int k = RateAt(gAr, gT[t]);
   if(k < 0) return;
   if(gAr[k].time != arT)
     {
      if(ArHist && arK >= 0 && arAR != NA)
        {
         LNew(arX, arL + arAR, t - 1, arL + arAR, A(ArLvlC, 50), dot, 1);
         LNew(arX, arH - arAR, t - 1, arH - arAR, A(ArLvlC, 50), dot, 1);
        }
      arK = k; arT = gAr[k].time; arX = t; arO = gO[t]; arH = gH[t]; arL = gL[t]; arAR = ArAt(k);
      ar50Done = ar100Done = false;
     }
   else { arH = MathMax(arH, gH[t]); arL = MathMin(arL, gL[t]); }
   if(arAR != NA && arAR > 0)
     {
      double used = (arH - arL) / arAR * 100.0;
      if(used >= 50 && !ar50Done)   { ar50Done = true;  Ev(true, "50 % de l'" + ArName() + " utilisé"); }
      if(used >= 100 && !ar100Done) { ar100Done = true; Ev(true, ArName() + " atteint (100 %)"); }
     }
  }

void HLine(double x1, double x2, double y, uint c, int st, string txt)
  {
   if(y == NA) return;
   double yy = MathRound(YofPrice(y));
   DrawLine(MathRound(XofBar(x1)), yy, MathRound(XofBar(x2)), yy, st, 1, c);
   if(txt != "")
     {
      OLbl l; l.x = x2; l.y = y; l.txt = txt; l.tc = c; l.bg = 0; l.st = LB_RIGHT; l.sz = 0; l.alive = true;
      DrawLbl(l);
     }
  }

double gArUsed = NA;

void AdrRender()
  {
   gArUsed = NA;
   if(!ArOk() || arK < 0 || arAR == NA) return;
   arK = RateAt(gAr, arT);
   if(arK < 0) return;
   int last = gN - 1;
   //--- la bougie en cours compte (même période)
   double h = arH, l = arL;
   int kl = RateAt(gAr, gT[last]);
   if(kl >= 0 && gAr[kl].time == arT) { h = MathMax(h, gH[last]); l = MathMin(l, gL[last]); }
   double aHi = l + arAR, aLo = h - arAR;
   gArUsed = (h - l) / arAR * 100.0;
   double xEnd = ArCandles ? last + ArOff - 2 : last + 5;
   string nm = ArName();
   HLine(arX, xEnd, aHi, A(ArLvlC, 0), dot, ArNames ? nm + " High  " + Px2(aHi) : "");
   HLine(arX, xEnd, aLo, A(ArLvlC, 0), dot, ArNames ? nm + " Low  " + Px2(aLo) : "");
   if(Ar50)
     {
      HLine(arX, xEnd, l + arAR / 2, A(ArLvlC, 40), dsh, ArNames ? "50 %" : "");
      HLine(arX, xEnd, h - arAR / 2, A(ArLvlC, 40), dsh, ArNames ? "50 %" : "");
     }
   if(ArPrev && arK >= 1)
     {
      HLine(arX, xEnd, gAr[arK - 1].high, A(ArPrevC, 0), sol, ArNames ? ArPH() + "  " + Px2(gAr[arK - 1].high) : "");
      HLine(arX, xEnd, gAr[arK - 1].low, A(ArPrevC, 0), sol, ArNames ? ArPL() + "  " + Px2(gAr[arK - 1].low) : "");
     }
   if(!ArCandles) return;
   int slot = 0, step = ArW + 2;
   for(int k = MathMax(0, arK - (ArN - 1)); k <= arK; k++)
     {
      bool live = k == arK;
      double o = live ? arO : gAr[k].open, hh = live ? h : gAr[k].high, ll = live ? l : gAr[k].low, c = live ? gC[last] : gAr[k].close;
      double a = live ? arAR : ArAt(k);
      double x1 = last + ArOff + slot * step, x2 = x1 + ArW - 1, xm = x1 + ArW / 2.0;
      uint bc = c >= o ? A(ArUp, 0) : A(ArDn, 0);
      DrawLine(MathRound(XofBar(xm)), MathRound(YofPrice(hh)), MathRound(XofBar(xm)), MathRound(YofPrice(ll)), sol, 1, A(clrGray, 20));
      OBox b; b.x1 = x1; b.x2 = x2; b.top = MathMax(o, c); b.bot = MathMin(o, c); b.bg = bc; b.bd = bc; b.bst = sol; b.txt = ""; b.tc = 0; b.alive = true;
      DrawBoxObj(b);
      if(ArPct && a != NA && a > 0)
        {
         double pct = (hh - ll) / a * 100.0;
         OLbl lb; lb.x = xm; lb.y = hh; lb.txt = DoubleToString(pct, 0) + "%"; lb.tc = pct > 100 ? A(clrRed, 0) : (gDark ? A(clrWhite, 0) : A(clrBlack, 0)); lb.bg = 0; lb.st = LB_DOWN; lb.sz = 0; lb.alive = true;
         DrawLbl(lb);
        }
      if(live)
        {
         //--- cadre de projection en pointillés et marge restante (bleue)
         OBox f; f.x1 = x1 - 1; f.x2 = x2 + 1; f.top = aHi; f.bot = aLo; f.bg = 0; f.bd = A(ArLvlC, 0); f.bst = dot; f.txt = ""; f.tc = 0; f.alive = true;
         DrawBoxObj(f);
         if(aHi > hh) { f.top = aHi; f.bot = hh; f.bg = A(ArLvlC, 88); f.bd = 0; DrawBoxObj(f); }
         if(aLo < ll) { f.top = ll; f.bot = aLo; f.bg = A(ArLvlC, 88); f.bd = 0; DrawBoxObj(f); }
        }
      slot++;
     }
  }

//+------------------------------------------------------------------+
//| D. SMT DIVERGENCE + PSP / PCP                                    |
//+------------------------------------------------------------------+
string   gRef = "";
double   rO[], rH[], rL[], rC[];
struct SMark { int dir; double ext; int ln; int lb; };
SMark    gSm[], gPs[];
double   prH, prL, prH1, prL1;
int      prHB, prLB, lastBullSmt, lastBearSmt;

//--- actif corrélé : saisi, sinon choisi automatiquement parmi les noms habituels des courtiers
string FindRef()
  {
   if(RefSym != "") return SymbolSelect(RefSym, true) ? RefSym : "";
   string s = _Symbol, suf = "";
   int dot = StringFind(s, ".");
   if(dot > 0) suf = StringSubstr(s, dot);
   string up = s; StringToUpper(up);
   string c[];
   if(StringFind(up, "NDX") >= 0 || StringFind(up, "NAS") >= 0 || StringFind(up, "US100") >= 0 || StringFind(up, "USTEC") >= 0 || StringFind(up, "NQ") == 0)
     { PushS(c, "SPX500"); PushS(c, "US500"); PushS(c, "SP500"); PushS(c, "US500Cash"); PushS(c, "SPX500Cash"); PushS(c, "US500.cash"); PushS(c, "ES"); }
   else if(StringFind(up, "XAU") >= 0) { PushS(c, "XAGUSD"); }
   else if(StringFind(up, "EURUSD") >= 0) { PushS(c, "GBPUSD"); }
   else if(StringFind(up, "BTC") >= 0) { PushS(c, "ETHUSD"); }
   else if(StringFind(up, "GER") >= 0 || StringFind(up, "DE40") >= 0 || StringFind(up, "DAX") >= 0) { PushS(c, "EU50"); PushS(c, "STOXX50"); PushS(c, "EUSTX50"); }
   else if(StringFind(up, "US30") >= 0 || StringFind(up, "DJ") >= 0) { PushS(c, "SPX500"); PushS(c, "US500"); }
   for(int i = 0; i < ArraySize(c); i++)
     {
      if(suf != "" && SymbolSelect(c[i] + suf, true)) return c[i] + suf;
      if(SymbolSelect(c[i], true)) return c[i];
     }
   return "";
  }

bool SmtLoad()
  {
   ArrayResize(rO, gN); ArrayResize(rH, gN); ArrayResize(rL, gN); ArrayResize(rC, gN);
   for(int i = 0; i < gN; i++) { rO[i] = NA; rH[i] = NA; rL[i] = NA; rC[i] = NA; }
   if(!ModSmtOn) return true;
   if(gRef == "") gRef = FindRef();
   if(gRef == "") return true;                      // pas d'actif corrélé : module muet
   MqlRates r[];
   int n = CopyRates(gRef, PERIOD_CURRENT, gT[0], gT[gN - 1], r);
   if(n <= 0) return false;
   int j = 0;
   for(int i = 0; i < gN; i++)
     {
      while(j + 1 < n && r[j + 1].time <= gT[i]) j++;
      if(r[j].time == gT[i]) { rO[i] = r[j].open; rH[i] = r[j].high; rL[i] = r[j].low; rC[i] = r[j].close; }
     }
   return true;
  }

void SmtReset()
  {
   ArrayFree(gSm); ArrayFree(gPs);
   prH = prL = prH1 = prL1 = NA; prHB = prLB = NAI;
   lastBullSmt = lastBearSmt = -100000;
  }

bool Opp(int i) { return rO[i] != NA && rC[i] != NA && ((gC[i] > gO[i] && rC[i] < rO[i]) || (gC[i] < gO[i] && rC[i] > rO[i])); }

void SmtBar(int t)
  {
   if(!ModSmtOn || gRef == "") return;
   //--- SMT : l'un fait un nouvel extrême, l'autre non
   if(PivotHigh(gH, t, SmtLen))
     {
      int x = t - SmtLen; double p = gH[x], h1 = rH[x];
      if(prH != NA && h1 != NA && prH1 != NA && ((p > prH && h1 <= prH1) || (p <= prH && h1 > prH1)))
        {
         lastBearSmt = t;
         Ev(true, "-SMT avec " + gRef);
         if(SmtOn)
           {
            SMark m; m.dir = -1; m.ext = MathMax(p, prH);
            m.ln = LNew(prHB, prH, x, p, A(SmtBear, 0), sol, 1);
            m.lb = TNew(x, p, "-SMT", A(SmtBear, 0), 0, LB_DOWN, 1);
            Push(gSm, m);
           }
        }
      prH = p; prHB = x; prH1 = h1;
     }
   if(PivotLow(gL, t, SmtLen))
     {
      int x = t - SmtLen; double p = gL[x], l1 = rL[x];
      if(prL != NA && l1 != NA && prL1 != NA && ((p < prL && l1 >= prL1) || (p >= prL && l1 < prL1)))
        {
         lastBullSmt = t;
         Ev(true, "+SMT avec " + gRef);
         if(SmtOn)
           {
            SMark m; m.dir = 1; m.ext = MathMin(p, prL);
            m.ln = LNew(prLB, prL, x, p, A(SmtBull, 0), sol, 1);
            m.lb = TNew(x, p, "+SMT", A(SmtBull, 0), 0, LB_UP, 1);
            Push(gSm, m);
           }
        }
      prL = p; prLB = x; prL1 = l1;
     }
   //--- PSP : couleurs opposées au swing ; PCP : la bougie suivante clôture au-delà du corps
   int k = PspLen;
   bool bullPcp = false, bearPcp = false;
   double ext = NA;
   if(PivotHigh(gH, t, k) && Opp(t - k))
     {
      bool pcp = gC[t - k + 1] < MathMin(gO[t - k], gC[t - k]);
      bearPcp = pcp; ext = gH[t - k];
      if(pcp ? PcpOn : PspOn)
        {
         SMark m; m.dir = -1; m.ext = gH[t - k]; m.ln = NAI;
         m.lb = TNew(t - k, gH[t - k], pcp ? "PCP" : "PSP", A(clrWhite, 0), A(PBear, pcp ? 0 : 40), LB_DOWN, 0);
         Push(gPs, m);
        }
      Ev(true, pcp ? "PCP baissier" : "PSP baissier");
     }
   if(PivotLow(gL, t, k) && Opp(t - k))
     {
      bool pcp = gC[t - k + 1] > MathMax(gO[t - k], gC[t - k]);
      bullPcp = pcp; ext = gL[t - k];
      if(pcp ? PcpOn : PspOn)
        {
         SMark m; m.dir = 1; m.ext = gL[t - k]; m.ln = NAI;
         m.lb = TNew(t - k, gL[t - k], pcp ? "PCP" : "PSP", A(clrWhite, 0), A(PBull, pcp ? 0 : 40), LB_UP, 0);
         Push(gPs, m);
        }
      Ev(true, pcp ? "PCP haussier" : "PSP haussier");
     }
   //--- supprimés quand le prix casse l'extrême
   for(int i = ArraySize(gSm) - 1; i >= 0; i--)
      if(gSm[i].dir == -1 ? gH[t] > gSm[i].ext : gL[t] < gSm[i].ext) { LDel(gSm[i].ln); TDel(gSm[i].lb); ArrayRemove(gSm, i, 1); }
   for(int i = ArraySize(gPs) - 1; i >= 0; i--)
      if(gPs[i].dir == -1 ? gH[t] > gPs[i].ext : gL[t] < gPs[i].ext) { TDel(gPs[i].lb); ArrayRemove(gPs, i, 1); }
   //--- signal « SMT » : PCP (+ SMT récent dans le même sens)
   int d = bullPcp ? 1 : bearPcp ? -1 : 0;
   if(SgSmtOn && d != 0 && ext != NA && (!NeedSmt || t - (d == 1 ? lastBullSmt : lastBearSmt) <= SmtBars))
     {
      double sl = ext - d * SgBufAtr * Atr14(t);
      double rk = MathAbs(gC[t] - sl);
      if(rk > 0) PlanNew(d, t, gC[t], sl, gC[t] + d * SgRR * rk, d == 1 ? gL[t] : gH[t], "SMT");
     }
  }

double Corr(int len)
  {
   int last = gN - 2;
   double sx = 0, sy = 0, sxx = 0, syy = 0, sxy = 0; int n = 0;
   for(int i = MathMax(0, last - len + 1); i <= last; i++)
     {
      if(rC[i] == NA) continue;
      sx += gC[i]; sy += rC[i]; sxx += gC[i] * gC[i]; syy += rC[i] * rC[i]; sxy += gC[i] * rC[i]; n++;
     }
   if(n < 5) return NA;
   double cv = sxy / n - sx / n * sy / n, vx = sxx / n - sx / n * sx / n, vy = syy / n - sy / n * sy / n;
   return vx > 0 && vy > 0 ? cv / MathSqrt(vx * vy) : NA;
  }

//+------------------------------------------------------------------+
//| Points d'entrée du moteur                                        |
//+------------------------------------------------------------------+
bool ModLoad()
  {
   if(ModAdrOn)
     {
      ArraySetAsSeries(gAr, false);
      if(CopyRates(_Symbol, ArTf, 0, 400, gAr) < ArLen + 2) return false;
     }
   return SmtLoad();
  }

void ModReset() { KeyReset(); SessReset(); AdrReset(); SmtReset(); }

void ModBar(int t)
  {
   KeyBar(t);
   SessBar(t);
   AdrBar(t);
   SmtBar(t);
   PlanStep(t, SgHorizon);
  }

void ModRender()
  {
   AdrRender();
   PlanRender(SgPlans, SgTags, SgBull, SgBear, "");
   //--- petit tableau
   string cells[]; uint fg[]; uint bg[];
   uint fgc = gDark ? ColorToARGB(C'209,212,220', 255) : ColorToARGB(C'19,23,34', 255);
   uint mut = gDark ? ColorToARGB(C'209,212,220', 150) : ColorToARGB(C'19,23,34', 150);
   uint bgc = gDark ? ColorToARGB(C'19,23,34', 230) : ColorToARGB(clrWhite, 230);
   int rows = 0;
   PushS(cells, "CX G1"); PushU(fg, fgc); PushU(bg, bgc);
   string sw = swDir == 0 ? "—" : (swDir == 1 ? gUp + " bas pris " : gDn + " haut pris ") + Px2(swLvl);
   PushS(cells, sw); PushU(fg, swDir == 1 ? A(SgBull, 0) : swDir == -1 ? A(SgBear, 0) : mut); PushU(bg, bgc); rows++;
   if(ArOk() && gArUsed != NA)
     {
      PushS(cells, ArName() + " utilisé"); PushU(fg, mut); PushU(bg, bgc);
      PushS(cells, DoubleToString(gArUsed, 0) + " %  (" + Px2(arAR) + ")"); PushU(fg, gArUsed > 100 ? A(clrRed, 0) : fgc); PushU(bg, bgc); rows++;
     }
   if(ModSmtOn)
     {
      double c = gRef == "" ? NA : Corr(CorrLen);
      PushS(cells, "Corrélation " + (gRef == "" ? "(actif introuvable)" : gRef)); PushU(fg, mut); PushU(bg, bgc);
      PushS(cells, c == NA ? "—" : DoubleToString(c, 2)); PushU(fg, c != NA && c >= 0.7 ? A(SmtBull, 0) : c != NA && c <= 0.3 ? A(SmtBear, 0) : fgc); PushU(bg, bgc); rows++;
     }
   DrawGrid(0, 2, rows, cells, fg, bg, 0);
  }
