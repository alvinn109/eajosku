#property copyright "SARIPIN_RSI"
#property link      ""
#property version   "1.01"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\OrderInfo.mqh>
#include <Trade\PositionInfo.mqh>

enum ENUM_LOT_TYPE { LOT_MARTINGALE, LOT_LINEAR, LOT_TANGGA_MARTINGALE, LOT_TANGGA_LINEAR };
enum ENUM_DD_TYPE   { DD_BY_PERCENT, DD_BY_MONEY };
enum ENUM_DD_ACTION { CLOSE_STOP_ENTRY, CLOSE_START_ENTRY };

enum ENUM_ACTION { CLOSE_ALL, WAIT_CALM, HALF_EXIT };

enum ENUM_COMPOUND_BASIS
{
   COMPOUND_BY_BALANCE = 0,
   COMPOUND_BY_PERCENT = 1
};

enum ENUM_GRID_MULTIPLIER_MODE { SEMUA_ENTRY, MAX_LOT_SAJA };

input group "=== CORE SETTINGS ==="
input double        BASE_LOT               = 0.01;
input ENUM_LOT_TYPE TYPE_LOT_LOGIC         = LOT_MARTINGALE;
input double        MULTIPLIER             = 1.1;
input double        LINEAR_INCREMENT       = 0.01;
input int           MAX_MULTIPLIER_LEVEL   = 100;
input int           ENTRIES_PER_MULTIPLIER = 0;
input int           GRID_DISTANCE          = 150;
input bool          Enable_Max_Lot         = true;
input double        MAX_LOT                = 0.31;
input double        MAX_LOT_GRID_MULTIPLIER = 1.25;
input ENUM_GRID_MULTIPLIER_MODE GridMultiplierMode = SEMUA_ENTRY;
input double        MAX_GRID_GROWTH_PERCENT = 100.0;

input group "=== DOUBLE ENTRY ==="
input int  ORDERS_PER_SIGNAL    = 2;
input bool TP_REF_SINGLE_ENTRY  = true;

input group "=== ATR GRID DISTANCE ==="
input bool            UseATRGrid        = true;
input ENUM_TIMEFRAMES AtrTF             = PERIOD_CURRENT;
input int             AtrPeriod         = 14;
input double          AtrMultiplier     = 0.30;
input double          AtrMinDistance    = 0;
input double          AtrMaxDistance    = 0;
input bool            AtrClosedBarOnly  = true;

input group "=== TAKE PROFIT ==="
input bool   Enable_TP_Global_Pips = false;
input double TP_GLOBAL_PIPS        = 100.0;

input group "=== TRAILING STOP ==="
input bool   Enable_Trailing       = true;
input double TRAILING_TRIGGER_PIPS = 100.0;
input double TRAILING_STEP_PIPS    = 20.0;

input group "=== TIME FILTER (WIB) ==="
input bool            Enable_Time_Filter      = false;
input int             Broker_GMT_Offset       = 0;
input int             Start_Hour              = 7;
input int             Start_Minute            = 0;
input int             End_Hour                = 17;
input int             End_Minute              = 0;
input int             ResetHour               = 0;
input ENUM_ACTION     TF_ACTION_MODE          = CLOSE_ALL;
input double          TF_WAIT_CALM_PERCENT    = 5.0;
input double          TF_HALF_EXIT_PERCENT    = 50.0;

input group "=== QUARTER-END FILTER ==="
input bool            Enable_Quarter_Filter    = true;
input int             Quarter_Days_Before_End  = 2;
input int             Quarter_Days_After_Start = 2;

input group "=== FRIDAY PRE-CLOSE FILTER ==="
input bool   Enable_Friday_Filter  = true;
input int    Friday_Minutes_Before = 60;

input group "=== NEWS FILTER ==="
input bool            Enable_News_Filter        = true;
input int             InpPreEventMins           = 30;
input int             InpPostEventMins          = 30;
input bool            InpFilterHigh             = true;
input bool            InpFilterMedium           = false;
input bool            InpFilterLow              = false;
input string          InpManualCurrencies       = "";
input bool            InpUseCsvFallback         = false;
input string          InpCsvFileName            = "news.csv";
input ENUM_ACTION     NEWS_ACTION_MODE          = CLOSE_ALL;
input double          NEWS_WAIT_CALM_PERCENT    = 5.0;
input double          NEWS_HALF_EXIT_PERCENT    = 50.0;

input group "=== COMPOUNDING ==="
input bool                Enable_Compounding          = false;
input ENUM_COMPOUND_BASIS Compound_Basis              = COMPOUND_BY_BALANCE;
input double              Compound_StartBalance       = 1000.0;
input double              Compound_StepBalance        = 500.0;
input double              Compound_PercentStep        = 100.0;
input double              Compound_LotIncrement       = 0.01;
input double              Compound_MaxLotAdd          = 0.02;
input bool                Enable_Max_Base_Compounding = true;
input double              MAX_LOT_BASE_COMPOUNDING    = 0.05;
input bool                Enable_Max_Lot_Compounding  = true;
input double              MAX_LOT_COMPOUNDING         = 0.40;

input group "=== DAILY TARGET MAX DRAWDOWN ==="
input bool   Enable_Daily_Target = false;
input double DAILY_PROFIT_TARGET = 300.0;
input bool   Enable_Max_Drawdown = true;
input ENUM_DD_TYPE   TYPE_DD_LOGIC  = DD_BY_MONEY;
input double         MAX_DRAWDOWN   = 50.0;
input ENUM_DD_ACTION DD_ACTION_MODE = CLOSE_STOP_ENTRY;

input group "=== RSI SETTINGS ==="
input int                RSI_PERIOD     = 5;
input ENUM_APPLIED_PRICE RSI_PRICE      = PRICE_CLOSE;
input double             RSI_OVERSOLD   = 18.0;
input double             RSI_OVERBOUGHT = 93.0;

input group "=== RETRY SETTINGS ==="
input int MAX_RETRIES    = 3;
input int RETRY_DELAY_MS = 500;

input group "=== ACCOUNT LABEL ==="
input string ACCOUNT_LABEL = "Akun1";
input int    CHART_ID      = 1;

input group "=== TELEGRAM SETTINGS ==="
input bool   Enable_Telegram  = false;
input string TG_BotToken      = "";
input string TG_ChatID        = "";
input int    TG_CheckInterval = 20;

input group "=== UI ==="
input bool   SHOW_PANEL = true;
input string EA_COMMENT = "SARIPIN_RSI";

CTrade        Trade;
CPositionInfo PosInfo;
COrderInfo    OrdInfo;

int    RSI_Handle;
double RSI_Buffer[];

int      atrHandle    = INVALID_HANDLE;
datetime g_atrBarTime = 0;
double   g_atrValue   = 0.0;
double   g_atrDist    = 0.0;

double   PipPoint, TickSize, TickValue;
int      Digits_;
datetime LastErrorTime = 0;
int      ErrorCooldown = 5;

datetime g_lastCloseAttempt = 0;

bool     DD_Locked           = false;
datetime DD_LockedDate       = 0;
bool     DT_Locked           = false;
datetime DT_LockedDate       = 0;
bool     DT_Notified         = false;
double   DT_PostTargetProfit = 0.0;
bool     DT_Covering         = false;
bool     TF_ActionNotified   = false;

bool     TF_SafeHold         = false;
bool     NF_SafeHold         = false;

double   StatBuyClosedProfit      = 0;
double   StatSellClosedProfit     = 0;
double   TotalProfitClosedAllTime = 0;
datetime SessionStart             = 0;
int      LastResetDay             = -1;

int    MAX_LEVEL_EFFECTIVE = 0;
bool   InitialEntryDone    = false;
int    BuyEntryCount       = 0;
int    SellEntryCount      = 0;
double MaxDD_Percent       = 0.0;
double MaxDD_Money         = 0.0;
ulong  MAGIC_NUMBER        = 1;

long     TG_LastUpdateID   = 0;
datetime TG_LastCheckTime  = 0;
bool     SyncDone          = false;
bool     EaActiveNotifSent = false;
bool     EaOff             = false;

double HighestProfit_Buy    = 0.0;
double HighestProfit_Sell   = 0.0;
bool   Trailing_Active_Buy  = false;
bool   Trailing_Active_Sell = false;

double LastBuyPrice  = 0;
double LastSellPrice = 0;

bool MarginLocked_Buy  = false;
bool MarginLocked_Sell = false;

double g_CompoundBaseLot = 0;
double g_CompoundMaxLot  = 0;
int    g_CompoundLevel   = 0;

double WeekProfit[5];
double WeekDDPercent[5];
double WeekDDMoney[5];
int    WeekMondayDay = -1;

#define NF_MAX_EVENTS 3000

datetime g_nfEventTimes[NF_MAX_EVENTS];
int      g_nfEventCount    = 0;
datetime g_nfLastRefresh   = 0;
bool     g_nfHighToday     = false;
bool     g_nfCsvLoaded     = false;
bool     g_nfStandbyMode   = false;
bool     g_nfWaitAllClosed = false;
string   g_nfStatusText    = "CLEAR";

#define PFX   "GMH_"
#define PNL_X 12
#define PNL_Y 20
#define PNL_W 410
#define ROW_H 16

color cBg     = C'20,22,28';
color cBorder = C'60,65,80';
color cTitle  = C'255,205,60';
color cBuy    = C'70,170,255';
color cSell   = C'255,90,90';
color cText   = C'225,225,230';
color cSub    = C'140,145,158';
color cProfit = C'80,220,120';
color cLoss   = C'255,100,100';
color cWarn   = C'255,170,60';
color cTarget = C'180,130,255';
color cOff    = C'100,105,115';
color cDD     = C'255,50,50';
color cBtnRed = C'200,60,60';
color cBtnYel = C'220,180,50';
color cBtnGrn = C'60,160,90';
color cNews   = C'255,120,0';

#define FONT_NORM "Consolas"
#define FONT_BOLD "Consolas Bold"
#define FS_NORMAL 8
#define FS_HEAD   9

string GV_NameMagic(string k) { return StringFormat("GMH23_%s_CH%d_%s", _Symbol, CHART_ID, k); }
void   GV_SaveMagic(string k, double v) { GlobalVariableSet(GV_NameMagic(k), v); }
double GV_LoadMagic(string k, double d = 0) { string n = GV_NameMagic(k); return GlobalVariableCheck(n) ? GlobalVariableGet(n) : d; }

string GV_Name(string k) { return StringFormat("GMH23_%s_CH%d_%d_%s", _Symbol, CHART_ID, (int)MAGIC_NUMBER, k); }
void   GV_Save(string k, double v) { GlobalVariableSet(GV_Name(k), v); }
double GV_Load(string k, double d = 0) { string n = GV_Name(k); return GlobalVariableCheck(n) ? GlobalVariableGet(n) : d; }

string GV_NameBase(string k) { return StringFormat("GMH23_%s_CH%d_%s_BASE", _Symbol, CHART_ID, k); }
void   GV_SaveBase(string k, double v) { GlobalVariableSet(GV_NameBase(k), v); }
double GV_LoadBase(string k, double d = 0) { string n = GV_NameBase(k); return GlobalVariableCheck(n) ? GlobalVariableGet(n) : d; }

ulong GenerateRandomMagic()
{
   MathSrand((int)TimeCurrent() + (int)MathRand());
   return (ulong)(MathRand() % 9000 + 1000) * 1000 + (ulong)(MathRand() % 1000);
}

datetime ToWIB(datetime t)         { return t - (Broker_GMT_Offset * 3600) + (7 * 3600); }
datetime WIBToBroker(datetime wib) { return wib - (7 * 3600) + (Broker_GMT_Offset * 3600); }

string ActionName(ENUM_ACTION a)
{
   if(a == CLOSE_ALL) return "CLOSE ALL";
   if(a == WAIT_CALM) return "WAIT CALM";
   return "HALF EXIT";
}

void CalcCompounding()
{
   if(!Enable_Compounding)
   {
      g_CompoundBaseLot = BASE_LOT;
      g_CompoundMaxLot  = MAX_LOT;
      g_CompoundLevel   = 0;
      return;
   }

   double balance = AccountInfoDouble(ACCOUNT_BALANCE);

   if(Compound_Basis == COMPOUND_BY_BALANCE)
   {
      if(Compound_StartBalance <= 0 || Compound_StepBalance <= 0)
      {
         g_CompoundBaseLot = BASE_LOT;
         g_CompoundMaxLot  = MAX_LOT;
         g_CompoundLevel   = 0;
         return;
      }

      double growth = balance - Compound_StartBalance;
      if(growth < 0) growth = 0;
      int level = (int)MathFloor(growth / Compound_StepBalance);
      if(level < 0) level = 0;

      double baseLotAdd = level * Compound_LotIncrement;
      double rawBaseLot = BASE_LOT + baseLotAdd;
      if(Enable_Max_Base_Compounding && MAX_LOT_BASE_COMPOUNDING > 0
         && rawBaseLot > MAX_LOT_BASE_COMPOUNDING)
         rawBaseLot = MAX_LOT_BASE_COMPOUNDING;
      g_CompoundBaseLot = NormalizeLot(rawBaseLot);

      double maxLotAdd = level * Compound_MaxLotAdd;
      double rawMaxLot = (Enable_Max_Lot && MAX_LOT > 0)
                        ? (MAX_LOT + maxLotAdd)
                        : MAX_LOT;
      if(Enable_Max_Lot_Compounding && MAX_LOT_COMPOUNDING > 0
         && rawMaxLot > MAX_LOT_COMPOUNDING)
         rawMaxLot = MAX_LOT_COMPOUNDING;
      g_CompoundMaxLot = NormalizeLot(rawMaxLot);
      g_CompoundLevel  = level;
   }
   else
   {
      if(Compound_StartBalance <= 0 || Compound_PercentStep <= 0 || balance <= 0)
      {
         g_CompoundBaseLot = BASE_LOT;
         g_CompoundMaxLot  = MAX_LOT;
         g_CompoundLevel   = 0;
         return;
      }

      double currentBase = Compound_StartBalance;
      int    level       = 0;
      while(true)
      {
         double nextBase = currentBase * (1.0 + Compound_PercentStep / 100.0);
         if(balance < nextBase) break;
         currentBase = nextBase;
         level++;
         if(level >= 1000) break;
      }

      double baseLotAdd = level * Compound_LotIncrement;
      double rawBaseLot = BASE_LOT + baseLotAdd;
      if(Enable_Max_Base_Compounding && MAX_LOT_BASE_COMPOUNDING > 0
         && rawBaseLot > MAX_LOT_BASE_COMPOUNDING)
         rawBaseLot = MAX_LOT_BASE_COMPOUNDING;
      g_CompoundBaseLot = NormalizeLot(rawBaseLot);

      double maxLotAdd = level * Compound_MaxLotAdd;
      double rawMaxLot = (Enable_Max_Lot && MAX_LOT > 0)
                        ? (MAX_LOT + maxLotAdd)
                        : MAX_LOT;
      if(Enable_Max_Lot_Compounding && MAX_LOT_COMPOUNDING > 0
         && rawMaxLot > MAX_LOT_COMPOUNDING)
         rawMaxLot = MAX_LOT_COMPOUNDING;
      g_CompoundMaxLot = NormalizeLot(rawMaxLot);
      g_CompoundLevel  = level;
   }
}

double GetEffectiveBaseLot() { return g_CompoundBaseLot; }
double GetEffectiveMaxLot()  { return g_CompoundMaxLot;  }

void NF_GetCurrencies(string &cur1, string &cur2)
{
   if(StringLen(InpManualCurrencies) >= 3)
   {
      string parts[];
      StringSplit(InpManualCurrencies, ',', parts);
      cur1 = (ArraySize(parts) > 0) ? parts[0] : "";
      cur2 = (ArraySize(parts) > 1) ? parts[1] : "";
      StringTrimLeft(cur1); StringTrimRight(cur1);
      StringTrimLeft(cur2); StringTrimRight(cur2);
      return;
   }
   string sym = _Symbol;
   int dotPos = StringFind(sym, ".");
   if(dotPos > 0) sym = StringSubstr(sym, 0, dotPos);
   int usPos = StringFind(sym, "_");
   if(usPos > 0) sym = StringSubstr(sym, 0, usPos);
   if(StringLen(sym) == 6)
   {
      cur1 = StringSubstr(sym, 0, 3);
      cur2 = StringSubstr(sym, 3, 3);
   }
   else
   {
      cur1 = "USD";
      cur2 = "";
   }
}

string NF_CountryForCurrency(string currency)
{
   StringToUpper(currency);
   if(currency == "USD") return("US");
   if(currency == "EUR") return("EU");
   if(currency == "GBP") return("GB");
   if(currency == "JPY") return("JP");
   if(currency == "AUD") return("AU");
   if(currency == "CAD") return("CA");
   if(currency == "CHF") return("CH");
   if(currency == "NZD") return("NZ");
   return("");
}

void NF_LoadEvents()
{
   g_nfEventCount = 0;
   g_nfHighToday  = false;
   datetime now    = TimeCurrent();
   datetime window = now + (86400 * 2);
   int tzOffset    = (int)(TimeCurrent() - TimeGMT());
   string cur1, cur2;
   NF_GetCurrencies(cur1, cur2);
   string countries[2];
   countries[0] = NF_CountryForCurrency(cur1);
   countries[1] = NF_CountryForCurrency(cur2);
   for(int c = 0; c < 2; c++)
   {
      if(StringLen(countries[c]) == 0) continue;
      MqlCalendarEvent events[];
      int evCount = CalendarEventByCountry(countries[c], events);
      if(evCount <= 0) continue;
      for(int i = 0; i < evCount; i++)
      {
         bool isHigh = (events[i].importance == CALENDAR_IMPORTANCE_HIGH);
         bool isMed  = (events[i].importance == CALENDAR_IMPORTANCE_MODERATE);
         bool isLow  = (events[i].importance == CALENDAR_IMPORTANCE_LOW);
         bool matchHigh   = (InpFilterHigh   && isHigh);
         bool matchMedium = (InpFilterMedium && isMed);
         bool matchLow    = (InpFilterLow    && isLow);
         if(!matchHigh && !matchMedium && !matchLow) continue;
         MqlCalendarValue values[];
         int valCount = CalendarValueHistoryByEvent(events[i].id, values, now - 86400, window);
         if(valCount <= 0) continue;
         for(int v = 0; v < valCount; v++)
         {
            datetime evTime = values[v].time + tzOffset;
            if(evTime > now - (long)InpPostEventMins * 60 && evTime <= window)
            {
               if(g_nfEventCount < NF_MAX_EVENTS)
               {
                  g_nfEventTimes[g_nfEventCount] = evTime;
                  g_nfEventCount++;
                  if(isHigh) g_nfHighToday = true;
               }
            }
         }
      }
   }
   g_nfLastRefresh = now;
   PrintFormat("NewsFilter: Live API refreshed. %d events loaded.", g_nfEventCount);
}

void NF_LoadCsv(string fileName)
{
   if(g_nfCsvLoaded) return;
   g_nfEventCount = 0;
   g_nfHighToday  = false;
   int handle = FileOpen(fileName, FILE_READ | FILE_CSV | FILE_ANSI | FILE_COMMON, ',');
   if(handle == INVALID_HANDLE)
      handle = FileOpen(fileName, FILE_READ | FILE_CSV | FILE_ANSI | FILE_COMMON, ';');
   if(handle == INVALID_HANDLE)
   {
      PrintFormat("NewsFilter ERROR: Could not open file %s", fileName);
      return;
   }
   string cur1, cur2;
   NF_GetCurrencies(cur1, cur2);
   StringToUpper(cur1);
   StringToUpper(cur2);
   for(int i = 0; i < 2; i++)
   {
      while(!FileIsLineEnding(handle) && !FileIsEnding(handle))
         FileReadString(handle);
   }
   while(!FileIsEnding(handle))
   {
      string dtStr  = FileReadString(handle);
      string name   = FileReadString(handle);
      string impact = FileReadString(handle);
      string curr   = FileReadString(handle);
      while(!FileIsLineEnding(handle) && !FileIsEnding(handle))
         FileReadString(handle);
      if(dtStr == "" || dtStr == NULL) continue;
      StringTrimLeft(curr); StringTrimRight(curr); StringToUpper(curr);
      if(curr != cur1 && curr != cur2) continue;
      StringTrimLeft(impact); StringTrimRight(impact); StringToUpper(impact);
      bool matchHigh   = (InpFilterHigh   && impact == "HIGH");
      bool matchMedium = (InpFilterMedium && impact == "MEDIUM");
      bool matchLow    = (InpFilterLow    && (impact == "LOW" || impact == "LOW IMPACT"));
      if(!matchHigh && !matchMedium && !matchLow) continue;
      string cleanDate = dtStr;
      StringReplace(cleanDate, ".", "-");
      datetime evTime = StringToTime(cleanDate);
      if(evTime == 0) continue;
      if(g_nfEventCount < NF_MAX_EVENTS)
      {
         g_nfEventTimes[g_nfEventCount] = evTime;
         g_nfEventCount++;
         if(impact == "HIGH") g_nfHighToday = true;
      }
   }
   FileClose(handle);
   g_nfCsvLoaded = true;
   if(MQLInfoInteger(MQL_TESTER) && g_nfEventCount > 0)
   {
      PrintFormat("NewsFilter INFO: CSV coverage spans from %s to %s.",
                  TimeToString(g_nfEventTimes[0]),
                  TimeToString(g_nfEventTimes[g_nfEventCount - 1]));
      PrintFormat("NewsFilter NOTICE: If your backtest runs past %s, news filtering will stop working.",
                  TimeToString(g_nfEventTimes[g_nfEventCount - 1]));
   }
   else if(MQLInfoInteger(MQL_TESTER) && g_nfEventCount == 0)
      Print("NewsFilter WARNING: No matching events found in CSV.");
   PrintFormat("NewsFilter: SUCCESS! Loaded %d events from %s.", g_nfEventCount, fileName);
}

void NewsFilterInit()
{
   if(!Enable_News_Filter) return;
   string targetFile = "";
   if(InpCsvFileName != "" && FileIsExist(InpCsvFileName, FILE_COMMON))
      targetFile = InpCsvFileName;
   else if(FileIsExist("NewsCalendarLog_" + _Symbol + ".csv", FILE_COMMON))
      targetFile = "NewsCalendarLog_" + _Symbol + ".csv";
   else
   {
      string searchPattern = "NewsCalendarLog_" + _Symbol + "_*.csv";
      long   searchHandle;
      string foundFile;
      searchHandle = FileFindFirst(searchPattern, foundFile, FILE_COMMON);
      if(searchHandle != INVALID_HANDLE)
      {
         targetFile = foundFile;
         FileFindClose(searchHandle);
         PrintFormat("NewsFilter: Auto-detected file: %s", targetFile);
      }
   }
   if((bool)MQLInfoInteger(MQL_TESTER) || InpUseCsvFallback)
   {
      if(targetFile != "")
      {
         if(!g_nfCsvLoaded) NF_LoadCsv(targetFile);
      }
      else
      {
         if((bool)MQLInfoInteger(MQL_TESTER))
            Print("NewsFilter INFO: Backtest mode - CSV tidak ditemukan. News filter DINONAKTIFKAN.");
         else
            Print("NewsFilter ERROR: No matching CSV found! Please provide the full filename in inputs.");
      }
   }
   else
      NF_LoadEvents();
}

bool NF_HasUpcomingNews()
{
   if(!Enable_News_Filter) return false;
   if(g_nfEventCount == 0) return false;
   datetime now     = TimeCurrent();
   long     preSec  = (long)InpPreEventMins  * 60;
   long     postSec = (long)InpPostEventMins * 60;
   for(int i = 0; i < g_nfEventCount; i++)
   {
      long diff   = (long)g_nfEventTimes[i] - (long)now;
      long passed = (long)now - (long)g_nfEventTimes[i];
      if(diff >= 0 && diff <= preSec)      return true;
      if(passed >= 0 && passed <= postSec) return true;
   }
   return false;
}

datetime NF_GetNextNewsTime()
{
   datetime now     = TimeCurrent();
   datetime nearest = 0;
   long     warnSec = (long)(InpPreEventMins * 2) * 60;
   for(int i = 0; i < g_nfEventCount; i++)
   {
      long diff = (long)g_nfEventTimes[i] - (long)now;
      if(diff >= 0 && diff <= warnSec)
      {
         if(nearest == 0 || g_nfEventTimes[i] < nearest)
            nearest = g_nfEventTimes[i];
      }
   }
   return nearest;
}

bool NF_IsWarningWindow()
{
   if(!Enable_News_Filter) return false;
   if(g_nfEventCount == 0) return false;
   datetime now     = TimeCurrent();
   long     warnSec = (long)(InpPreEventMins * 2) * 60;
   for(int i = 0; i < g_nfEventCount; i++)
   {
      long diff = (long)g_nfEventTimes[i] - (long)now;
      if(diff > 0 && diff <= warnSec) return true;
   }
   return false;
}

void HandleNewsLogic()
{
   if(!Enable_News_Filter) return;
   if(!g_nfCsvLoaded && !InpUseCsvFallback && !(bool)MQLInfoInteger(MQL_TESTER))
   {
      if(TimeCurrent() - g_nfLastRefresh >= 3600)
         NF_LoadEvents();
   }
   bool hasNews  = NF_HasUpcomingNews();
   int  totalPos = CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL);

   if(!hasNews)
   {
      if(g_nfStandbyMode)
      {
         g_nfStandbyMode   = false;
         g_nfWaitAllClosed = false;
         Print("[NEWS] News sudah berlalu. Entry normal kembali.");
      }
      if(NF_SafeHold) { NF_SafeHold = false; GV_Save("NF_SafeHold", 0); }
      g_nfStatusText = "CLEAR";
      return;
   }

   bool first = !g_nfStandbyMode;
   g_nfStandbyMode = true;

   if(NEWS_ACTION_MODE == CLOSE_ALL)
   {
      g_nfWaitAllClosed = false;
      if(totalPos > 0)
      {
         if(CloseAllVerified(5))
         {
            ResetAllEntryState();
            g_nfStatusText = "CLOSE ALL";
            Print("[NEWS] CLOSE_ALL: Semua posisi ditutup.");
            SendTelegram(StringFormat(
               "<b>NEWS FILTER</b>\nAkun: <code>%s</code>\nChartID: <code>%d</code>\n"
               "Aksi: <b>CLOSE ALL - NEWS</b>", ACCOUNT_LABEL, CHART_ID));
         }
         else
         {
            g_nfWaitAllClosed = true;
            g_nfStatusText    = "CLOSE GAGAL";
         }
      }
      else
         g_nfStatusText = "STOP ENTRY";
      return;
   }

   if(totalPos > 0)
   {
      g_nfWaitAllClosed = true;
      g_nfStatusText    = StringFormat("%s (%d pos)", ActionName(NEWS_ACTION_MODE), totalPos);
      if(first)
      {
         Print(StringFormat("[NEWS] %s: ada %d posisi. Posisi dikelola, entry baru distop.",
               ActionName(NEWS_ACTION_MODE), totalPos));
      }
   }
   else
   {
      g_nfWaitAllClosed = false;
      g_nfStatusText    = "STOP ENTRY";
      if(first) Print("[NEWS] Tidak ada posisi. Stop entry sampai news berlalu.");
   }
}

bool IsLastTradingDaysOfQuarter(int daysBeforeEnd = 2)
{
   MqlDateTime dt;
   TimeToStruct(ToWIB(TimeCurrent()), dt);

   if(dt.mon != 3 && dt.mon != 6 && dt.mon != 9 && dt.mon != 12) return false;

   int totalDaysInMonth = (dt.mon == 6 || dt.mon == 9) ? 30 : 31;

   int remainingTradingDays = 0;
   for(int d = dt.day + 1; d <= totalDaysInMonth; d++)
   {
      int dow = (dt.day_of_week + (d - dt.day)) % 7;
      if(dow != 0 && dow != 6) remainingTradingDays++;
   }
   return (remainingTradingDays <= MathMax(daysBeforeEnd, 0));
}

bool IsFirstTradingDaysOfQuarter(int daysAfterStart = 2)
{
   if(daysAfterStart <= 0) return false;

   MqlDateTime dt;
   TimeToStruct(ToWIB(TimeCurrent()), dt);

   if(dt.mon != 1 && dt.mon != 4 && dt.mon != 7 && dt.mon != 10) return false;

   int tradingDaysPassed = 0;
   for(int d = 1; d <= dt.day; d++)
   {
      int dow = ((dt.day_of_week - (dt.day - d)) % 7 + 7) % 7;
      if(dow != 0 && dow != 6) tradingDaysPassed++;
   }
   return (tradingDaysPassed <= daysAfterStart);
}

bool IsQuarterPauseActive()
{
   if(!Enable_Quarter_Filter) return false;
   return (IsLastTradingDaysOfQuarter(Quarter_Days_Before_End) ||
           IsFirstTradingDaysOfQuarter(Quarter_Days_After_Start));
}

int GetFridayCloseSeconds()
{
   int maxTo = -1;
   for(int i = 0; i < 20; i++)
   {
      datetime from = 0, to = 0;
      if(!SymbolInfoSessionTrade(_Symbol, FRIDAY, i, from, to)) break;
      int toSec   = (int)to;
      int fromSec = (int)from;
      if(toSec <= fromSec) toSec = 86400;
      if(toSec > maxTo) maxTo = toSec;
   }
   return (maxTo > 0) ? maxTo : 86400;
}

bool IsFridayPreCloseBlock()
{
   if(!Enable_Friday_Filter) return false;

   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(dt.day_of_week != 5) return false;

   int nowSec   = dt.hour * 3600 + dt.min * 60 + dt.sec;
   int blockSec = GetFridayCloseSeconds() - MathMax(Friday_Minutes_Before, 0) * 60;

   return (nowSec >= blockSec);
}

bool IsWithinTradingTime()
{
   if(!Enable_Time_Filter) return true;
   MqlDateTime w;
   TimeToStruct(ToWIB(TimeCurrent()), w);
   int now = w.hour * 60 + w.min;
   int s   = Start_Hour * 60 + Start_Minute;
   int e   = End_Hour   * 60 + End_Minute;
   if(s == e) return true;
   if(s <  e) return (now >= s && now < e);
   return (now >= s || now < e);
}

int WIBSessionDay()
{
   datetime t = ToWIB(TimeCurrent()) - (ResetHour * 3600);
   return (int)(t / 86400);
}

datetime SessionDayStartBroker()
{
   datetime wibStart = (datetime)((long)WIBSessionDay() * 86400 + (long)ResetHour * 3600);
   return WIBToBroker(wibStart);
}

int DealSessionDay(datetime tm)
{
   datetime t = ToWIB(tm) - (ResetHour * 3600);
   return (int)(t / 86400);
}

int WeekMondaySessionDay()
{
   int n  = WIBSessionDay();
   int wd = (n + 4) % 7;
   return n - ((wd + 6) % 7);
}

int TodayWeekIdx()
{
   int wd = (WIBSessionDay() + 4) % 7;
   if(wd >= 1 && wd <= 5) return wd - 1;
   return -1;
}

void LoadWeekDD()
{
   for(int d = 0; d < 5; d++)
   {
      WeekDDPercent[d] = GV_Load("WkDDP" + IntegerToString(d), 0);
      WeekDDMoney[d]   = GV_Load("WkDDM" + IntegerToString(d), 0);
   }
   WeekMondayDay = (int)GV_Load("WkMonday", -1);
}

void SaveWeekDD(int d)
{
   GV_Save("WkDDP" + IntegerToString(d), WeekDDPercent[d]);
   GV_Save("WkDDM" + IntegerToString(d), WeekDDMoney[d]);
}

void CheckWeekRollover()
{
   int mon = WeekMondaySessionDay();
   if(mon == WeekMondayDay) return;
   WeekMondayDay = mon;
   GV_Save("WkMonday", mon);
   ArrayInitialize(WeekProfit, 0);
   for(int d = 0; d < 5; d++)
   {
      WeekDDPercent[d] = 0;
      WeekDDMoney[d]   = 0;
      SaveWeekDD(d);
   }
}

string FormatIDR(double v)
{
   bool   neg = (v < 0);
   long   n   = (long)MathRound(MathAbs(v));
   string s   = IntegerToString(n);
   int    len = StringLen(s);
   string out = "";
   for(int i = 0; i < len; i++)
   {
      out += StringSubstr(s, i, 1);
      int rem = len - i - 1;
      if(rem > 0 && (rem % 3) == 0) out += ".";
   }
   return (neg ? "-Rp" : "Rp") + out;
}

void DoDailyReset(bool manual)
{
   SessionStart = manual ? TimeCurrent() : SessionDayStartBroker();
   GV_Save("SessionStart", (double)SessionStart);

   MaxDD_Percent = 0;  MaxDD_Money = 0;
   GV_Save("MaxDD_Percent", 0);  GV_Save("MaxDD_Money", 0);

   MarginLocked_Buy = false; MarginLocked_Sell = false;
   GV_Save("MarginLockedBuy", 0); GV_Save("MarginLockedSell", 0);

   int totalPos = CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL);
   if(totalPos == 0)
   {
      DD_Locked = false;  DD_LockedDate = 0;
      DT_Locked = false;  DT_LockedDate = 0;
      DT_Notified = false; DT_PostTargetProfit = 0; DT_Covering = false;
      SyncDone = false;
      GV_Save("DD_Locked",0);   GV_Save("DD_LockedDate",0);
      GV_Save("DT_Locked",0);   GV_Save("DT_LockedDate",0);
      GV_Save("DT_Notified",0); GV_Save("DT_PostTP",0);   GV_Save("DT_Covering",0);
      GV_Save("SyncDone",0);
      HideTargetSuccess();
   }

   CheckWeekRollover();
   SyncClosedProfitFromHistory();
   Print(StringFormat("[RESET %s] Reset panel harian. SessionStart=%s | Posisi=%d (entry tidak diubah)",
         manual ? "MANUAL" : "HARIAN", TimeToString(SessionStart, TIME_DATE|TIME_MINUTES), totalPos));
}

void CheckDailyReset()
{
   int d = WIBSessionDay();
   if(LastResetDay < 0) { LastResetDay = d; GV_Save("LastResetDay", d); return; }
   if(d == LastResetDay) return;
   LastResetDay = d; GV_Save("LastResetDay", d);
   DoDailyReset(false);
}

string EscapeJSON(string s)
{
   StringReplace(s, "\\", "\\\\");
   StringReplace(s, "\"", "\\\"");
   StringReplace(s, "\n", "\\n");
   StringReplace(s, "\r", "\\r");
   StringReplace(s, "\t", "\\t");
   return s;
}

bool SendTelegram(string msg)
{
   if(!Enable_Telegram || TG_BotToken == "" || TG_ChatID == "") return false;
   string url  = "https://api.telegram.org/bot" + TG_BotToken + "/sendMessage";
   string body = "{\"chat_id\":\"" + TG_ChatID + "\",\"text\":\"" + EscapeJSON(msg) + "\",\"parse_mode\":\"HTML\"}";
   uchar post[], res[];
   string rh;
   StringToCharArray(body, post, 0, StringLen(body));
   int code = WebRequest("POST", url, "Content-Type: application/json\r\n", 5000, post, res, rh);
   if(code == -1) { Print("[TG] Gagal! Err:", GetLastError()); return false; }
   string rs = CharArrayToString(res);
   if(StringFind(rs, "\"ok\":true") >= 0) { Print("[TG] Terkirim!"); return true; }
   Print("[TG] Response:", rs);
   return false;
}

string GetTGUpdates()
{
   if(!Enable_Telegram || TG_BotToken == "") return "";
   string url = StringFormat("https://api.telegram.org/bot%s/getUpdates?offset=%d&limit=5&timeout=0",
                             TG_BotToken, TG_LastUpdateID + 1);
   uchar post[], res[];
   string rh;
   int code = WebRequest("GET", url, "", 3000, post, res, rh);
   return (code == -1) ? "" : CharArrayToString(res);
}

void SendEaReport(double bal, double profit, string status)
{
   string msg = StringFormat(
      "<b>SARIPIN_RSI REPORT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
      "Balance : <code>%.2f</code>\nTarget  : <code>%.2f</code>\n"
      "Profit  : <code>%.2f</code>\nDD Max  : <code>%.2f%% / %.2f</code>\n<b>STATUS  : %s</b>",
      ACCOUNT_LABEL, CHART_ID, bal, DAILY_PROFIT_TARGET, profit, MaxDD_Percent, MaxDD_Money, status);
   SendTelegram(msg);
}

void ResetTrailingStates()
{
   Trailing_Active_Buy  = false;
   Trailing_Active_Sell = false;
   HighestProfit_Buy    = 0;
   HighestProfit_Sell   = 0;
   GV_Save("TrailingActiveBuy",  0);
   GV_Save("TrailingActiveSell", 0);
   GV_Save("HighestProfitBuy",   0);
   GV_Save("HighestProfitSell",  0);
}

void CheckTelegramCommand()
{
   if(!Enable_Telegram) return;
   if(TimeCurrent() - TG_LastCheckTime < TG_CheckInterval) return;
   TG_LastCheckTime = TimeCurrent();
   string response = GetTGUpdates();
   if(response == "" || StringFind(response, "\"ok\":true") < 0) return;
   if(StringFind(response, "\"result\":[]") >= 0) return;
   int pos = 0;
   while(true)
   {
      int idPos = StringFind(response, "\"update_id\":", pos);
      if(idPos < 0) break;
      int idStart = idPos + 12;
      int idEnd   = StringFind(response, ",", idStart);
      if(idEnd < 0) break;
      long uid = StringToInteger(StringSubstr(response, idStart, idEnd - idStart));
      if(uid > TG_LastUpdateID) { TG_LastUpdateID = uid; GV_SaveBase("TG_LastUpdateID", (double)uid); }
      int txtPos  = StringFind(response, "\"text\":\"", idPos);
      int nextPos = StringFind(response, "\"update_id\":", idPos + 1);
      if(txtPos >= 0 && (nextPos < 0 || txtPos < nextPos))
      {
         int ts = txtPos + 8;
         int te = StringFind(response, "\"", ts);
         if(te > ts)
         {
            string cmd = StringSubstr(response, ts, te - ts);
            StringTrimLeft(cmd); StringTrimRight(cmd); StringToUpper(cmd);
            if(cmd == "ON") ExecuteEaOn();
            else if(StringLen(cmd) >= 3 && StringSubstr(cmd, 0, 2) == "ON" && StringSubstr(cmd, 0, 3) != "OFF")
            { if((int)StringToInteger(StringSubstr(cmd, 2)) == CHART_ID) ExecuteEaOn(); }
            else if(cmd == "OFF") ExecuteEaOff();
            else if(StringLen(cmd) >= 4 && StringSubstr(cmd, 0, 3) == "OFF")
            { if((int)StringToInteger(StringSubstr(cmd, 3)) == CHART_ID) ExecuteEaOff(); }
            else if(cmd == "CLOSE") ExecuteCloseAndWaitRSI();
            else if(StringLen(cmd) >= 6 && StringSubstr(cmd, 0, 5) == "CLOSE")
            { if((int)StringToInteger(StringSubstr(cmd, 5)) == CHART_ID) ExecuteCloseAndWaitRSI(); }
         }
      }
      if(nextPos < 0) break;
      pos = nextPos;
   }
}

void ExecuteCloseAndWaitRSI()
{
   if(!CloseAllVerified())
   {
      Print(StringFormat("[CLOSE ALL] Gagal menutup semua posisi. State tidak direset. Magic=%I64u", MAGIC_NUMBER));
      SendTelegram(StringFormat(
         "<b>SARIPIN_RSI</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Magic   : <code>%I64u</code>\nStatus  : <b>CLOSE ALL GAGAL - POSISI MASIH OPEN</b>",
         ACCOUNT_LABEL, CHART_ID, MAGIC_NUMBER));
      if(SHOW_PANEL) DrawPanel();
      ChartRedraw(0);
      return;
   }
   Sleep(500);
   SyncClosedProfitFromHistory();
   InitialEntryDone  = false;
   BuyEntryCount     = 0;
   SellEntryCount    = 0;
   LastBuyPrice      = 0;
   LastSellPrice     = 0;
   MarginLocked_Buy  = false;
   MarginLocked_Sell = false;
   GV_Save("InitialDone",     0); GV_Save("BuyEntryCount",   0); GV_Save("SellEntryCount",  0);
   GV_Save("LastBuyPrice",    0); GV_Save("LastSellPrice",   0);
   GV_Save("MarginLockedBuy", 0); GV_Save("MarginLockedSell",0);
   ResetTrailingStates();
   HideTargetSuccess();
   g_nfStandbyMode   = false;
   g_nfWaitAllClosed = false;
   g_nfStatusText    = "CLEAR";
   Print(StringFormat("[CLOSE ALL] Posisi ditutup. Tunggu sinyal RSI. Magic=%I64u", MAGIC_NUMBER));
   SendTelegram(StringFormat(
      "<b>SARIPIN_RSI</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
      "Magic   : <code>%I64u</code>\nStatus  : <b>POSISI DITUTUP - TUNGGU SINYAL RSI%s</b>",
      ACCOUNT_LABEL, CHART_ID, MAGIC_NUMBER, EaOff ? " (EA OFF)" : ""));
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void ExecuteEaOff()
{
   if(EaOff) return;
   EaOff = true;
   GV_Save("EaOff", 1);
   double fp  = GetDailyClosedProfit();
   double bal = AccountInfoDouble(ACCOUNT_BALANCE);
   Print("[EA OFF] Entry baru dihentikan. Posisi yang ada tetap dikelola.");
   SendEaReport(bal, fp, "EA OFF - PAUSE ENTRY (posisi tetap dikelola)");
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void ExecuteEaOn()
{
   if(!EaOff) return;
   EaOff = false;
   EaActiveNotifSent = false;
   GV_Save("EaOff", 0);
   GV_Save("EaActiveNotifSent", 0);
   Print("[EA ON] EA dilanjutkan. Entry baru & layering aktif kembali.");
   SendTelegram(StringFormat(
      "<b>SARIPIN_RSI</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
      "Status  : <b>EA ON - LANJUT ENTRY</b>", ACCOUNT_LABEL, CHART_ID));
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void SyncClosedProfitFromHistory()
{
   double bc = 0, sc = 0, all = 0;
   double wk[5];
   ArrayInitialize(wk, 0);
   int monDay = WeekMondaySessionDay();
   HistorySelect(0, TimeCurrent());
   int found = 0;
   for(int i = 0; i < HistoryDealsTotal(); i++)
   {
      ulong tk = HistoryDealGetTicket(i);
      if(tk == 0) continue;
      if(HistoryDealGetInteger(tk, DEAL_MAGIC)  != (long)MAGIC_NUMBER) continue;
      if(HistoryDealGetString(tk,  DEAL_SYMBOL) != _Symbol) continue;
      ENUM_DEAL_ENTRY e = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk, DEAL_ENTRY);
      if(e != DEAL_ENTRY_OUT && e != DEAL_ENTRY_INOUT) continue;
      found++;
      double p = HistoryDealGetDouble(tk, DEAL_PROFIT)
               + HistoryDealGetDouble(tk, DEAL_SWAP)
               + HistoryDealGetDouble(tk, DEAL_COMMISSION);
      all += p;
      int wIdx = DealSessionDay((datetime)HistoryDealGetInteger(tk, DEAL_TIME)) - monDay;
      if(wIdx >= 0 && wIdx < 5) wk[wIdx] += p;
      if((datetime)HistoryDealGetInteger(tk, DEAL_TIME) < SessionStart) continue;
      if((ENUM_DEAL_TYPE)HistoryDealGetInteger(tk, DEAL_TYPE) == DEAL_TYPE_SELL) bc += p;
      else                                                                         sc += p;
   }
   StatBuyClosedProfit      = bc;
   StatSellClosedProfit     = sc;
   TotalProfitClosedAllTime = all;
   for(int d = 0; d < 5; d++) WeekProfit[d] = wk[d];
   GV_Save("StatBuyCP",  bc);
   GV_Save("StatSellCP", sc);
   GV_Save("TotalCPAll", all);
   Print(StringFormat("[SYNC CH%d MG:%I64u] Deals=%d Harian Buy=%.2f Sell=%.2f Total=%.2f | AllTime=%.2f",
         CHART_ID, MAGIC_NUMBER, found, bc, sc, bc + sc, all));
}

void Rect(string n, int x, int y, int w, int h, color bg, color br, int zorder = 0)
{
   string o = PFX + n;
   if(ObjectFind(0, o) < 0)
   {
      ObjectCreate(0, o, OBJ_RECTANGLE_LABEL, 0, 0, 0);
      ObjectSetInteger(0, o, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetInteger(0, o, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, o, OBJPROP_HIDDEN,      true);
      ObjectSetInteger(0, o, OBJPROP_BACK,        false);
      ObjectSetInteger(0, o, OBJPROP_STYLE,       STYLE_SOLID);
      ObjectSetInteger(0, o, OBJPROP_WIDTH,       1);
      ObjectSetInteger(0, o, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   }
   ObjectSetInteger(0, o, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, o, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, o, OBJPROP_XSIZE,     w);
   ObjectSetInteger(0, o, OBJPROP_YSIZE,     h);
   ObjectSetInteger(0, o, OBJPROP_BGCOLOR,   bg);
   ObjectSetInteger(0, o, OBJPROP_COLOR,     br);
   ObjectSetInteger(0, o, OBJPROP_ZORDER,    zorder);
}

void Lbl(string n, string t, int x, int y, color c, int fs = FS_NORMAL, string f = FONT_NORM)
{
   string o = PFX + n;
   if(ObjectFind(0, o) < 0)
   {
      ObjectCreate(0, o, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, o, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetInteger(0, o, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, o, OBJPROP_HIDDEN,      true);
      ObjectSetInteger(0, o, OBJPROP_BACK,        false);
   }
   ObjectSetInteger(0, o, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, o, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, o, OBJPROP_FONTSIZE,  fs);
   ObjectSetString(0,  o, OBJPROP_FONT,      f);
   ObjectSetInteger(0, o, OBJPROP_COLOR,     c);
   ObjectSetString(0,  o, OBJPROP_TEXT,      t);
   ObjectSetInteger(0, o, OBJPROP_ZORDER,    2);
}

void LblC(string n, string t, int cx, int y, color c, int fs, string f)
{
   if(ObjectFind(0, n) < 0)
   {
      ObjectCreate(0, n, OBJ_LABEL, 0, 0, 0);
      ObjectSetInteger(0, n, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetInteger(0, n, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, n, OBJPROP_HIDDEN,      true);
      ObjectSetInteger(0, n, OBJPROP_BACK,        false);
      ObjectSetInteger(0, n, OBJPROP_ANCHOR,      ANCHOR_CENTER);
   }
   ObjectSetInteger(0, n, OBJPROP_XDISTANCE, cx);
   ObjectSetInteger(0, n, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, n, OBJPROP_FONTSIZE,  fs);
   ObjectSetString(0,  n, OBJPROP_FONT,      f);
   ObjectSetInteger(0, n, OBJPROP_COLOR,     c);
   ObjectSetString(0,  n, OBJPROP_TEXT,      t);
   ObjectSetInteger(0, n, OBJPROP_ZORDER,    12);
}

void Btn(string n, string t, int x, int y, int w, int h, color bg, color tc, int fs = FS_NORMAL)
{
   string o = PFX + n;
   if(ObjectFind(0, o) < 0)
   {
      ObjectCreate(0, o, OBJ_BUTTON, 0, 0, 0);
      ObjectSetInteger(0, o, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetInteger(0, o, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, o, OBJPROP_HIDDEN,      true);
   }
   ObjectSetInteger(0, o, OBJPROP_XDISTANCE, x);
   ObjectSetInteger(0, o, OBJPROP_YDISTANCE, y);
   ObjectSetInteger(0, o, OBJPROP_XSIZE,     w);
   ObjectSetInteger(0, o, OBJPROP_YSIZE,     h);
   ObjectSetInteger(0, o, OBJPROP_BGCOLOR,   bg);
   ObjectSetInteger(0, o, OBJPROP_COLOR,     tc);
   ObjectSetString(0,  o, OBJPROP_FONT,      FONT_BOLD);
   ObjectSetInteger(0, o, OBJPROP_FONTSIZE,  fs);
   ObjectSetString(0,  o, OBJPROP_TEXT,      t);
   ObjectSetInteger(0, o, OBJPROP_STATE,     false);
   ObjectSetInteger(0, o, OBJPROP_ZORDER,    3);
}

string Money(double v) { return (v >= 0 ? "+" : "") + DoubleToString(v, 2); }

void ShowTargetSuccess(double profit)
{
   int cW = (int)ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int cH = (int)ChartGetInteger(0, CHART_HEIGHT_IN_PIXELS);
   int bW = 300, bH = 120;
   int bx = (cW - bW) / 2;
   int by = (cH - bH) / 2;
   string bg = "GMH_TS_BG";
   if(ObjectFind(0, bg) < 0) ObjectCreate(0, bg, OBJ_RECTANGLE_LABEL, 0, 0, 0);
   ObjectSetInteger(0, bg, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
   ObjectSetInteger(0, bg, OBJPROP_XDISTANCE,  bx);  ObjectSetInteger(0, bg, OBJPROP_YDISTANCE,  by);
   ObjectSetInteger(0, bg, OBJPROP_XSIZE,       bW);  ObjectSetInteger(0, bg, OBJPROP_YSIZE,       bH);
   ObjectSetInteger(0, bg, OBJPROP_BGCOLOR,     C'10,20,10');
   ObjectSetInteger(0, bg, OBJPROP_COLOR,       C'80,220,120');
   ObjectSetInteger(0, bg, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, bg, OBJPROP_STYLE,       STYLE_SOLID);
   ObjectSetInteger(0, bg, OBJPROP_WIDTH,       2);
   ObjectSetInteger(0, bg, OBJPROP_SELECTABLE,  false);
   ObjectSetInteger(0, bg, OBJPROP_HIDDEN,       true);
   ObjectSetInteger(0, bg, OBJPROP_BACK,         false);
   ObjectSetInteger(0, bg, OBJPROP_ZORDER,       10);
   int cx = bx + bW / 2;
   LblC("GMH_TS_TITLE", "BERSYUKUR BOSS",                       cx, by + 20,  C'80,220,120', 18, FONT_BOLD);
   LblC("GMH_TS_SUB",   "Target tercapai :",                    cx, by + 50,  cSub,          FS_NORMAL, FONT_NORM);
   LblC("GMH_TS_AMT",   StringFormat("+%.2f", profit),          cx, by + 75,  C'255,205,60', 22, FONT_BOLD);
   LblC("GMH_TS_RUN",   "SEDIKIT SEDIKIT LAMA LAMA JADI BUKIT", cx, by + 105, C'80,220,120', FS_NORMAL, FONT_NORM);
   ChartRedraw(0);
}

void HideTargetSuccess()
{
   string names[] = {"GMH_TS_BG","GMH_TS_TITLE","GMH_TS_SUB","GMH_TS_AMT","GMH_TS_RUN"};
   for(int i = 0; i < 5; i++)
      if(ObjectFind(0, names[i]) >= 0) ObjectDelete(0, names[i]);
   ChartRedraw(0);
}

double CalcLotRaw(int en)
{
   if(en < 1) en = 1;
   double baseLot = GetEffectiveBaseLot();
   int    epm     = MathMax(ENTRIES_PER_MULTIPLIER, 1);
   if(TYPE_LOT_LOGIC == LOT_TANGGA_LINEAR)
   {
      int cl = epm + 1;
      if(en % cl == 0) { int t = MathMin(en / cl, MathMax(MAX_MULTIPLIER_LEVEL, 1)); return NormalizeLot(baseLot + LINEAR_INCREMENT * t); }
      return NormalizeLot(baseLot);
   }
   if(TYPE_LOT_LOGIC == LOT_TANGGA_MARTINGALE)
   {
      int cl = epm + 1;
      if(en % cl == 0)
      {
         int t = MathMin(en / cl, MathMax(MAX_MULTIPLIER_LEVEL, 1));
         double l = baseLot;
         for(int i = 0; i < t; i++) l *= MULTIPLIER;
         return NormalizeLot(l);
      }
      return NormalizeLot(baseLot);
   }
   int    maxT = MathMax(MAX_MULTIPLIER_LEVEL - 1, 0);
   int    tier = MathMin((en - 1) / epm, maxT);
   double lot  = baseLot;
   if(TYPE_LOT_LOGIC == LOT_LINEAR)
      lot = baseLot + (LINEAR_INCREMENT * tier);
   else
      for(int i = 0; i < tier; i++) lot *= MULTIPLIER;
   return NormalizeLot(lot);
}

double CalcLotForLevel(int en)
{
   double l      = CalcLotRaw(en);
   double maxLot = GetEffectiveMaxLot();
   if(Enable_Max_Lot && maxLot > 0 && l > maxLot) l = maxLot;
   return NormalizeLot(l);
}

bool IsLotCapped(int en)
{
   double maxLot = GetEffectiveMaxLot();
   return (Enable_Max_Lot && maxLot > 0 && CalcLotRaw(en) > maxLot);
}

double NormalizeLot(double l)
{
   double mn = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double mx = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double st = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   return NormalizeDouble(MathMax(MathMin(MathRound(l / st) * st, mx), mn), 2);
}

double GetMagicFloatingLoss()
{
   double fl = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(!PosInfo.SelectByIndex(i)) continue;
      if(PosInfo.Symbol() != _Symbol || PosInfo.Magic() != MAGIC_NUMBER) continue;
      double p = PosInfo.Profit() + PosInfo.Swap() + PosInfo.Commission();
      if(p < 0) fl += MathAbs(p);
   }
   return fl;
}

void UpdateMaxDrawdown()
{
   double bal = AccountInfoDouble(ACCOUNT_BALANCE);
   if(bal <= 0) return;
   double fl = GetMagicFloatingLoss();
   double dd = (fl / bal) * 100.0;
   if(dd > MaxDD_Percent) { MaxDD_Percent = dd; GV_Save("MaxDD_Percent", dd); }
   if(fl > MaxDD_Money)   { MaxDD_Money   = fl; GV_Save("MaxDD_Money",   fl); }
   int wi = TodayWeekIdx();
   if(wi >= 0)
   {
      bool chg = false;
      if(dd > WeekDDPercent[wi]) { WeekDDPercent[wi] = dd; chg = true; }
      if(fl > WeekDDMoney[wi])   { WeekDDMoney[wi]   = fl; chg = true; }
      if(chg) SaveWeekDD(wi);
   }
}

int CountPositions(ENUM_POSITION_TYPE t)
{
   int n = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
      if(PosInfo.SelectByIndex(i) && PosInfo.Symbol() == _Symbol &&
         PosInfo.Magic() == MAGIC_NUMBER && PosInfo.PositionType() == t) n++;
   return n;
}

double GetTotalLot(ENUM_POSITION_TYPE t)
{
   double v = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
      if(PosInfo.SelectByIndex(i) && PosInfo.Symbol() == _Symbol &&
         PosInfo.Magic() == MAGIC_NUMBER && PosInfo.PositionType() == t) v += PosInfo.Volume();
   return v;
}

double GetBasketProfit(ENUM_POSITION_TYPE t)
{
   double p = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
      if(PosInfo.SelectByIndex(i) && PosInfo.Symbol() == _Symbol &&
         PosInfo.Magic() == MAGIC_NUMBER && PosInfo.PositionType() == t)
         p += PosInfo.Profit() + PosInfo.Swap() + PosInfo.Commission();
   return p;
}

double GetTotalProfit()
{
   double p = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
      if(PosInfo.SelectByIndex(i) && PosInfo.Symbol() == _Symbol && PosInfo.Magic() == MAGIC_NUMBER)
         p += PosInfo.Profit() + PosInfo.Swap() + PosInfo.Commission();
   return p;
}

double GetDailyClosedProfit() { return StatBuyClosedProfit + StatSellClosedProfit; }

void CloseAll()
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(PosInfo.SelectByIndex(i) && PosInfo.Symbol() == _Symbol && PosInfo.Magic() == MAGIC_NUMBER)
      {
         ulong ticket = PosInfo.Ticket();
         for(int retry = 0; retry < MAX_RETRIES; retry++)
         {
            if(Trade.PositionClose(ticket)) break;
            else { Print(StringFormat("[CloseAll] Retry %d/%d gagal close #%I64u Err:%d", retry+1, MAX_RETRIES, ticket, GetLastError())); Sleep(RETRY_DELAY_MS); }
         }
      }
   }
   Sleep(100);
}

void CloseSide(ENUM_POSITION_TYPE t)
{
   for(int i = PositionsTotal() - 1; i >= 0; i--)
   {
      if(PosInfo.SelectByIndex(i) && PosInfo.Symbol() == _Symbol &&
         PosInfo.Magic() == MAGIC_NUMBER && PosInfo.PositionType() == t)
      {
         ulong ticket = PosInfo.Ticket();
         for(int retry = 0; retry < MAX_RETRIES; retry++)
         {
            if(Trade.PositionClose(ticket)) break;
            else { Print(StringFormat("[CloseSide] Retry %d/%d gagal close #%I64u Err:%d", retry+1, MAX_RETRIES, ticket, GetLastError())); Sleep(RETRY_DELAY_MS); }
         }
      }
   }
   Sleep(50);
}

bool CloseAllVerified(int cooldownSec = 0)
{
   if(CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL) == 0) return true;
   if(cooldownSec > 0 && g_lastCloseAttempt > 0 && TimeCurrent() - g_lastCloseAttempt < cooldownSec) return false;
   g_lastCloseAttempt = TimeCurrent();
   CloseAll();
   return (CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL) == 0);
}

double GetRSIValue()
{
   ArraySetAsSeries(RSI_Buffer, true);
   if(CopyBuffer(RSI_Handle, 0, 0, 3, RSI_Buffer) < 3) return 0;
   return RSI_Buffer[0];
}

bool CheckRSIBuySignal()
{
   ArraySetAsSeries(RSI_Buffer, true);
   if(CopyBuffer(RSI_Handle, 0, 0, 3, RSI_Buffer) < 3) return false;
   double cur  = RSI_Buffer[0];
   double prev = RSI_Buffer[1];
   if(prev < RSI_OVERSOLD && cur >= RSI_OVERSOLD) return true;
   if(cur < RSI_OVERSOLD  && cur > prev)          return true;
   return false;
}

bool CheckRSISellSignal()
{
   ArraySetAsSeries(RSI_Buffer, true);
   if(CopyBuffer(RSI_Handle, 0, 0, 3, RSI_Buffer) < 3) return false;
   double cur  = RSI_Buffer[0];
   double prev = RSI_Buffer[1];
   if(prev > RSI_OVERBOUGHT && cur <= RSI_OVERBOUGHT) return true;
   if(cur  > RSI_OVERBOUGHT && cur < prev)            return true;
   return false;
}

bool CheckDailyTarget()
{
   if(!Enable_Daily_Target) return false;
   double cp = GetDailyClosedProfit();
   if(cp >= DAILY_PROFIT_TARGET && !DT_Locked)
   {
      DT_Locked = true; DT_LockedDate = TimeCurrent();
      GV_Save("DT_Locked", 1); GV_Save("DT_LockedDate", (double)DT_LockedDate);
   }
   return (cp >= DAILY_PROFIT_TARGET);
}

void ResetAllEntryState()
{
   InitialEntryDone  = false; BuyEntryCount = 0; SellEntryCount = 0;
   EaActiveNotifSent = true;  LastBuyPrice  = 0; LastSellPrice  = 0;
   MarginLocked_Buy  = false; MarginLocked_Sell = false;
   GV_Save("InitialDone",0);       GV_Save("BuyEntryCount",0);     GV_Save("SellEntryCount",0);
   GV_Save("EaActiveNotifSent",1); GV_Save("LastBuyPrice",0);      GV_Save("LastSellPrice",0);
   GV_Save("MarginLockedBuy",0);   GV_Save("MarginLockedSell",0);
   ResetTrailingStates();
}

void TryCoverFloatingAfterTarget()
{
   double floatP   = GetTotalProfit();
   int    totalPos = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
      if(PosInfo.SelectByIndex(i) && PosInfo.Symbol() == _Symbol && PosInfo.Magic() == MAGIC_NUMBER)
         totalPos++;
   if(totalPos > 0)
   {
      SyncDone = false; GV_Save("SyncDone", 0);
      if(DT_PostTargetProfit + floatP >= 0)
      {
         DT_Covering = true; GV_Save("DT_Covering", 1);
         if(CloseAllVerified(5)) ResetAllEntryState();
      }
      return;
   }
   if(!SyncDone) { SyncClosedProfitFromHistory(); SyncDone = true; GV_Save("SyncDone", 1); }
   double fp  = GetDailyClosedProfit();
   double bal = AccountInfoDouble(ACCOUNT_BALANCE);
   if(fp >= DAILY_PROFIT_TARGET)
   {
      if(!DT_Notified)
      { DT_Notified = true; GV_Save("DT_Notified", 1); ShowTargetSuccess(fp); SendEaReport(bal, fp, "TARGET SUCCESS"); }
      else ShowTargetSuccess(fp);
   }
   else
   {
      HideTargetSuccess();
      DT_Locked = false; DT_LockedDate = 0; DT_Notified = false;
      DT_PostTargetProfit = 0; DT_Covering = false; SyncDone = false; EaActiveNotifSent = true;
      GV_Save("DT_Locked",0);         GV_Save("DT_LockedDate",0);     GV_Save("DT_Notified",0);
      GV_Save("DT_PostTP",0);         GV_Save("DT_Covering",0);       GV_Save("SyncDone",0);
      GV_Save("EaActiveNotifSent",1);
   }
}

bool CheckMaxDrawdown()
{
   if(!Enable_Max_Drawdown) return false;
   if(DD_Locked) return false;
   double bal = AccountInfoDouble(ACCOUNT_BALANCE);
   double fl  = GetMagicFloatingLoss();
   double pct = (bal > 0) ? (fl / bal) * 100.0 : 0.0;
   bool triggered = (TYPE_DD_LOGIC == DD_BY_PERCENT) ? (bal > 0 && pct >= MAX_DRAWDOWN) : (fl >= MAX_DRAWDOWN);
   if(!triggered) return false;
   if(!CloseAllVerified(3)) return true;
   ResetAllEntryState();
   string ddInfo = (TYPE_DD_LOGIC == DD_BY_PERCENT)
                  ? StringFormat("%.2f%% (Limit %.2f%%)", pct, MAX_DRAWDOWN)
                  : StringFormat("%.2f (Limit %.2f)", fl, MAX_DRAWDOWN);
   if(DD_ACTION_MODE == CLOSE_STOP_ENTRY)
   {
      DD_Locked = true; DD_LockedDate = TimeCurrent();
      GV_Save("DD_Locked", 1); GV_Save("DD_LockedDate", (double)DD_LockedDate);
      SendTelegram(StringFormat("<b>MAX DRAWDOWN</b>\nAkun: <code>%s</code>\nChartID: <code>%d</code>\nDD: <code>%s</code>\nAksi: <b>CLOSE ALL - STOP ENTRY</b>", ACCOUNT_LABEL, CHART_ID, ddInfo));
      return true;
   }
   else
   {
      DD_Locked = false; GV_Save("DD_Locked", 0);
      SendTelegram(StringFormat("<b>MAX DRAWDOWN</b>\nAkun: <code>%s</code>\nChartID: <code>%d</code>\nDD: <code>%s</code>\nAksi: <b>CLOSE ALL - START ENTRY</b>", ACCOUNT_LABEL, CHART_ID, ddInfo));
      return false;
   }
}

void CheckTimeFilterAction()
{
   if(!Enable_Time_Filter)
   {
      TF_ActionNotified = false;
      if(TF_SafeHold) { TF_SafeHold = false; GV_Save("TF_SafeHold", 0); }
      return;
   }

   if(IsWithinTradingTime())
   {
      if(TF_ActionNotified)
      {
         TF_ActionNotified = false;
         GV_Save("TF_ActionNotified", 0);
      }
      if(TF_SafeHold)
      {
         TF_SafeHold = false;
         GV_Save("TF_SafeHold", 0);
      }
      return;
   }

   if(TF_ACTION_MODE != CLOSE_ALL) return;

   int totalPos = CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL);
   if(totalPos == 0) return;

   if(!CloseAllVerified(5)) return;
   ResetAllEntryState();
   if(!TF_ActionNotified)
   {
      TF_ActionNotified = true;
      GV_Save("TF_ActionNotified", 1);
      SendTelegram(StringFormat(
         "<b>TIME FILTER</b>\nAkun: <code>%s</code>\nChartID: <code>%d</code>\nAksi: <b>CLOSE ALL - SESI BERAKHIR</b>",
         ACCOUNT_LABEL, CHART_ID));
   }
}

double RefLot(double totalLot)
{
   if(!TP_REF_SINGLE_ENTRY) return totalLot;
   return totalLot / (double)MathMax(ORDERS_PER_SIGNAL, 1);
}

double TrailTrigger(double lot, double ratio = 1.0) { return RefLot(lot) * TRAILING_TRIGGER_PIPS * ratio * (TickValue / TickSize) * PipPoint; }
double TrailStep(double lot)                         { return RefLot(lot) * TRAILING_STEP_PIPS    * (TickValue / TickSize) * PipPoint; }

void CheckTrailingStop(double ratio = 1.0)
{
   if(!Enable_Trailing) return;
   int bc = CountPositions(POSITION_TYPE_BUY);
   if(bc > 0)
   {
      double bP = GetBasketProfit(POSITION_TYPE_BUY);
      double bL = GetTotalLot(POSITION_TYPE_BUY);
      if(!Trailing_Active_Buy && bP >= TrailTrigger(bL, ratio))
      { Trailing_Active_Buy = true; HighestProfit_Buy = bP; GV_Save("TrailingActiveBuy",1); GV_Save("HighestProfitBuy",bP); }
      if(Trailing_Active_Buy && bP > HighestProfit_Buy)
      { HighestProfit_Buy = bP; GV_Save("HighestProfitBuy", bP); }
      if(Trailing_Active_Buy && HighestProfit_Buy - bP >= TrailStep(bL))
         HandleSideTP(POSITION_TYPE_BUY);
   }
   else if(Trailing_Active_Buy)
   { Trailing_Active_Buy = false; HighestProfit_Buy = 0; GV_Save("TrailingActiveBuy",0); GV_Save("HighestProfitBuy",0); }

   int sc = CountPositions(POSITION_TYPE_SELL);
   if(sc > 0)
   {
      double sP = GetBasketProfit(POSITION_TYPE_SELL);
      double sL = GetTotalLot(POSITION_TYPE_SELL);
      if(!Trailing_Active_Sell && sP >= TrailTrigger(sL, ratio))
      { Trailing_Active_Sell = true; HighestProfit_Sell = sP; GV_Save("TrailingActiveSell",1); GV_Save("HighestProfitSell",sP); }
      if(Trailing_Active_Sell && sP > HighestProfit_Sell)
      { HighestProfit_Sell = sP; GV_Save("HighestProfitSell", sP); }
      if(Trailing_Active_Sell && HighestProfit_Sell - sP >= TrailStep(sL))
         HandleSideTP(POSITION_TYPE_SELL);
   }
   else if(Trailing_Active_Sell)
   { Trailing_Active_Sell = false; HighestProfit_Sell = 0; GV_Save("TrailingActiveSell",0); GV_Save("HighestProfitSell",0); }
}

bool FilterPass() { return true; }

bool IsLotAtMax(int en)
{
   double maxLot = GetEffectiveMaxLot();
   if(!Enable_Max_Lot || maxLot <= 0) return false;
   return (CalcLotForLevel(en) >= NormalizeLot(maxLot) - 0.0000001);
}

double GridBaseDist()
{
   double fixedDist = GRID_DISTANCE * PipPoint;
   if(!UseATRGrid || atrHandle == INVALID_HANDLE) return fixedDist;

   int      shift = AtrClosedBarOnly ? 1 : 0;
   datetime bt    = iTime(_Symbol, AtrTF, 0);

   if(shift == 1 && bt != 0 && bt == g_atrBarTime && g_atrDist > 0) return g_atrDist;

   double buf[];
   ArraySetAsSeries(buf, true);
   if(CopyBuffer(atrHandle, 0, shift, 1, buf) <= 0 || buf[0] <= 0)
      return (g_atrDist > 0) ? g_atrDist : fixedDist;

   double minPts  = (AtrMinDistance > 0) ? AtrMinDistance : (double)GRID_DISTANCE;
   double minDist = minPts * PipPoint;

   double d = buf[0] * AtrMultiplier;
   if(d < minDist) d = minDist;

   if(AtrMaxDistance > 0)
   {
      double maxDist = MathMax(AtrMaxDistance, minPts) * PipPoint;
      if(d > maxDist) d = maxDist;
   }

   g_atrValue   = buf[0];
   g_atrDist    = d;
   g_atrBarTime = bt;
   return d;
}

int FindFirstCappedLevel(int maxLevel)
{
   if(maxLevel < 1) return 1;
   for(int i = 1; i <= maxLevel; i++)
      if(IsLotAtMax(i)) return i;
   return maxLevel;
}

double ApplyGridGrowthCap(double factor)
{
   if(MAX_GRID_GROWTH_PERCENT > 0)
   {
      double maxFactor = 1.0 + MAX_GRID_GROWTH_PERCENT / 100.0;
      if(factor > maxFactor) factor = maxFactor;
   }
   return factor;
}

double CalcGridDistForEntry(int entryNumber)
{
   double baseDist = GridBaseDist();
   if(entryNumber < 1) entryNumber = 1;
   double mult = MathMax(MAX_LOT_GRID_MULTIPLIER, 1.0);

   if(GridMultiplierMode == SEMUA_ENTRY)
   {
      double factor = ApplyGridGrowthCap(MathPow(mult, entryNumber - 1));
      return baseDist * factor;
   }

   if(!Enable_Max_Lot || GetEffectiveMaxLot() <= 0) return baseDist;
   if(!IsLotAtMax(entryNumber)) return baseDist;

   int firstCapped = FindFirstCappedLevel(entryNumber);
   int cappedCount = entryNumber - firstCapped + 1;
   if(cappedCount < 1) cappedCount = 1;

   double factor2 = ApplyGridGrowthCap(MathPow(mult, cappedCount - 1));
   return baseDist * factor2;
}

double GridDistPrice(ENUM_POSITION_TYPE side = POSITION_TYPE_BUY)
{
   int entryCount = (side == POSITION_TYPE_BUY) ? BuyEntryCount : SellEntryCount;
   return CalcGridDistForEntry(entryCount + 1);
}

bool ExecuteBuyWithRetry(double lot)
{
   for(int retry = 0; retry < MAX_RETRIES; retry++)
   {
      double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      if(Trade.Buy(lot, _Symbol, ask, 0, 0, EA_COMMENT)) { if(retry > 0) Print(StringFormat("[BUY] Sukses retry ke-%d lot=%.2f", retry+1, lot)); return true; }
      uint err = GetLastError();
      Print(StringFormat("[BUY] Retry %d/%d gagal lot=%.2f Err:%d", retry+1, MAX_RETRIES, lot, err));
      if(err == 10019)
      {
         Print("[BUY MARGIN ERROR] NOT ENOUGH MONEY! Lock layering BUY.");
         MarginLocked_Buy = true; GV_Save("MarginLockedBuy", 1);
         SendTelegram(StringFormat("<b>MARGIN ALERT</b>\nAkun: <code>%s</code>\nChartID: <code>%d</code>\nType: <b>BUY</b>\nLot: <code>%.2f</code>\nStatus: <b>NOT ENOUGH MONEY</b>", ACCOUNT_LABEL, CHART_ID, lot));
         return false;
      }
      if(err == 10004 || err == 10006 || err == 10007 || err == 10018 || err == 10021) { Sleep(RETRY_DELAY_MS); continue; }
      Print(StringFormat("[BUY] Fatal error %d", err)); return false;
   }
   return false;
}

bool ExecuteSellWithRetry(double lot)
{
   for(int retry = 0; retry < MAX_RETRIES; retry++)
   {
      double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      if(Trade.Sell(lot, _Symbol, bid, 0, 0, EA_COMMENT)) { if(retry > 0) Print(StringFormat("[SELL] Sukses retry ke-%d lot=%.2f", retry+1, lot)); return true; }
      uint err = GetLastError();
      Print(StringFormat("[SELL] Retry %d/%d gagal lot=%.2f Err:%d", retry+1, MAX_RETRIES, lot, err));
      if(err == 10019)
      {
         Print("[SELL MARGIN ERROR] NOT ENOUGH MONEY! Lock layering SELL.");
         MarginLocked_Sell = true; GV_Save("MarginLockedSell", 1);
         SendTelegram(StringFormat("<b>MARGIN ALERT</b>\nAkun: <code>%s</code>\nChartID: <code>%d</code>\nType: <b>SELL</b>\nLot: <code>%.2f</code>\nStatus: <b>NOT ENOUGH MONEY</b>", ACCOUNT_LABEL, CHART_ID, lot));
         return false;
      }
      if(err == 10004 || err == 10006 || err == 10007 || err == 10018 || err == 10021) { Sleep(RETRY_DELAY_MS); continue; }
      Print(StringFormat("[SELL] Fatal error %d", err)); return false;
   }
   return false;
}

void OpenBuyEntry()
{
   if(MarginLocked_Buy) { Print("[BUY] Layering terkunci karena margin error. Skip entry."); return; }

   double lot      = CalcLotForLevel(BuyEntryCount + 1);
   int    n        = MathMax(ORDERS_PER_SIGNAL, 1);
   int    opened   = 0;
   double lastExec = 0;

   for(int k = 0; k < n; k++)
   {
      if(MarginLocked_Buy) break;
      double ask_before = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      if(!ExecuteBuyWithRetry(lot)) break;

      double ep = Trade.ResultPrice();
      if(ep <= 0) ep = ask_before;
      lastExec = ep;
      opened++;
      Print(StringFormat("[BUY#%d-%d/%d] Lot=%.2f Price=%.5f | BaseLot=%.2f MaxLot=%.2f CmpLvl=%d",
            BuyEntryCount + 1, k + 1, n, lot, ep, g_CompoundBaseLot, g_CompoundMaxLot, g_CompoundLevel));
   }

   if(opened > 0)
   {
      BuyEntryCount++;
      LastBuyPrice = lastExec;
      GV_Save("BuyEntryCount", BuyEntryCount);
      GV_Save("LastBuyPrice",  LastBuyPrice);
      if(!InitialEntryDone) { InitialEntryDone = true; GV_Save("InitialDone", 1); }
   }
}

void OpenSellEntry()
{
   if(MarginLocked_Sell) { Print("[SELL] Layering terkunci karena margin error. Skip entry."); return; }

   double lot      = CalcLotForLevel(SellEntryCount + 1);
   int    n        = MathMax(ORDERS_PER_SIGNAL, 1);
   int    opened   = 0;
   double lastExec = 0;

   for(int k = 0; k < n; k++)
   {
      if(MarginLocked_Sell) break;
      double bid_before = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      if(!ExecuteSellWithRetry(lot)) break;

      double ep = Trade.ResultPrice();
      if(ep <= 0) ep = bid_before;
      lastExec = ep;
      opened++;
      Print(StringFormat("[SELL#%d-%d/%d] Lot=%.2f Price=%.5f | BaseLot=%.2f MaxLot=%.2f CmpLvl=%d",
            SellEntryCount + 1, k + 1, n, lot, ep, g_CompoundBaseLot, g_CompoundMaxLot, g_CompoundLevel));
   }

   if(opened > 0)
   {
      SellEntryCount++;
      LastSellPrice = lastExec;
      GV_Save("SellEntryCount", SellEntryCount);
      GV_Save("LastSellPrice",  LastSellPrice);
      if(!InitialEntryDone) { InitialEntryDone = true; GV_Save("InitialDone", 1); }
   }
}

void ManageCounterTrendGrid()
{
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(CountPositions(POSITION_TYPE_BUY) > 0 && LastBuyPrice > 0)
   {
      double gd     = GridDistPrice(POSITION_TYPE_BUY);
      double needed = LastBuyPrice - gd;
      if(ask <= needed) { Print(StringFormat("[GRID-BUY] Ask=%.5f Needed=%.5f Dist=%.5f >> ENTRY", ask, needed, gd)); OpenBuyEntry(); }
   }
   if(CountPositions(POSITION_TYPE_SELL) > 0 && LastSellPrice > 0)
   {
      double gd     = GridDistPrice(POSITION_TYPE_SELL);
      double needed = LastSellPrice + gd;
      if(bid >= needed) { Print(StringFormat("[GRID-SELL] Bid=%.5f Needed=%.5f Dist=%.5f >> ENTRY", bid, needed, gd)); OpenSellEntry(); }
   }
}

double CalcBasketTPTarget(ENUM_POSITION_TYPE t)
{
   double tl = RefLot(GetTotalLot(t));
   return (tl > 0) ? tl * TP_GLOBAL_PIPS * (TickValue / TickSize) * PipPoint : 0;
}

bool CheckBasketTPPerSide()
{
   if(!Enable_TP_Global_Pips) return false;
   bool hit = false;
   if(CountPositions(POSITION_TYPE_BUY) > 0)
   {
      double bp = GetBasketProfit(POSITION_TYPE_BUY);
      double t  = CalcBasketTPTarget(POSITION_TYPE_BUY);
      if(t > 0 && bp >= t) { if(HandleSideTP(POSITION_TYPE_BUY)) hit = true; }
   }
   if(CountPositions(POSITION_TYPE_SELL) > 0)
   {
      double sp = GetBasketProfit(POSITION_TYPE_SELL);
      double t  = CalcBasketTPTarget(POSITION_TYPE_SELL);
      if(t > 0 && sp >= t) { if(HandleSideTP(POSITION_TYPE_SELL)) hit = true; }
   }
   return hit;
}

void ResetSideState(ENUM_POSITION_TYPE t)
{
   if(t == POSITION_TYPE_BUY)
   {
      BuyEntryCount = 0; LastBuyPrice = 0; Trailing_Active_Buy = false; HighestProfit_Buy = 0; MarginLocked_Buy = false;
      GV_Save("BuyEntryCount",0);    GV_Save("LastBuyPrice",0);       GV_Save("TrailingActiveBuy",0);
      GV_Save("HighestProfitBuy",0); GV_Save("MarginLockedBuy",0);
   }
   else
   {
      SellEntryCount = 0; LastSellPrice = 0; Trailing_Active_Sell = false; HighestProfit_Sell = 0; MarginLocked_Sell = false;
      GV_Save("SellEntryCount",0);    GV_Save("LastSellPrice",0);       GV_Save("TrailingActiveSell",0);
      GV_Save("HighestProfitSell",0); GV_Save("MarginLockedSell",0);
   }
}

bool HandleSideTP(ENUM_POSITION_TYPE t)
{
   static datetime lastFail[2];
   int k = (t == POSITION_TYPE_BUY) ? 0 : 1;
   if(lastFail[k] > 0 && TimeCurrent() - lastFail[k] < 30) return false;

   CloseSide(t);
   Sleep(200);

   if(CountPositions(t) > 0)
   {
      lastFail[k] = TimeCurrent();
      if(t == POSITION_TYPE_BUY)
      { Trailing_Active_Buy = false;  HighestProfit_Buy = 0;  GV_Save("TrailingActiveBuy",0);  GV_Save("HighestProfitBuy",0); }
      else
      { Trailing_Active_Sell = false; HighestProfit_Sell = 0; GV_Save("TrailingActiveSell",0); GV_Save("HighestProfitSell",0); }
      Print("[HandleSideTP] Close gagal. State grid TIDAK direset.");
      return false;
   }

   lastFail[k] = 0;
   ResetSideState(t);

   if(CountPositions(POSITION_TYPE_BUY) == 0 && CountPositions(POSITION_TYPE_SELL) == 0)
   {
      InitialEntryDone = false;
      GV_Save("InitialDone", 0);
      Print("[HandleSideTP] Semua posisi closed. Tunggu sinyal RSI baru.");
   }
   return true;
}

void CheckManualClose(ENUM_DEAL_TYPE dealType)
{
   if(dealType == DEAL_TYPE_SELL)
   {
      if(CountPositions(POSITION_TYPE_BUY) == 0 && BuyEntryCount > 0)
      { Print("[MANUAL CLOSE BUY] Posisi BUY habis. Reset & tunggu RSI."); ResetSideState(POSITION_TYPE_BUY); }
   }
   else if(dealType == DEAL_TYPE_BUY)
   {
      if(CountPositions(POSITION_TYPE_SELL) == 0 && SellEntryCount > 0)
      { Print("[MANUAL CLOSE SELL] Posisi SELL habis. Reset & tunggu RSI."); ResetSideState(POSITION_TYPE_SELL); }
   }

   if(CountPositions(POSITION_TYPE_BUY) == 0 && CountPositions(POSITION_TYPE_SELL) == 0 && InitialEntryDone)
   {
      InitialEntryDone = false;
      GV_Save("InitialDone", 0);
      Print("[MANUAL CLOSE] Tidak ada posisi. EA tunggu sinyal RSI baru.");
   }
}

string SrcName(int src) { return (src == 1) ? "NEWS" : "TIME FILTER"; }

bool GetSafeHold(int src) { return (src == 1) ? NF_SafeHold : TF_SafeHold; }

void SetSafeHold(int src)
{
   if(src == 1) { NF_SafeHold = true; GV_Save("NF_SafeHold", 1); }
   else         { TF_SafeHold = true; GV_Save("TF_SafeHold", 1); }
}

void OnActionAllClosed(int src)
{
   if(src == 1)
   {
      g_nfWaitAllClosed = false;
      g_nfStatusText    = "STOP ENTRY";
   }
}

int ActiveActionSource()
{
   int totalPos = CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL);
   if(totalPos == 0) return 0;
   if(Enable_News_Filter && g_nfStandbyMode && g_nfWaitAllClosed
      && NEWS_ACTION_MODE != CLOSE_ALL) return 1;
   if(Enable_Time_Filter && !IsWithinTradingTime()
      && TF_ACTION_MODE != CLOSE_ALL) return 2;
   return 0;
}

bool HandleAction_WaitCalm(int src, double pct)
{
   double target      = DAILY_PROFIT_TARGET;
   double threshold   = target * (1.0 + pct / 100.0);
   double dailyProfit = GetDailyClosedProfit();
   double floatPL     = GetTotalProfit();
   double totalPL     = dailyProfit + floatPL;
   bool   shouldClose = false;
   string closeReason = "";

   if(pct >= 0)
   {
      if(totalPL >= threshold)
      {
         shouldClose = true;
         closeReason = StringFormat("TARGET LOCK: Total %.2f >= Threshold %.2f (Target %.2f +%.1f%%)",
                       totalPL, threshold, target, pct);
      }
   }
   else
   {
      if(totalPL <= threshold)
      {
         shouldClose = true;
         closeReason = StringFormat("CUT LOSS: Total %.2f <= Threshold %.2f (Target %.2f %.1f%%)",
                       totalPL, threshold, target, pct);
      }
   }

   if(shouldClose && CloseAllVerified(5))
   {
      ResetAllEntryState();
      OnActionAllClosed(src);
      Print("[" + SrcName(src) + " WAIT CALM] " + closeReason);
      SendTelegram(StringFormat(
         "<b>SARIPIN_RSI</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Sumber  : <code>%s</code>\nMode    : <code>%s</code>\nAlasan  : <code>%s</code>\n"
         "P/L Open: <code>%.2f</code>\nTotal   : <code>%.2f</code>",
         ACCOUNT_LABEL, CHART_ID, SrcName(src),
         pct >= 0 ? "WAIT CALM (+)" : "WAIT CUT (-)",
         closeReason, floatPL, totalPL));
      return true;
   }

   if(!GetSafeHold(src))
   {
      SetSafeHold(src);
      Print("[" + SrcName(src) + " WAIT CALM] Posisi dikelola. Threshold total P/L: " + DoubleToString(threshold, 2));
   }
   CheckTrailingStop();
   return CheckBasketTPPerSide();
}

bool HandleAction_HalfExit(int src, double pct)
{
   double ratio = pct / 100.0;
   int    bc    = CountPositions(POSITION_TYPE_BUY);
   int    sc    = CountPositions(POSITION_TYPE_SELL);

   if(!GetSafeHold(src))
   {
      SetSafeHold(src);
      SendTelegram(StringFormat(
         "<b>SARIPIN_RSI</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>HALF EXIT MODE - %s</b>\nPosisi  : <code>B:%d S:%d</code>\n"
         "P/L Open: <code>%.2f</code>\nTP/Trail: <code>%.0f%%</code> dari settingan awal",
         ACCOUNT_LABEL, CHART_ID, SrcName(src), bc, sc, GetTotalProfit(), pct));
   }

   bool   closed = false;
   double perPip = (TickValue / TickSize) * PipPoint;

   if(Enable_TP_Global_Pips)
   {
      double bLot = RefLot(GetTotalLot(POSITION_TYPE_BUY));
      double sLot = RefLot(GetTotalLot(POSITION_TYPE_SELL));
      double bPL  = GetBasketProfit(POSITION_TYPE_BUY);
      double sPL  = GetBasketProfit(POSITION_TYPE_SELL);

      double halfBuyTP  = (bc > 0 && bLot > 0) ? bLot * (TP_GLOBAL_PIPS * ratio) * perPip : 0;
      double halfSellTP = (sc > 0 && sLot > 0) ? sLot * (TP_GLOBAL_PIPS * ratio) * perPip : 0;

      if(halfBuyTP > 0 && bPL >= halfBuyTP)
      {
         if(HandleSideTP(POSITION_TYPE_BUY))
         {
            closed = true;
            SendTelegram(StringFormat(
               "<b>SARIPIN_RSI</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
               "Status  : <b>HALF EXIT (%s) - BUY TP</b>\n"
               "Target  : <code>%.2f (%.0f%% dari %.2f)</code>\nP/L Buy : <code>%.2f</code>",
               ACCOUNT_LABEL, CHART_ID, SrcName(src), halfBuyTP, pct,
               bLot * TP_GLOBAL_PIPS * perPip, bPL));
         }
      }
      if(halfSellTP > 0 && sPL >= halfSellTP)
      {
         if(HandleSideTP(POSITION_TYPE_SELL))
         {
            closed = true;
            SendTelegram(StringFormat(
               "<b>SARIPIN_RSI</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
               "Status  : <b>HALF EXIT (%s) - SELL TP</b>\n"
               "Target  : <code>%.2f (%.0f%% dari %.2f)</code>\nP/L Sell: <code>%.2f</code>",
               ACCOUNT_LABEL, CHART_ID, SrcName(src), halfSellTP, pct,
               sLot * TP_GLOBAL_PIPS * perPip, sPL));
         }
      }
   }

   CheckTrailingStop(ratio);

   if(CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL) == 0)
      OnActionAllClosed(src);

   return closed;
}

bool ManageExits()
{
   int src = ActiveActionSource();
   if(src == 0)
   {
      CheckTrailingStop();
      return CheckBasketTPPerSide();
   }

   ENUM_ACTION mode    = (src == 1) ? NEWS_ACTION_MODE : TF_ACTION_MODE;
   double      waitPct = (src == 1) ? NEWS_WAIT_CALM_PERCENT : TF_WAIT_CALM_PERCENT;
   double      halfPct = (src == 1) ? NEWS_HALF_EXIT_PERCENT : TF_HALF_EXIT_PERCENT;

   if(mode == WAIT_CALM) return HandleAction_WaitCalm(src, waitPct);
   if(mode == HALF_EXIT) return HandleAction_HalfExit(src, halfPct);

   CheckTrailingStop();
   return CheckBasketTPPerSide();
}

void ValidateAndSyncState()
{
   int bc = CountPositions(POSITION_TYPE_BUY);
   int sc = CountPositions(POSITION_TYPE_SELL);
   if(bc == 0 && BuyEntryCount > 0)
   { Print(StringFormat("[VALIDATE] BUY=0 tapi BuyEntryCount=%d. Reset!", BuyEntryCount)); ResetSideState(POSITION_TYPE_BUY); }
   if(sc == 0 && SellEntryCount > 0)
   { Print(StringFormat("[VALIDATE] SELL=0 tapi SellEntryCount=%d. Reset!", SellEntryCount)); ResetSideState(POSITION_TYPE_SELL); }
   if(bc == 0 && sc == 0 && InitialEntryDone)
   { Print("[VALIDATE] Tidak ada posisi tapi status RUNNING. Ubah ke WAIT RSI!"); InitialEntryDone = false; GV_Save("InitialDone", 0); }
}

void RebuildStateFromPositions()
{
   for(int s = 0; s < 2; s++)
   {
      ENUM_POSITION_TYPE t = (s == 0) ? POSITION_TYPE_BUY : POSITION_TYPE_SELL;
      int cnt = CountPositions(t);
      if(cnt == 0) continue;

      int    curCnt  = (t == POSITION_TYPE_BUY) ? BuyEntryCount : SellEntryCount;
      double curLast = (t == POSITION_TYPE_BUY) ? LastBuyPrice  : LastSellPrice;
      if(curCnt > 0 && curLast > 0) continue;

      double   lastPrice = 0;
      datetime lastTime  = 0;
      for(int i = PositionsTotal() - 1; i >= 0; i--)
      {
         if(!PosInfo.SelectByIndex(i)) continue;
         if(PosInfo.Symbol() != _Symbol || PosInfo.Magic() != MAGIC_NUMBER) continue;
         if(PosInfo.PositionType() != t) continue;
         if(PosInfo.Time() >= lastTime) { lastTime = PosInfo.Time(); lastPrice = PosInfo.PriceOpen(); }
      }
      if(lastPrice <= 0) continue;

      int perSignal = MathMax(ORDERS_PER_SIGNAL, 1);
      int levels    = (cnt + perSignal - 1) / perSignal;

      if(t == POSITION_TYPE_BUY)
      { BuyEntryCount = levels; LastBuyPrice = lastPrice; GV_Save("BuyEntryCount", levels); GV_Save("LastBuyPrice", lastPrice); }
      else
      { SellEntryCount = levels; LastSellPrice = lastPrice; GV_Save("SellEntryCount", levels); GV_Save("LastSellPrice", lastPrice); }

      InitialEntryDone = true; GV_Save("InitialDone", 1);
      Print(StringFormat("[REBUILD] %s state dipulihkan: posisi=%d level=%d lastPrice=%.5f",
            (t == POSITION_TYPE_BUY ? "BUY" : "SELL"), cnt, levels, lastPrice));
   }
}

int OnInit()
{
   if(CHART_ID < 1)
   {
      Print("[ERROR] CHART_ID harus >= 1. Current:", CHART_ID);
      return INIT_PARAMETERS_INCORRECT;
   }

   if(ORDERS_PER_SIGNAL < 1)
   {
      Print("Setting tidak valid: ORDERS_PER_SIGNAL minimal 1 (sekarang ", ORDERS_PER_SIGNAL, ").");
      return INIT_PARAMETERS_INCORRECT;
   }

   if(MAX_GRID_GROWTH_PERCENT < 0)
   {
      Print("Setting tidak valid: MAX_GRID_GROWTH_PERCENT tidak boleh negatif (sekarang ", DoubleToString(MAX_GRID_GROWTH_PERCENT, 2), ").");
      return INIT_PARAMETERS_INCORRECT;
   }

   if(UseATRGrid)
   {
      double atrMinEff = (AtrMinDistance > 0) ? AtrMinDistance : (double)GRID_DISTANCE;
      bool atrOk = true;
      if(AtrPeriod < 1)      { Print("Setting ATR Grid tidak valid: AtrPeriod minimal 1 (sekarang ", AtrPeriod, ")."); atrOk = false; }
      if(AtrMultiplier <= 0) { Print("Setting ATR Grid tidak valid: AtrMultiplier harus lebih dari 0 (sekarang ", DoubleToString(AtrMultiplier, 2), ")."); atrOk = false; }
      if(AtrMinDistance < 0) { Print("Setting ATR Grid tidak valid: AtrMinDistance tidak boleh negatif (sekarang ", DoubleToString(AtrMinDistance, 2), ")."); atrOk = false; }
      if(AtrMaxDistance < 0) { Print("Setting ATR Grid tidak valid: AtrMaxDistance tidak boleh negatif (sekarang ", DoubleToString(AtrMaxDistance, 2), ")."); atrOk = false; }
      if(!atrOk) return INIT_PARAMETERS_INCORRECT;
      if(AtrMaxDistance > 0 && AtrMaxDistance < atrMinEff)
         Print("Peringatan ATR Grid: AtrMaxDistance (", DoubleToString(AtrMaxDistance, 0),
               ") lebih kecil dari batas bawah (", DoubleToString(atrMinEff, 0),
               "). Batas atas dinaikkan ke batas bawah, jadi ATR tidak mempengaruhi jarak.");
   }

   if(Quarter_Days_Before_End < 0)
   {
      Print("Setting tidak valid: Quarter_Days_Before_End tidak boleh negatif (sekarang ", Quarter_Days_Before_End, ").");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(Quarter_Days_After_Start < 0)
   {
      Print("Setting tidak valid: Quarter_Days_After_Start tidak boleh negatif (sekarang ", Quarter_Days_After_Start, ").");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(Friday_Minutes_Before < 0)
   {
      Print("Setting tidak valid: Friday_Minutes_Before tidak boleh negatif (sekarang ", Friday_Minutes_Before, ").");
      return INIT_PARAMETERS_INCORRECT;
   }

   RSI_Handle = iRSI(_Symbol, PERIOD_CURRENT, RSI_PERIOD, RSI_PRICE);
   if(RSI_Handle == INVALID_HANDLE) { Print("[ERROR] Gagal buat RSI indicator!"); return INIT_FAILED; }
   ArraySetAsSeries(RSI_Buffer, true);

   g_atrBarTime = 0; g_atrValue = 0.0; g_atrDist = 0.0;
   if(UseATRGrid)
   {
      atrHandle = iATR(_Symbol, AtrTF, AtrPeriod);
      if(atrHandle == INVALID_HANDLE)
      {
         Print("[ERROR] Gagal membuat ATR handle untuk Grid Distance!");
         return INIT_FAILED;
      }
   }

   double sm = GV_LoadMagic("CurrentMagicNumber", 0);
   MAGIC_NUMBER = (sm > 0) ? (ulong)sm : GenerateRandomMagic();
   if(sm <= 0) GV_SaveMagic("CurrentMagicNumber", (double)MAGIC_NUMBER);
   Trade.SetExpertMagicNumber(MAGIC_NUMBER);
   Trade.SetDeviationInPoints(50);
   Trade.SetTypeFilling(ORDER_FILLING_IOC);
   Trade.SetAsyncMode(false);
   Digits_   = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   TickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   TickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   PipPoint  = (Digits_ == 5 || Digits_ == 3) ? 10.0 * TickSize : TickSize;
   MAX_LEVEL_EFFECTIVE  = MathMax(MAX_MULTIPLIER_LEVEL, 1) * MathMax(ENTRIES_PER_MULTIPLIER, 1);
   DD_Locked            = (bool)(int)GV_Load("DD_Locked");
   DD_LockedDate        = (datetime)GV_Load("DD_LockedDate");
   DT_Locked            = (bool)(int)GV_Load("DT_Locked");
   DT_LockedDate        = (datetime)GV_Load("DT_LockedDate");
   DT_Notified          = (bool)(int)GV_Load("DT_Notified");
   DT_PostTargetProfit  = GV_Load("DT_PostTP");
   DT_Covering          = (bool)(int)GV_Load("DT_Covering");
   TF_ActionNotified    = (bool)(int)GV_Load("TF_ActionNotified");
   TF_SafeHold          = (bool)(int)GV_Load("TF_SafeHold");
   NF_SafeHold          = (bool)(int)GV_Load("NF_SafeHold");
   InitialEntryDone     = (bool)(int)GV_Load("InitialDone");
   BuyEntryCount        = (int)GV_Load("BuyEntryCount");
   SellEntryCount       = (int)GV_Load("SellEntryCount");
   LastBuyPrice         = GV_Load("LastBuyPrice");
   LastSellPrice        = GV_Load("LastSellPrice");
   MaxDD_Percent        = GV_Load("MaxDD_Percent", 0);
   MaxDD_Money          = GV_Load("MaxDD_Money", 0);
   TG_LastUpdateID      = (long)GV_LoadBase("TG_LastUpdateID", 0);
   SyncDone             = (bool)(int)GV_Load("SyncDone");
   EaActiveNotifSent    = (bool)(int)GV_Load("EaActiveNotifSent");
   EaOff                = (bool)(int)GV_Load("EaOff");
   Trailing_Active_Buy  = (bool)(int)GV_Load("TrailingActiveBuy");
   Trailing_Active_Sell = (bool)(int)GV_Load("TrailingActiveSell");
   HighestProfit_Buy    = GV_Load("HighestProfitBuy");
   HighestProfit_Sell   = GV_Load("HighestProfitSell");
   MarginLocked_Buy     = (bool)(int)GV_Load("MarginLockedBuy");
   MarginLocked_Sell    = (bool)(int)GV_Load("MarginLockedSell");
   SessionStart         = (datetime)GV_Load("SessionStart", 0);
   LastResetDay         = (int)GV_Load("LastResetDay", -1);
   if(!Enable_Max_Drawdown && DD_Locked)
   {
      DD_Locked = false; DD_LockedDate = 0;
      GV_Save("DD_Locked", 0); GV_Save("DD_LockedDate", 0);
   }
   if(SessionStart == 0) { SessionStart = SessionDayStartBroker(); GV_Save("SessionStart", (double)SessionStart); }
   if(LastResetDay <  0) { LastResetDay = WIBSessionDay();         GV_Save("LastResetDay", LastResetDay); }
   ArrayInitialize(WeekProfit, 0);
   LoadWeekDD();
   CheckWeekRollover();
   if(!Enable_TP_Global_Pips && !Enable_Trailing)
      Print("[WARNING] TP pips & Trailing keduanya OFF!");
   CalcCompounding();
   NewsFilterInit();
   SyncClosedProfitFromHistory();
   Print(StringFormat(
      "SARIPIN_RSI v1.01 | Magic=%I64u | ChartID=%d | %s | %s | TF %s[%s] | EA %s | News %s[%s]\n"
      "Compound %s Lvl=%d | BaseLot=%.2f(cap:%.2f) | MaxLot=%.2f(cap:%.2f) | OrdersPerSignal=%d",
      MAGIC_NUMBER, CHART_ID, _Symbol, ACCOUNT_LABEL,
      Enable_Time_Filter ? "ON" : "OFF",
      EnumToString(TF_ACTION_MODE),
      EaOff ? "OFF" : "ON",
      Enable_News_Filter ? "ON" : "OFF",
      EnumToString(NEWS_ACTION_MODE),
      Enable_Compounding ? "ON" : "OFF",
      g_CompoundLevel,
      g_CompoundBaseLot, Enable_Max_Base_Compounding ? MAX_LOT_BASE_COMPOUNDING : 0.0,
      g_CompoundMaxLot,  Enable_Max_Lot_Compounding  ? MAX_LOT_COMPOUNDING      : 0.0,
      ORDERS_PER_SIGNAL));
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   ObjectsDeleteAll(0, PFX);
   if(RSI_Handle != INVALID_HANDLE) IndicatorRelease(RSI_Handle);
   if(atrHandle  != INVALID_HANDLE) IndicatorRelease(atrHandle);
}

void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest     &request,
                        const MqlTradeResult      &result)
{
   if(trans.type      != TRADE_TRANSACTION_DEAL_ADD) return;
   if(trans.deal_type != DEAL_TYPE_BUY && trans.deal_type != DEAL_TYPE_SELL) return;
   ulong tk = trans.deal;
   if(!HistoryDealSelect(tk)) return;
   if(HistoryDealGetInteger(tk, DEAL_MAGIC)  != (long)MAGIC_NUMBER) return;
   if(HistoryDealGetString(tk,  DEAL_SYMBOL) != _Symbol) return;
   ENUM_DEAL_ENTRY entry = (ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk, DEAL_ENTRY);
   if(entry == DEAL_ENTRY_IN) { if(SHOW_PANEL) DrawPanel(); return; }
   if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_INOUT) return;
   double dp = HistoryDealGetDouble(tk, DEAL_PROFIT)
             + HistoryDealGetDouble(tk, DEAL_SWAP)
             + HistoryDealGetDouble(tk, DEAL_COMMISSION);
   if(trans.deal_type == DEAL_TYPE_SELL) { StatBuyClosedProfit  += dp; GV_Save("StatBuyCP",  StatBuyClosedProfit);  }
   else                                  { StatSellClosedProfit += dp; GV_Save("StatSellCP", StatSellClosedProfit); }
   TotalProfitClosedAllTime += dp;
   GV_Save("TotalCPAll", TotalProfitClosedAllTime);
   int wi = TodayWeekIdx();
   if(wi >= 0) WeekProfit[wi] += dp;
   if(DT_Locked) { DT_PostTargetProfit += dp; GV_Save("DT_PostTP", DT_PostTargetProfit); }
   CheckManualClose(trans.deal_type);
   if(SHOW_PANEL) DrawPanel();
}

void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
{
   if(id != CHARTEVENT_OBJECT_CLICK) return;
   if(sparam == PFX + "BtnCA")
   {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      ExecuteCloseAndWaitRSI();
   }
   else if(sparam == PFX + "BtnRS")
   {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      DoDailyReset(true);
      if(SHOW_PANEL) DrawPanel();
   }
   else if(sparam == PFX + "BtnON")
   {
      ObjectSetInteger(0, sparam, OBJPROP_STATE, false);
      if(EaOff) ExecuteEaOn(); else ExecuteEaOff();
   }
}

void OnTick()
{
   CheckTelegramCommand();
   CheckDailyReset();
   ValidateAndSyncState();
   RebuildStateFromPositions();
   UpdateMaxDrawdown();
   CalcCompounding();
   CheckDailyTarget();

   if(DD_Locked && !Enable_Max_Drawdown)
   {
      DD_Locked = false; DD_LockedDate = 0;
      GV_Save("DD_Locked", 0); GV_Save("DD_LockedDate", 0);
   }

   if(CheckMaxDrawdown()) { if(SHOW_PANEL) DrawPanel(); return; }
   if(DD_Locked)
   {
      if(CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL) > 0)
      {
         if(CloseAllVerified(5)) ResetAllEntryState();
      }
      if(SHOW_PANEL) DrawPanel();
      return;
   }

   CheckTimeFilterAction();
   HandleNewsLogic();

   int  bc       = CountPositions(POSITION_TYPE_BUY);
   int  sc       = CountPositions(POSITION_TYPE_SELL);
   int  totalPos = bc + sc;

   bool newsStopNewEntry = Enable_News_Filter && g_nfStandbyMode && !g_nfWaitAllClosed;
   bool newsKeepGrid     = Enable_News_Filter && g_nfStandbyMode && g_nfWaitAllClosed && totalPos > 0;

   bool canEntry = !EaOff && !newsStopNewEntry;

   bool canGrid = canEntry;
   if(newsKeepGrid) canGrid = true;

   if(DT_Locked)
   {
      int pos = 0;
      for(int i = PositionsTotal() - 1; i >= 0; i--)
         if(PosInfo.SelectByIndex(i) && PosInfo.Symbol() == _Symbol && PosInfo.Magic() == MAGIC_NUMBER) pos++;
      TryCoverFloatingAfterTarget();
      if(pos > 0)
      {
         if(!FilterPass() || TimeCurrent() - LastErrorTime < ErrorCooldown) { if(SHOW_PANEL) DrawPanel(); return; }
         ManageExits();
         if(canGrid && (CountPositions(POSITION_TYPE_BUY) > 0 || CountPositions(POSITION_TYPE_SELL) > 0))
            ManageCounterTrendGrid();
      }
      if(SHOW_PANEL) DrawPanel();
      return;
   }

   if(!FilterPass() || TimeCurrent() - LastErrorTime < ErrorCooldown) { if(SHOW_PANEL) DrawPanel(); return; }

   if(canEntry && bc == 0 && sc == 0 && !InitialEntryDone && IsWithinTradingTime()
      && !IsQuarterPauseActive() && !IsFridayPreCloseBlock())
   {
      if(CheckRSIBuySignal())  { OpenBuyEntry();  if(SHOW_PANEL) DrawPanel(); return; }
      if(CheckRSISellSignal()) { OpenSellEntry(); if(SHOW_PANEL) DrawPanel(); return; }
   }

   if(ManageExits()) { if(SHOW_PANEL) DrawPanel(); return; }
   if(canGrid && (bc > 0 || sc > 0)) ManageCounterTrendGrid();

   if(SHOW_PANEL) DrawPanel();
}

void Del(string n)
{
   string o = PFX + n;
   if(ObjectFind(0, o) >= 0) ObjectDelete(0, o);
}

void DrawPanel()
{
   int    bc     = CountPositions(POSITION_TYPE_BUY);
   int    sc     = CountPositions(POSITION_TYPE_SELL);
   double bL     = GetTotalLot(POSITION_TYPE_BUY);
   double sL     = GetTotalLot(POSITION_TYPE_SELL);
   double bP     = GetBasketProfit(POSITION_TYPE_BUY);
   double sP     = GetBasketProfit(POSITION_TYPE_SELL);
   double bTP    = CalcBasketTPTarget(POSITION_TYPE_BUY);
   double sTP    = CalcBasketTPTarget(POSITION_TYPE_SELL);
   double bal    = AccountInfoDouble(ACCOUNT_BALANCE);
   double dcp    = GetDailyClosedProfit();
   double flNow  = GetMagicFloatingLoss();
   double rsiVal = GetRSIValue();

   bool newsWarn = Enable_News_Filter && NF_IsWarningWindow() && !g_nfStandbyMode;
   bool qtrPause = IsQuarterPauseActive();

   datetime wib = ToWIB(TimeCurrent());
   MqlDateTime w; TimeToStruct(wib, w);
   string wibStr = StringFormat("%02d/%02d/%04d %02d:%02d WIB", w.day, w.mon, w.year, w.hour, w.min);

   string onTxt; color onBg; color onFg;
   if(EaOff)          { onTxt = "EA OFF";  onBg = cBtnRed; onFg = clrWhite; }
   else if(DD_Locked) { onTxt = "LOCK DD"; onBg = cWarn;   onFg = clrBlack; }
   else if(DT_Locked) { onTxt = "TARGET";  onBg = cTarget; onFg = clrBlack; }
   else               { onTxt = "EA ON";   onBg = cBtnGrn; onFg = clrWhite; }

   string stTxt; color stClr;
   if(Enable_News_Filter && g_nfStandbyMode)
   { stTxt = "NEWS:" + g_nfStatusText; stClr = cNews; }
   else if(EaOff)
   { stTxt = (bc + sc > 0) ? "OFF-KELOLA" : "EA OFF"; stClr = cLoss; }
   else if(MarginLocked_Buy && MarginLocked_Sell) { stTxt = "MARGIN LOCK"; stClr = cWarn; }
   else if(MarginLocked_Buy)                      { stTxt = "BUY LOCKED";  stClr = cWarn; }
   else if(MarginLocked_Sell)                     { stTxt = "SELL LOCKED"; stClr = cWarn; }
   else if(DD_Locked)     { stTxt = "LOCKED DD";  stClr = cWarn;   }
   else if(DT_Locked)     { stTxt = "TARGET HIT"; stClr = cProfit; }
   else if(!InitialEntryDone)
   { stTxt = IsFridayPreCloseBlock() ? "WAIT FRI"
           : (qtrPause ? "WAIT QTR" : (IsWithinTradingTime() ? "WAIT RSI" : "WAIT TF")); stClr = cSub; }
   else { stTxt = "RUNNING"; stClr = cProfit; }

   string tfRange = StringFormat("%02d:%02d-%02d:%02d", Start_Hour, Start_Minute, End_Hour, End_Minute);
   string tfTxt; color tfClr;
   if(!Enable_Time_Filter)
   {
      if(qtrPause) { tfTxt = "QTR PAUSE(ENTRY)"; tfClr = cWarn; }
      else         { tfTxt = "OFF";              tfClr = cOff;  }
   }
   else if(!IsWithinTradingTime())
   {
      string actShort = (TF_ACTION_MODE == CLOSE_ALL) ? "STOP"
                      : (TF_ACTION_MODE == WAIT_CALM) ? "WAIT" : "HALF";
      tfTxt = tfRange + " PAUSE(" + actShort + ")";
      tfClr = cWarn;
   }
   else if(qtrPause)
   { tfTxt = "QTR PAUSE(ENTRY)"; tfClr = cWarn; }
   else
   { tfTxt = tfRange + " ACTIVE"; tfClr = cProfit; }

   bool   capped      = IsLotCapped(BuyEntryCount + 1) || IsLotCapped(SellEntryCount + 1);
   string mlTxt       = Enable_Max_Lot ? StringFormat("ON %.2f", g_CompoundMaxLot) : "OFF";
   color  mlClr       = Enable_Max_Lot ? (capped ? cLoss : cWarn) : cOff;
   string lotLogicTxt = (TYPE_LOT_LOGIC == LOT_MARTINGALE)       ? "MARTINGALE"  :
                        (TYPE_LOT_LOGIC == LOT_LINEAR)            ? "LINEAR"      :
                        (TYPE_LOT_LOGIC == LOT_TANGGA_MARTINGALE) ? "TANGGA MART" : "TANGGA LINEAR";

   bool anyMid    = (Enable_Compounding || Enable_News_Filter || Enable_Daily_Target);

   int px = PNL_X, py = PNL_Y, pw = PNL_W, rh = ROW_H, ix = PNL_X + 10;
   int pad = 5, sep = 1, btnH = 18, barH = 7;
   int SP  = sep + pad;

   int dailyBlockH  = Enable_Daily_Target ? (rh + barH + 4 + rh + rh + pad) : 0;
   int compBlockH   = Enable_Compounding  ? (rh + pad) : 0;
   int newsRowH     = Enable_News_Filter  ? (rh + pad) : 0;
   int newsWarnRowH = newsWarn            ? (rh + pad) : 0;
   int weeklyBlockH = (anyMid ? SP : 0) + rh * 7 + SP;

   int totalH = 8 + btnH + pad + SP + rh * 5 + pad + SP + rh + pad + SP
              + compBlockH + newsRowH + newsWarnRowH + dailyBlockH
              + weeklyBlockH + 8;

   Rect("BG", px, py, pw, totalH, cBg, cBorder, 0);
   int cy = py + 8;

   int bCA = 70, bRS = 54, bON = 58, btnGap = 6;
   Btn("BtnCA", "CLOSE ALL", ix,                          cy, bCA, btnH, cBtnRed, clrWhite, FS_NORMAL);
   Btn("BtnRS", "RESET",     ix + bCA + btnGap,           cy, bRS, btnH, cBtnYel, clrBlack, FS_NORMAL);
   Btn("BtnON", onTxt,       ix + bCA + bRS + btnGap * 2, cy, bON, btnH, onBg,    onFg,     FS_NORMAL);
   int afterBtn = ix + bCA + bRS + bON + btnGap * 5 + 4;
   Lbl("Akun",  ACCOUNT_LABEL,       afterBtn,      cy + 2, cText,  FS_NORMAL, FONT_BOLD);
   Lbl("Title", "SARIPIN_RSI v1.01", afterBtn + 50, cy + 2, cTitle, FS_HEAD,   FONT_BOLD);
   cy += btnH + pad;

   Rect("Sep0", ix, cy, pw - 20, sep, cBorder, cBorder, 1); cy += SP;

   int col1 = ix, col2 = ix + 135, col3 = ix + 245;

   Lbl("BalL",  "Balance:",                  col1,      cy, cSub,    FS_NORMAL, FONT_NORM);
   Lbl("BalV",  StringFormat("%.2f", bal),   col1 + 55, cy, cText,   FS_NORMAL, FONT_BOLD);
   Lbl("ChIDL", "Chart ID:",                 col2,      cy, cSub,    FS_NORMAL, FONT_NORM);
   Lbl("ChIDV", StringFormat("%d", CHART_ID),col2 + 55, cy, cTarget, FS_NORMAL, FONT_BOLD);
   Lbl("TFL",   "TF:",                       col3,      cy, cSub,    FS_NORMAL, FONT_NORM);
   Lbl("TFV",   tfTxt,                       col3 + 23, cy, tfClr,   FS_NORMAL, FONT_BOLD);
   cy += rh;

   double flPct = (bal > 0) ? (flNow / bal) * 100.0 : 0.0;
   string ddValueTxt;
   if(!Enable_Max_Drawdown)
      ddValueTxt = (TYPE_DD_LOGIC == DD_BY_PERCENT)
                  ? StringFormat("%.2f%%/off", flPct)
                  : StringFormat("%.2f/off", flNow);
   else
      ddValueTxt = (TYPE_DD_LOGIC == DD_BY_PERCENT)
                  ? StringFormat("%.2f%%/%.2f%%", flPct, MAX_DRAWDOWN)
                  : StringFormat("%.2f/%.2f", flNow, MAX_DRAWDOWN);
   Lbl("DDL",    "DD:",                     col1,      cy, cDD,   FS_NORMAL, FONT_BOLD);
   Lbl("DDV",    ddValueTxt,                col1 + 25, cy, cDD,   FS_NORMAL, FONT_BOLD);
   Lbl("MLL",    "Max Lot:",                col2,      cy, cSub,  FS_NORMAL, FONT_NORM);
   Lbl("MLV",    mlTxt,                     col2 + 50, cy, mlClr, FS_NORMAL, FONT_BOLD);
   Lbl("PCAllL", "All-Time:",               col3,      cy, cSub,  FS_NORMAL, FONT_NORM);
   Lbl("PCAllV", StringFormat("%.2f", TotalProfitClosedAllTime), col3 + 55, cy,
       (TotalProfitClosedAllTime >= 0 ? cProfit : cLoss), FS_NORMAL, FONT_BOLD);
   cy += rh;

   Lbl("DDMxL", "DD Max:",                                              col1,      cy, cDD,   FS_NORMAL, FONT_BOLD);
   Lbl("DDMxV", StringFormat("%.2f%%/%.0f", MaxDD_Percent, MaxDD_Money), col1 + 55, cy, cDD,   FS_NORMAL, FONT_BOLD);
   Lbl("LLV",   lotLogicTxt,                                            col2,      cy, cText, FS_NORMAL, FONT_NORM);
   Lbl("PHL",   "Profit Today:",                                        col3,      cy, cSub,  FS_NORMAL, FONT_NORM);
   Lbl("PHV",   Money(dcp),                                             col3 + 80, cy, (dcp >= 0 ? cProfit : cLoss), FS_NORMAL, FONT_BOLD);
   cy += rh;

   color rsiClr = cText;
   if(rsiVal <= RSI_OVERSOLD)        rsiClr = cBuy;
   else if(rsiVal >= RSI_OVERBOUGHT) rsiClr = cSell;
   Lbl("RSIL",  "RSI:",                                                  col1,      cy, cSub,   FS_NORMAL, FONT_NORM);
   Lbl("RSIV",  StringFormat("%.1f", rsiVal),                            col1 + 35, cy, rsiClr, FS_NORMAL, FONT_BOLD);
   Lbl("RSIOL", "OS/OB:",                                                col2,      cy, cSub,   FS_NORMAL, FONT_NORM);
   Lbl("RSIOV", StringFormat("%.0f/%.0f", RSI_OVERSOLD, RSI_OVERBOUGHT), col2 + 50, cy, cText,  FS_NORMAL, FONT_NORM);
   Lbl("STL",   "Status:",                                               col3,      cy, cSub,   FS_NORMAL, FONT_NORM);
   Lbl("STV",   stTxt,                                                   col3 + 50, cy, stClr,  FS_NORMAL, FONT_BOLD);
   cy += rh;

   string atrTxt; color atrClr;
   double gridNow = GridBaseDist();
   if(!UseATRGrid)
   {
      atrTxt = StringFormat("FIXED %d", GRID_DISTANCE);
      atrClr = cOff;
   }
   else if(g_atrValue <= 0)
   {
      atrTxt = StringFormat("FIXED %d (tunggu ATR)", GRID_DISTANCE);
      atrClr = cSub;
   }
   else
   {
      atrTxt = StringFormat("JARAK %.0f  ATR %.0f x%.2f", gridNow / PipPoint, g_atrValue / PipPoint, AtrMultiplier);
      atrClr = (gridNow / PipPoint > GRID_DISTANCE + 0.5) ? cWarn : cSub;
   }
   Lbl("ATL", "Grid:",  col1,      cy, cSub, FS_NORMAL, FONT_NORM);
   Lbl("ATV", atrTxt,   col1 + 40, cy, atrClr, FS_NORMAL, FONT_BOLD);
   cy += rh + pad;

   Rect("Sep1", ix, cy, pw - 20, sep, cBorder, cBorder, 1); cy += SP;

   bool   hasBuy  = (bc > 0);
   bool   hasSell = (sc > 0);
   string sideTxt; color sideClr; double sideP, sideL, sideTP; bool trAct; double trHigh;
   if(hasBuy)
   { sideTxt = "BUY:";  sideClr = cBuy;  sideP = bP; sideL = bL; sideTP = bTP;
     trAct = Trailing_Active_Buy;  trHigh = HighestProfit_Buy; }
   else if(hasSell)
   { sideTxt = "SELL:"; sideClr = cSell; sideP = sP; sideL = sL; sideTP = sTP;
     trAct = Trailing_Active_Sell; trHigh = HighestProfit_Sell; }
   else
   { sideTxt = "-"; sideClr = cOff; sideP = 0; sideL = 0; sideTP = 0;
     trAct = false; trHigh = 0; }
   bool hasPos = hasBuy || hasSell;

   int x = ix;
   Lbl("PL_L",  "P/L Open:",                 x, cy, cSub,    FS_NORMAL, FONT_NORM); x += 65;
   Lbl("PL_S",  sideTxt,                     x, cy, sideClr, FS_NORMAL, FONT_BOLD); x += 35;
   Lbl("PL_V",  Money(sideP),                x, cy, (hasPos ? (sideP >= 0 ? cProfit : cLoss) : cOff), FS_NORMAL, FONT_BOLD); x += 60;
   Lbl("PL_LL", "LOT:",                      x, cy, cSub,    FS_NORMAL, FONT_NORM); x += 30;
   Lbl("PL_LV", StringFormat("%.2f", sideL), x, cy, (hasPos ? cText : cOff), FS_NORMAL, FONT_BOLD); x += 45;

   if(Enable_Trailing)
   {
      string trTxt; color trClr;
      if(trAct) { trTxt = StringFormat("%.2f", trHigh); trClr = cProfit; }
      else      { trTxt = StringFormat("%.2f", TrailTrigger(sideL > 0 ? sideL : g_CompoundBaseLot * MathMax(ORDERS_PER_SIGNAL, 1))); trClr = cSub; }
      Lbl("PL_TL", "TRAIL:", x, cy, cSub,  FS_NORMAL, FONT_NORM); x += 43;
      Lbl("PL_TV", trTxt,    x, cy, trClr, FS_NORMAL, FONT_BOLD); x += 55;
   }
   else { Del("PL_TL"); Del("PL_TV"); }

   if(Enable_TP_Global_Pips)
   {
      Lbl("PL_PL", "TP:",                                              x, cy, cSub,    FS_NORMAL, FONT_NORM); x += 23;
      Lbl("PL_PV", (sideTP > 0 ? StringFormat("%.2f", sideTP) : "-"), x, cy, cTarget, FS_NORMAL, FONT_BOLD);
   }
   else { Del("PL_PL"); Del("PL_PV"); }
   cy += rh + pad;

   Rect("Sep2", ix, cy, pw - 20, sep, cBorder, cBorder, 1); cy += SP;

   if(Enable_Compounding)
   {
      string compTxt;
      if(Compound_Basis == COMPOUND_BY_BALANCE)
      {
         double nextLevel = Compound_StartBalance + (g_CompoundLevel + 1) * Compound_StepBalance;
         double toNext    = nextLevel - bal;
         compTxt = StringFormat(
            "COMP BAL | Lvl:%d | Base:%.2f(cap:%.2f) | Max:%.2f(cap:%.2f) | Next:+%.2f",
            g_CompoundLevel,
            g_CompoundBaseLot, Enable_Max_Base_Compounding ? MAX_LOT_BASE_COMPOUNDING : 0.0,
            g_CompoundMaxLot,  Enable_Max_Lot_Compounding  ? MAX_LOT_COMPOUNDING      : 0.0,
            MathMax(toNext, 0));
      }
      else
      {
         double currentBase = Compound_StartBalance;
         for(int i = 0; i < g_CompoundLevel; i++)
            currentBase *= (1.0 + Compound_PercentStep / 100.0);
         double nextBase = currentBase * (1.0 + Compound_PercentStep / 100.0);
         double toNext   = nextBase - bal;
         compTxt = StringFormat(
            "COMP %% | Lvl:%d | Base:%.2f(cap:%.2f) | Max:%.2f(cap:%.2f) | Next:+%.2f(x%.0f%%)",
            g_CompoundLevel,
            g_CompoundBaseLot, Enable_Max_Base_Compounding ? MAX_LOT_BASE_COMPOUNDING : 0.0,
            g_CompoundMaxLot,  Enable_Max_Lot_Compounding  ? MAX_LOT_COMPOUNDING      : 0.0,
            MathMax(toNext, 0), Compound_PercentStep);
      }
      color compClr = (g_CompoundLevel > 0) ? cProfit : cSub;
      Rect("CmpBg",  ix, cy, pw - 20, rh + 2, C'15,30,15', cBorder, 1);
      Lbl("CmpTxt",  compTxt, ix + 4, cy + 2, compClr, FS_NORMAL, FONT_BOLD);
      cy += rh + pad;
   }
   else { Del("CmpBg"); Del("CmpTxt"); }

   if(Enable_News_Filter)
   {
      string newsTxt; color newsClr; color newsBg; color newsBr;
      if(g_nfStandbyMode && g_nfWaitAllClosed)
      {
         int tp = CountPositions(POSITION_TYPE_BUY) + CountPositions(POSITION_TYPE_SELL);
         newsTxt = StringFormat("NEWS [%s]: Lanjut grid %d posisi sampai TP/Trail/threshold close",
                                ActionName(NEWS_ACTION_MODE), tp);
         newsClr = cNews; newsBg = C'50,20,0'; newsBr = cNews;
      }
      else if(g_nfStandbyMode && !g_nfWaitAllClosed)
      {
         newsTxt = "NEWS: Semua posisi closed - Stop entry baru sampai news berlalu";
         newsClr = cLoss; newsBg = C'50,10,10'; newsBr = cLoss;
      }
      else if(newsWarn)
      {
         datetime nx      = NF_GetNextNewsTime();
         long     secLeft = (long)nx - (long)TimeCurrent();
         int      minLeft = (int)(secLeft / 60);
         int      secRem  = (int)(secLeft % 60);
         newsTxt = StringFormat("NEWS WARN: %02d:%02d lagi! %s - Entry tetap jalan",
                                minLeft, secRem, TimeToString(nx, TIME_MINUTES));
         newsClr = cWarn; newsBg = C'40,30,0'; newsBr = cWarn;
      }
      else
      {
         newsTxt = StringFormat("NEWS: ON | H=%s M=%s L=%s | %d ev | %s",
                                InpFilterHigh   ? "Y" : "N",
                                InpFilterMedium ? "Y" : "N",
                                InpFilterLow    ? "Y" : "N",
                                g_nfEventCount,
                                InpUseCsvFallback || (bool)MQLInfoInteger(MQL_TESTER) ? "CSV" : "API");
         newsClr = cProfit; newsBg = C'10,30,10'; newsBr = cBorder;
      }
      Rect("NWBg",  ix, cy, pw - 20, rh + 2, newsBg, newsBr, 1);
      Lbl("NWTxt",  newsTxt, ix + 4, cy + 2, newsClr, FS_NORMAL, FONT_BOLD);
      cy += rh + pad;
      if(newsWarn && !g_nfStandbyMode)
      {
         datetime nx      = NF_GetNextNewsTime();
         long     secLeft = (long)nx - (long)TimeCurrent();
         int      minLeft = (int)(secLeft / 60);
         int      secRem  = (int)(secLeft % 60);
         string   cdTxt   = StringFormat("Countdown: %02d:%02d | Pre:%dmnt | Post:%dmnt | Action:%s",
                                         minLeft, secRem, InpPreEventMins, InpPostEventMins,
                                         ActionName(NEWS_ACTION_MODE));
         Rect("NWWarnBg",  ix, cy, pw - 20, rh + 2, C'35,25,0', cWarn, 1);
         Lbl("NWWarnTxt",  cdTxt, ix + 4, cy + 2, C'255,220,80', FS_NORMAL, FONT_NORM);
         cy += rh + pad;
      }
      else { Del("NWWarnBg"); Del("NWWarnTxt"); }
   }
   else { Del("NWBg"); Del("NWTxt"); Del("NWWarnBg"); Del("NWWarnTxt"); }

   if(Enable_Daily_Target)
   {
      Lbl("DD_Date", "Daily  " + wibStr, ix, cy, cSub, FS_NORMAL, FONT_BOLD); cy += rh;
      double dPct2 = (DAILY_PROFIT_TARGET > 0) ? MathMin(MathMax(dcp / DAILY_PROFIT_TARGET, 0), 1.0) : 0;
      int    fillW = (int)MathRound((pw - 20) * dPct2);
      color  bFill = (dcp >= DAILY_PROFIT_TARGET) ? cProfit : (dcp < 0 ? cLoss : cTarget);
      Rect("DBg",   ix, cy, pw - 20,                 barH, C'40,43,55', cBorder, 1);
      Rect("DFill", ix, cy, (fillW > 0 ? fillW : 1), barH, bFill, bFill, 2);
      cy += barH + 4;
      double dpct = (DAILY_PROFIT_TARGET > 0) ? (dcp / DAILY_PROFIT_TARGET * 100.0) : 0;
      color  dClr = (dcp >= DAILY_PROFIT_TARGET) ? cProfit : (dcp < 0 ? cLoss : cTarget);
      Lbl("DPL", "Profit CLOSED:",                             ix,       cy, cSub, FS_NORMAL, FONT_NORM);
      Lbl("DPV", StringFormat("%s  %.1f%%", Money(dcp), dpct), ix + 110, cy, dClr, FS_NORMAL, FONT_BOLD);
      cy += rh;
      Lbl("DTL", "Target Harian:",                       ix,       cy, cSub,    FS_NORMAL, FONT_NORM);
      Lbl("DTV", DoubleToString(DAILY_PROFIT_TARGET, 2), ix + 110, cy, cTarget, FS_NORMAL, FONT_NORM);
      cy += rh + pad;
   }
   else { Del("DD_Date"); Del("DBg"); Del("DFill"); Del("DPL"); Del("DPV"); Del("DTL"); Del("DTV"); }

   if(anyMid)
   {
      Rect("SepW", ix, cy, pw - 20, sep, cBorder, cBorder, 1); cy += SP;
   }
   else Del("SepW");

   Lbl("WeekTitle", "PERFORMA MINGGUAN (SENIN-JUMAT)", ix, cy, cTitle, FS_NORMAL, FONT_BOLD); cy += rh;
   string dayNames[5] = {"Senin ", "Selasa", "Rabu  ", "Kamis ", "Jumat "};
   double totalWeekProfit = 0, worstDDPercent = 0, worstDDMoney = 0;
   double rateIDR = 17700.0;
   int    xDay = ix, xDD = ix + 50, xProfit = ix + 170;
   for(int d = 0; d < 5; d++)
   {
      totalWeekProfit += WeekProfit[d];
      if(WeekDDPercent[d] > worstDDPercent) { worstDDPercent = WeekDDPercent[d]; worstDDMoney = WeekDDMoney[d]; }
      string strIDR  = FormatIDR((WeekProfit[d] / 100.0) * rateIDR);
      bool   hasData = (WeekDDPercent[d] > 0 || WeekDDMoney[d] > 0 || WeekProfit[d] != 0);
      color  clrDD   = clrWhite;
      if(hasData)
      {
         if(WeekDDPercent[d] < 10.0)        clrDD = clrDodgerBlue;
         else if(WeekDDPercent[d] <= 15.0)  clrDD = clrYellow;
         else                               clrDD = clrRed;
      }
      color clrPrf = hasData ? clrDodgerBlue : clrWhite;
      Lbl("WDay_" + IntegerToString(d), dayNames[d], xDay, cy, clrWhite);
      Lbl("WDD_"  + IntegerToString(d), StringFormat("DD: %.2f%%/%.0f", WeekDDPercent[d], WeekDDMoney[d]), xDD, cy, clrDD);
      Lbl("WPrf_" + IntegerToString(d), StringFormat("Profit: %+.0f ->%s", WeekProfit[d], strIDR), xProfit, cy, clrPrf);
      cy += rh;
   }
   Rect("SepW2", ix, cy, pw - 20, sep, cBorder, cBorder, 1); cy += SP;
   double totalUSD     = totalWeekProfit / 100.0;
   string totalStrIDR  = FormatIDR(totalUSD * rateIDR);
   bool   hasWeekData  = (worstDDPercent > 0 || worstDDMoney > 0 || totalWeekProfit != 0);
   color  totalClrDD   = clrWhite;
   if(hasWeekData)
   {
      if(worstDDPercent < 10.0)        totalClrDD = clrDodgerBlue;
      else if(worstDDPercent <= 15.0)  totalClrDD = clrYellow;
      else                             totalClrDD = clrRed;
   }
   color totalClrPrf = hasWeekData ? clrDodgerBlue : clrWhite;
   Lbl("WTotalLbl", "TOTAL ", xDay, cy, clrWhite, FS_NORMAL, FONT_BOLD);
   Lbl("WTotalDD",  StringFormat("DD: %.2f%%/%.0f", worstDDPercent, worstDDMoney), xDD, cy, totalClrDD, FS_NORMAL, FONT_BOLD);
   Lbl("WTotalPrf", StringFormat("Profit: %+.0f ->$%.0f ->%s", totalWeekProfit, totalUSD, totalStrIDR), xProfit, cy, totalClrPrf, FS_NORMAL, FONT_BOLD);
   cy += rh;

   ChartRedraw(0);
}