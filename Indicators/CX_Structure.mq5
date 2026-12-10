//+------------------------------------------------------------------+
//| CX_Structure.mq5                                                 |
//| CX Structure (version MT5, modèle CX)                            |
//| Portage de Pine/CX_Structure.pine :                              |
//|  • Niveaux clés : PDH / PDL, PWH / PWL, PMH / PML, ouverture du  |
//|    jour, de la semaine et de l'année (étiquettes fusionnées)     |
//|  • Liquidité au repos BSL / SSL (UT au choix, H1 par défaut),    |
//|    force par le volume (● / ●● / ●●●), Sweep ✓ confirmé          |
//|  • Profil de volume de la jambe en cours (dernier pivot →        |
//|    maintenant) + POC                                             |
//|  • Volume profile jour / semaine / N bougies, à droite du prix,  |
//|    POC / VAH / VAL                                               |
//|  • Fibonacci automatique, zone OTE 0,62 – 0,79 et confluence     |
//| Calcul sur bougies clôturées ; dessin CCanvas épuré.             |
//| Indicateur seul : aucun ordre.                                   |
//+------------------------------------------------------------------+
#property copyright   "CX Structure"
#property version     "1.00"
#property description "CX Structure : niveaux clés, liquidité BSL / SSL notée par le volume, Sweep, profil de jambe, volume profile, Fibonacci + OTE."
#property indicator_chart_window
#property indicator_buffers 0
#property indicator_plots   0

#include <Canvas\Canvas.mqh>

enum ENUM_LS    { sLsSol = 0,   // Solid
                  sLsDsh = 1,   // Dashed
                  sLsDot = 2    // Dotted
                };
enum ENUM_VPPER { VpDay = 0,    // Day
                  VpWeek = 1,   // Week
                  VpBars = 2    // Last N bars
                };
enum ENUM_VPPL  { VpRight = 0,  // Right of price
                  VpStart = 1   // Period start
                };

input group "Key levels"
input bool   KOn        = true;              // Show key levels
input bool   KD         = true;              // PDH / PDL
input color  KDc        = C'41,98,255';      // PDH / PDL : couleur
input bool   KW         = true;              // PWH / PWL
input color  KWc        = C'156,39,176';     // PWH / PWL : couleur
input bool   KM         = true;              // PMH / PML
input color  KMc        = C'255,152,0';      // PMH / PML : couleur
input bool   KDO        = true;              // Day open
input color  KDOc       = C'120,123,134';    // Day open : couleur
input bool   KWO        = true;              // Week open
input color  KWOc       = C'0,188,212';      // Week open : couleur
input bool   KYO        = true;              // Year open
input color  KYOc       = C'233,30,99';      // Year open : couleur
input bool   K15        = true;              // 50% M15 candle (dernière bougie M15 terminée)
input color  K15c       = C'255,112,67';     // 50% M15 : couleur
input ENUM_LS KSty      = sLsDsh;            // Line style
input int    KExt       = 15;                // Right extension (bars)
input bool   KPrice     = true;              // Price in labels
input double KMerge     = 0.3;               // Label merge distance (x ATR 14)

input group "Liquidity (BSL / SSL)"
input bool   LqOn       = true;              // Show BSL / SSL
input ENUM_TIMEFRAMES LqTf = PERIOD_H1;      // Liquidity timeframe (Actuelle = graphique)
input int    LqLen      = 21;                // Swing length
input int    LqMax      = 6;                 // Max levels per side
input int    LqExt      = 10;                // Right extension (bars)
input bool   LqLbl      = true;              // BSL / SSL labels
input color  LqC        = C'144,164,174';    // Color
input bool   LqScore    = true;              // Volume strength (points 1 / 2 / 3)
input int    LqVolN     = 1500;              // Strength : volume lookback (bars)

input group "Sweep"
input bool   SwOn       = true;              // Sweep (volume-confirmed)
input double SwVolM     = 1.2;               // Sweep : volume >= x average 20 (0 = ignoré)
input color  SwUpC      = C'8,153,129';      // Sweep SSL (bullish)
input color  SwDnC      = C'242,54,69';      // Sweep BSL (bearish)

input group "Leg profile (last pivot - now)"
input bool   LgOn       = true;              // Show leg profile
input int    LgRows     = 30;                // Rows
input int    LgW        = 20;                // Max width (bars)
input color  LgC        = C'156,39,176';     // Color
input int    LgTr       = 75;                // Transparency

input group "Volume profile"
input bool   VpOn       = true;              // Show volume profile
input ENUM_VPPER VpPer  = VpDay;             // Period
input int    VpN        = 300;               // Last N bars
input int    VpRows     = 40;                // Rows
input double VpVa       = 70.0;              // Value area (%)
input ENUM_VPPL VpPlace = VpRight;           // Placement
input int    VpW        = 40;                // Max width (bars, mode Period start)
input int    VpShare    = 55;                // Profile width (% de l'espace de décalage à droite)
input color  VpC        = C'120,123,134';    // Profile
input color  VpVaC      = C'41,98,255';      // Value area
input color  VpPocC     = C'255,152,0';      // POC
input int    VpTr       = 70;                // Transparency
input bool   VpLines    = true;              // POC / VAH / VAL lines

input group "Fibonacci (auto)"
input bool   FbOn       = true;              // Show Fibonacci
input int    FbLen      = 10;                // Swing length
input int    FbExt      = 15;                // Right extension (bars)
input color  FbC        = C'120,123,134';    // Levels
input color  FbOteC     = C'0,188,212';      // OTE zone
input color  FbCfC      = C'255,202,40';     // OTE with confluence
input bool   FbCf       = true;              // Confluence (key levels, BSL / SSL, POC)

input group "Affichage"
input bool   LblBg      = false;             // Fond sous les étiquettes

input group "Alertes et calcul"
input bool   InpSrvUsDst = true;             // Le courtier suit l'heure d'été US (GMT+2 / GMT+3)
input bool   AlPopup    = true;              // Fenêtre et son MT5
input bool   AlPush     = true;              // Notification mobile (MetaQuotes ID)
input int    InpMaxBars = 3000;              // Bougies calculées

string gShort = "CX Struct";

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
//| MODULE CX STRUCTURE                                              |
//+------------------------------------------------------------------+
struct Lq { double y; int kb; datetime tm; };   // niveau, bougie où il est connu, heure du pivot
Lq       gBsl[], gSsl[];
int      gSwL[];                                 // étiquettes Sweep (identifiants)
MqlRates gLqR[];
bool     gLqHtf = false;
int      gLqSec = 0;
datetime gLqLastT = 0;
int      gLegX = -1;
double   gFbH = NA, gFbL = NA;
int      gFbHX = -1, gFbLX = -1, gFbLast = 0;
string   gDot = "";
//--- couche recalculée (niveaux, profils, Fibonacci)
OLine    dLn[];
OBox     dBx[];
OLbl     dLb[];
int      gCalcN = -1;
uint     gCalcTick = 0;
double   gPocDay = NA;
//--- profil collé au bord droit de l'écran (dessiné en pixels)
struct VRow { double top, bot, frac; uint c; };
VRow     gVR[];
#define  XEDGE 1.0e9                             // x « jusqu'au bord droit » (lignes)

string TfName(ENUM_TIMEFRAMES tf)
  {
   switch(tf)
     {
      case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
     }
   string s = EnumToString(tf);
   return StringSubstr(s, 7);
  }

void DL(double x1, double y1, double x2, double y2, uint c, int st, int w)
  { OLine o; o.x1 = x1; o.y1 = y1; o.x2 = x2; o.y2 = y2; o.c = c; o.st = st; o.w = w; o.alive = true; Push(dLn, o); }
void DB(double x1, double top, double x2, double bot, uint bg, uint bd, string txt, uint tc)
  { OBox o; o.x1 = x1; o.x2 = x2; o.top = top; o.bot = bot; o.bg = bg; o.bd = bd; o.bst = sol; o.txt = txt; o.tc = tc; o.alive = true; Push(dBx, o); }
void DT(double x, double y, string txt, uint tc)
  { OLbl o; o.x = x; o.y = y; o.txt = txt; o.tc = tc; o.bg = 0; o.st = LB_RIGHT; o.sz = 0; o.alive = true; Push(dLb, o); }

int XOfTime(datetime tm) { return tm <= gT[0] ? 0 : BarAt(tm); }

void LqPush(Lq &a[], double y, int kb, datetime tm)
  {
   Lq o; o.y = y; o.kb = kb; o.tm = tm;
   Push(a, o);
   if(ArraySize(a) > 40) ArrayRemove(a, 0, 1);
  }

//--- pivot sur les bougies de l'UT de liquidité (même règle que sur le graphique)
bool RPivot(int c, int len, bool hi)
  {
   if(c - len < 0 || c + len >= ArraySize(gLqR)) return false;
   for(int i = 1; i <= len; i++)
     {
      if(hi  && (gLqR[c - i].high >= gLqR[c].high || gLqR[c + i].high > gLqR[c].high)) return false;
      if(!hi && (gLqR[c - i].low  <= gLqR[c].low  || gLqR[c + i].low  < gLqR[c].low))  return false;
     }
   return true;
  }

//--- profil de volume des bougies a..b : bas, hauteur d'une ligne, volume par ligne
void Prof(int a, int b, int rows, double &lo, double &rs, double &rv[])
  {
   ArrayResize(rv, rows);
   ArrayInitialize(rv, 0.0);
   a = MathMax(0, a);
   double hi = gH[b];
   lo = gL[b];
   for(int i = a; i <= b; i++) { hi = MathMax(hi, gH[i]); lo = MathMin(lo, gL[i]); }
   rs = (hi - lo) / rows;
   if(rs <= 0) return;
   for(int i = a; i <= b; i++)
     {
      int ra = (int)MathMax(0, MathMin(rows - 1, MathFloor((gL[i] - lo) / rs)));
      int rb = (int)MathMax(0, MathMin(rows - 1, MathFloor((gH[i] - lo) / rs)));
      double share = gV[i] / (rb - ra + 1);
      for(int r = ra; r <= rb; r++) rv[r] += share;
     }
  }

double Band(double lo, double rs, const double &rv[], double y1, double y2)
  {
   double s = 0;
   if(rs <= 0) return 0;
   int rows = ArraySize(rv);
   int a = (int)MathFloor((MathMin(y1, y2) - lo) / rs), b = (int)MathFloor((MathMax(y1, y2) - lo) / rs);
   if(b < 0 || a > rows - 1) return 0;
   for(int r = MathMax(a, 0); r <= MathMin(b, rows - 1); r++) s += rv[r];
   return s;
  }

int ArgMax(const double &rv[]) { int k = 0; for(int i = 1; i < ArraySize(rv); i++) if(rv[i] > rv[k]) k = i; return k; }

bool ModLoad()
  {
   gDot = ShortToString(0x25CF);
   if(iTime(_Symbol, PERIOD_D1, 1) == 0 || iTime(_Symbol, PERIOD_W1, 1) == 0 || iTime(_Symbol, PERIOD_MN1, 1) == 0) return false;
   gLqSec = PeriodSeconds(LqTf);
   gLqHtf = LqTf != PERIOD_CURRENT && gLqSec > gPer;
   if(gLqHtf)
     {
      datetime from = gT[0] - (datetime)((LqLen * 2 + 5) * gLqSec);
      if(CopyRates(_Symbol, LqTf, from, TimeCurrent() + gLqSec, gLqR) <= LqLen * 2) return false;
     }
   return true;
  }

void ModReset()
  {
   ArrayFree(gBsl); ArrayFree(gSsl); ArrayFree(gSwL);
   gLqLastT = 0; gLegX = -1;
   gFbH = NA; gFbL = NA; gFbHX = -1; gFbLX = -1; gFbLast = 0;
   gCalcN = -1;
  }

void SwTag(int t, bool up)
  {
   color c = up ? SwUpC : SwDnC;
   PushI(gSwL, TNew(t, up ? gL[t] : gH[t], "Sweep " + gOk, A(c, 0), 0, up ? LB_UP : LB_DOWN, 0));
   if(ArraySize(gSwL) > 20) { TDel(gSwL[0]); ArrayRemove(gSwL, 0, 1); }
  }

void ModBar(int t)
  {
   //--- 1. niveaux pris par une mèche : retirés ; Sweep si clôture revenue + volume
   double va = 0; int nv = 0;
   for(int i = MathMax(0, t - 19); i <= t; i++) { va += gV[i]; nv++; }
   va = nv > 0 ? va / nv : 0;
   bool volOk = gV[t] <= 0 || nv < 20 || SwVolM <= 0 || gV[t] >= va * SwVolM;
   bool up = false, dn = false;
   for(int k = ArraySize(gBsl) - 1; k >= 0; k--)
      if(gH[t] > gBsl[k].y && t > gBsl[k].kb)
        {
         if(gC[t] < gBsl[k].y && volOk) dn = true;
         ArrayRemove(gBsl, k, 1);
        }
   for(int k = ArraySize(gSsl) - 1; k >= 0; k--)
      if(gL[t] < gSsl[k].y && t > gSsl[k].kb)
        {
         if(gC[t] > gSsl[k].y && volOk) up = true;
         ArrayRemove(gSsl, k, 1);
        }
   if(SwOn && up) SwTag(t, true);
   if(SwOn && dn) SwTag(t, false);
   Ev(SwOn && up, "Sweep SSL " + gOk);
   Ev(SwOn && dn, "Sweep BSL " + gOk);

   //--- 2. pivots du graphique : début de la jambe ; BSL / SSL si la liquidité suit le graphique
   if(PivotHigh(gH, t, LqLen)) { gLegX = t - LqLen; if(!gLqHtf) LqPush(gBsl, gH[t - LqLen], t, gT[t - LqLen]); }
   if(PivotLow(gL, t, LqLen))  { gLegX = t - LqLen; if(!gLqHtf) LqPush(gSsl, gL[t - LqLen], t, gT[t - LqLen]); }

   //--- 3. UT de liquidité : pivot connu à la clôture de la bougie qui le confirme (pas de repeinture)
   if(gLqHtf)
     {
      datetime endT = gT[t] + gPer;
      int n = ArraySize(gLqR);
      int k = gLqLastT == 0 ? 0 : RateAt(gLqR, gLqLastT) + 1;
      for(; k < n && gLqR[k].time + gLqSec <= endT; k++)
        {
         int c = k - LqLen;
         if(RPivot(c, LqLen, true))  LqPush(gBsl, gLqR[c].high, t, gLqR[c].time);
         if(RPivot(c, LqLen, false)) LqPush(gSsl, gLqR[c].low, t, gLqR[c].time);
         gLqLastT = gLqR[k].time;
        }
     }

   //--- 4. Fibonacci : derniers pivots confirmés
   if(PivotHigh(gH, t, FbLen)) { gFbH = gH[t - FbLen]; gFbHX = t - FbLen; gFbLast = 1; }
   if(PivotLow(gL, t, FbLen))  { gFbL = gL[t - FbLen]; gFbLX = t - FbLen; gFbLast = -1; }
  }

//+------------------------------------------------------------------+
//| Couche recalculée (dernière bougie incluse)                      |
//+------------------------------------------------------------------+
void KAdd(bool on, datetime t0, double y, string nm, color c, double xe, string &kN[], double &kY[], uint &kC[])
  {
   if(!on || y <= 0 || t0 <= 0) return;
   DL(XOfTime(t0), y, xe, y, A(c, 0), (int)KSty, 1);
   PushS(kN, nm); PushD(kY, y); PushU(kC, A(c, 0));
  }

void Recalc()
  {
   ArrayFree(dLn); ArrayFree(dBx); ArrayFree(dLb); ArrayFree(gVR);
   int L = gN - 1;
   double atr = Atr14(L);
   string kN[]; double kY[]; uint kC[];

   //--- A. niveaux clés
   if(KOn)
     {
      double xe = L + KExt;
      datetime d0 = iTime(_Symbol, PERIOD_D1, 0), w0 = iTime(_Symbol, PERIOD_W1, 0), m0 = iTime(_Symbol, PERIOD_MN1, 0);
      if(KD) { KAdd(true, d0, iHigh(_Symbol, PERIOD_D1, 1), "PDH", KDc, xe, kN, kY, kC); KAdd(true, d0, iLow(_Symbol, PERIOD_D1, 1), "PDL", KDc, xe, kN, kY, kC); }
      if(KW) { KAdd(true, w0, iHigh(_Symbol, PERIOD_W1, 1), "PWH", KWc, xe, kN, kY, kC); KAdd(true, w0, iLow(_Symbol, PERIOD_W1, 1), "PWL", KWc, xe, kN, kY, kC); }
      if(KM) { KAdd(true, m0, iHigh(_Symbol, PERIOD_MN1, 1), "PMH", KMc, xe, kN, kY, kC); KAdd(true, m0, iLow(_Symbol, PERIOD_MN1, 1), "PML", KMc, xe, kN, kY, kC); }
      KAdd(KDO && gPer < 86400, d0, iOpen(_Symbol, PERIOD_D1, 0), "Day open", KDOc, xe, kN, kY, kC);
      KAdd(KWO && gPer < 604800, w0, iOpen(_Symbol, PERIOD_W1, 0), "Week open", KWOc, xe, kN, kY, kC);
      if(KYO)
        {
         MqlDateTime now; TimeToStruct(gT[L], now);
         for(int s = 0; s < 13; s++)
           {
            datetime mt = iTime(_Symbol, PERIOD_MN1, s);
            if(mt == 0) break;
            MqlDateTime d; TimeToStruct(mt, d);
            if(d.year == now.year && d.mon == 1) { KAdd(true, mt, iOpen(_Symbol, PERIOD_MN1, s), "Year open", KYOc, xe, kN, kY, kC); break; }
           }
        }
      //--- 50 % de la dernière bougie M15 terminée
      if(K15 && gPer < 900 && iTime(_Symbol, PERIOD_M15, 1) > 0)
         KAdd(true, iTime(_Symbol, PERIOD_M15, 1), (iHigh(_Symbol, PERIOD_M15, 1) + iLow(_Symbol, PERIOD_M15, 1)) / 2.0, "50% M15", K15c, xe, kN, kY, kC);
      //--- étiquettes : niveaux plus proches que « merge » → une seule étiquette « PDL / Week open »
      int n = ArraySize(kY);
      int idx[]; ArrayResize(idx, n);
      for(int i = 0; i < n; i++) idx[i] = i;
      for(int i = 0; i < n; i++)
         for(int j = i + 1; j < n; j++)
            if(kY[idx[j]] > kY[idx[i]]) { int s = idx[i]; idx[i] = idx[j]; idx[j] = s; }
      double gap = KMerge * atr;
      int g = 0;
      while(g < n)
        {
         int a = idx[g];
         string nm = kN[a];
         double y0 = kY[a];
         int j = g + 1;
         while(j < n && y0 - kY[idx[j]] <= gap) { nm += " / " + kN[idx[j]]; j++; }
         DT(xe, y0, nm + (KPrice ? "  " + Px2(y0) : ""), kC[a]);
         g = j;
        }
     }

   //--- B. BSL / SSL et leur force (volume dans la bande de 0,5 ATR sous le BSL / au-dessus du SSL)
   if(LqOn)
     {
      double ys[]; datetime ts[]; int isB[];
      int nh = ArraySize(gBsl), nl = ArraySize(gSsl);
      for(int k = 0; k < MathMin(nh, LqMax); k++) { PushD(ys, gBsl[nh - 1 - k].y); int m = ArraySize(ts); ArrayResize(ts, m + 1); ts[m] = gBsl[nh - 1 - k].tm; ArrayResize(isB, m + 1); isB[m] = 1; }
      for(int k = 0; k < MathMin(nl, LqMax); k++) { PushD(ys, gSsl[nl - 1 - k].y); int m = ArraySize(ts); ArrayResize(ts, m + 1); ts[m] = gSsl[nl - 1 - k].tm; ArrayResize(isB, m + 1); isB[m] = 0; }
      int cnt = ArraySize(ys);
      double sc[]; ArrayResize(sc, cnt); ArrayInitialize(sc, 0.0);
      if(LqScore && cnt > 0)
        {
         double lo, rs; double rv[];
         Prof(L - LqVolN + 1, L, 60, lo, rs, rv);
         double band = 0.5 * atr;
         for(int k = 0; k < cnt; k++) sc[k] = isB[k] == 1 ? Band(lo, rs, rv, ys[k] - band, ys[k]) : Band(lo, rs, rv, ys[k], ys[k] + band);
        }
      double scMax = 0;
      for(int k = 0; k < cnt; k++) scMax = MathMax(scMax, sc[k]);
      string tag = gLqHtf ? " " + TfName(LqTf) : "";
      double xe = L + LqExt;
      for(int k = 0; k < cnt; k++)
        {
         double q = scMax > 0 ? sc[k] / scMax : 0;
         string dots = !LqScore ? "" : q >= 0.66 ? " " + gDot + gDot + gDot : q >= 0.33 ? " " + gDot + gDot : " " + gDot;
         bool thick = LqScore && q >= 0.66;
         DL(XOfTime(ts[k]), ys[k], xe, ys[k], A(LqC, thick ? 0 : 40), dot, thick ? 2 : 1);
         if(LqLbl) DT(xe, ys[k], (isB[k] == 1 ? "BSL" : "SSL") + tag + dots, A(LqC, 0));
        }
     }

   //--- C. profil de la jambe en cours
   if(LgOn && gLegX >= 0)
     {
      int x0 = MathMax(gLegX, L - 1499);
      double lo, rs; double rv[];
      Prof(x0, L, LgRows, lo, rs, rv);
      int pk = ArgMax(rv);
      if(rs > 0 && rv[pk] > 0)
        {
         for(int r = 0; r < LgRows; r++)
           {
            int w = (int)MathRound(rv[r] / rv[pk] * LgW);
            if(w > 0) DB(x0, lo + (r + 1) * rs, x0 + w, lo + r * rs, A(LgC, LgTr), 0, "", 0);
           }
         double py = lo + (pk + 0.5) * rs;
         DL(x0, py, L + 5, py, A(LgC, 0), sol, 1);
         DT(L + 5, py, "POC jambe", A(LgC, 0));
        }
     }

   //--- D. volume profile (jour / semaine / N bougies), POC et zone de valeur
   gPocDay = NA;
   if(VpOn)
     {
      // jour / semaine de trading (début 18:00 New York, comme sur TradingView pour les CFD / futures)
      int start = L - VpN + 1;
      if((VpPer == VpDay && gPer < 86400) || (VpPer == VpWeek && gPer < 604800))
        {
         start = L;
         while(start > 0 && (VpPer == VpDay ? TDay(start - 1) == TDay(L) : TWeek(start - 1) == TWeek(L))) start--;
        }
      start = MathMax(0, MathMax(start, L - 1499));
      double lo, rs; double rv[];
      Prof(start, L, VpRows, lo, rs, rv);
      int poc = ArgMax(rv);
      if(rs > 0 && rv[poc] > 0)
        {
         double tot = 0;
         for(int r = 0; r < VpRows; r++) tot += rv[r];
         double acc = rv[poc];
         int upR = poc, dnR = poc;
         while(acc < tot * VpVa / 100.0 && (upR < VpRows - 1 || dnR > 0))
           {
            double vu = upR < VpRows - 1 ? rv[upR + 1] : -1.0;
            double vd = dnR > 0 ? rv[dnR - 1] : -1.0;
            if(vu >= vd) { upR++; acc += vu; } else { dnR--; acc += vd; }
           }
         gPocDay = lo + (poc + 0.5) * rs;
         bool right = VpPlace == VpRight;
         int xS = start;
         for(int r = 0; r < VpRows; r++)
           {
            color c = r == poc ? VpPocC : (r >= dnR && r <= upR) ? VpVaC : VpC;
            if(right)
              {
               // à droite : barres collées au bord droit de l'écran, tournées vers le prix
               VRow v; v.top = lo + (r + 1) * rs; v.bot = lo + r * rs; v.frac = rv[r] / rv[poc]; v.c = A(c, VpTr);
               Push(gVR, v);
               continue;
              }
            int w = (int)MathRound(rv[r] / rv[poc] * VpW);
            if(w > 0) DB(xS, lo + (r + 1) * rs, xS + w, lo + r * rs, A(c, VpTr), 0, "", 0);
           }
         if(VpLines)
           {
            double xe = right ? XEDGE : L + 5;
            double yP = gPocDay, yH = lo + (upR + 1) * rs, yL = lo + dnR * rs;
            DL(xS, yP, xe, yP, A(VpPocC, 0), sol, 1); DT(xe, yP, "POC  " + Px2(yP), A(VpPocC, 0));
            DL(xS, yH, xe, yH, A(VpVaC, 0), dsh, 1);  DT(xe, yH, "VAH  " + Px2(yH), A(VpVaC, 0));
            DL(xS, yL, xe, yL, A(VpVaC, 0), dsh, 1);  DT(xe, yL, "VAL  " + Px2(yL), A(VpVaC, 0));
           }
        }
     }

   //--- E. Fibonacci de la dernière jambe, zone OTE et confluence
   if(FbOn && gFbH != NA && gFbL != NA && gFbLast != 0 && gFbH > gFbL)
     {
      double y0 = gFbLast == 1 ? gFbH : gFbL;          // arrivée (0)
      double y1 = gFbLast == 1 ? gFbL : gFbH;          // départ (1)
      int    x1 = gFbLast == 1 ? gFbLX : gFbHX;
      double xe = L + FbExt;
      double lv[] = {0.0, 0.5, 0.618, 0.705, 0.786, 1.0};
      string ln[] = {"0", "0.5 EQ", "0.618", "0.705", "0.786", "1"};
      for(int k = 0; k < 6; k++)
        {
         double y = y0 + (y1 - y0) * lv[k];
         bool key = k == 1 || k == 3;
         DL(x1, y, xe, y, A(FbC, key ? 20 : 45), (k == 0 || k == 5) ? sol : dsh, 1);
         DT(xe, y, ln[k] + "  " + Px2(y), A(FbC, 0));
        }
      double oA = y0 + (y1 - y0) * 0.62, oB = y0 + (y1 - y0) * 0.79;
      double oTop = MathMax(oA, oB), oBot = MathMin(oA, oB), tol = 0.1 * atr;
      string cf = "";
      if(FbCf)
        {
         for(int k = 0; k < ArraySize(kY); k++)
            if(kY[k] >= oBot - tol && kY[k] <= oTop + tol) cf += (cf == "" ? "" : " / ") + kN[k];
         string tag = gLqHtf ? " " + TfName(LqTf) : "";
         for(int k = 0; k < ArraySize(gBsl); k++)
            if(gBsl[k].y >= oBot - tol && gBsl[k].y <= oTop + tol) cf += (cf == "" ? "" : " / ") + "BSL" + tag;
         for(int k = 0; k < ArraySize(gSsl); k++)
            if(gSsl[k].y >= oBot - tol && gSsl[k].y <= oTop + tol) cf += (cf == "" ? "" : " / ") + "SSL" + tag;
         if(gPocDay != NA && gPocDay >= oBot - tol && gPocDay <= oTop + tol) cf += (cf == "" ? "" : " / ") + "POC";
        }
      color zc = cf != "" ? FbCfC : FbOteC;
      DB(x1, oTop, xe, oBot, A(zc, cf != "" ? 78 : 88), A(zc, 50),
         "OTE" + (cf != "" ? " + " + cf : "") + (gFbLast == 1 ? "  (achat)" : "  (vente)"), A(zc, 0));
     }
  }

void ModRender()
  {
   if(gCalcN != gN || GetTickCount() - gCalcTick >= 1000)
     {
      Recalc();
      gCalcN = gN;
      gCalcTick = GetTickCount();
     }
   //--- profil collé au bord droit ; tout le reste s'arrête à sa gauche
   //--- espace de décalage = de la dernière bougie au bord droit ; le profil en occupe la partie droite
   int xR    = gW - Px(2);
   int xLast = (int)MathRound(XofBar(gN - 1));
   int space = MathMax(0, xR - xLast - Px(6));
   int vpW   = ArraySize(gVR) > 0 ? (int)MathRound(space * MathMax(5, MathMin(100, VpShare)) / 100.0) : 0;
   int vpL   = xR - vpW;                                  // bord gauche du profil
   int edge  = gW - Px(4);                                // les étiquettes ne dépassent jamais le bord
   for(int i = 0; i < ArraySize(gVR); i++)
     {
      int y1 = (int)MathRound(YofPrice(gVR[i].top)), y2 = (int)MathRound(YofPrice(gVR[i].bot));
      int w = (int)MathRound(gVR[i].frac * vpW);
      if(w > 0) FillRect(xR - w, y1, xR, MathMax(y1, y2 - 1), gVR[i].c);
     }
   for(int i = 0; i < ArraySize(dBx); i++) DrawBoxObj(dBx[i]);
   for(int i = 0; i < ArraySize(dLn); i++)
     {
      double y1 = MathRound(YofPrice(dLn[i].y1)), y2 = MathRound(YofPrice(dLn[i].y2));
      if((y1 < -50 && y2 < -50) || (y1 > gHh + 50 && y2 > gHh + 50)) continue;
      double xa = MathRound(XofBar(dLn[i].x1));
      double xb = dLn[i].x2 >= XEDGE ? (vpW > 0 ? vpL - Px(2) : edge) : MathRound(XofBar(dLn[i].x2));
      DrawLine(xa, y1, xb, y2, dLn[i].st, MathMax(1, (int)MathFloor(dLn[i].w * gDpi)), dLn[i].c);
     }
   //--- étiquettes : jamais coupées par le bord droit, jamais empilées ; fond discret pour la lisibilité
   uint lb = gDark ? ColorToARGB(C'19,23,34', 190) : ColorToARGB(clrWhite, 200);
   int n = ArraySize(dLb);
   double lx[]; double ly[]; int lw[]; int lh[]; int ord[];
   ArrayResize(lx, n); ArrayResize(ly, n); ArrayResize(lw, n); ArrayResize(lh, n); ArrayResize(ord, n);
   for(int i = 0; i < n; i++)
     {
      SetFontSz(dLb[i].sz, LblBg);
      int tw = 0, th = 0;
      gCv.TextSize(dLb[i].txt, tw, th);
      lw[i] = tw + 2 * Px(4); lh[i] = th + 2 * Px(1);
      double ax = dLb[i].x >= XEDGE ? (vpW > 0 ? vpL - lw[i] - Px(5) : edge) : XofBar(dLb[i].x);
      if(ax + Px(3) + lw[i] > edge) ax = edge - lw[i] - Px(3);
      lx[i] = ax + Px(3);                       // bord gauche de l'étiquette
      ly[i] = YofPrice(dLb[i].y);               // centre vertical
      ord[i] = i;
     }
   for(int i = 0; i < n; i++)
      for(int j = i + 1; j < n; j++)
         if(ly[ord[j]] < ly[ord[i]]) { int s = ord[i]; ord[i] = ord[j]; ord[j] = s; }
   //--- de haut en bas : une étiquette qui en chevauche une déjà placée descend juste dessous
   for(int a = 0; a < n; a++)
     {
      int i = ord[a];
      for(int pass = 0; pass < 3; pass++)
        {
         bool moved = false;
         for(int b = 0; b < a; b++)
           {
            int j = ord[b];
            bool xo = lx[i] < lx[j] + lw[j] && lx[j] < lx[i] + lw[i];
            bool yo = MathAbs(ly[i] - ly[j]) < (lh[i] + lh[j]) / 2.0 + 1;
            if(xo && yo) { ly[i] = ly[j] + (lh[i] + lh[j]) / 2.0 + 1; moved = true; }
           }
         if(!moved) break;
        }
     }
   for(int i = 0; i < n; i++)
     {
      OLbl o = dLb[i];
      if(LblBg) o.bg = lb;
      o.x = gT0 + (lx[i] - Px(3) - gX0) / gSp;
      o.y = gPMax - (ly[i] - gY0) / gKy;
      DrawLbl(o);
     }
  }
