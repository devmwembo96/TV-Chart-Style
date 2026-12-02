//+------------------------------------------------------------------+
//| CX_Groupe2.mq5                                                   |
//| CX Groupe 2 · CRT multi-UT (version MT5, modèle CX)              |
//| Portage de Pine/CX_Groupe2.pine (reproductions CX, d'après leurs |
//| descriptions publiques, des indicateurs de Milana Trades) :      |
//|  A. CRT + Daily Bias : tableau des biais D / W / H4 (+1 UT),     |
//|     bougies piège du graphique (option)                          |
//|  B. CRT PRO : modèle C1 / C2 sur 3 UT supérieures projeté,       |
//|     SSMT standard / caché avec l'actif corrélé, CISD, bougies    |
//|     des UT supérieures à droite avec compte à rebours            |
//|  C. True Opens Pro : TDO, TWO, TMO, TLO, TNY, NYAM, NYPM, TAO,   |
//|     18:00 (heure de New York) + première FVG, cycles QT          |
//|  D. AMD Phases (mode Sessions)                                   |
//|  E. Signaux BUY / SELL : CRT d'UT supérieure + CISD, SL derrière |
//|     la mèche C2, TP sur l'autre côté de C1                       |
//| Calcul sur bougies clôturées ; dessin CCanvas épuré.             |
//| Indicateur seul : aucun ordre.                                   |
//+------------------------------------------------------------------+
#property copyright   "CX Groupe 2"
#property version     "1.00"
#property description "CX Groupe 2 : biais D / W, CRT multi-UT + SSMT + CISD, bougies HTF, True Opens + première FVG, cycles Quarterly Theory, AMD Phases, signaux BUY / SELL avec SL et TP."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#include <Canvas\Canvas.mqh>

enum ENUM_LS    { sLsSol = 0,   // Solid
                  sLsDsh = 1,   // Dashed
                  sLsDot = 2    // Dotted
                };
enum ENUM_CISD  { CsAfter = 0,  // Only after CRT
                  CsAll = 1,    // All
                  CsNone = 2    // None
                };
enum ENUM_ASIZE { AsTiny = 0,   // Tiny (25 % de l'ADR)
                  AsSmall = 1,  // Small (40 %)
                  AsLarge = 2   // Large (60 %)
                };

input group "0. Modules"
input bool   ModBias    = true;              // Tableau des biais (D / W + 2 UT)
input bool   ModCrt     = false;             // CRT du graphique (bougies piège)
input bool   ModMtf     = true;              // CRT multi-UT + SSMT + CISD
input bool   ModHtfC    = true;              // Bougies des UT supérieures (à droite)
input bool   ModOpen    = true;              // True Opens + première FVG
input bool   ModQt      = true;              // Cycles Quarterly Theory
input bool   ModAmd     = true;              // AMD Phases
input bool   ModSig     = true;              // Signaux BUY / SELL (ajout CX)
input bool   InpSrvUsDst = true;             // Le courtier suit l'heure d'été US (GMT+2 / GMT+3)

input group "A. Bias"
input bool   BD         = true;              // Daily
input bool   BW         = true;              // Weekly
input bool   BX1On      = true;              // UT 1
input ENUM_TIMEFRAMES BX1Tf = PERIOD_H4;     // UT 1 : unité de temps
input bool   BX2On      = false;             // UT 2
input ENUM_TIMEFRAMES BX2Tf = PERIOD_H1;     // UT 2 : unité de temps

input group "A'. CRT (chart)"
input int    CrLen      = 20;                // Length (bars)
input bool   CrClear    = true;              // Clear previous CRT when a new trap forms
input color  CrBullC    = C'0,188,212';      // Bullish trap
input color  CrBearC    = C'255,152,0';      // Bearish trap

input group "B. CRT multi-timeframe"
input bool   Tf1On      = true;              // TF1
input ENUM_TIMEFRAMES Tf1 = PERIOD_H1;       // TF1 : unité de temps
input color  Tf1C       = C'41,98,255';      // TF1 : couleur
input bool   Tf2On      = true;              // TF2
input ENUM_TIMEFRAMES Tf2 = PERIOD_H4;       // TF2 : unité de temps
input color  Tf2C       = C'156,39,176';     // TF2 : couleur
input bool   Tf3On      = true;              // TF3
input ENUM_TIMEFRAMES Tf3 = PERIOD_D1;       // TF3 : unité de temps
input color  Tf3C       = C'255,152,0';      // TF3 : couleur
input int    CrtW       = 1;                 // Line width
input bool   EqOn       = true;              // Equilibrium (0.5)
input string CorrSym    = "";                // Correlated asset (vide = auto : NDX > SPX500 / US500, XAU > XAG…)
input ENUM_CISD CisdShown = CsAfter;         // CISD shown

input group "B'. HTF candles"
input int    HcN        = 3;                 // Candles per timeframe
input int    HcOff      = 8;                 // Distance from price (bars)
input int    HcW        = 2;                 // Candle width (bars)
input color  HcUp       = C'8,153,129';      // Up
input color  HcDn       = C'242,54,69';      // Down

input group "C. True Opens (New York)"
input bool   OTDO       = true;          // TDO 00:00
input color  CTDO       = C'41,98,255';   // TDO 00:00 : couleur
input bool   OTWO       = true;          // TWO Sun 18:00
input color  CTWO       = C'233,30,99';   // TWO Sun 18:00 : couleur
input bool   OTMO       = false;         // TMO 18:00 2nd Monday
input color  CTMO       = C'255,87,34';   // TMO 18:00 2nd Monday : couleur
input bool   OTLO       = true;          // TLO 01:30
input color  CTLO       = C'0,188,212';   // TLO 01:30 : couleur
input bool   OTNY       = true;          // TNY 07:30
input color  CTNY       = C'76,175,80';   // TNY 07:30 : couleur
input bool   ONYA       = true;          // NYAM 09:30
input color  CNYA       = C'156,39,176';   // NYAM 09:30 : couleur
input bool   ONYP       = false;         // NYPM 13:30
input color  CNYP       = C'121,85,72';   // NYPM 13:30 : couleur
input bool   OTAO       = false;         // TAO 19:30
input color  CTAO       = C'255,152,0';   // TAO 19:30 : couleur
input bool   O18        = false;         // 18:00 (Tue–Fri)
input color  C18        = C'120,123,134';   // 18:00 (Tue–Fri) : couleur
input ENUM_LS OStyle    = sLsDot;            // Line style
input bool   OHist      = false;             // Keep history
input bool   FOn        = true;              // First FVG after each open
input double FMin       = 0.0;               // First FVG : size filter (× ATR 14)
input bool   FSessCol   = true;              // First FVG : session color (sinon bull / bear)
input int    FTr        = 80;                // First FVG : transparency

input group "C''. Quarterly Theory cycles"
input bool   QAuto      = true;              // Auto mode (<= M5 : 90 min + 6 h ; M5–H1 : jour ; >= H1 : semaine)
input bool   Q90On      = true;              // 90 min (manuel)
input bool   Q6On       = true;              // 6 h (manuel)
input bool   QDOn       = false;             // Daily (manuel)
input bool   QWOn       = false;             // Weekly (manuel)
input bool   QFib       = false;             // Fibonacci 0.25 / 0.5 / 0.75
input bool   QHist      = true;              // Keep history
input color  QAsia      = C'255,152,0';      // Asia
input color  QLon       = C'41,98,255';      // London
input color  QNy        = C'156,39,176';     // NY
input color  QPm        = C'0,137,123';      // PM

input group "D. AMD Phases (Asia 20:00 – 00:00, M avant 11:00, D avant 16:00 NY)"
input ENUM_ASIZE ASize  = AsSmall;           // Range size
input int    AWin       = 6;                 // Return window (bars)
input int    AHistN     = 10;                // History (cycles)
input bool   AOut       = true;              // Outcome notes
input bool   AFail      = true;              // Show failed cycles
input color  AColA      = C'120,123,134';    // A
input color  AColM      = C'255,152,0';      // M
input color  AColD      = C'41,98,255';      // D

input group "E. Signaux BUY / SELL (CRT + CISD)"
input bool   SgBias     = true;              // Ne pas aller contre le biais Daily
input double SgBuf      = 0.1;               // Marge du SL (× ATR 14)
input double SgMinR     = 1.0;               // TP minimum (× risque)
input int    SgHorizon  = 200;               // Fin du plan sans TP ni SL (bougies)
input int    SgPlans    = 3;                 // Plans de trade dessinés
input int    SgTags     = 6;                 // Étiquettes BUY / SELL
input color  SgBull     = C'0,230,168';      // Haussier / TP
input color  SgBear     = C'255,59,105';     // Baissier / SL

input group "Alertes et calcul"
input bool   AlPopup    = true;              // Fenêtre et son MT5
input bool   AlPush     = true;              // Notification mobile (MetaQuotes ID)
input int    InpMaxBars = 3000;              // Bougies calculées

string gShort = "CX G2";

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
//| Données des unités supérieures                                   |
//+------------------------------------------------------------------+
MqlRates gRD[], gRW[], gRX1[], gRX2[], gR1[], gR2[], gR3[], gF1[], gF2[], gF3[];
string   gRef = "";
color    cBull = C'8,153,129', cBear = C'242,54,69', cNeu = C'120,123,134';

string FindRef()
  {
   if(CorrSym != "") return SymbolSelect(CorrSym, true) ? CorrSym : "";
   string s = _Symbol, suf = "";
   int dt = StringFind(s, ".");
   if(dt > 0) suf = StringSubstr(s, dt);
   string up = s; StringToUpper(up);
   string c[];
   if(StringFind(up, "NDX") >= 0 || StringFind(up, "NAS") >= 0 || StringFind(up, "US100") >= 0 || StringFind(up, "USTEC") >= 0 || StringFind(up, "NQ") == 0)
     { PushS(c, "SPX500"); PushS(c, "US500"); PushS(c, "SP500"); PushS(c, "US500Cash"); PushS(c, "SPX500Cash"); PushS(c, "US500.cash"); PushS(c, "ES"); }
   else if(StringFind(up, "XAU") >= 0) PushS(c, "XAGUSD");
   else if(StringFind(up, "EURUSD") >= 0) PushS(c, "GBPUSD");
   else if(StringFind(up, "BTC") >= 0) PushS(c, "ETHUSD");
   else if(StringFind(up, "GER") >= 0 || StringFind(up, "DE40") >= 0 || StringFind(up, "DAX") >= 0) { PushS(c, "EU50"); PushS(c, "STOXX50"); PushS(c, "EUSTX50"); }
   for(int i = 0; i < ArraySize(c); i++)
     {
      if(suf != "" && SymbolSelect(c[i] + suf, true)) return c[i] + suf;
      if(SymbolSelect(c[i], true)) return c[i];
     }
   return "";
  }

bool LoadR(string sym, ENUM_TIMEFRAMES tf, MqlRates &r[], int n)
  {
   ArraySetAsSeries(r, false);
   return CopyRates(sym, tf, 0, n, r) >= 5;
  }

string TfName(ENUM_TIMEFRAMES tf)
  {
   return tf == PERIOD_H1 ? "H1" : tf == PERIOD_H4 ? "H4" : tf == PERIOD_D1 ? "D1" : tf == PERIOD_W1 ? "W1" : tf == PERIOD_MN1 ? "MN" :
          tf == PERIOD_M15 ? "M15" : tf == PERIOD_M30 ? "M30" : tf == PERIOD_H2 ? "H2" : tf == PERIOD_H8 ? "H8" : "UT";
  }

//+------------------------------------------------------------------+
//| A. BIAIS                                                         |
//+------------------------------------------------------------------+
int BiasOf(const MqlRates &r[], string &why)
  {
   int n = ArraySize(r);
   why = "—";
   if(n < 3) return 0;
   double h1 = r[n - 2].high, l1 = r[n - 2].low, c1 = r[n - 2].close, h2 = r[n - 3].high, l2 = r[n - 3].low;
   bool upF = h1 > h2 && c1 <= h2, dnF = l1 < l2 && c1 >= l2;
   if(c1 > h2)            { why = "Clôture > haut préc."; return 1; }
   if(c1 < l2)            { why = "Clôture < bas préc."; return -1; }
   if(upF && !dnF)        { why = "Cassure haute ratée"; return -1; }
   if(dnF && !upF)        { why = "Cassure basse ratée"; return 1; }
   why = upF && dnF ? "Balayage des deux côtés" : "Inside bar";
   return 0;
  }

//--- biais Daily à la bougie t (bougies terminées seulement)
int BiasDAt(int t)
  {
   int k = RateAt(gRD, gT[t]);
   if(k < 2) return 0;
   double h1 = gRD[k - 1].high, l1 = gRD[k - 1].low, c1 = gRD[k - 1].close, h2 = gRD[k - 2].high, l2 = gRD[k - 2].low;
   if(c1 > h2) return 1;
   if(c1 < l2) return -1;
   bool upF = h1 > h2 && c1 <= h2, dnF = l1 < l2 && c1 >= l2;
   if(upF && !dnF) return -1;
   if(dnF && !upF) return 1;
   return 0;
  }

//+------------------------------------------------------------------+
//| A'. CRT DU GRAPHIQUE                                             |
//+------------------------------------------------------------------+
int gCrObj[];
void CrtChartBar(int t)
  {
   if(!ModCrt || t < 1) return;
   bool bull = gL[t] < gL[t - 1] && gC[t] > gO[t];
   bool bear = gH[t] > gH[t - 1] && gC[t] < gO[t];
   if(!bull && !bear) return;
   if(CrClear)
     {
      for(int i = 0; i < ArraySize(gCrObj); i++) { int o = gCrObj[i]; if(o >= 1000000) TDel(o - 1000000); else LDel(o); }
      ArrayFree(gCrObj);
     }
   color c = bull ? CrBullC : CrBearC;
   PushI(gCrObj, LNew(t, gH[t], t + CrLen, gH[t], A(c, 0), dot, 1));
   PushI(gCrObj, LNew(t, gL[t], t + CrLen, gL[t], A(c, 0), dot, 1));
   PushI(gCrObj, 1000000 + TNew(t + CrLen, gH[t], "CRT H", A(c, 0), 0, LB_RIGHT, 0));
   PushI(gCrObj, 1000000 + TNew(t + CrLen, gL[t], "CRT L", A(c, 0), 0, LB_RIGHT, 0));
   PushI(gCrObj, 1000000 + TNew(t, bull ? gL[t] : gH[t], "CRT", A(c, 0), 0, bull ? LB_UP : LB_DOWN, 0));
   Ev(true, bull ? "CRT haussier" : "CRT baissier");
  }

//+------------------------------------------------------------------+
//| B. CRT MULTI-UT + SSMT + CISD                                    |
//+------------------------------------------------------------------+
struct Crt { int dir; string tfn; color col; double c1H, c1L, c2X; bool live; int lH, lL, lX, lE, lb; string txt; };
Crt      gCr[];
datetime gCrT[3];
int      lastCrtDir;
double   lastCrtTp, lastCrtSl;
double   bullCisdLvl, bearCisdLvl;
int      bullCisdBar, bearCisdBar;
bool     cisdBullNow, cisdBearNow;

void CrtStep(int i, int t, bool on, ENUM_TIMEFRAMES tf, color col, const MqlRates &R[], const MqlRates &F[])
  {
   if(!on || !ModMtf || PeriodSeconds(tf) <= gPer) return;
   int k = RateAt(R, gT[t]);
   if(k < 2 || R[k].time == gCrT[i]) return;
   gCrT[i] = R[k].time;                         // première bougie du graphique dans cette bougie de l'UT
   double h1 = R[k - 2].high, l1 = R[k - 2].low, c1 = R[k - 2].close;
   double h2 = R[k - 1].high, l2 = R[k - 1].low, c2 = R[k - 1].close;
   int dir = 0;
   if(l2 < l1 && c2 > l1 && c2 < h1) dir = 1;
   else if(h2 > h1 && c2 < h1 && c2 > l1) dir = -1;
   if(dir == 0) return;
   //--- SSMT avec l'actif corrélé (mêmes bougies)
   string ss = "";
   int f1 = RateAt(F, R[k - 2].time), f2 = RateAt(F, R[k - 1].time);
   if(gRef != "" && f1 >= 0 && f2 >= 0 && F[f1].time == R[k - 2].time && F[f2].time == R[k - 1].time)
     {
      bool std = dir == 1 ? F[f2].low >= F[f1].low : F[f2].high <= F[f1].high;
      bool hid = dir == 1 ? (c2 < c1 && F[f2].close >= F[f1].close) || (c2 >= c1 && F[f2].close < F[f1].close)
                          : (c2 > c1 && F[f2].close <= F[f1].close) || (c2 <= c1 && F[f2].close > F[f1].close);
      ss = std ? "SSMT" : hid ? "H-SSMT" : "";
     }
   string nm = TfName(tf);
   for(int j = 0; j < ArraySize(gCr); j++) if(gCr[j].tfn == nm) gCr[j].live = false;
   int x0 = R[k - 2].time < gT[0] ? 0 : BarAt(R[k - 2].time);
   Crt c;
   c.dir = dir; c.tfn = nm; c.col = col; c.c1H = h1; c.c1L = l1; c.c2X = dir == 1 ? l2 : h2; c.live = true;
   c.lH = LNew(x0, h1, t, h1, A(col, 0), sol, CrtW);
   c.lL = LNew(x0, l1, t, l1, A(col, 0), sol, CrtW);
   c.lX = LNew(x0, c.c2X, t, c.c2X, A(col, 30), dot, 1);
   c.lE = EqOn ? LNew(x0, (h1 + l1) / 2, t, (h1 + l1) / 2, A(col, 50), dsh, 1) : NAI;
   c.txt = "CRT " + nm + " " + (dir == 1 ? gUp : gDn) + (ss != "" ? " · " + ss : "");
   c.lb = TNew(t, dir == 1 ? h1 : l1, c.txt, A(col, 0), A(col, 85), LB_RIGHT, 0);
   Push(gCr, c);
   if(ArraySize(gCr) > 30)
     {
      LDel(gCr[0].lH); LDel(gCr[0].lL); LDel(gCr[0].lX); LDel(gCr[0].lE); TDel(gCr[0].lb);
      ArrayRemove(gCr, 0, 1);
     }
   lastCrtDir = dir; lastCrtTp = dir == 1 ? h1 : l1; lastCrtSl = c.c2X;
   Ev(true, c.txt);
  }

void CrtBar(int t)
  {
   //--- de la plus grande à la plus petite UT : la plus petite devient la référence des signaux
   CrtStep(2, t, Tf3On, Tf3, Tf3C, gR3, gF3);
   CrtStep(1, t, Tf2On, Tf2, Tf2C, gR2, gF2);
   CrtStep(0, t, Tf1On, Tf1, Tf1C, gR1, gF1);
   for(int j = 0; j < ArraySize(gCr); j++)
     {
      if(!gCr[j].live) continue;
      bool hitT = gCr[j].dir == 1 ? gH[t] >= gCr[j].c1H : gL[t] <= gCr[j].c1L;
      bool hitS = gCr[j].dir == 1 ? gC[t] < gCr[j].c2X : gC[t] > gCr[j].c2X;
      LX2(gCr[j].lH, t); LX2(gCr[j].lL, t); LX2(gCr[j].lX, t); LX2(gCr[j].lE, t); TX(gCr[j].lb, t);
      if(hitT || hitS) { gCr[j].live = false; TTxt(gCr[j].lb, gCr[j].txt + " " + (hitT ? gOk : gKo)); }
     }
   if(lastCrtDir != 0 && (lastCrtDir == 1 ? gC[t] < lastCrtSl || gH[t] >= lastCrtTp : gC[t] > lastCrtSl || gL[t] <= lastCrtTp))
      lastCrtDir = 0;
   //--- CISD : clôture au-delà de l'ouverture de la série de bougies opposées
   cisdBullNow = false; cisdBearNow = false;
   if(t < 1) return;
   if(gC[t] < gO[t] && gC[t - 1] >= gO[t - 1]) { bullCisdLvl = gO[t]; bullCisdBar = t; }
   if(gC[t] > gO[t] && gC[t - 1] <= gO[t - 1]) { bearCisdLvl = gO[t]; bearCisdBar = t; }
   cisdBullNow = bullCisdLvl != NA && gC[t] > bullCisdLvl && gC[t - 1] <= bullCisdLvl;
   cisdBearNow = bearCisdLvl != NA && gC[t] < bearCisdLvl && gC[t - 1] >= bearCisdLvl;
   bool after = (cisdBullNow && lastCrtDir == 1) || (cisdBearNow && lastCrtDir == -1);
   if(ModMtf && (cisdBullNow || cisdBearNow) && (CisdShown == CsAll || (CisdShown == CsAfter && after)))
     {
      double y = cisdBullNow ? bullCisdLvl : bearCisdLvl;
      int x = cisdBullNow ? bullCisdBar : bearCisdBar;
      color c = cisdBullNow ? cBull : cBear;
      LNew(x, y, t, y, A(c, 0), dsh, 1);
      TNew(t, y, "CISD", A(c, 0), 0, cisdBullNow ? LB_UP : LB_DOWN, 0);
     }
   if(after) Ev(true, "CISD dans le sens de la CRT");
   //--- E. signal : CRT vivante + CISD dans son sens, pas contre le biais Daily
   if(ModSig && ModMtf && after)
     {
      int d = cisdBullNow ? 1 : -1;
      bool bOk = !SgBias || BiasDAt(t) != -d;
      double sl = lastCrtSl - d * SgBuf * Atr14(t);
      double rk = MathAbs(gC[t] - sl);
      double rr = rk > 0 ? (lastCrtTp - gC[t]) * d / rk : 0;
      if(bOk && rk > 0 && rr >= SgMinR)
        {
         PlanNew(d, t, gC[t], sl, lastCrtTp, d == 1 ? gL[t] : gH[t], "");
         lastCrtDir = 0;                                // un signal par CRT
        }
     }
   if(cisdBullNow) bullCisdLvl = NA;
   if(cisdBearNow) bearCisdLvl = NA;
  }

//+------------------------------------------------------------------+
//| C. TRUE OPENS + PREMIÈRE FVG                                     |
//+------------------------------------------------------------------+
struct TOpen { string name; color col; int prio; double price; int x0, ln, lb; bool scan; int fb; double fTop, fBot; string fTxt; };
TOpen gOp[];
int   gPrevMin = -1;

bool OpenHit(int mins, int target, bool dayOk)
  {
   if(!dayOk || gPrevMin < 0) return false;
   return (mins >= target && gPrevMin < target) || (mins >= target && mins < gPrevMin);
  }

void NewOpen(int t, bool hit, bool on, string nm, color col, int prio)
  {
   if(!hit || !on || !ModOpen || gPer >= 86400) return;
   for(int i = ArraySize(gOp) - 1; i >= 0; i--)
     {
      string n = gOp[i].name;
      if(n == nm || StringFind(n, nm + " &") >= 0 || StringFind(n, "& " + nm) >= 0)
        {
         if(OHist) { LX2(gOp[i].ln, t); TDel(gOp[i].lb); }
         else { LDel(gOp[i].ln); TDel(gOp[i].lb); BDel(gOp[i].fb); }
         ArrayRemove(gOp, i, 1);
        }
     }
   for(int i = 0; i < ArraySize(gOp); i++)
      if(MathAbs(gOp[i].price - gO[t]) <= _Point)
        {
         gOp[i].name = gOp[i].name + " & " + nm;
         TTxt(gOp[i].lb, gOp[i].name);
         if(prio > gOp[i].prio) { gOp[i].prio = prio; gOp[i].col = col; LCol(gOp[i].ln, A(col, 0)); TCol(gOp[i].lb, A(col, 0)); }
         return;
        }
   TOpen o;
   o.name = nm; o.col = col; o.prio = prio; o.price = gO[t]; o.x0 = t;
   o.ln = LNew(t, gO[t], t + 5, gO[t], A(col, 0), (int)OStyle, 1);
   o.lb = TNew(t + 5, gO[t], nm, A(col, 0), 0, LB_RIGHT, 0);
   o.scan = FOn; o.fb = NAI; o.fTop = NA; o.fBot = NA; o.fTxt = "";
   Push(gOp, o);
  }

void OpensBar(int t)
  {
   int mins = NyMin(t), dow = NyDow(t), dom = NyDay(t);
   NewOpen(t, OpenHit(mins, 1080, dow == 0), OTWO, "TWO", CTWO, 9);
   NewOpen(t, OpenHit(mins, 1080, dow == 1 && dom >= 8 && dom <= 14), OTMO, "TMO", CTMO, 10);
   NewOpen(t, OpenHit(mins, 0, true) && mins < 60, OTDO, "TDO", CTDO, 8);
   NewOpen(t, OpenHit(mins, 90, true), OTLO, "TLO", CTLO, 5);
   NewOpen(t, OpenHit(mins, 450, true), OTNY, "TNY", CTNY, 6);
   NewOpen(t, OpenHit(mins, 570, true), ONYA, "NYAM", CNYA, 7);
   NewOpen(t, OpenHit(mins, 810, true), ONYP, "NYPM", CNYP, 4);
   NewOpen(t, OpenHit(mins, 1170, true), OTAO, "TAO", CTAO, 3);
   NewOpen(t, OpenHit(mins, 1080, dow >= 2 && dow <= 5), O18, "18:00", C18, 2);
   gPrevMin = mins;
   double atr = Atr14(t);
   bool bullG = t >= 2 && gL[t] > gH[t - 2] && gC[t - 1] > gH[t - 2] && gL[t] - gH[t - 2] >= FMin * atr;
   bool bearG = t >= 2 && gH[t] < gL[t - 2] && gC[t - 1] < gL[t - 2] && gL[t - 2] - gH[t] >= FMin * atr;
   for(int i = 0; i < ArraySize(gOp); i++)
     {
      LX2(gOp[i].ln, t + 5); TX(gOp[i].lb, t + 5);
      if(gOp[i].scan && t - 2 >= gOp[i].x0 && (bullG || bearG))
        {
         gOp[i].scan = false;
         gOp[i].fTop = bullG ? gL[t] : gL[t - 2];
         gOp[i].fBot = bullG ? gH[t - 2] : gH[t];
         bool shared = false;
         for(int j = 0; j < ArraySize(gOp); j++)
            if(j != i && gOp[j].fb != NAI && gOp[j].fTop == gOp[i].fTop && gOp[j].fBot == gOp[i].fBot)
              { gOp[j].fTxt = gOp[j].fTxt + " & " + gOp[i].name; BTxt(gOp[j].fb, gOp[j].fTxt); shared = true; }
         if(!shared)
           {
            color fc = FSessCol ? gOp[i].col : (bullG ? cBull : cBear);
            gOp[i].fTxt = gOp[i].name + " FVG";
            gOp[i].fb = BNew(t - 2, gOp[i].fTop, t + 5, gOp[i].fBot, A(fc, FTr), A(gOp[i].col, MathMax(FTr - 30, 0)), sol, gOp[i].fTxt, A(gOp[i].col, 0));
           }
        }
      if(gOp[i].fb != NAI)
        {
         BX2(gOp[i].fb, t + 5);
         if(gH[t] >= gOp[i].fBot && gL[t] <= gOp[i].fTop && t > gOp[i].x0 + 2 && gOp[i].fTop != NA) Ev(true, "Prix dans " + gOp[i].name + " FVG");
        }
     }
  }

//+------------------------------------------------------------------+
//| C''. CYCLES QUARTERLY THEORY                                     |
//+------------------------------------------------------------------+
struct Cyc { int key, x0, bx, lb, f1, f2, f3; double hi, lo; };
Cyc gCy[4];

void CycReset() { for(int i = 0; i < 4; i++) { gCy[i].key = -1; gCy[i].bx = NAI; gCy[i].lb = NAI; gCy[i].f1 = gCy[i].f2 = gCy[i].f3 = NAI; } }

void CycStep(int i, int t, bool on, int key, string lbl, color col)
  {
   int k = on ? key : -1;
   if(k != gCy[i].key)
     {
      if(!QHist) { BDel(gCy[i].bx); TDel(gCy[i].lb); LDel(gCy[i].f1); LDel(gCy[i].f2); LDel(gCy[i].f3); }
      gCy[i].bx = NAI; gCy[i].lb = NAI; gCy[i].f1 = gCy[i].f2 = gCy[i].f3 = NAI;
      gCy[i].key = k;
      if(k >= 0)
        {
         gCy[i].x0 = t; gCy[i].hi = gH[t]; gCy[i].lo = gL[t];
         gCy[i].bx = BNew(t, gH[t], t, gL[t], A(col, 92), A(col, 40), sol, "", 0);
         gCy[i].lb = TNew(t, gH[t], lbl, A(col, 0), 0, LB_DOWN, 0);
         if(QFib)
           {
            gCy[i].f1 = LNew(t, gL[t], t, gL[t], A(col, 50), dot, 1);
            gCy[i].f2 = LNew(t, gL[t], t, gL[t], A(col, 30), dsh, 1);
            gCy[i].f3 = LNew(t, gL[t], t, gL[t], A(col, 50), dot, 1);
           }
        }
     }
   else if(k >= 0)
     {
      gCy[i].hi = MathMax(gCy[i].hi, gH[t]); gCy[i].lo = MathMin(gCy[i].lo, gL[t]);
      BTB(gCy[i].bx, gCy[i].hi, gCy[i].lo); BX2(gCy[i].bx, t); TY(gCy[i].lb, gCy[i].hi);
      double rg = gCy[i].hi - gCy[i].lo;
      if(gCy[i].f1 != NAI) { LY(gCy[i].f1, gCy[i].lo + rg * 0.25); LX2(gCy[i].f1, t); }
      if(gCy[i].f2 != NAI) { LY(gCy[i].f2, gCy[i].lo + rg * 0.50); LX2(gCy[i].f2, t); }
      if(gCy[i].f3 != NAI) { LY(gCy[i].f3, gCy[i].lo + rg * 0.75); LX2(gCy[i].f3, t); }
     }
  }

void QtBar(int t)
  {
   bool intra = gPer < 86400;
   bool use90 = ModQt && intra && (QAuto ? gPer <= 300 : Q90On);
   bool use6  = ModQt && intra && (QAuto ? gPer <= 300 : Q6On);
   bool useD  = ModQt && intra && (QAuto ? gPer > 300 && gPer < 3600 : QDOn);
   bool useW  = ModQt && (QAuto ? gPer >= 3600 : QWOn);
   int mins = NyMin(t);
   int m19 = (mins - 1140 + 1440) % 1440, m18 = (mins - 1080 + 1440) % 1440;
   int s90 = m19 / 90, k90 = s90 <= 11 ? s90 : -1, k6 = m18 / 360;
   MqlDateTime ds; TimeToStruct(ToNy(gT[t]) + 6 * 3600, ds);
   int kD = ds.day_of_week == 1 ? 0 : ds.day_of_week == 2 ? 1 : ds.day_of_week == 3 ? 2 : ds.day_of_week == 4 ? 3 : -1;
   int kW = MathMin((ds.day - 1) / 7, 3);
   string l90 = k90 >= 0 ? (k90 < 4 ? "Asia" : k90 < 8 ? "London" : "NY AM") + " Q" + IntegerToString(k90 % 4 + 1) : "";
   CycStep(0, t, use90, k90, l90, k90 < 4 ? QAsia : k90 < 8 ? QLon : QNy);
   CycStep(1, t, use6, k6 + 100, "6h Q" + IntegerToString(k6 + 1), k6 == 0 ? QAsia : k6 == 1 ? QLon : k6 == 2 ? QNy : QPm);
   CycStep(2, t, useD, kD >= 0 ? kD + 200 : -1, "Day Q" + IntegerToString(kD + 1), QLon);
   CycStep(3, t, useW, kW + 300, "Week Q" + IntegerToString(kW + 1), QNy);
  }

//+------------------------------------------------------------------+
//| D. AMD PHASES (mode Sessions)                                    |
//+------------------------------------------------------------------+
struct Amd { int x0, xEnd, state, dir, outBar, dBar, nTop, nBot, bA, lA, bM, lM, bD, lD, note; double hi, lo, op, mExt, dHi, dLo; };
Amd  gAm[];
int  gAmCur = -1;
bool gAsiaPrev = false;

void AmdDraw(int i, bool show)
  {
   if(show) return;
   BDel(gAm[i].bA); TDel(gAm[i].lA); BDel(gAm[i].bM); TDel(gAm[i].lM); BDel(gAm[i].bD); TDel(gAm[i].lD); TDel(gAm[i].note);
  }

void AmdEnd(int i, string txt, bool failed)
  {
   if(failed && !AFail) AmdDraw(i, false);
   else if(AOut) gAm[i].note = TNew(gAm[i].x0, gAm[i].lo, txt, failed ? A(cNeu, 0) : A(AColD, 0), 0, LB_UP, 0);
   gAm[i].state = 9;
   gAmCur = -1;
  }

double AdrD(int t)
  {
   int k = RateAt(gRD, gT[t]);
   if(k < 15) return NA;
   double s = 0;
   for(int i = k - 14; i < k; i++) s += gRD[i].high - gRD[i].low;
   return s / 14;
  }

void AmdBar(int t)
  {
   if(!ModAmd || gPer > 3600) return;
   int  mins = NyMin(t);
   bool inA = InSess(mins, "2000-0000");
   if(inA && !gAsiaPrev)
     {
      Amd a; a.x0 = t; a.xEnd = t; a.hi = gH[t]; a.lo = gL[t]; a.op = gO[t]; a.state = 0; a.dir = 0; a.outBar = NAI; a.mExt = NA;
      a.dBar = NAI; a.dHi = NA; a.dLo = NA; a.nTop = 0; a.nBot = 0; a.bA = a.lA = a.bM = a.lM = a.bD = a.lD = a.note = NAI;
      Push(gAm, a);
      gAmCur = ArraySize(gAm) - 1;
     }
   gAsiaPrev = inA;
   if(gAmCur < 0) return;
   int i = gAmCur;
   if(gAm[i].state == 0)
     {
      if(inA) { gAm[i].hi = MathMax(gAm[i].hi, gH[t]); gAm[i].lo = MathMin(gAm[i].lo, gL[t]); gAm[i].xEnd = t; }
      double rg = gAm[i].hi - gAm[i].lo;
      //--- swings près des bords (comptés une fois confirmés)
      if(PivotHigh(gH, t, 2) && t - 2 >= gAm[i].x0 && t - 2 <= gAm[i].xEnd && gH[t - 2] >= gAm[i].hi - 0.25 * rg) gAm[i].nTop++;
      if(PivotLow(gL, t, 2) && t - 2 >= gAm[i].x0 && t - 2 <= gAm[i].xEnd && gL[t - 2] <= gAm[i].lo + 0.25 * rg) gAm[i].nBot++;
      if(!inA && t >= gAm[i].xEnd + 2)
        {
         double adr = AdrD(t);
         double ratio = ASize == AsTiny ? 0.25 : ASize == AsSmall ? 0.40 : 0.60;
         bool narrow = adr != NA && rg <= ratio * adr;
         bool flat = MathAbs(gC[gAm[i].xEnd] - gAm[i].op) <= 0.5 * rg;
         if(narrow && flat && gAm[i].nTop >= 2 && gAm[i].nBot >= 2)
           {
            gAm[i].state = 1;
            gAm[i].bA = BNew(gAm[i].x0, gAm[i].hi, gAm[i].xEnd, gAm[i].lo, A(AColA, 88), A(AColA, 30), sol, "", 0);
            gAm[i].lA = TNew(gAm[i].x0, gAm[i].hi, "A", A(AColA, 0), 0, LB_DOWN, 1);
            int keep = 0;
            for(int j = ArraySize(gAm) - 1; j >= 0; j--)
               if(gAm[j].state >= 1) { keep++; if(keep > AHistN) { AmdDraw(j, false); ArrayRemove(gAm, j, 1); if(gAmCur > j) gAmCur--; } }
            i = gAmCur;
           }
         else { ArrayRemove(gAm, i, 1); gAmCur = -1; return; }
        }
      return;
     }
   double mid = (gAm[i].hi + gAm[i].lo) / 2;
   bool before11 = mins < 660 && !inA, before16 = mins < 960 && !inA;
   if(gAm[i].state == 1)
     {
      if(before11 && (gC[t] > gAm[i].hi || gC[t] < gAm[i].lo))
        { gAm[i].state = 2; gAm[i].dir = gC[t] > gAm[i].hi ? 1 : -1; gAm[i].outBar = t; gAm[i].mExt = gAm[i].dir == 1 ? gH[t] : gL[t]; }
      else if(!before11) AmdEnd(i, "Pas de manipulation", true);
     }
   else if(gAm[i].state == 2)
     {
      gAm[i].mExt = gAm[i].dir == 1 ? MathMax(gAm[i].mExt, gH[t]) : MathMin(gAm[i].mExt, gL[t]);
      if(gC[t] <= gAm[i].hi && gC[t] >= gAm[i].lo) gAm[i].state = 3;
      else if(t - gAm[i].outBar >= AWin)
        {
         gAm[i].bM = BNew(gAm[i].outBar, gAm[i].dir == 1 ? gAm[i].mExt : gAm[i].lo, t, gAm[i].dir == 1 ? gAm[i].hi : gAm[i].mExt, A(cNeu, 90), A(cNeu, 50), sol, "", 0);
         AmdEnd(i, "Breakout", true);
        }
     }
   else if(gAm[i].state == 3)
     {
      if(gAm[i].dir == 1 ? gC[t] > gAm[i].hi : gC[t] < gAm[i].lo) AmdEnd(i, "Retour puis ressortie", true);
      else if(!before16) AmdEnd(i, "Inachevé", true);
      else if(gAm[i].dir == 1 ? gC[t] < mid : gC[t] > mid)
        {
         gAm[i].state = 4; gAm[i].dBar = t; gAm[i].dHi = gH[t]; gAm[i].dLo = gL[t];
         gAm[i].bM = BNew(gAm[i].outBar, gAm[i].dir == 1 ? gAm[i].mExt : gAm[i].lo, t, gAm[i].dir == 1 ? gAm[i].hi : gAm[i].mExt, A(AColM, 85), A(AColM, 30), sol, "", 0);
         gAm[i].lM = TNew(gAm[i].outBar, gAm[i].mExt, "M", A(AColM, 0), 0, gAm[i].dir == 1 ? LB_DOWN : LB_UP, 1);
         gAm[i].bD = BNew(t, gH[t], t, gL[t], A(AColD, 85), A(AColD, 30), sol, "", 0);
         gAm[i].lD = TNew(t, gAm[i].dir == 1 ? gL[t] : gH[t], "D", A(AColD, 0), 0, gAm[i].dir == 1 ? LB_UP : LB_DOWN, 1);
         Ev(true, "AMD : distribution " + (gAm[i].dir == 1 ? gDn : gUp));
        }
     }
   else if(gAm[i].state == 4)
     {
      if(before16)
        {
         gAm[i].dHi = MathMax(gAm[i].dHi, gH[t]); gAm[i].dLo = MathMin(gAm[i].dLo, gL[t]);
         BTB(gAm[i].bD, gAm[i].dHi, gAm[i].dLo); BX2(gAm[i].bD, t);
        }
      else AmdEnd(i, "AMD " + (gAm[i].dir == 1 ? gDn : gUp) + " " + gOk, false);
     }
  }

//+------------------------------------------------------------------+
//| Points d'entrée du moteur                                        |
//+------------------------------------------------------------------+
bool ModLoad()
  {
   if(!LoadR(_Symbol, PERIOD_D1, gRD, 400)) return false;
   if(!LoadR(_Symbol, PERIOD_W1, gRW, 60)) return false;
   if(!LoadR(_Symbol, BX1Tf, gRX1, 60)) return false;
   if(!LoadR(_Symbol, BX2Tf, gRX2, 60)) return false;
   if(!LoadR(_Symbol, Tf1, gR1, 3000)) return false;
   if(!LoadR(_Symbol, Tf2, gR2, 1500)) return false;
   if(!LoadR(_Symbol, Tf3, gR3, 600)) return false;
   if(gRef == "") gRef = FindRef();
   if(gRef != "")
     {
      LoadR(gRef, Tf1, gF1, 3000);
      LoadR(gRef, Tf2, gF2, 1500);
      LoadR(gRef, Tf3, gF3, 600);
     }
   return true;
  }

void ModReset()
  {
   ArrayFree(gCrObj); ArrayFree(gCr); ArrayFree(gOp); ArrayFree(gAm);
   gCrT[0] = gCrT[1] = gCrT[2] = 0;
   lastCrtDir = 0; lastCrtTp = NA; lastCrtSl = NA;
   bullCisdLvl = bearCisdLvl = NA; bullCisdBar = bearCisdBar = NAI;
   gPrevMin = -1; gAmCur = -1; gAsiaPrev = false;
   CycReset();
  }

void ModBar(int t)
  {
   CrtChartBar(t);
   CrtBar(t);
   OpensBar(t);
   QtBar(t);
   AmdBar(t);
   PlanStep(t, SgHorizon);
  }

//--- bougies des UT supérieures (en direct) avec compte à rebours
double HtfGroup(double x, ENUM_TIMEFRAMES tf)
  {
   int step = HcW + 1;
   double hiMax = -DBL_MAX;
   for(int k = 0; k < HcN; k++)
     {
      int sh = HcN - 1 - k;
      double o = iOpen(_Symbol, tf, sh), h = iHigh(_Symbol, tf, sh), l = iLow(_Symbol, tf, sh), c = iClose(_Symbol, tf, sh);
      if(o <= 0) continue;
      hiMax = MathMax(hiMax, h);
      double x1 = x + k * step, x2 = x1 + HcW - 1, xm = x1 + HcW / 2.0;
      uint bc = c >= o ? A(HcUp, 0) : A(HcDn, 0);
      DrawLine(MathRound(XofBar(xm)), MathRound(YofPrice(h)), MathRound(XofBar(xm)), MathRound(YofPrice(l)), sol, 1, bc);
      OBox b; b.x1 = x1; b.x2 = x2; b.top = MathMax(o, c); b.bot = MathMin(o, c); b.bg = bc; b.bd = bc; b.bst = sol; b.txt = ""; b.tc = 0; b.alive = true;
      DrawBoxObj(b);
     }
   if(hiMax > -DBL_MAX)
     {
      long left = (long)(iTime(_Symbol, tf, 0) + PeriodSeconds(tf) - TimeCurrent());
      if(left < 0) left = 0;
      string cd = (left >= 3600 ? IntegerToString(left / 3600) + "h" : "") + StringFormat("%02d:%02d", (int)((left % 3600) / 60), (int)(left % 60));
      OLbl l; l.x = x + HcN * step / 2.0; l.y = hiMax; l.txt = TfName(tf) + "  " + cd; l.tc = gDark ? A(clrWhite, 0) : A(clrBlack, 0);
      l.bg = 0; l.st = LB_DOWN; l.sz = 0; l.alive = true;
      DrawLbl(l);
     }
   return x + HcN * step + 3;
  }

void ModRender()
  {
   int last = gN - 1;
   if(ModHtfC)
     {
      double x = last + HcOff;
      if(Tf1On && PeriodSeconds(Tf1) > gPer) x = HtfGroup(x, Tf1);
      if(Tf2On && PeriodSeconds(Tf2) > gPer) x = HtfGroup(x, Tf2);
      if(Tf3On && PeriodSeconds(Tf3) > gPer) x = HtfGroup(x, Tf3);
     }
   PlanRender(SgPlans, SgTags, SgBull, SgBear, " C1");
   if(!ModBias) return;
   //--- tableau des biais
   string cells[]; uint fg[]; uint bg[];
   uint fgc = gDark ? ColorToARGB(C'209,212,220', 255) : ColorToARGB(C'19,23,34', 255);
   uint mut = gDark ? ColorToARGB(C'209,212,220', 160) : ColorToARGB(C'19,23,34', 160);
   uint bgc = gDark ? ColorToARGB(C'19,23,34', 230) : ColorToARGB(clrWhite, 230);
   PushS(cells, "UT"); PushS(cells, "Biais"); PushS(cells, "Raison");
   for(int i = 0; i < 3; i++) { PushU(fg, fgc); PushU(bg, bgc); }
   int rows = 1;
   for(int r = 0; r < 4; r++)
     {
      bool on = r == 0 ? BD : r == 1 ? BW : r == 2 ? BX1On : BX2On;
      if(!on) continue;
      string why;
      int b = r == 0 ? BiasOf(gRD, why) : r == 1 ? BiasOf(gRW, why) : r == 2 ? BiasOf(gRX1, why) : BiasOf(gRX2, why);
      string tn = r == 0 ? "D" : r == 1 ? "W" : r == 2 ? TfName(BX1Tf) : TfName(BX2Tf);
      PushS(cells, tn); PushU(fg, fgc); PushU(bg, bgc);
      PushS(cells, b == 1 ? "Bullish" : b == -1 ? "Bearish" : "Neutral"); PushU(fg, ColorToARGB(clrWhite, 255)); PushU(bg, A(b == 1 ? cBull : b == -1 ? cBear : cNeu, 0));
      PushS(cells, why); PushU(fg, mut); PushU(bg, bgc);
      rows++;
     }
   DrawGrid(0, 3, rows, cells, fg, bg, 0);
  }
