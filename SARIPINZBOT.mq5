
#property copyright "SARIPINBOT"
#property link      ""
#property version   "1.10"
#property strict

#include <Trade\Trade.mqh>
#include <Trade\OrderInfo.mqh>
#include <Trade\PositionInfo.mqh>

enum ENUM_LOT_TYPE { LOT_MARTINGALE, LOT_LINEAR, LOT_TANGGA_MARTINGALE, LOT_TANGGA_LINEAR };
enum ENUM_DD_TYPE   { DD_BY_PERCENT, DD_BY_MONEY };
enum ENUM_DD_ACTION { CLOSE_STOP_ENTRY, CLOSE_START_ENTRY };
enum ENUM_ACTION    { CLOSE_ALL, WAIT_CALM, HALF_EXIT };
enum ENUM_GRID_MULTIPLIER_MODE { SEMUA_ENTRY, MAX_LOT_SAJA };

input group "=== ACCOUNT LABEL ==="
input int    CHART_ID = 1;

input group "=== CORE SETTINGS ==="
input double         BASE_LOT               = 0.01;
input ENUM_LOT_TYPE  TYPE_LOT_LOGIC         = LOT_TANGGA_LINEAR;
input double         MULTIPLIER             = 1.5;
input double         LINEAR_INCREMENT       = 0.01;
input int            MAX_MULTIPLIER_LEVEL   = 100;
input int            ENTRIES_PER_MULTIPLIER = 5;
input int            GRID_DISTANCE          = 70;
input bool           Enable_Max_Lot         = false;
input double         MAX_LOT                = 1.00;
input bool           Enable_Grid_Multiplier  = true;
input double         GRID_MULTIPLIER_PERCENT = 25.0;
input ENUM_GRID_MULTIPLIER_MODE GridMultiplierMode = SEMUA_ENTRY;
input double         MAX_GRID_GROWTH_PERCENT = 100.0;
input bool           Keep_Grid_On_Daily_Reset = true;

const bool            UseATRGrid        = true;
const ENUM_TIMEFRAMES AtrTF             = PERIOD_M30;
const int             AtrPeriod         = 14;
const double          AtrMultiplier     = 0.10;
const double          AtrMinDistance    = 0;
const double          AtrMaxDistance    = 0;
const bool            AtrClosedBarOnly  = false;

input group "=== TAKE PROFIT ==="
input bool   Enable_TP_Global_Pips = true;
input double TP_GLOBAL_PIPS        = 100.0;
input bool   Enable_TP_All_Profit  = true;
input double TP_ALL_PROFIT         = 80.0;

input group "=== TRAILING STOP ==="
input bool   Enable_Trailing        = false;
input bool   Enable_Trailing_Global = false;
input double TRAILING_TRIGGER_PIPS  = 100.0;
input double TRAILING_STEP_PIPS     = 10.0;
input double TRAILING_ACCUM_PIPS    = 50.0;

input group "=== DAILY TARGET MAX DRAWDOWN ==="
input bool   Enable_Daily_Target  = false;
input double DAILY_PROFIT_TARGET  = 300.0;
input bool   Enable_Max_Drawdown  = true;
input ENUM_DD_TYPE   TYPE_DD_LOGIC   = DD_BY_MONEY;
input double         MAX_DRAWDOWN    = 50.0;
input ENUM_DD_ACTION DD_ACTION_MODE  = CLOSE_STOP_ENTRY;

input group "=== TIME FILTER (WIB) ==="
input bool            Enable_Time_Filter      = true;
input int             Broker_GMT_Offset       = 0;
input int             Start_Hour              = 5;
input int             Start_Minute            = 0;
input int             End_Hour                = 18;
input int             End_Minute              = 0;
input int             ResetHour               = 5;
input ENUM_ACTION     TF_ACTION_MODE          = CLOSE_ALL;
input double          TF_WAIT_CALM_PERCENT    = 5.0;
input double          TF_HALF_EXIT_PERCENT    = 50.0;

input group "=== QUARTER-END FILTER ==="
input bool            Enable_Quarter_Filter    = true;
input int             Quarter_Days_Before_End  = 2;
input int             Quarter_Days_After_Start = 2;

input group "=== NEWS FILTER ==="
input bool            Enable_News_Filter      = true;
input int             InpPreEventMins         = 30;
input int             InpPostEventMins        = 30;
input bool            InpFilterHigh           = true;
input bool            InpFilterMedium         = false;
input bool            InpFilterLow            = false;
input string          InpManualCurrencies     = "";
input bool            InpUseCsvFallback       = false;
input string          InpCsvFileName          = "news.csv";
input ENUM_ACTION     NEWS_ACTION_MODE        = CLOSE_ALL;
input double          NEWS_WAIT_CALM_PERCENT  = 5.0;
input double          NEWS_HALF_EXIT_PERCENT  = 50.0;

input group "=== NEWS DAY SKIP (STOP EA SESUAI RESET) ==="
input bool            Enable_News_Skip_Day    = true;
input bool            NewsSkip_Consecutive    = false;
input bool            NewsSkip_Notify         = true;

input group "=== BB FILTER (STOP NAMBAH LAYER SAAT TREND) ==="
input bool            Enable_BB_Filter       = true;
input ENUM_TIMEFRAMES BB_TF                  = PERIOD_CURRENT;
input int             BB_PERIOD              = 20;
input double          BB_DEVIATION           = 2.0;
input ENUM_APPLIED_PRICE Signal_Price        = PRICE_WEIGHTED;
input double          BB_Upper_Percent       = 65.0;
input double          BB_Lower_Percent       = 35.0;
input bool            BB_Delete_Pending      = true;
input int             BB_Shift               = 0;
input bool            BB_Add_With_Trend      = true;
input bool            BB_Fill_Gap            = true;
input bool            BB_Skip_Gap_Lot        = true;
input bool            BB_Stop_TP_Trailing    = false;
input bool            BB_Pullback_Exit       = true;
input int             BB_Pullback_Layers     = 2;
input double          BB_Pullback_Min_Profit = 0.0;

input group "=== TELEGRAM SETTINGS ==="
input string ACCOUNT_LABEL = "Akun1";
input bool   Enable_Telegram  = true;
input string TG_BotToken      = "";
input string TG_ChatID        = "";
input int    TG_CheckInterval = 20;

input group "=== UI ==="
input bool   SHOW_PANEL = true;
input string EA_COMMENT = "SARIPINBOT";

CTrade        Trade;
CPositionInfo PosInfo;
COrderInfo    OrdInfo;

double   PipPoint, TickSize, TickValue;
int      Digits_;
datetime LastErrorTime = 0;
int      ErrorCooldown = 5;

bool     DD_Locked   = false; datetime DD_LockedDate = 0;
bool     DT_Locked   = false; datetime DT_LockedDate = 0;
bool     DT_Notified = false;
double   DT_PostTargetProfit = 0.0;
double   ProfitAtTargetHit   = 0.0;
bool     DT_Covering = false;

double   StatBuyClosedProfit  = 0;
double   StatSellClosedProfit = 0;
double   TotalProfitClosedAllTime = 0.0;

int      MAX_LEVEL_EFFECTIVE = 0;
bool     InitialEntryDone    = false;
int      BuyEntryCount  = 0;
int      SellEntryCount = 0;
double   MaxDD_Percent  = 0.0;
double   MaxDD_Money    = 0.0;
ulong    MAGIC_NUMBER   = 1;

int      atrHandle    = INVALID_HANDLE;
datetime g_atrBarTime = 0;
double   g_atrValue   = 0.0;
double   g_atrDist    = 0.0;

double   WeekProfit[5];
double   WeekDDPercent[5];
double   WeekDDMoney[5];
datetime WeekMondayDate = 0;

long     TG_LastUpdateID  = 0;
datetime TG_LastCheckTime = 0;
bool     SyncDone         = false;
bool     EaActiveNotifSent = false;
bool     EaOff             = false;

int      LastResetDay = -1;
bool     TF_SafeHold  = false;

double HighestProfit_Buy  = 0.0;
double HighestProfit_Sell = 0.0;
bool   Trailing_Active_Buy  = false;
bool   Trailing_Active_Sell = false;

bool   Trailing_Active_Global = false;
double HighestProfit_Global   = 0.0;

double PricePeak_Buy    = 0.0;
double PricePeak_Sell   = 0.0;
double PricePeak_Global = 0.0;
bool   Global_NetLong   = true;

bool     LockedUntilNextDay = false;
datetime LastPanelUpdate = 0;

#define NF_MAX_EVENTS 3000
datetime g_nfEventTimes[NF_MAX_EVENTS];
int      g_nfEventCount  = 0;
datetime g_nfLastRefresh = 0;
bool     g_nfHighToday   = false;
bool     g_nfCsvLoaded   = false;
bool     g_nfStandbyMode   = false;
bool     g_nfLocked        = false;
bool     g_nfHalfNotified  = false;
string   g_nfStatusText    = "CLEAR";

datetime g_skipDayStart = 0;
datetime g_skipEvalFor  = 0;
bool     g_skipSetOff   = false;
datetime g_skipNextTry  = 0;
int      g_skipTries    = 0;

int      g_bbHandle  = INVALID_HANDLE;
double   g_bbPercent = 50.0;
int      g_bbState   = 0;
bool     g_bbBlocked = false;

bool     g_pbArmed = false;
int      g_pbDir   = 0;
double   g_pbPeak  = 0.0;

bool     g_gapActBuy  = false;
bool     g_gapActSell = false;
double   g_gapMaxBuy  = 0.0;
double   g_gapMinBuy  = 0.0;
double   g_gapMaxSell = 0.0;
double   g_gapMinSell = 0.0;
int      g_gapResBuy  = 0;
int      g_gapResSell = 0;
int      g_gapLeftBuy  = 0;
int      g_gapLeftSell = 0;
datetime g_lastPendFail = 0;

#define PFX   "GMH_"
#define PNL_X 12
#define PNL_Y 20
#define PNL_W 410
#define ROW_H 15

color cBg     = C'24,26,32';
color cBorder = C'70,74,90';
color cTitle  = C'255,205,60';
color cBuy    = C'70,170,255';
color cSell   = C'255,90,90';
color cText   = C'225,225,230';
color cSub    = C'150,155,165';
color cProfit = C'70,170,255';
color cLoss   = C'255,110,110';
color cWarn   = C'255,170,60';
color cTarget = C'180,130,255';
color cOff    = C'120,120,130';
color cDD     = C'255,50,50';
color cBtnRed = C'200,50,50';
color cBtnYel = C'230,180,30';
color cBtnGrn = C'60,180,90';
color cBtnBuy = C'40,110,180';
color cBtnSel = C'170,60,60';

#define FONT_NORM  "Consolas"
#define FONT_BOLD  "Consolas Bold"
#define FS_NORMAL  8
#define FS_HEAD    9
#define FS_SMALL   7

ulong GenerateRandomMagic()
{
   MathSrand((int)TimeCurrent()+(int)MathRand());
   return (ulong)(MathRand()%9000+1000)*1000+(ulong)(MathRand()%1000);
}

string GV_NameMagic(string k) { return StringFormat("GMH23_%s_CH%d_%s",_Symbol,CHART_ID,k); }
void   GV_SaveMagic(string k,double v) { GlobalVariableSet(GV_NameMagic(k),v); }
double GV_LoadMagic(string k,double d=0) { string n=GV_NameMagic(k); return GlobalVariableCheck(n)?GlobalVariableGet(n):d; }

string GV_Name(string k) { return StringFormat("GMH23_%s_CH%d_%d_%s",_Symbol,CHART_ID,(int)MAGIC_NUMBER,k); }
void   GV_Save(string k,double v) { GlobalVariableSet(GV_Name(k),v); }
double GV_Load(string k,double d=0) { string n=GV_Name(k); return GlobalVariableCheck(n)?GlobalVariableGet(n):d; }

string GV_NameBase(string k) { return StringFormat("GMH23_%s_CH%d_%s_BASE",_Symbol,CHART_ID,k); }
void   GV_SaveBase(string k,double v) { GlobalVariableSet(GV_NameBase(k),v); }
double GV_LoadBase(string k,double d=0) { string n=GV_NameBase(k); return GlobalVariableCheck(n)?GlobalVariableGet(n):d; }

datetime ToWIB(datetime t) { return t + (7-Broker_GMT_Offset)*3600; }

datetime GetTodayStartBrokerTime()
{
   datetime wib = ToWIB(TimeCurrent());
   MqlDateTime w; TimeToStruct(wib, w);
   if(w.hour < ResetHour) { wib -= 86400; TimeToStruct(wib, w); }
   w.hour = ResetHour; w.min = 0; w.sec = 0;
   datetime todayStartWIB    = StructToTime(w);
   datetime todayStartBroker = todayStartWIB - (7 - Broker_GMT_Offset) * 3600;
   return todayStartBroker;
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

bool IsWithinTradingTime()
{
   if(IsQuarterPauseActive()) return false;
   if(!Enable_Time_Filter) return true;
   datetime wib = ToWIB(TimeCurrent());
   MqlDateTime w; TimeToStruct(wib,w);
   int nowMin   = w.hour*60+w.min;
   int startMin = Start_Hour*60+Start_Minute;
   int endMin   = End_Hour*60+End_Minute;
   if(startMin==endMin) return true;
   if(startMin<endMin) return (nowMin>=startMin && nowMin<endMin);
   return (nowMin>=startMin || nowMin<endMin);
}

string EscapeJSON(string s)
{
   StringReplace(s,"\\","\\\\"); StringReplace(s,"\"","\\\"");
   StringReplace(s,"\n","\\n");  StringReplace(s,"\r","\\r");
   StringReplace(s,"\t","\\t");
   return s;
}

bool SendTelegram(string msg)
{
   if(!Enable_Telegram||TG_BotToken==""||TG_ChatID=="") return false;
   string url  = "https://api.telegram.org/bot"+TG_BotToken+"/sendMessage";
   string body = "{\"chat_id\":\""+TG_ChatID+"\",\"text\":\""+EscapeJSON(msg)+"\",\"parse_mode\":\"HTML\"}";
   uchar post[],res[]; string rh;
   StringToCharArray(body,post,0,StringLen(body));
   int code=WebRequest("POST",url,"Content-Type: application/json\r\n",5000,post,res,rh);
   if(code==-1) return false;
   string rs=CharArrayToString(res);
   return (StringFind(rs,"\"ok\":true")>=0);
}

string GetTGUpdates()
{
   if(!Enable_Telegram||TG_BotToken=="") return "";
   string url=StringFormat("https://api.telegram.org/bot%s/getUpdates?offset=%d&limit=5&timeout=0",TG_BotToken,TG_LastUpdateID+1);
   uchar post[],res[]; string rh;
   int code=WebRequest("GET",url,"",3000,post,res,rh);
   return (code==-1)?"":CharArrayToString(res);
}

void SendEaReport(double bal,double profit,string status)
{
   string msg=StringFormat(
      "<b>SARIPINBOT REPORT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
      "KEUANGAN:\nBalance : <code>%.2f</code>\nTarget  : <code>%.2f</code>\n"
      "Profit  : <code>%.2f</code>\nSTATISTIK:\nDD Max  : <code>%.2f%% / %.2f</code>\n<b>STATUS  : %s</b>",
      ACCOUNT_LABEL,CHART_ID,bal,DAILY_PROFIT_TARGET,profit,MaxDD_Percent,MaxDD_Money,status);
   SendTelegram(msg);
}

string EntryStateText() { return EaOff?"ENTRY OFF":"ENTRY ON"; }

void ResetTrailingStates()
{
   Trailing_Active_Buy=false; Trailing_Active_Sell=false; Trailing_Active_Global=false;
   HighestProfit_Buy=0; HighestProfit_Sell=0; HighestProfit_Global=0;
   PricePeak_Buy=0; PricePeak_Sell=0; PricePeak_Global=0; Global_NetLong=true;
   GV_Save("TrailingActiveBuy",0); GV_Save("TrailingActiveSell",0); GV_Save("TrailingActiveGlobal",0);
   GV_Save("HighestProfitBuy",0); GV_Save("HighestProfitSell",0); GV_Save("HighestProfitGlobal",0);
   GV_Save("PricePeakBuy",0); GV_Save("PricePeakSell",0); GV_Save("PricePeakGlobal",0); GV_Save("GlobalNetLong",1);
}

void ResetEntryStates()
{
   InitialEntryDone=false; BuyEntryCount=0; SellEntryCount=0;
   GV_Save("InitialDone",0); GV_Save("BuyEntryCount",0); GV_Save("SellEntryCount",0);
   ResetTrailingStates();
   g_pbArmed=false; g_pbDir=0; g_pbPeak=0;
   g_gapActBuy=false; g_gapActSell=false; g_gapResBuy=0; g_gapResSell=0; g_gapLeftBuy=0; g_gapLeftSell=0;
   TF_SafeHold=false; GV_Save("TF_SafeHold",0);
}

int DeletePendingSideCount(bool buySide)
{
   int n=0;
   for(int i=OrdersTotal()-1;i>=0;i--)
   {
      if(!OrdInfo.SelectByIndex(i)) continue;
      if(OrdInfo.Symbol()!=_Symbol||OrdInfo.Magic()!=MAGIC_NUMBER) continue;
      ENUM_ORDER_TYPE ot=OrdInfo.OrderType();
      bool isBuy =(ot==ORDER_TYPE_BUY_STOP||ot==ORDER_TYPE_BUY_LIMIT);
      bool isSell=(ot==ORDER_TYPE_SELL_STOP||ot==ORDER_TYPE_SELL_LIMIT);
      if(buySide&&!isBuy) continue;
      if(!buySide&&!isSell) continue;
      if(Trade.OrderDelete(OrdInfo.Ticket())) n++;
   }
   return n;
}

void ExecuteEaOff()
{
   if(EaOff) return;
   int delB=DeletePendingSideCount(true);
   int delS=DeletePendingSideCount(false);
   Sleep(100);
   BuyEntryCount=MathMax(BuyEntryCount-delB,0);
   SellEntryCount=MathMax(SellEntryCount-delS,0);
   GV_Save("BuyEntryCount",BuyEntryCount); GV_Save("SellEntryCount",SellEntryCount);
   EaOff=true; GV_Save("EaOff",1);
   EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1);
   SendTelegram(StringFormat(
      "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\nPosisi  : <code>B:%d S:%d</code>\nP/L Open: <code>%.2f</code>\nStatus  : <b>ENTRY OFF - TRAILING & TP TETAP JALAN</b>",
      ACCOUNT_LABEL,CHART_ID,CountPositions(POSITION_TYPE_BUY),CountPositions(POSITION_TYPE_SELL),GetTotalProfit()));
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void ExecuteEaOn()
{
   if(!EaOff) return;
   if(Enable_News_Skip_Day&&Enable_News_Filter&&NS_IsSkipToday())
   {
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\nStatus  : <b>ENTRY ON DITOLAK - HARI SKIP NEWS, ON OTOMATIS JAM %02d:00 WIB BERIKUTNYA</b>",
         ACCOUNT_LABEL,CHART_ID,ResetHour));
      return;
   }
   EaOff=false; GV_Save("EaOff",0);
   EaActiveNotifSent=false; GV_Save("EaActiveNotifSent",0);
   SendTelegram(StringFormat(
      "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\nPosisi  : <code>B:%d S:%d</code>\nStatus  : <b>ENTRY ON - LANJUT ENTRY LAMA & BARU</b>",
      ACCOUNT_LABEL,CHART_ID,CountPositions(POSITION_TYPE_BUY),CountPositions(POSITION_TYPE_SELL)));
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void ExecuteToggleEa()
{
   if(EaOff) ExecuteEaOn();
   else      ExecuteEaOff();
}

void ExecuteCloseAllManual()
{
   CloseAll(); Sleep(300);
   SyncClosedProfitFromHistory(); SyncAllTimeProfit();
   UpdateWeeklyProfit();
   ResetEntryStates();
   SendTelegram(StringFormat(
      "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\nProfit  : <code>%.2f</code>\nStatus  : <b>CLOSE ALL MANUAL - %s</b>",
      ACCOUNT_LABEL,CHART_ID,GetDailyClosedProfit(),EntryStateText()));
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void ExecuteCloseSideManual(ENUM_POSITION_TYPE t)
{
   if(CountPositions(t)==0) return;
   double sideProfit=GetBasketProfit(t);
   HandleSideTP(t);
   Sleep(200);
   SyncClosedProfitFromHistory(); SyncAllTimeProfit();
   UpdateWeeklyProfit();
   SendTelegram(StringFormat(
      "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\nKubu    : <code>%s</code>\nP/L Kubu: <code>%.2f</code>\nStatus  : <b>CLOSE %s MANUAL - %s</b>",
      ACCOUNT_LABEL,CHART_ID,(t==POSITION_TYPE_BUY?"BUY":"SELL"),sideProfit,(t==POSITION_TYPE_BUY?"BUY":"SELL"),
      EaOff?"ENTRY OFF (TIDAK RE-ENTRY)":"RE-ENTRY BARU"));
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void ExecuteResetAll()
{
   CloseAll(); Sleep(500);
   SyncClosedProfitFromHistory(); SyncAllTimeProfit();
   ExecuteMagicChange();
}

void CheckManualCloseAll()
{
   if(!InitialEntryDone||DT_Locked||DD_Locked) return;
   if(CountPositions(POSITION_TYPE_BUY)==0&&CountPositions(POSITION_TYPE_SELL)==0&&CountPendingOrders()==0)
   {
      Sleep(500);
      SyncClosedProfitFromHistory(); SyncAllTimeProfit();
      UpdateWeeklyProfit();
      ResetEntryStates();
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\nProfit  : <code>%.2f</code>\nStatus  : <b>POSISI DITUTUP MANUAL - %s</b>",
         ACCOUNT_LABEL,CHART_ID,GetDailyClosedProfit(),EntryStateText()));
      if(SHOW_PANEL) DrawPanel();
      ChartRedraw(0);
   }
}

void LoadWeeklyStats()
{
   WeekMondayDate=(datetime)GV_LoadBase("WeekMondayDate",0);
   for(int i=0;i<5;i++)
   {
      WeekProfit[i]    = GV_LoadBase("WeekProfit"+IntegerToString(i),0);
      WeekDDPercent[i] = GV_LoadBase("WeekDDPercent"+IntegerToString(i),0);
      WeekDDMoney[i]   = GV_LoadBase("WeekDDMoney"+IntegerToString(i),0);
   }
}

void SaveWeeklyDay(int idx)
{
   GV_SaveBase("WeekProfit"+IntegerToString(idx),WeekProfit[idx]);
   GV_SaveBase("WeekDDPercent"+IntegerToString(idx),WeekDDPercent[idx]);
   GV_SaveBase("WeekDDMoney"+IntegerToString(idx),WeekDDMoney[idx]);
}

void ResetWeeklyStats()
{
   for(int i=0;i<5;i++) { WeekProfit[i]=0; WeekDDPercent[i]=0; WeekDDMoney[i]=0; SaveWeeklyDay(i); }
}

void UpdateWeeklyProfit()
{
   datetime wib = ToWIB(TimeCurrent());
   MqlDateTime w; TimeToStruct(wib,w);
   int dow = w.day_of_week;
   if(dow<1||dow>5) return;
   int offset = dow-1;
   double todayProfit = GetDailyClosedProfit();
   if(todayProfit==0 && !InitialEntryDone) return;
   WeekProfit[offset]    = todayProfit;
   WeekDDPercent[offset] = MaxDD_Percent;
   WeekDDMoney[offset]   = MaxDD_Money;
   SaveWeeklyDay(offset);
}

void SnapshotYesterdayToWeekly()
{
   datetime wib = ToWIB(TimeCurrent());
   datetime yesterday = wib - 86400;
   MqlDateTime y; TimeToStruct(yesterday,y);
   int dow = y.day_of_week;
   if(dow<1||dow>5) return;
   int offset = dow-1;
   WeekProfit[offset]    = GetDailyClosedProfit();
   WeekDDPercent[offset] = MaxDD_Percent;
   WeekDDMoney[offset]   = MaxDD_Money;
   SaveWeeklyDay(offset);
}

void ClearTodayWeeklySlot()
{
   datetime wib = ToWIB(TimeCurrent());
   MqlDateTime w; TimeToStruct(wib,w);
   int dow = w.day_of_week;
   if(dow<1||dow>5) return;
   int offset = dow-1;
   WeekProfit[offset]=0; WeekDDPercent[offset]=0; WeekDDMoney[offset]=0;
   SaveWeeklyDay(offset);
}

void DoDailyReset(bool isMonday=false)
{
   if(!isMonday) SnapshotYesterdayToWeekly();
   ClearTodayWeeklySlot();
   HideTargetSuccess();
   StatBuyClosedProfit=0; StatSellClosedProfit=0;
   DT_Locked=false; DT_LockedDate=0; DT_Notified=false; DT_PostTargetProfit=0;
   ProfitAtTargetHit=0; DT_Covering=false;
   DD_Locked=false; DD_LockedDate=0; MaxDD_Percent=0; MaxDD_Money=0;
   SyncDone=false; EaActiveNotifSent=false; LockedUntilNextDay=false;
   GV_Save("StatBuyCP",0); GV_Save("StatSellCP",0);
   GV_Save("DT_Locked",0); GV_Save("DT_LockedDate",0); GV_Save("DT_Notified",0);
   GV_Save("DT_PostTP",0); GV_Save("ProfitAtTargetHit",0); GV_Save("DT_Covering",0);
   GV_Save("DD_Locked",0); GV_Save("DD_LockedDate",0);
   GV_SaveBase("MaxDD_Percent",0); GV_SaveBase("MaxDD_Money",0);
   GV_Save("SyncDone",0); GV_Save("EaActiveNotifSent",0); GV_Save("LockedUntilNextDay",0);
   bool gridAlive=(CountPositions(POSITION_TYPE_BUY)+CountPositions(POSITION_TYPE_SELL)+CountPendingOrders())>0;
   if(!(Keep_Grid_On_Daily_Reset&&gridAlive)) ResetEntryStates();
   SendTelegram(StringFormat(
      "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\nStatus  : <b>DAILY RESET - %s</b>",
      ACCOUNT_LABEL,CHART_ID,EntryStateText()));
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void CheckDailyReset()
{
   datetime wib = ToWIB(TimeCurrent());
   MqlDateTime w; TimeToStruct(wib,w);
   int dayKey = w.year*10000+w.mon*100+w.day;
   if(w.hour<ResetHour) { datetime yst=wib-86400; MqlDateTime y; TimeToStruct(yst,y); dayKey=y.year*10000+y.mon*100+y.day; }
   if(w.day_of_week>=1&&w.day_of_week<=5)
   {
      int offset=w.day_of_week-1;
      datetime mondayDate=wib-offset*86400; MqlDateTime mm; TimeToStruct(mondayDate,mm);
      mm.hour=0; mm.min=0; mm.sec=0; datetime mondayNorm=StructToTime(mm);
      if(WeekMondayDate==0) { WeekMondayDate=mondayNorm; GV_SaveBase("WeekMondayDate",(double)WeekMondayDate); }
      else if(mondayNorm!=WeekMondayDate&&w.day_of_week==1&&w.hour<Start_Hour)
      { ResetWeeklyStats(); WeekMondayDate=mondayNorm; GV_SaveBase("WeekMondayDate",(double)WeekMondayDate); }
   }
   if(LastResetDay<0) { LastResetDay=dayKey; GV_SaveBase("LastResetDay",(double)LastResetDay); return; }
   if(dayKey!=LastResetDay)
   { LastResetDay=dayKey; GV_SaveBase("LastResetDay",(double)LastResetDay); DoDailyReset(w.day_of_week==1); }
}

bool TgCmdMatch(string cmd,string key)
{
   if(StringFind(cmd,key)!=0) return false;
   string rest=StringSubstr(cmd,StringLen(key));
   if(rest=="") return true;
   return ((int)StringToInteger(rest)==CHART_ID);
}

void HandleTgCommand(string cmd)
{
   StringReplace(cmd," ",""); StringReplace(cmd,"/","");
   if(TgCmdMatch(cmd,"CLOSEALL"))  { ExecuteCloseAllManual();                    return; }
   if(TgCmdMatch(cmd,"CLOSEBUY"))  { ExecuteCloseSideManual(POSITION_TYPE_BUY);  return; }
   if(TgCmdMatch(cmd,"CLOSESELL")) { ExecuteCloseSideManual(POSITION_TYPE_SELL); return; }
   if(TgCmdMatch(cmd,"RESET"))     { ExecuteResetAll();                          return; }
   if(TgCmdMatch(cmd,"OFF"))       { ExecuteEaOff();                             return; }
   if(TgCmdMatch(cmd,"ON"))        { ExecuteEaOn();                              return; }
}

void CheckTelegramCommand()
{
   if(!Enable_Telegram) return;
   if(TimeCurrent()-TG_LastCheckTime<TG_CheckInterval) return;
   TG_LastCheckTime=TimeCurrent();
   string response=GetTGUpdates();
   if(response==""||StringFind(response,"\"ok\":true")<0) return;
   if(StringFind(response,"\"result\":[]")>=0) return;
   int pos=0;
   while(true)
   {
      int idPos=StringFind(response,"\"update_id\":",pos); if(idPos<0) break;
      int idStart=idPos+12, idEnd=StringFind(response,",",idStart); if(idEnd<0) break;
      long uid=StringToInteger(StringSubstr(response,idStart,idEnd-idStart));
      if(uid>TG_LastUpdateID){TG_LastUpdateID=uid; GV_SaveBase("TG_LastUpdateID",(double)uid);}
      int txtPos=StringFind(response,"\"text\":\"",idPos);
      int nextPos=StringFind(response,"\"update_id\":",idPos+1);
      if(txtPos>=0&&(nextPos<0||txtPos<nextPos))
      {
         int ts=txtPos+8, te=StringFind(response,"\"",ts);
         if(te>ts) { string cmd=StringSubstr(response,ts,te-ts); StringTrimLeft(cmd); StringTrimRight(cmd); StringToUpper(cmd); HandleTgCommand(cmd); }
      }
      if(nextPos<0) break;
      pos=nextPos;
   }
}

void ExecuteMagicChange()
{
   HideTargetSuccess();
   double fp=GetDailyClosedProfit(), bal=AccountInfoDouble(ACCOUNT_BALANCE);
   string st=(fp>=DAILY_PROFIT_TARGET)?"RESET - TARGET SUCCESS - MAGIC BARU - ":"RESET - MAGIC BARU - ";
   st+=EntryStateText();
   SendEaReport(bal,fp,st);
   MAGIC_NUMBER=GenerateRandomMagic();
   GV_SaveMagic("CurrentMagicNumber",(double)MAGIC_NUMBER);
   Trade.SetExpertMagicNumber(MAGIC_NUMBER);
   StatBuyClosedProfit=0; StatSellClosedProfit=0;
   DT_Locked=false; DD_Locked=false; DT_LockedDate=0; DD_LockedDate=0;
   DT_Notified=false; DT_PostTargetProfit=0; ProfitAtTargetHit=0; DT_Covering=false;
   SyncDone=false; LockedUntilNextDay=false; EaActiveNotifSent=false;
   GV_Save("StatBuyCP",0); GV_Save("StatSellCP",0); GV_Save("DT_Locked",0);
   GV_Save("DD_Locked",0); GV_Save("DT_LockedDate",0); GV_Save("DD_LockedDate",0);
   GV_Save("DT_Notified",0); GV_Save("DT_PostTP",0); GV_Save("ProfitAtTargetHit",0);
   GV_Save("DT_Covering",0); GV_Save("EaActiveNotifSent",0); GV_Save("EaOff",EaOff?1:0);
   GV_Save("SyncDone",0); GV_Save("LockedUntilNextDay",0);
   ResetEntryStates();
   if(SHOW_PANEL) DrawPanel();
   ChartRedraw(0);
}

void SyncClosedProfitFromHistory()
{
   datetime todayStart=GetTodayStartBrokerTime();
   double bc=0,sc=0;
   HistorySelect(todayStart,TimeCurrent());
   int found=0;
   for(int i=0;i<HistoryDealsTotal();i++)
   {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      if(HistoryDealGetInteger(tk,DEAL_MAGIC)!=(long)MAGIC_NUMBER) continue;
      if(HistoryDealGetString(tk,DEAL_SYMBOL)!=_Symbol) continue;
      ENUM_DEAL_ENTRY e=(ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk,DEAL_ENTRY);
      if(e!=DEAL_ENTRY_OUT&&e!=DEAL_ENTRY_INOUT) continue;
      found++;
      double p=HistoryDealGetDouble(tk,DEAL_PROFIT)+HistoryDealGetDouble(tk,DEAL_SWAP)+HistoryDealGetDouble(tk,DEAL_COMMISSION);
      if((ENUM_DEAL_TYPE)HistoryDealGetInteger(tk,DEAL_TYPE)==DEAL_TYPE_SELL) bc+=p; else sc+=p;
   }
   StatBuyClosedProfit=bc; StatSellClosedProfit=sc;
   GV_Save("StatBuyCP",bc); GV_Save("StatSellCP",sc);
}

void SyncAllTimeProfit()
{
   double total=0;
   HistorySelect(0,TimeCurrent());
   for(int i=0;i<HistoryDealsTotal();i++)
   {
      ulong tk=HistoryDealGetTicket(i); if(tk==0) continue;
      if(HistoryDealGetInteger(tk,DEAL_MAGIC)!=(long)MAGIC_NUMBER) continue;
      if(HistoryDealGetString(tk,DEAL_SYMBOL)!=_Symbol) continue;
      ENUM_DEAL_ENTRY e=(ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk,DEAL_ENTRY);
      if(e!=DEAL_ENTRY_OUT&&e!=DEAL_ENTRY_INOUT) continue;
      total+=HistoryDealGetDouble(tk,DEAL_PROFIT)+HistoryDealGetDouble(tk,DEAL_SWAP)+HistoryDealGetDouble(tk,DEAL_COMMISSION);
   }
   TotalProfitClosedAllTime=total;
   GV_SaveBase("TotalProfitClosedAllTime",total);
}

void Lbl(string n,string t,int x,int y,color c,int fs=FS_NORMAL,string f=FONT_NORM)
{
   string o=PFX+n;
   if(ObjectFind(0,o)<0)
   {
      ObjectCreate(0,o,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,o,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,o,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,o,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,o,OBJPROP_BACK,false);
   }
   ObjectSetInteger(0,o,OBJPROP_XDISTANCE,x); ObjectSetInteger(0,o,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,o,OBJPROP_FONTSIZE,fs);  ObjectSetString(0,o,OBJPROP_FONT,f);
   ObjectSetInteger(0,o,OBJPROP_COLOR,c);       ObjectSetString(0,o,OBJPROP_TEXT,t);
}

void LblC(string n,string t,int cx,int y,color c,int fs,string f)
{
   if(ObjectFind(0,n)<0)
   {
      ObjectCreate(0,n,OBJ_LABEL,0,0,0);
      ObjectSetInteger(0,n,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,n,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,n,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,n,OBJPROP_BACK,false);
      ObjectSetInteger(0,n,OBJPROP_ZORDER,11);
      ObjectSetInteger(0,n,OBJPROP_ANCHOR,ANCHOR_CENTER);
   }
   ObjectSetInteger(0,n,OBJPROP_XDISTANCE,cx); ObjectSetInteger(0,n,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,n,OBJPROP_FONTSIZE,fs);   ObjectSetString(0,n,OBJPROP_FONT,f);
   ObjectSetInteger(0,n,OBJPROP_COLOR,c);        ObjectSetString(0,n,OBJPROP_TEXT,t);
}

void Rect(string n,int x,int y,int w,int h,color bg,color br)
{
   string o=PFX+n;
   if(ObjectFind(0,o)<0)
   {
      ObjectCreate(0,o,OBJ_RECTANGLE_LABEL,0,0,0);
      ObjectSetInteger(0,o,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,o,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,o,OBJPROP_HIDDEN,true);
      ObjectSetInteger(0,o,OBJPROP_BACK,false);
      ObjectSetInteger(0,o,OBJPROP_STYLE,STYLE_SOLID);
      ObjectSetInteger(0,o,OBJPROP_WIDTH,1);
      ObjectSetInteger(0,o,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   }
   ObjectSetInteger(0,o,OBJPROP_XDISTANCE,x); ObjectSetInteger(0,o,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,o,OBJPROP_XSIZE,w);      ObjectSetInteger(0,o,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,o,OBJPROP_BGCOLOR,bg);   ObjectSetInteger(0,o,OBJPROP_COLOR,br);
}

void Btn(string n,string t,int x,int y,int w,int h,color bg,color tc,int fs=FS_NORMAL)
{
   string o=PFX+n;
   if(ObjectFind(0,o)<0)
   {
      ObjectCreate(0,o,OBJ_BUTTON,0,0,0);
      ObjectSetInteger(0,o,OBJPROP_CORNER,CORNER_LEFT_UPPER);
      ObjectSetInteger(0,o,OBJPROP_SELECTABLE,false);
      ObjectSetInteger(0,o,OBJPROP_HIDDEN,true);
   }
   ObjectSetInteger(0,o,OBJPROP_XDISTANCE,x); ObjectSetInteger(0,o,OBJPROP_YDISTANCE,y);
   ObjectSetInteger(0,o,OBJPROP_XSIZE,w);      ObjectSetInteger(0,o,OBJPROP_YSIZE,h);
   ObjectSetInteger(0,o,OBJPROP_BGCOLOR,bg);   ObjectSetInteger(0,o,OBJPROP_COLOR,tc);
   ObjectSetString(0,o,OBJPROP_FONT,FONT_BOLD);
   ObjectSetInteger(0,o,OBJPROP_FONTSIZE,fs);  ObjectSetString(0,o,OBJPROP_TEXT,t);
   ObjectSetInteger(0,o,OBJPROP_STATE,false);
}

string Money(double v) { return (v>=0?"+":"")+DoubleToString(v,2); }

void ShowTargetSuccess(double profit)
{
   int cW=(int)ChartGetInteger(0,CHART_WIDTH_IN_PIXELS);
   int cH=(int)ChartGetInteger(0,CHART_HEIGHT_IN_PIXELS);
   int bW=280,bH=110,bx=(cW-bW)/2,by=(cH-bH)/2;
   string bg="GMH_TS_BG";
   if(ObjectFind(0,bg)<0) ObjectCreate(0,bg,OBJ_RECTANGLE_LABEL,0,0,0);
   ObjectSetInteger(0,bg,OBJPROP_CORNER,CORNER_LEFT_UPPER);
   ObjectSetInteger(0,bg,OBJPROP_XDISTANCE,bx); ObjectSetInteger(0,bg,OBJPROP_YDISTANCE,by);
   ObjectSetInteger(0,bg,OBJPROP_XSIZE,bW);      ObjectSetInteger(0,bg,OBJPROP_YSIZE,bH);
   ObjectSetInteger(0,bg,OBJPROP_BGCOLOR,C'10,15,25');
   ObjectSetInteger(0,bg,OBJPROP_COLOR,C'70,170,255');
   ObjectSetInteger(0,bg,OBJPROP_BORDER_TYPE,BORDER_FLAT);
   ObjectSetInteger(0,bg,OBJPROP_STYLE,STYLE_SOLID);
   ObjectSetInteger(0,bg,OBJPROP_WIDTH,2);
   ObjectSetInteger(0,bg,OBJPROP_SELECTABLE,false);
   ObjectSetInteger(0,bg,OBJPROP_HIDDEN,true);
   ObjectSetInteger(0,bg,OBJPROP_BACK,false);
   ObjectSetInteger(0,bg,OBJPROP_ZORDER,10);
   int cx=bx+bW/2;
   LblC("GMH_TS_TITLE","BERSYUKUR BOSS",             cx,by+18,C'70,170,255',18,FONT_BOLD);
   LblC("GMH_TS_SUB",  "Target tercapai :",          cx,by+44,cSub,         FS_NORMAL,FONT_NORM);
   LblC("GMH_TS_AMT",  StringFormat("+%.2f",profit), cx,by+70,C'255,205,60',22,FONT_BOLD);
   LblC("GMH_TS_RUN",  "SEDIKIT SEDIKIT LAMA LAMA JADI BUKIT",cx,by+95,C'70,170,255',FS_NORMAL,FONT_NORM);
   ChartRedraw(0);
}

void HideTargetSuccess()
{
   string names[]={"GMH_TS_BG","GMH_TS_TITLE","GMH_TS_SUB","GMH_TS_AMT","GMH_TS_RUN"};
   for(int i=0;i<5;i++) if(ObjectFind(0,names[i])>=0) ObjectDelete(0,names[i]);
   ChartRedraw(0);
}

double CalcLotForLevel(int en)
{
   if(en<1) en=1;
   int epm=MathMax(ENTRIES_PER_MULTIPLIER,1);
   if(TYPE_LOT_LOGIC==LOT_TANGGA_LINEAR)
   {
      int cl=epm+1;
      if(en%cl==0){ int t=MathMin(en/cl,MathMax(MAX_MULTIPLIER_LEVEL,1)); return NormalizeLot(BASE_LOT+LINEAR_INCREMENT*t); }
      return NormalizeLot(BASE_LOT);
   }
   if(TYPE_LOT_LOGIC==LOT_TANGGA_MARTINGALE)
   {
      int cl=epm+1;
      if(en%cl==0){ int t=MathMin(en/cl,MathMax(MAX_MULTIPLIER_LEVEL,1)); double l=BASE_LOT; for(int i=0;i<t;i++) l*=MULTIPLIER; return NormalizeLot(l); }
      return NormalizeLot(BASE_LOT);
   }
   int maxT=MathMax(MAX_MULTIPLIER_LEVEL-1,0);
   int tier=MathMin((en-1)/epm,maxT);
   double lot=BASE_LOT;
   if(TYPE_LOT_LOGIC==LOT_LINEAR) lot=BASE_LOT*(tier+1);
   else for(int i=0;i<tier;i++) lot*=MULTIPLIER;
   return NormalizeLot(lot);
}

int CalcTierDisplay(int en)
{
   if(en<1) return 1;
   if(TYPE_LOT_LOGIC==LOT_TANGGA_MARTINGALE||TYPE_LOT_LOGIC==LOT_TANGGA_LINEAR)
   { int epm=MathMax(ENTRIES_PER_MULTIPLIER,1); return MathMin(MathMax(en/(epm+1),1),MAX_MULTIPLIER_LEVEL); }
   int epm=MathMax(ENTRIES_PER_MULTIPLIER,1);
   return MathMin((en-1)/epm+1,MAX_MULTIPLIER_LEVEL);
}

double NormalizeLot(double l)
{
   double mn=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MIN);
   double mx=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_MAX);
   double st=SymbolInfoDouble(_Symbol,SYMBOL_VOLUME_STEP);
   if(Enable_Max_Lot&&MAX_LOT>0&&l>MAX_LOT) l=MAX_LOT;
   return NormalizeDouble(MathMax(MathMin(MathRound(l/st)*st,mx),mn),2);
}

bool IsLotCapped(double lot)
{
   if(!Enable_Max_Lot||MAX_LOT<=0) return false;
   return (lot>=NormalizeLot(MAX_LOT)-0.0000001);
}

double GridBaseDist()
{
   double fixedDist = GRID_DISTANCE*PipPoint;
   if(!UseATRGrid || atrHandle==INVALID_HANDLE) return fixedDist;

   int shift = AtrClosedBarOnly ? 1 : 0;
   datetime bt = iTime(_Symbol, AtrTF, 0);

   if(shift==1 && bt!=0 && bt==g_atrBarTime && g_atrDist>0) return g_atrDist;

   double buf[];
   ArraySetAsSeries(buf,true);
   if(CopyBuffer(atrHandle,0,shift,1,buf)<=0 || buf[0]<=0)
      return (g_atrDist>0) ? g_atrDist : fixedDist;

   double minPts  = (AtrMinDistance>0) ? AtrMinDistance : (double)GRID_DISTANCE;
   double minDist = minPts*PipPoint;

   double d = buf[0]*AtrMultiplier;
   if(d<minDist) d=minDist;

   if(AtrMaxDistance>0)
   {
      double maxDist = MathMax(AtrMaxDistance,minPts)*PipPoint;
      if(d>maxDist) d=maxDist;
   }

   g_atrValue   = buf[0];
   g_atrDist    = d;
   g_atrBarTime = bt;
   return d;
}

int FindFirstCappedLevel(int maxLevel)
{
   if(maxLevel<1) return 1;
   int lo=1, hi=maxLevel, ans=maxLevel;
   while(lo<=hi)
   {
      int mid=(lo+hi)/2;
      if(IsLotCapped(CalcLotForLevel(mid))) { ans=mid; hi=mid-1; }
      else lo=mid+1;
   }
   return ans;
}

double ApplyGridGrowthCap(double factor)
{
   if(MAX_GRID_GROWTH_PERCENT>0)
   {
      double maxFactor=1.0+MAX_GRID_GROWTH_PERCENT/100.0;
      if(factor>maxFactor) factor=maxFactor;
   }
   return factor;
}

double CalcGridDistForEntry(int entryNumber)
{
   double baseDist = GridBaseDist();
   if(entryNumber<1) entryNumber=1;
   if(!Enable_Grid_Multiplier) return baseDist;
   double mult = 1.0 + MathMax(GRID_MULTIPLIER_PERCENT,0.0)/100.0;

   if(GridMultiplierMode==SEMUA_ENTRY)
   {
      double factor=ApplyGridGrowthCap(MathPow(mult,entryNumber-1));
      return baseDist*factor;
   }

   if(!Enable_Max_Lot || MAX_LOT<=0) return baseDist;
   double lotNow = CalcLotForLevel(entryNumber);
   if(!IsLotCapped(lotNow)) return baseDist;

   int firstCapped = FindFirstCappedLevel(entryNumber);
   int cappedCount = entryNumber - firstCapped + 1;
   if(cappedCount<1) cappedCount=1;

   double factor2=ApplyGridGrowthCap(MathPow(mult,cappedCount-1));
   return baseDist*factor2;
}

double GridDistPrice(ENUM_POSITION_TYPE side=POSITION_TYPE_BUY)
{
   int entryCount=(side==POSITION_TYPE_BUY)?BuyEntryCount:SellEntryCount;
   return CalcGridDistForEntry(entryCount+1);
}

double GetMagicFloatingLoss()
{
   double fl=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!PosInfo.SelectByIndex(i)) continue;
      if(PosInfo.Symbol()!=_Symbol||PosInfo.Magic()!=MAGIC_NUMBER) continue;
      double p=PosInfo.Profit()+PosInfo.Swap()+PosInfo.Commission();
      if(p<0) fl+=MathAbs(p);
   }
   return fl;
}

void UpdateMaxDrawdown()
{
   double bal=AccountInfoDouble(ACCOUNT_BALANCE); if(bal<=0) return;
   double fl=GetMagicFloatingLoss(); double dd=(fl/bal)*100.0;
   if(dd>MaxDD_Percent) { MaxDD_Percent=dd; MaxDD_Money=fl; GV_SaveBase("MaxDD_Percent",dd); GV_SaveBase("MaxDD_Money",fl); }
}

void NF_GetCurrencies(string &cur1, string &cur2)
{
   if(StringLen(InpManualCurrencies)>=3)
   {
      string parts[]; StringSplit(InpManualCurrencies,',',parts);
      cur1=(ArraySize(parts)>0)?parts[0]:""; cur2=(ArraySize(parts)>1)?parts[1]:"";
      StringTrimLeft(cur1); StringTrimRight(cur1); StringTrimLeft(cur2); StringTrimRight(cur2);
      return;
   }
   string sym=_Symbol;
   int dotPos=StringFind(sym,"."); if(dotPos>0) sym=StringSubstr(sym,0,dotPos);
   int usPos=StringFind(sym,"_"); if(usPos>0) sym=StringSubstr(sym,0,usPos);
   if(StringLen(sym)==6){ cur1=StringSubstr(sym,0,3); cur2=StringSubstr(sym,3,3); }
   else{ cur1="USD"; cur2=""; }
}

string NF_CountryForCurrency(string currency)
{
   StringToUpper(currency);
   if(currency=="USD") return("US"); if(currency=="EUR") return("EU");
   if(currency=="GBP") return("GB"); if(currency=="JPY") return("JP");
   if(currency=="AUD") return("AU"); if(currency=="CAD") return("CA");
   if(currency=="CHF") return("CH"); if(currency=="NZD") return("NZ");
   return("");
}

void NF_LoadEvents(int lookAheadDays=2)
{
   g_nfEventCount=0; g_nfHighToday=false;
   datetime now=TimeCurrent(); datetime window=now+(86400*MathMax(lookAheadDays,2));
   int tzOffset=(int)(TimeCurrent()-TimeGMT());
   string cur1,cur2; NF_GetCurrencies(cur1,cur2);
   string countries[2]; countries[0]=NF_CountryForCurrency(cur1); countries[1]=NF_CountryForCurrency(cur2);
   for(int c=0;c<2;c++)
   {
      if(StringLen(countries[c])==0) continue;
      MqlCalendarEvent events[]; int evCount=CalendarEventByCountry(countries[c],events); if(evCount<=0) continue;
      for(int i=0;i<evCount;i++)
      {
         bool isHigh=(events[i].importance==CALENDAR_IMPORTANCE_HIGH);
         bool isMed =(events[i].importance==CALENDAR_IMPORTANCE_MODERATE);
         bool isLow =(events[i].importance==CALENDAR_IMPORTANCE_LOW);
         if(!(InpFilterHigh&&isHigh)&&!(InpFilterMedium&&isMed)&&!(InpFilterLow&&isLow)) continue;
         MqlCalendarValue values[];
         int valCount=CalendarValueHistoryByEvent(events[i].id,values,now-86400,window); if(valCount<=0) continue;
         for(int v=0;v<valCount;v++)
         {
            datetime evTime=values[v].time+tzOffset;
            if(evTime>now-(long)InpPostEventMins*60&&evTime<=window)
            { if(g_nfEventCount<NF_MAX_EVENTS){ g_nfEventTimes[g_nfEventCount]=evTime; g_nfEventCount++; if(isHigh) g_nfHighToday=true; } }
         }
      }
   }
   g_nfLastRefresh=now;
}

void NF_LoadCsv(string fileName)
{
   if(g_nfCsvLoaded) return;
   g_nfEventCount=0; g_nfHighToday=false;
   int handle=FileOpen(fileName,FILE_READ|FILE_CSV|FILE_ANSI|FILE_COMMON,',');
   if(handle==INVALID_HANDLE) handle=FileOpen(fileName,FILE_READ|FILE_CSV|FILE_ANSI|FILE_COMMON,';');
   if(handle==INVALID_HANDLE) return;
   string cur1,cur2; NF_GetCurrencies(cur1,cur2); StringToUpper(cur1); StringToUpper(cur2);
   for(int i=0;i<2;i++){ while(!FileIsLineEnding(handle)&&!FileIsEnding(handle)) FileReadString(handle); }
   while(!FileIsEnding(handle))
   {
      string dtStr=FileReadString(handle); string name=FileReadString(handle);
      string impact=FileReadString(handle); string curr=FileReadString(handle);
      while(!FileIsLineEnding(handle)&&!FileIsEnding(handle)) FileReadString(handle);
      if(dtStr==""||dtStr==NULL) continue;
      StringTrimLeft(curr); StringTrimRight(curr); StringToUpper(curr);
      if(curr!=cur1&&curr!=cur2) continue;
      StringTrimLeft(impact); StringTrimRight(impact); StringToUpper(impact);
      bool mH=(InpFilterHigh&&impact=="HIGH"); bool mM=(InpFilterMedium&&impact=="MEDIUM");
      bool mL=(InpFilterLow&&(impact=="LOW"||impact=="LOW IMPACT"));
      if(!mH&&!mM&&!mL) continue;
      string cleanDate=dtStr; StringReplace(cleanDate,".","-");
      datetime evTime=StringToTime(cleanDate); if(evTime==0) continue;
      if(g_nfEventCount<NF_MAX_EVENTS){ g_nfEventTimes[g_nfEventCount]=evTime; g_nfEventCount++; if(impact=="HIGH") g_nfHighToday=true; }
   }
   FileClose(handle); g_nfCsvLoaded=true;
}

void NewsFilterInit()
{
   if(!Enable_News_Filter) return;
   string targetFile="";
   if(InpCsvFileName!=""&&FileIsExist(InpCsvFileName,FILE_COMMON)) targetFile=InpCsvFileName;
   else if(FileIsExist("NewsCalendarLog_"+_Symbol+".csv",FILE_COMMON)) targetFile="NewsCalendarLog_"+_Symbol+".csv";
   else
   {
      long searchHandle; string foundFile;
      searchHandle=FileFindFirst("NewsCalendarLog_"+_Symbol+"_*.csv",foundFile,FILE_COMMON);
      if(searchHandle!=INVALID_HANDLE){ targetFile=foundFile; FileFindClose(searchHandle); }
   }
   if((bool)MQLInfoInteger(MQL_TESTER)||InpUseCsvFallback)
   { if(targetFile!=""){ if(!g_nfCsvLoaded) NF_LoadCsv(targetFile); } }
   else NF_LoadEvents();
}

bool NF_HasUpcomingNews()
{
   if(!Enable_News_Filter||g_nfEventCount==0) return false;
   datetime now=TimeCurrent(); long preSec=(long)InpPreEventMins*60; long postSec=(long)InpPostEventMins*60;
   for(int i=0;i<g_nfEventCount;i++)
   { long diff=(long)g_nfEventTimes[i]-(long)now; long passed=(long)now-(long)g_nfEventTimes[i];
     if(diff>=0&&diff<=preSec) return true; if(passed>=0&&passed<=postSec) return true; }
   return false;
}

datetime NF_GetNextNewsTime()
{
   datetime now=TimeCurrent(); datetime nearest=0; long warnSec=(long)(InpPreEventMins*2)*60;
   for(int i=0;i<g_nfEventCount;i++)
   { long diff=(long)g_nfEventTimes[i]-(long)now; if(diff>=0&&diff<=warnSec){ if(nearest==0||g_nfEventTimes[i]<nearest) nearest=g_nfEventTimes[i]; } }
   return nearest;
}

bool NF_IsWarningWindow()
{
   if(!Enable_News_Filter||g_nfEventCount==0) return false;
   datetime now=TimeCurrent(); long warnSec=(long)(InpPreEventMins*2)*60;
   for(int i=0;i<g_nfEventCount;i++)
   { long diff=(long)g_nfEventTimes[i]-(long)now; if(diff>0&&diff<=warnSec) return true; }
   return false;
}

void HandleNewsLogic()
{
   if(!Enable_News_Filter) return;
   if(!g_nfCsvLoaded&&!InpUseCsvFallback&&!(bool)MQLInfoInteger(MQL_TESTER))
   { if(TimeCurrent()-g_nfLastRefresh>=3600) NF_LoadEvents(); }

   bool hasNews=NF_HasUpcomingNews();
   int  totalPos=CountPositions(POSITION_TYPE_BUY)+CountPositions(POSITION_TYPE_SELL);

   if(!hasNews)
   {
      g_nfStandbyMode=false; g_nfLocked=false; g_nfHalfNotified=false;
      g_nfStatusText="CLEAR";
      return;
   }

   if(!g_nfStandbyMode)
   {
      g_nfStandbyMode=true; g_nfLocked=false; g_nfHalfNotified=false;
      if(NEWS_ACTION_MODE==CLOSE_ALL)
      {
         CloseAll(); ResetEntryStates();
         g_nfLocked=true;
      }
   }

   if(g_nfLocked)
      g_nfStatusText=(NEWS_ACTION_MODE==CLOSE_ALL)?"CLOSE ALL":"STOP ENTRY";
   else if(totalPos==0)
      g_nfStatusText="STOP ENTRY";
   else
      g_nfStatusText=(NEWS_ACTION_MODE==WAIT_CALM)?"WAIT CALM":"HALF EXIT";
}

bool HandleNews_WaitCalm()
{
   double target    = DAILY_PROFIT_TARGET;
   double pct       = NEWS_WAIT_CALM_PERCENT;
   double threshold = target*(1.0+pct/100.0);
   double floatPL   = GetTotalProfit();
   double totalPL   = GetDailyClosedProfit()+floatPL;
   bool   hit       = (pct>=0)?(totalPL>=threshold):(totalPL<=threshold);

   g_nfStatusText=StringFormat("%s %.1f/%.1f",(pct>=0?"CALM":"CUT"),totalPL,threshold);
   if(!hit) return false;

   string reason=(pct>=0)
      ?StringFormat("TARGET LOCK: Total %.2f >= Threshold %.2f (Target %.2f +%.1f%%)",totalPL,threshold,target,pct)
      :StringFormat("CUT LOSS: Total %.2f <= Threshold %.2f (Target %.2f %.1f%%)",totalPL,threshold,target,pct);

   CloseAll(); Sleep(300);
   SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
   ResetEntryStates();
   g_nfLocked=true; g_nfStatusText="STOP ENTRY";
   SendTelegram(StringFormat(
      "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
      "Mode    : <code>NEWS %s</code>\nAlasan  : <code>%s</code>\n"
      "P/L Open: <code>%.2f</code>\nTotal   : <code>%.2f</code>\nStatus  : <b>STOP ENTRY SAMPAI NEWS SELESAI</b>",
      ACCOUNT_LABEL,CHART_ID,(pct>=0?"WAIT CALM (+)":"WAIT CUT (-)"),reason,floatPL,totalPL));
   return true;
}

bool HandleNews_HalfExit(int bc,int sc)
{
   if(!g_nfHalfNotified)
   {
      g_nfHalfNotified=true;
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>NEWS HALF EXIT MODE</b>\nPosisi  : <code>B:%d S:%d</code>\n"
         "P/L Open: <code>%.2f</code>\nTP/Trail: <code>%.0f%%</code> dari settingan awal",
         ACCOUNT_LABEL,CHART_ID,bc,sc,GetTotalProfit(),NEWS_HALF_EXIT_PERCENT));
   }

   double halfRatio = NEWS_HALF_EXIT_PERCENT / 100.0;
   double totLot    = GetTotalLotAll();
   double bLot      = GetTotalLot(POSITION_TYPE_BUY);
   double sLot      = GetTotalLot(POSITION_TYPE_SELL);
   double totalPL   = GetTotalProfit();
   double bPL       = GetBasketProfit(POSITION_TYPE_BUY);
   double sPL       = GetBasketProfit(POSITION_TYPE_SELL);

   double halfGlobalTP = (Enable_TP_All_Profit && totLot>0)
      ? totLot*(TP_ALL_PROFIT*halfRatio)*(TickValue/TickSize)*PipPoint : 0;
   double halfBuyTP    = (Enable_TP_Global_Pips && bLot>0)
      ? bLot*(TP_GLOBAL_PIPS*halfRatio)*(TickValue/TickSize)*PipPoint  : 0;
   double halfSellTP   = (Enable_TP_Global_Pips && sLot>0)
      ? sLot*(TP_GLOBAL_PIPS*halfRatio)*(TickValue/TickSize)*PipPoint  : 0;
   double halfTrailGlobal = (Enable_Trailing_Global && totLot>0)
      ? totLot*(TRAILING_ACCUM_PIPS*halfRatio)*(TickValue/TickSize)*PipPoint : 0;

   g_nfStatusText=(halfGlobalTP>0)?StringFormat("HALF %.1f/%.1f",totalPL,halfGlobalTP):"HALF EXIT";

   if(BB_BlockExitGlobal()&&BB_BlockExitSide()) return false;

   if(halfGlobalTP>0 && totalPL>=halfGlobalTP)
   {
      CloseAll(); Sleep(300);
      SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
      ResetEntryStates();
      g_nfLocked=true; g_nfStatusText="STOP ENTRY";
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>NEWS HALF EXIT - GLOBAL TP</b>\n"
         "Target  : <code>%.2f (%.0f%% dari %.2f)</code>\nP/L     : <code>%.2f</code>\n"
         "STOP ENTRY SAMPAI NEWS SELESAI",
         ACCOUNT_LABEL,CHART_ID,halfGlobalTP,NEWS_HALF_EXIT_PERCENT,
         totLot*TP_ALL_PROFIT*(TickValue/TickSize)*PipPoint,totalPL));
      return true;
   }

   if(halfBuyTP>0 && bPL>=halfBuyTP && bc>0)
   {
      HandleSideTP(POSITION_TYPE_BUY); Sleep(200);
      SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>NEWS HALF EXIT - BUY TP</b>\n"
         "Target  : <code>%.2f (%.0f%% dari %.2f)</code>\nP/L Buy : <code>%.2f</code>",
         ACCOUNT_LABEL,CHART_ID,halfBuyTP,NEWS_HALF_EXIT_PERCENT,
         bLot*TP_GLOBAL_PIPS*(TickValue/TickSize)*PipPoint,bPL));
   }

   if(halfSellTP>0 && sPL>=halfSellTP && sc>0)
   {
      HandleSideTP(POSITION_TYPE_SELL); Sleep(200);
      SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>NEWS HALF EXIT - SELL TP</b>\n"
         "Target  : <code>%.2f (%.0f%% dari %.2f)</code>\nP/L Sell: <code>%.2f</code>",
         ACCOUNT_LABEL,CHART_ID,halfSellTP,NEWS_HALF_EXIT_PERCENT,
         sLot*TP_GLOBAL_PIPS*(TickValue/TickSize)*PipPoint,sPL));
   }

   if(Enable_Trailing_Global && halfTrailGlobal>0)
   {
      if(totalPL>=halfTrailGlobal && !Trailing_Active_Global)
      {
         Trailing_Active_Global=true; HighestProfit_Global=totalPL;
         double bL2=GetTotalLot(POSITION_TYPE_BUY), sL2=GetTotalLot(POSITION_TYPE_SELL);
         Global_NetLong=(bL2>=sL2);
         PricePeak_Global=Global_NetLong?SymbolInfoDouble(_Symbol,SYMBOL_BID):SymbolInfoDouble(_Symbol,SYMBOL_ASK);
         GV_Save("TrailingActiveGlobal",1); GV_Save("HighestProfitGlobal",totalPL);
         GV_Save("GlobalNetLong",Global_NetLong?1:0); GV_Save("PricePeakGlobal",PricePeak_Global);
      }
   }
   return false;
}

bool HandleNewsAction(int bc,int sc)
{
   if(!Enable_News_Filter||!g_nfStandbyMode||g_nfLocked) return false;
   if(bc+sc==0) return false;
   if(NEWS_ACTION_MODE==WAIT_CALM) return HandleNews_WaitCalm();
   if(NEWS_ACTION_MODE==HALF_EXIT) return HandleNews_HalfExit(bc,sc);
   return false;
}

bool BB_Init()
{
   g_bbHandle=INVALID_HANDLE; g_bbBlocked=false; g_bbState=0; g_bbPercent=50.0;
   g_pbArmed=false; g_pbDir=0; g_pbPeak=0;
   if(!Enable_BB_Filter) return true;
   if(BB_PERIOD<2) return false;
   if(BB_DEVIATION<=0) return false;
   if(BB_Shift<0) return false;
   if(BB_Lower_Percent>=BB_Upper_Percent) return false;
   if(BB_Pullback_Exit&&BB_Pullback_Layers<1) return false;
   g_bbHandle=iBands(_Symbol,BB_TF,BB_PERIOD,0,BB_DEVIATION,Signal_Price);
   if(g_bbHandle==INVALID_HANDLE) return false;
   return true;
}

void BB_Deinit()
{
   if(g_bbHandle!=INVALID_HANDLE){ IndicatorRelease(g_bbHandle); g_bbHandle=INVALID_HANDLE; }
}

double BB_GetPrice(int shift)
{
   if(shift==0)
   {
      double o=iOpen(_Symbol,BB_TF,0);
      double h=iHigh(_Symbol,BB_TF,0);
      double l=iLow(_Symbol,BB_TF,0);
      double c=SymbolInfoDouble(_Symbol,SYMBOL_BID);
      switch(Signal_Price)
      {
         case PRICE_OPEN:     return o;
         case PRICE_HIGH:     return MathMax(h,c);
         case PRICE_LOW:      return MathMin(l,c);
         case PRICE_MEDIAN:   return (h+l)/2.0;
         case PRICE_TYPICAL:  return (h+l+c)/3.0;
         case PRICE_WEIGHTED: return (h+l+2*c)/4.0;
         default:             return c;
      }
   }
   else
   {
      double o=iOpen(_Symbol,BB_TF,shift);
      double h=iHigh(_Symbol,BB_TF,shift);
      double l=iLow(_Symbol,BB_TF,shift);
      double c=iClose(_Symbol,BB_TF,shift);
      switch(Signal_Price)
      {
         case PRICE_OPEN:     return o;
         case PRICE_HIGH:     return h;
         case PRICE_LOW:      return l;
         case PRICE_MEDIAN:   return (h+l)/2.0;
         case PRICE_TYPICAL:  return (h+l+c)/3.0;
         case PRICE_WEIGHTED: return (h+l+2*c)/4.0;
         default:             return c;
      }
   }
}

void BB_Refresh()
{
   if(!Enable_BB_Filter||g_bbHandle==INVALID_HANDLE){ g_bbBlocked=false; g_bbState=0; return; }
   double up[], lo[];
   if(CopyBuffer(g_bbHandle,1,BB_Shift,1,up)!=1) return;
   if(CopyBuffer(g_bbHandle,2,BB_Shift,1,lo)!=1) return;
   double range=up[0]-lo[0];
   if(range<=0) return;
   double price=BB_GetPrice(BB_Shift);
   if(price<=0) return;
   g_bbPercent=(price-lo[0])/range*100.0;
   int st=0;
   if(g_bbPercent>=BB_Upper_Percent)      st=1;
   else if(g_bbPercent<=BB_Lower_Percent) st=-1;
   if(st!=g_bbState) g_bbState=st;
   g_bbBlocked=(st!=0);
}

bool BB_BlockLayers() { return (Enable_BB_Filter && g_bbBlocked); }

bool BB_BlockLayersSide(ENUM_POSITION_TYPE side)
{
   if(!BB_BlockLayers()) return false;
   if(!BB_Add_With_Trend) return true;
   if(g_bbState>0 && side==POSITION_TYPE_SELL)  return true;
   if(g_bbState<0 && side==POSITION_TYPE_BUY) return true;
   return false;
}

bool BB_BlockExitSide()
{
   if(!Enable_BB_Filter) return false;
   if(BB_Pullback_Exit)  return (g_pbArmed && g_bbState!=0);
   return (g_bbBlocked && BB_Stop_TP_Trailing);
}

bool BB_BlockExitGlobal()
{
   if(!Enable_BB_Filter) return false;
   if(BB_Pullback_Exit)  return false;
   return (g_bbBlocked && BB_Stop_TP_Trailing);
}

int DeletePendingSideNoGap(bool buySide)
{
   int n=0;
   for(int i=OrdersTotal()-1;i>=0;i--)
   {
      if(!OrdInfo.SelectByIndex(i)) continue;
      if(OrdInfo.Symbol()!=_Symbol||OrdInfo.Magic()!=MAGIC_NUMBER) continue;
      if(StringFind(OrdInfo.Comment(),"_GAP")>=0) continue;
      ENUM_ORDER_TYPE ot=OrdInfo.OrderType();
      bool isBuy =(ot==ORDER_TYPE_BUY_STOP||ot==ORDER_TYPE_BUY_LIMIT);
      bool isSell=(ot==ORDER_TYPE_SELL_STOP||ot==ORDER_TYPE_SELL_LIMIT);
      if(buySide&&!isBuy) continue;
      if(!buySide&&!isSell) continue;
      if(Trade.OrderDelete(OrdInfo.Ticket())) n++;
   }
   return n;
}

void BB_DeletePendingLayers(bool delBuySide,bool delSellSide)
{
   if(CountPendingOrders()==0) return;
   int delB=delBuySide ?DeletePendingSideNoGap(true) :0;
   int delS=delSellSide?DeletePendingSideNoGap(false):0;
   if(delB+delS==0) return;
   BuyEntryCount =MathMax(BuyEntryCount-delB,0);
   SellEntryCount=MathMax(SellEntryCount-delS,0);
   GV_Save("BuyEntryCount",BuyEntryCount); GV_Save("SellEntryCount",SellEntryCount);
}

void BB_PullbackTrack()
{
   if(!Enable_BB_Filter||!BB_Pullback_Exit){ g_pbArmed=false; return; }
   if(CountPositions(POSITION_TYPE_BUY)+CountPositions(POSITION_TYPE_SELL)==0)
   { g_pbArmed=false; g_pbDir=0; g_pbPeak=0; return; }

   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);

   if(g_bbState!=0 && (!g_pbArmed || g_bbState!=g_pbDir))
   {
      g_pbArmed=true; g_pbDir=g_bbState;
      g_pbPeak=(g_pbDir>0)?bid:ask;
      return;
   }
   if(!g_pbArmed) return;

   if(g_pbDir>0){ if(bid>g_pbPeak) g_pbPeak=bid; }
   else         { if(ask<g_pbPeak) g_pbPeak=ask; }
}

double BB_PullbackLayersNow()
{
   if(!g_pbArmed) return 0;
   double dist=GridBaseDist(); if(dist<=0) return 0;
   double pb=(g_pbDir>0)?(g_pbPeak-SymbolInfoDouble(_Symbol,SYMBOL_BID))
                        :(SymbolInfoDouble(_Symbol,SYMBOL_ASK)-g_pbPeak);
   return MathMax(pb,0)/dist;
}

bool BB_PullbackExit()
{
   if(!g_pbArmed) return false;
   if(BB_PullbackLayersNow()<MathMax(BB_Pullback_Layers,1)) return false;
   double pl=GetTotalProfit();
   if(pl<BB_Pullback_Min_Profit) return false;

   CloseAll(); Sleep(300);
   SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
   ResetEntryStates(); EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1);
   SendTelegram(StringFormat(
      "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\nStatus  : <b>PULLBACK EXIT (%s) - %d LAYER</b>\nP/L     : <code>%.2f</code>",
      ACCOUNT_LABEL,CHART_ID,(g_pbDir>0?"TREND UP":"TREND DOWN"),BB_Pullback_Layers,pl));
   return true;
}

bool NS_SessionEnded()
{
   datetime wib=ToWIB(TimeCurrent()); MqlDateTime w; TimeToStruct(wib,w);
   int nowOff=((w.hour*60+w.min)-ResetHour*60+1440)%1440;
   int endOff=((End_Hour*60+End_Minute)-ResetHour*60+1440)%1440;
   if(endOff==0) endOff=1439;
   return (nowOff>=endOff);
}

int NF_CountEventsInRange(datetime from,datetime to,datetime &first)
{
   int n=0; first=0;
   for(int i=0;i<g_nfEventCount;i++)
   {
      datetime t=g_nfEventTimes[i];
      if(t>=from && t<to){ n++; if(first==0||t<first) first=t; }
   }
   return n;
}

void NS_Save()
{
   GV_SaveBase("SkipDayStart",(double)g_skipDayStart);
   GV_SaveBase("SkipEvalFor",(double)g_skipEvalFor);
   GV_SaveBase("SkipSetOff",g_skipSetOff?1:0);
}

bool NS_IsSkipToday()
{
   return (g_skipDayStart!=0 && g_skipDayStart==GetTodayStartBrokerTime());
}

bool NS_IsSkipPending()
{
   return (g_skipDayStart!=0 && g_skipDayStart>GetTodayStartBrokerTime());
}

datetime NS_NextTradingDayStart(datetime curStart)
{
   datetime nxt=curStart+86400;
   for(int k=0;k<3;k++)
   {
      MqlDateTime d; TimeToStruct(ToWIB(nxt),d);
      if(d.day_of_week==0||d.day_of_week==6) nxt+=86400; else break;
   }
   return nxt;
}

void NS_Release()
{
   bool wasSet=g_skipSetOff;
   g_skipDayStart=0; g_skipSetOff=false; NS_Save();
   if(wasSet && EaOff) ExecuteEaOn();
}

bool NS_Evaluate(datetime nxt,bool skipToday)
{
   datetime nxtEnd=nxt+86400;
   bool useCal=(!(bool)MQLInfoInteger(MQL_TESTER) && !InpUseCsvFallback);

   if(skipToday && !NewsSkip_Consecutive)
   {
      if(NewsSkip_Notify)
         SendTelegram(StringFormat(
            "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
            "Status  : <b>HARI INI SKIP NEWS - BESOK EA ON (TANPA CEK)</b>",
            ACCOUNT_LABEL,CHART_ID));
      return true;
   }

   if(useCal)
   {
      int days=(int)((nxtEnd-TimeCurrent())/86400)+2;
      NF_LoadEvents(MathMax(days,2));
   }
   else if(!g_nfCsvLoaded) NewsFilterInit();

   datetime first=0;
   int cnt=NF_CountEventsInRange(nxt,nxtEnd,first);

   if(cnt==0 && useCal && g_nfEventCount==0 && g_skipTries<3)
   {
      g_skipTries++;
      g_skipNextTry=TimeCurrent()+60;
      return false;
   }
   g_skipTries=0;

   string rangeTxt=StringFormat("%s s/d %s WIB",
      TimeToString(ToWIB(nxt),TIME_DATE|TIME_MINUTES),
      TimeToString(ToWIB(nxtEnd),TIME_DATE|TIME_MINUTES));

   if(cnt>0)
   {
      g_skipDayStart=nxt;
      g_skipSetOff=g_skipSetOff;
      if(NewsSkip_Notify)
         SendTelegram(StringFormat(
            "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
            "Cek News: <code>%s</code>\nNews    : <code>%d event (pertama %s WIB)</code>\n"
            "Status  : <b>ADA NEWS - EA OFF SELAMA HARI ITU, ON LAGI JAM %02d:00 WIB BERIKUTNYA</b>",
            ACCOUNT_LABEL,CHART_ID,rangeTxt,cnt,
            TimeToString(ToWIB(first),TIME_DATE|TIME_MINUTES),ResetHour));
   }
   else
   {
      if(NewsSkip_Notify)
         SendTelegram(StringFormat(
            "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
            "Cek News: <code>%s</code>\nStatus  : <b>NEWS CLEAR - EA TETAP ON</b>",
            ACCOUNT_LABEL,CHART_ID,rangeTxt));
   }
   return true;
}

void NewsSkip_Update()
{
   if(!Enable_News_Skip_Day || !Enable_News_Filter)
   {
      if(g_skipSetOff || g_skipDayStart!=0) NS_Release();
      return;
   }

   datetime curStart=GetTodayStartBrokerTime();

   if(g_skipDayStart!=0 && curStart>g_skipDayStart) NS_Release();

   datetime nxt=NS_NextTradingDayStart(curStart);

   if(g_skipEvalFor!=nxt && NS_SessionEnded() && TimeCurrent()>=g_skipNextTry)
   {
      bool skipNow=NS_IsSkipToday();
      if(NS_Evaluate(nxt,skipNow))
      {
         g_skipEvalFor=nxt;
         NS_Save();
      }
   }

   if(NS_IsSkipToday() && !EaOff)
   {
      g_skipSetOff=true; NS_Save();
      ExecuteEaOff();
   }
}

int OnInit()
{
   if(CHART_ID<1) return INIT_PARAMETERS_INCORRECT;
   if(Enable_Max_Lot&&MAX_LOT<BASE_LOT) return INIT_PARAMETERS_INCORRECT;
   if(GRID_DISTANCE<1) return INIT_PARAMETERS_INCORRECT;
   if(MAX_GRID_GROWTH_PERCENT<0)
   {
      Print("Setting tidak valid: MAX_GRID_GROWTH_PERCENT tidak boleh negatif (sekarang ",DoubleToString(MAX_GRID_GROWTH_PERCENT,2),").");
      return INIT_PARAMETERS_INCORRECT;
   }
   if(GRID_MULTIPLIER_PERCENT<0)
   {
      Print("Setting tidak valid: GRID_MULTIPLIER_PERCENT tidak boleh negatif (sekarang ",DoubleToString(GRID_MULTIPLIER_PERCENT,2),").");
      return INIT_PARAMETERS_INCORRECT;
   }

   if(Quarter_Days_Before_End<0)
   {
      Print("Setting tidak valid: Quarter_Days_Before_End tidak boleh negatif (sekarang ",Quarter_Days_Before_End,").");
      return INIT_PARAMETERS_INCORRECT;
   }

   if(Quarter_Days_After_Start<0)
   {
      Print("Setting tidak valid: Quarter_Days_After_Start tidak boleh negatif (sekarang ",Quarter_Days_After_Start,").");
      return INIT_PARAMETERS_INCORRECT;
   }

   double sm=GV_LoadMagic("CurrentMagicNumber",0);
   MAGIC_NUMBER=(sm>0)?(ulong)sm:GenerateRandomMagic();
   if(sm<=0) GV_SaveMagic("CurrentMagicNumber",(double)MAGIC_NUMBER);
   Trade.SetExpertMagicNumber(MAGIC_NUMBER);
   Trade.SetDeviationInPoints(30);
   Trade.SetTypeFilling(ORDER_FILLING_IOC);
   Trade.SetAsyncMode(false);
   Digits_  =(int)SymbolInfoInteger(_Symbol,SYMBOL_DIGITS);
   TickSize =SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_SIZE);
   TickValue=SymbolInfoDouble(_Symbol,SYMBOL_TRADE_TICK_VALUE);
   PipPoint =(Digits_==5||Digits_==3)?10.0*TickSize:TickSize;
   MAX_LEVEL_EFFECTIVE=MathMax(MAX_MULTIPLIER_LEVEL,1)*MathMax(ENTRIES_PER_MULTIPLIER,1);

   g_atrBarTime=0; g_atrValue=0.0; g_atrDist=0.0;
   if(UseATRGrid)
   {
      atrHandle = iATR(_Symbol, AtrTF, AtrPeriod);
      if(atrHandle == INVALID_HANDLE)
      {
         Print("Gagal membuat ATR handle untuk Grid Distance!");
         return(INIT_FAILED);
      }
   }

   DD_Locked          =(bool)(int)GV_Load("DD_Locked");
   DD_LockedDate      =(datetime)GV_Load("DD_LockedDate");
   DT_Locked          =(bool)(int)GV_Load("DT_Locked");
   DT_LockedDate      =(datetime)GV_Load("DT_LockedDate");
   DT_Notified        =(bool)(int)GV_Load("DT_Notified");
   DT_PostTargetProfit=GV_Load("DT_PostTP");
   ProfitAtTargetHit  =GV_Load("ProfitAtTargetHit");
   DT_Covering        =(bool)(int)GV_Load("DT_Covering");
   InitialEntryDone   =(bool)(int)GV_Load("InitialDone");
   BuyEntryCount      =(int)GV_Load("BuyEntryCount");
   SellEntryCount     =(int)GV_Load("SellEntryCount");
   MaxDD_Percent      =GV_LoadBase("MaxDD_Percent",0);
   MaxDD_Money        =GV_LoadBase("MaxDD_Money",0);
   TG_LastUpdateID    =(long)GV_LoadBase("TG_LastUpdateID",0);
   LastResetDay       =(int)GV_LoadBase("LastResetDay",-1);
   LoadWeeklyStats();
   datetime wib=ToWIB(TimeCurrent()); MqlDateTime w; TimeToStruct(wib,w);
   if(w.day_of_week>=1&&w.day_of_week<=5)
   {
      int offset=w.day_of_week-1;
      datetime mondayDate=wib-offset*86400; MqlDateTime mm; TimeToStruct(mondayDate,mm);
      mm.hour=0; mm.min=0; mm.sec=0; datetime mondayNorm=StructToTime(mm);
      if(WeekMondayDate==0){ WeekMondayDate=mondayNorm; GV_SaveBase("WeekMondayDate",(double)WeekMondayDate); }
      else if(mondayNorm!=WeekMondayDate){ ResetWeeklyStats(); WeekMondayDate=mondayNorm; GV_SaveBase("WeekMondayDate",(double)WeekMondayDate); }
   }
   SyncDone          =(bool)(int)GV_Load("SyncDone");
   EaActiveNotifSent =(bool)(int)GV_Load("EaActiveNotifSent");
   EaOff             =(bool)(int)GV_Load("EaOff");
   TF_SafeHold       =(bool)(int)GV_Load("TF_SafeHold");
   LockedUntilNextDay=(bool)(int)GV_Load("LockedUntilNextDay");
   Trailing_Active_Buy   =(bool)(int)GV_Load("TrailingActiveBuy");
   Trailing_Active_Sell  =(bool)(int)GV_Load("TrailingActiveSell");
   Trailing_Active_Global=(bool)(int)GV_Load("TrailingActiveGlobal");
   HighestProfit_Buy    =GV_Load("HighestProfitBuy");
   HighestProfit_Sell   =GV_Load("HighestProfitSell");
   HighestProfit_Global =GV_Load("HighestProfitGlobal");
   PricePeak_Buy    =GV_Load("PricePeakBuy");
   PricePeak_Sell   =GV_Load("PricePeakSell");
   PricePeak_Global =GV_Load("PricePeakGlobal");
   Global_NetLong   =(bool)(int)GV_Load("GlobalNetLong",1);
   g_skipDayStart=(datetime)GV_LoadBase("SkipDayStart",0);
   g_skipEvalFor =(datetime)GV_LoadBase("SkipEvalFor",0);
   g_skipSetOff  =(bool)(int)GV_LoadBase("SkipSetOff",0);
   g_skipNextTry =0;
   g_skipTries   =0;
   SyncClosedProfitFromHistory();
   SyncAllTimeProfit();
   NewsFilterInit();
   if(!BB_Init()) return INIT_PARAMETERS_INCORRECT;
   return INIT_SUCCEEDED;
}

void OnDeinit(const int reason)
{
   BB_Deinit();
   if(atrHandle != INVALID_HANDLE) IndicatorRelease(atrHandle);
   ObjectsDeleteAll(0,PFX);
}

double GetDailyClosedProfit() { return StatBuyClosedProfit+StatSellClosedProfit; }

bool CheckDailyTarget()
{
   if(!Enable_Daily_Target) return false;
   double cp=GetDailyClosedProfit();
   if(cp>=DAILY_PROFIT_TARGET&&!DT_Locked)
   {
      DT_Locked=true; DT_LockedDate=TimeCurrent();
      GV_Save("DT_Locked",1); GV_Save("DT_LockedDate",(double)DT_LockedDate);
      ProfitAtTargetHit=cp; GV_Save("ProfitAtTargetHit",cp);
   }
   return (cp>=DAILY_PROFIT_TARGET&&DT_Locked);
}

void TryCoverFloatingAfterTarget()
{
   double floatP=GetTotalProfit(); int totalPos=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
      if(PosInfo.SelectByIndex(i)&&PosInfo.Symbol()==_Symbol&&PosInfo.Magic()==MAGIC_NUMBER) totalPos++;
   if(totalPos>0)
   {
      SyncDone=false; GV_Save("SyncDone",0);
      if(DT_PostTargetProfit+floatP>=0)
      {
         DT_Covering=true; GV_Save("DT_Covering",1); CloseAll(); Sleep(300);
         SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
         ResetEntryStates(); EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1);
      }
      return;
   }
   if(!SyncDone){ SyncClosedProfitFromHistory(); SyncAllTimeProfit(); SyncDone=true; GV_Save("SyncDone",1); }
   UpdateWeeklyProfit();
   double fp=GetDailyClosedProfit(), bal=AccountInfoDouble(ACCOUNT_BALANCE);
   if(fp>=DAILY_PROFIT_TARGET)
   {
      if(!LockedUntilNextDay){ LockedUntilNextDay=true; GV_Save("LockedUntilNextDay",1); }
      if(!DT_Notified){ DT_Notified=true; GV_Save("DT_Notified",1); ShowTargetSuccess(fp); SendEaReport(bal,fp,"TARGET SUCCESS"); }
      else ShowTargetSuccess(fp);
   }
   else
   {
      HideTargetSuccess();
      DT_Locked=false; DT_LockedDate=0; DT_Notified=false; DT_PostTargetProfit=0;
      ProfitAtTargetHit=0; DT_Covering=false; SyncDone=false; EaActiveNotifSent=true; LockedUntilNextDay=false;
      GV_Save("DT_Locked",0); GV_Save("DT_LockedDate",0); GV_Save("DT_Notified",0);
      GV_Save("DT_PostTP",0); GV_Save("ProfitAtTargetHit",0); GV_Save("DT_Covering",0);
      GV_Save("SyncDone",0); GV_Save("EaActiveNotifSent",1); GV_Save("LockedUntilNextDay",0);
   }
}

bool CheckMaxDrawdown()
{
   if(!Enable_Max_Drawdown||DD_Locked) return false;
   double bal=AccountInfoDouble(ACCOUNT_BALANCE); if(bal<=0) return false;
   double fl=GetMagicFloatingLoss(); bool hit=false;
   if(TYPE_DD_LOGIC==DD_BY_PERCENT){ double dd=(fl/bal)*100.0; hit=(dd>=MAX_DRAWDOWN); } else hit=(fl>=MAX_DRAWDOWN);
   if(hit)
   {
      CloseAll(); Sleep(300); SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
      ResetEntryStates(); EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1);
      if(DD_ACTION_MODE==CLOSE_STOP_ENTRY)
      { DD_Locked=true; DD_LockedDate=TimeCurrent(); GV_Save("DD_Locked",1); GV_Save("DD_LockedDate",(double)DD_LockedDate); LockedUntilNextDay=true; GV_Save("LockedUntilNextDay",1); }
      return true;
   }
   return false;
}

void CheckTrailingStop()
{
   if(!Enable_Trailing&&!Enable_Trailing_Global) return;
   bool blkSide=BB_BlockExitSide(), blkGlob=BB_BlockExitGlobal();
   if(blkSide&&blkGlob) return;
   double totalProfit=GetTotalProfit(); double totalLot=GetTotalLotAll();
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID); double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   if(Enable_Trailing_Global&&!blkGlob)
   {
      double triggerGlobal=totalLot*TRAILING_ACCUM_PIPS*(TickValue/TickSize)*PipPoint;
      if(totalProfit>=triggerGlobal&&totalLot>0)
      {
         if(!Trailing_Active_Global)
         {
            Trailing_Active_Global=true; HighestProfit_Global=totalProfit;
            double bLot=GetTotalLot(POSITION_TYPE_BUY), sLot=GetTotalLot(POSITION_TYPE_SELL);
            Global_NetLong=(bLot>=sLot); PricePeak_Global=Global_NetLong?bid:ask;
            GV_Save("TrailingActiveGlobal",1); GV_Save("HighestProfitGlobal",totalProfit);
            GV_Save("GlobalNetLong",Global_NetLong?1:0); GV_Save("PricePeakGlobal",PricePeak_Global);
            Trailing_Active_Buy=false; Trailing_Active_Sell=false; HighestProfit_Buy=0; HighestProfit_Sell=0;
            GV_Save("TrailingActiveBuy",0); GV_Save("TrailingActiveSell",0); GV_Save("HighestProfitBuy",0); GV_Save("HighestProfitSell",0);
         }
      }
      if(Trailing_Active_Global)
      {
         if(totalProfit>HighestProfit_Global){ HighestProfit_Global=totalProfit; GV_Save("HighestProfitGlobal",totalProfit); }
         if(Global_NetLong){ if(bid>PricePeak_Global){ PricePeak_Global=bid; GV_Save("PricePeakGlobal",PricePeak_Global); } }
         else{ if(ask<PricePeak_Global||PricePeak_Global==0){ PricePeak_Global=ask; GV_Save("PricePeakGlobal",PricePeak_Global); } }
         double stepPrice=TRAILING_STEP_PIPS*PipPoint;
         bool hit=Global_NetLong?((PricePeak_Global-bid)>=stepPrice):((ask-PricePeak_Global)>=stepPrice);
         if(hit){ CloseAll(); Sleep(300); SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit(); ResetEntryStates(); EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1); return; }
         return;
      }
   }
   if(!Enable_Trailing||blkSide) return;
   int bc=CountPositions(POSITION_TYPE_BUY);
   if(bc>0)
   {
      double bP=GetBasketProfit(POSITION_TYPE_BUY), bL=GetTotalLot(POSITION_TYPE_BUY);
      double tri=bL*TRAILING_TRIGGER_PIPS*(TickValue/TickSize)*PipPoint;
      if(!Trailing_Active_Buy&&bP>=tri){ Trailing_Active_Buy=true; HighestProfit_Buy=bP; PricePeak_Buy=bid; GV_Save("TrailingActiveBuy",1); GV_Save("HighestProfitBuy",bP); GV_Save("PricePeakBuy",bid); }
      if(Trailing_Active_Buy)
      {
         if(bP>HighestProfit_Buy){ HighestProfit_Buy=bP; GV_Save("HighestProfitBuy",bP); }
         if(bid>PricePeak_Buy){ PricePeak_Buy=bid; GV_Save("PricePeakBuy",bid); }
         if((PricePeak_Buy-bid)>=TRAILING_STEP_PIPS*PipPoint)
         { HandleSideTP(POSITION_TYPE_BUY); Trailing_Active_Buy=false; HighestProfit_Buy=0; PricePeak_Buy=0; GV_Save("TrailingActiveBuy",0); GV_Save("HighestProfitBuy",0); GV_Save("PricePeakBuy",0); }
      }
   }
   else if(Trailing_Active_Buy){ Trailing_Active_Buy=false; HighestProfit_Buy=0; PricePeak_Buy=0; GV_Save("TrailingActiveBuy",0); GV_Save("HighestProfitBuy",0); GV_Save("PricePeakBuy",0); }
   int sc=CountPositions(POSITION_TYPE_SELL);
   if(sc>0)
   {
      double sP=GetBasketProfit(POSITION_TYPE_SELL), sL=GetTotalLot(POSITION_TYPE_SELL);
      double tri=sL*TRAILING_TRIGGER_PIPS*(TickValue/TickSize)*PipPoint;
      if(!Trailing_Active_Sell&&sP>=tri){ Trailing_Active_Sell=true; HighestProfit_Sell=sP; PricePeak_Sell=ask; GV_Save("TrailingActiveSell",1); GV_Save("HighestProfitSell",sP); GV_Save("PricePeakSell",ask); }
      if(Trailing_Active_Sell)
      {
         if(sP>HighestProfit_Sell){ HighestProfit_Sell=sP; GV_Save("HighestProfitSell",sP); }
         if(ask<PricePeak_Sell||PricePeak_Sell==0){ PricePeak_Sell=ask; GV_Save("PricePeakSell",ask); }
         if((ask-PricePeak_Sell)>=TRAILING_STEP_PIPS*PipPoint)
         { HandleSideTP(POSITION_TYPE_SELL); Trailing_Active_Sell=false; HighestProfit_Sell=0; PricePeak_Sell=0; GV_Save("TrailingActiveSell",0); GV_Save("HighestProfitSell",0); GV_Save("PricePeakSell",0); }
      }
   }
   else if(Trailing_Active_Sell){ Trailing_Active_Sell=false; HighestProfit_Sell=0; PricePeak_Sell=0; GV_Save("TrailingActiveSell",0); GV_Save("HighestProfitSell",0); GV_Save("PricePeakSell",0); }
}

int CountPositions(ENUM_POSITION_TYPE t)
{
   int n=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
      if(PosInfo.SelectByIndex(i)&&PosInfo.Symbol()==_Symbol&&PosInfo.Magic()==MAGIC_NUMBER&&PosInfo.PositionType()==t) n++;
   return n;
}

int CountPendingOrders()
{
   int n=0;
   for(int i=OrdersTotal()-1;i>=0;i--)
      if(OrdInfo.SelectByIndex(i)&&OrdInfo.Symbol()==_Symbol&&OrdInfo.Magic()==MAGIC_NUMBER) n++;
   return n;
}

double GetTotalLot(ENUM_POSITION_TYPE t)
{
   double v=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
      if(PosInfo.SelectByIndex(i)&&PosInfo.Symbol()==_Symbol&&PosInfo.Magic()==MAGIC_NUMBER&&PosInfo.PositionType()==t) v+=PosInfo.Volume();
   return v;
}

double GetTotalLotAll()
{
   double v=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
      if(PosInfo.SelectByIndex(i)&&PosInfo.Symbol()==_Symbol&&PosInfo.Magic()==MAGIC_NUMBER) v+=PosInfo.Volume();
   return v;
}

double GetBasketProfit(ENUM_POSITION_TYPE t)
{
   double p=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
      if(PosInfo.SelectByIndex(i)&&PosInfo.Symbol()==_Symbol&&PosInfo.Magic()==MAGIC_NUMBER&&PosInfo.PositionType()==t)
         p+=PosInfo.Profit()+PosInfo.Swap()+PosInfo.Commission();
   return p;
}

double GetTotalProfit()
{
   double p=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
      if(PosInfo.SelectByIndex(i)&&PosInfo.Symbol()==_Symbol&&PosInfo.Magic()==MAGIC_NUMBER)
         p+=PosInfo.Profit()+PosInfo.Swap()+PosInfo.Commission();
   return p;
}

bool HasOrderType(ENUM_ORDER_TYPE t)
{
   for(int i=OrdersTotal()-1;i>=0;i--)
      if(OrdInfo.SelectByIndex(i)&&OrdInfo.Symbol()==_Symbol&&OrdInfo.Magic()==MAGIC_NUMBER&&OrdInfo.OrderType()==t) return true;
   return false;
}

void DeleteAllPending()
{
   for(int i=OrdersTotal()-1;i>=0;i--)
      if(OrdInfo.SelectByIndex(i)&&OrdInfo.Symbol()==_Symbol&&OrdInfo.Magic()==MAGIC_NUMBER) Trade.OrderDelete(OrdInfo.Ticket());
}

void DeletePendingBuySide()
{
   for(int i=OrdersTotal()-1;i>=0;i--)
      if(OrdInfo.SelectByIndex(i)&&OrdInfo.Symbol()==_Symbol&&OrdInfo.Magic()==MAGIC_NUMBER)
         if(OrdInfo.OrderType()==ORDER_TYPE_BUY_STOP||OrdInfo.OrderType()==ORDER_TYPE_BUY_LIMIT) Trade.OrderDelete(OrdInfo.Ticket());
}

void DeletePendingSellSide()
{
   for(int i=OrdersTotal()-1;i>=0;i--)
      if(OrdInfo.SelectByIndex(i)&&OrdInfo.Symbol()==_Symbol&&OrdInfo.Magic()==MAGIC_NUMBER)
         if(OrdInfo.OrderType()==ORDER_TYPE_SELL_STOP||OrdInfo.OrderType()==ORDER_TYPE_SELL_LIMIT) Trade.OrderDelete(OrdInfo.Ticket());
}

#define FASTCLOSE_MAX_WAIT_MS  2000
#define FASTCLOSE_POLL_MS      10
#define FASTCLOSE_RESEND_MS    250

int CollectTickets(int sideFilter,ulong &tk[])
{
   double vol[];
   int n=0;
   ArrayResize(tk,0);
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!PosInfo.SelectByIndex(i)) continue;
      if(PosInfo.Symbol()!=_Symbol||PosInfo.Magic()!=MAGIC_NUMBER) continue;
      if(sideFilter>=0&&(int)PosInfo.PositionType()!=sideFilter) continue;
      ArrayResize(tk,n+1); ArrayResize(vol,n+1);
      tk[n]=PosInfo.Ticket(); vol[n]=PosInfo.Volume(); n++;
   }
   for(int a=1;a<n;a++)
   {
      ulong kt=tk[a]; double kv=vol[a]; int b=a-1;
      while(b>=0&&vol[b]<kv){ tk[b+1]=tk[b]; vol[b+1]=vol[b]; b--; }
      tk[b+1]=kt; vol[b+1]=kv;
   }
   return n;
}

void FastClose(int sideFilter,bool withPending)
{
   ulong tk[];
   int n=CollectTickets(sideFilter,tk);
   int pend=withPending?CountPendingOrders():0;
   if(n==0&&pend==0) return;

   Trade.SetAsyncMode(true);
   for(int i=0;i<n;i++) Trade.PositionClose(tk[i]);
   if(pend>0) DeleteAllPending();

   uint t0=GetTickCount();
   uint lastSend=t0;
   bool done=false;
   while(!IsStopped()&&(int)(GetTickCount()-t0)<FASTCLOSE_MAX_WAIT_MS)
   {
      Sleep(FASTCLOSE_POLL_MS);
      n=CollectTickets(sideFilter,tk);
      pend=withPending?CountPendingOrders():0;
      if(n==0&&pend==0){ done=true; break; }
      if((int)(GetTickCount()-lastSend)>=FASTCLOSE_RESEND_MS)
      {
         lastSend=GetTickCount();
         for(int i=0;i<n;i++) Trade.PositionClose(tk[i]);
         if(pend>0) DeleteAllPending();
      }
   }
   Trade.SetAsyncMode(false);
   if(!done) LastErrorTime=TimeCurrent();
}

void CloseSide(ENUM_POSITION_TYPE t)
{
   FastClose((int)t,false);
}

void CloseAll()
{
   FastClose(-1,true);
}

double GetLastEntryPrice(ENUM_POSITION_TYPE t)
{
   double lastPrice=0; datetime lastTime=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!PosInfo.SelectByIndex(i)) continue;
      if(PosInfo.Symbol()!=_Symbol) continue;
      if(PosInfo.Magic()!=MAGIC_NUMBER) continue;
      if(PosInfo.PositionType()!=t) continue;
      datetime openTime=(datetime)PosInfo.Time();
      if(openTime>=lastTime){ lastTime=openTime; lastPrice=PosInfo.PriceOpen(); }
   }
   return lastPrice;
}

void GetSideExtremes(ENUM_POSITION_TYPE t,double &hi,double &lo)
{
   hi=0; lo=0;
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!PosInfo.SelectByIndex(i)) continue;
      if(PosInfo.Symbol()!=_Symbol||PosInfo.Magic()!=MAGIC_NUMBER||PosInfo.PositionType()!=t) continue;
      double p=PosInfo.PriceOpen();
      if(hi==0||p>hi) hi=p;
      if(lo==0||p<lo) lo=p;
   }
}

double GridMinGap()
{
   return GridBaseDist()*0.5;
}

bool LevelOccupied(ENUM_POSITION_TYPE side,double price)
{
   double gap=GridMinGap();
   for(int i=PositionsTotal()-1;i>=0;i--)
   {
      if(!PosInfo.SelectByIndex(i)) continue;
      if(PosInfo.Symbol()!=_Symbol||PosInfo.Magic()!=MAGIC_NUMBER||PosInfo.PositionType()!=side) continue;
      if(MathAbs(PosInfo.PriceOpen()-price)<gap) return true;
   }
   for(int i=OrdersTotal()-1;i>=0;i--)
   {
      if(!OrdInfo.SelectByIndex(i)) continue;
      if(OrdInfo.Symbol()!=_Symbol||OrdInfo.Magic()!=MAGIC_NUMBER) continue;
      ENUM_ORDER_TYPE ot=OrdInfo.OrderType();
      bool isBuy =(ot==ORDER_TYPE_BUY_STOP||ot==ORDER_TYPE_BUY_LIMIT);
      bool isSell=(ot==ORDER_TYPE_SELL_STOP||ot==ORDER_TYPE_SELL_LIMIT);
      if(side==POSITION_TYPE_BUY&&!isBuy) continue;
      if(side==POSITION_TYPE_SELL&&!isSell) continue;
      if(MathAbs(OrdInfo.PriceOpen()-price)<gap) return true;
   }
   return false;
}

void CleanOverlapPending(ENUM_POSITION_TYPE side)
{
   double gap=GridMinGap();
   ulong  tk[]; double pr[]; bool del[]; bool isGapArr[];
   int n=0;
   for(int i=OrdersTotal()-1;i>=0;i--)
   {
      if(!OrdInfo.SelectByIndex(i)) continue;
      if(OrdInfo.Symbol()!=_Symbol||OrdInfo.Magic()!=MAGIC_NUMBER) continue;
      ENUM_ORDER_TYPE ot=OrdInfo.OrderType();
      bool isBuy =(ot==ORDER_TYPE_BUY_STOP||ot==ORDER_TYPE_BUY_LIMIT);
      bool isSell=(ot==ORDER_TYPE_SELL_STOP||ot==ORDER_TYPE_SELL_LIMIT);
      if(side==POSITION_TYPE_BUY&&!isBuy) continue;
      if(side==POSITION_TYPE_SELL&&!isSell) continue;
      ArrayResize(tk,n+1); ArrayResize(pr,n+1); ArrayResize(del,n+1); ArrayResize(isGapArr,n+1);
      tk[n]=OrdInfo.Ticket(); pr[n]=OrdInfo.PriceOpen(); del[n]=false;
      isGapArr[n]=(StringFind(OrdInfo.Comment(),"_GAP")>=0);
      n++;
   }
   if(n==0) return;
   for(int a=0;a<n;a++)
   {
      if(isGapArr[a]) continue;
      for(int j=PositionsTotal()-1;j>=0;j--)
      {
         if(!PosInfo.SelectByIndex(j)) continue;
         if(PosInfo.Symbol()!=_Symbol||PosInfo.Magic()!=MAGIC_NUMBER||PosInfo.PositionType()!=side) continue;
         if(MathAbs(PosInfo.PriceOpen()-pr[a])<gap){ del[a]=true; break; }
      }
   }
   for(int a=0;a<n;a++)
   {
      if(del[a]||isGapArr[a]) continue;
      for(int b=0;b<n;b++)
      {
         if(b==a||del[b]) continue;
         if(isGapArr[b]) continue;
         if(tk[b]<tk[a]&&MathAbs(pr[b]-pr[a])<gap){ del[a]=true; break; }
      }
   }
   int removed=0;
   for(int a=0;a<n;a++)
      if(del[a]&&!isGapArr[a]&&Trade.OrderDelete(tk[a])) removed++;
   if(removed>0)
   {
      if(side==POSITION_TYPE_BUY){ BuyEntryCount=MathMax(BuyEntryCount-removed,0); GV_Save("BuyEntryCount",BuyEntryCount); }
      else{ SellEntryCount=MathMax(SellEntryCount-removed,0); GV_Save("SellEntryCount",SellEntryCount); }
   }
}

bool OpenMarketWithRetry(ENUM_POSITION_TYPE t, double lot, int maxRetry=3)
{
   lot=NormalizeLot(lot);
   for(int attempt=1;attempt<=maxRetry;attempt++)
   {
      bool ok=false;
      if(t==POSITION_TYPE_BUY){ double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK); ok=Trade.Buy(lot,_Symbol,ask,0,0,EA_COMMENT); }
      else{ double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID); ok=Trade.Sell(lot,_Symbol,bid,0,0,EA_COMMENT); }
      if(ok) return true;
      Sleep(300);
   }
   LastErrorTime=TimeCurrent(); return false;
}

bool IsPriceValidForPending(ENUM_ORDER_TYPE orderType, double price)
{
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK); double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   long stopLvInt=(long)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
   double pt=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   double minDist=MathMax((double)stopLvInt,1.0)*pt;
   if(orderType==ORDER_TYPE_BUY_STOP)   return (price>ask+minDist);
   if(orderType==ORDER_TYPE_BUY_LIMIT)  return (price<ask-minDist);
   if(orderType==ORDER_TYPE_SELL_STOP)  return (price<bid-minDist);
   if(orderType==ORDER_TYPE_SELL_LIMIT) return (price>bid+minDist);
   return false;
}

bool PlaceLevelOrder(ENUM_POSITION_TYPE side,double lvl,int lotCnt,bool stopOnly,bool isGap=false)
{
   if(TimeCurrent()-g_lastPendFail<3) return false;
   lvl=NormalizeDouble(lvl,Digits_);
   if(LevelOccupied(side,lvl)) return false;
   bool isBuy=(side==POSITION_TYPE_BUY);
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);
   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   long stopLvInt=(long)SymbolInfoInteger(_Symbol,SYMBOL_TRADE_STOPS_LEVEL);
   double pt=SymbolInfoDouble(_Symbol,SYMBOL_POINT);
   double minDist=MathMax((double)stopLvInt,1.0)*pt;

   double refPrice=isBuy?ask:bid;
   if(MathAbs(lvl-refPrice)<=minDist)
   {
      double lotM=NormalizeLot(CalcLotForLevel(lotCnt+1));
      return OpenMarketWithRetry(side,lotM,1);
   }

   ENUM_ORDER_TYPE ot;
   if(isBuy) ot=(lvl>ask)?ORDER_TYPE_BUY_STOP:ORDER_TYPE_BUY_LIMIT;
   else      ot=(lvl<bid)?ORDER_TYPE_SELL_STOP:ORDER_TYPE_SELL_LIMIT;
   if(stopOnly&&(ot==ORDER_TYPE_BUY_LIMIT||ot==ORDER_TYPE_SELL_LIMIT)) return false;
   if(!IsPriceValidForPending(ot,lvl)) return false;
   double lot=NormalizeLot(CalcLotForLevel(lotCnt+1));
   string cmt=isGap?(EA_COMMENT+"_GAP"):EA_COMMENT;
   bool ok=false;
   if(ot==ORDER_TYPE_BUY_STOP)        ok=Trade.BuyStop(lot,lvl,_Symbol,0,0,ORDER_TIME_GTC,0,cmt);
   else if(ot==ORDER_TYPE_BUY_LIMIT)  ok=Trade.BuyLimit(lot,lvl,_Symbol,0,0,ORDER_TIME_GTC,0,cmt);
   else if(ot==ORDER_TYPE_SELL_STOP)  ok=Trade.SellStop(lot,lvl,_Symbol,0,0,ORDER_TIME_GTC,0,cmt);
   else if(ot==ORDER_TYPE_SELL_LIMIT) ok=Trade.SellLimit(lot,lvl,_Symbol,0,0,ORDER_TIME_GTC,0,cmt);
   if(!ok) g_lastPendFail=TimeCurrent();
   return ok;
}

void OpenInitial()
{
   double lot=NormalizeLot(BASE_LOT);
   if(!OpenMarketWithRetry(POSITION_TYPE_BUY,lot)) return;
   Sleep(150);
   BuyEntryCount=1; GV_Save("BuyEntryCount",1);
   InitialEntryDone=true; GV_Save("InitialDone",1);
   if(!OpenMarketWithRetry(POSITION_TYPE_SELL,lot)) return;
   Sleep(150);
   SellEntryCount=1; GV_Save("SellEntryCount",1);
   if(!BB_BlockLayersSide(POSITION_TYPE_BUY))  ManageBuySideGrid();
   if(!BB_BlockLayersSide(POSITION_TYPE_SELL)) ManageSellSideGrid();
}

void GapReset(ENUM_POSITION_TYPE side)
{
   if(side==POSITION_TYPE_BUY){ g_gapActBuy=false; g_gapResBuy=0; g_gapLeftBuy=0; }
   else{ g_gapActSell=false; g_gapResSell=0; g_gapLeftSell=0; }
}

void GapTrackSide(ENUM_POSITION_TYPE side,double bid,double ask)
{
   if(side==POSITION_TYPE_BUY)
   {
      if(!g_gapActBuy){ g_gapActBuy=true; g_gapMaxBuy=bid; g_gapMinBuy=ask; }
      else{ if(bid>g_gapMaxBuy) g_gapMaxBuy=bid; if(ask<g_gapMinBuy) g_gapMinBuy=ask; }
   }
   else
   {
      if(!g_gapActSell){ g_gapActSell=true; g_gapMaxSell=bid; g_gapMinSell=ask; }
      else{ if(bid>g_gapMaxSell) g_gapMaxSell=bid; if(ask<g_gapMinSell) g_gapMinSell=ask; }
   }
}

void GapTrack()
{
   bool trackBuy  = BB_BlockLayersSide(POSITION_TYPE_BUY);
   bool trackSell = BB_BlockLayersSide(POSITION_TYPE_SELL);

   if(CountPositions(POSITION_TYPE_BUY)==0)  GapReset(POSITION_TYPE_BUY);
   if(CountPositions(POSITION_TYPE_SELL)==0) GapReset(POSITION_TYPE_SELL);

   double bid=SymbolInfoDouble(_Symbol,SYMBOL_BID);
   double ask=SymbolInfoDouble(_Symbol,SYMBOL_ASK);

   if(trackBuy  && CountPositions(POSITION_TYPE_BUY)>0)  GapTrackSide(POSITION_TYPE_BUY,bid,ask);
   if(trackSell && CountPositions(POSITION_TYPE_SELL)>0) GapTrackSide(POSITION_TYPE_SELL,bid,ask);
}

void FillGapSide(ENUM_POSITION_TYPE side)
{
   if(!BB_Fill_Gap) return;
   if(BB_BlockLayersSide(side)) return;
   
   bool isBuy=(side==POSITION_TYPE_BUY);
   if(isBuy&&!g_gapActBuy) return;
   if(!isBuy&&!g_gapActSell) return;
   
   double maxP=isBuy?g_gapMaxBuy:g_gapMaxSell;
   double minP=isBuy?g_gapMinBuy:g_gapMinSell;
   double hi,lo; GetSideExtremes(side,hi,lo);
   if(hi<=0||lo<=0){ GapReset(side); return; }
   double gd=GridDistPrice(side);
   if(gd<=0) return;
   int cnt=isBuy?BuyEntryCount:SellEntryCount;
   int res=isBuy?g_gapResBuy:g_gapResSell;
   double lv[]; int needed=0;
   for(int dir=0;dir<2;dir++)
   {
      for(int k=1;k<=40;k++)
      {
         double lvl=(dir==0)?(hi+k*gd):(lo-k*gd);
         if(dir==0&&lvl>maxP) break;
         if(dir==1&&lvl<minP) break;
         lvl=NormalizeDouble(lvl,Digits_);
         if(LevelOccupied(side,lvl)) continue;
         ArrayResize(lv,needed+1); lv[needed]=lvl; needed++;
      }
   }
   int placed=0;
   if(BB_Skip_Gap_Lot){ cnt=MathMax(cnt+(needed-res),0); res=needed; }
   for(int i=0;i<needed;i++)
   {
      if(placed>=15) break;
      int lotCnt=BB_Skip_Gap_Lot?MathMax(cnt-res,0):cnt;
      if(PlaceLevelOrder(side,lv[i],lotCnt,false,true))
      {
         placed++;
         if(BB_Skip_Gap_Lot) res=MathMax(res-1,0);
         else cnt++;
      }
   }
   int left=MathMax(needed-placed,0);
   if(isBuy){ BuyEntryCount=cnt; g_gapResBuy=res; g_gapLeftBuy=left; GV_Save("BuyEntryCount",BuyEntryCount); }
   else{ SellEntryCount=cnt; g_gapResSell=res; g_gapLeftSell=left; GV_Save("SellEntryCount",SellEntryCount); }
   
   GapReset(side);
}

void GapCountOnly(ENUM_POSITION_TYPE side)
{
   bool isBuy=(side==POSITION_TYPE_BUY);
   if(isBuy&&!g_gapActBuy) return;
   if(!isBuy&&!g_gapActSell) return;

   double maxP=isBuy?g_gapMaxBuy:g_gapMaxSell;
   double minP=isBuy?g_gapMinBuy:g_gapMinSell;
   double hi,lo; GetSideExtremes(side,hi,lo);
   if(hi<=0||lo<=0){ GapReset(side); return; }
   double gd=GridDistPrice(side);
   if(gd<=0){ GapReset(side); return; }

   int needed=0;
   for(int dir=0;dir<2;dir++)
   {
      for(int k=1;k<=40;k++)
      {
         double lvl=(dir==0)?(hi+k*gd):(lo-k*gd);
         if(dir==0&&lvl>maxP) break;
         if(dir==1&&lvl<minP) break;
         needed++;
      }
   }

   if(needed>0 && !BB_Skip_Gap_Lot)
   {
      if(isBuy){ BuyEntryCount+=needed; GV_Save("BuyEntryCount",BuyEntryCount); }
      else{ SellEntryCount+=needed; GV_Save("SellEntryCount",SellEntryCount); }
   }

   GapReset(side);
}

void ManageBuySideGrid()
{
   if(CountPositions(POSITION_TYPE_BUY)<=0) return;
   CleanOverlapPending(POSITION_TYPE_BUY);
   double hi,lo; GetSideExtremes(POSITION_TYPE_BUY,hi,lo);
   if(hi<=0||lo<=0) return;
   double gd=GridDistPrice(POSITION_TYPE_BUY);
   if(PlaceLevelOrder(POSITION_TYPE_BUY,hi+gd,BuyEntryCount,false)) BuyEntryCount++;
   if(PlaceLevelOrder(POSITION_TYPE_BUY,lo-gd,BuyEntryCount,false)) BuyEntryCount++;
   GV_Save("BuyEntryCount",BuyEntryCount);
}

void ManageSellSideGrid()
{
   if(CountPositions(POSITION_TYPE_SELL)<=0) return;
   CleanOverlapPending(POSITION_TYPE_SELL);
   double hi,lo; GetSideExtremes(POSITION_TYPE_SELL,hi,lo);
   if(hi<=0||lo<=0) return;
   double gd=GridDistPrice(POSITION_TYPE_SELL);
   if(PlaceLevelOrder(POSITION_TYPE_SELL,lo-gd,SellEntryCount,false)) SellEntryCount++;
   if(PlaceLevelOrder(POSITION_TYPE_SELL,hi+gd,SellEntryCount,false)) SellEntryCount++;
   GV_Save("SellEntryCount",SellEntryCount);
}

void ManageGridExpansion(bool allowFresh=true)
{
   if(EaOff) return;
   if(allowFresh) ReopenMissingSide();
   
   bool blkB=BB_BlockLayersSide(POSITION_TYPE_BUY);
   bool blkS=BB_BlockLayersSide(POSITION_TYPE_SELL);
   
   if((blkB||blkS)&&BB_Delete_Pending) BB_DeletePendingLayers(blkB,blkS);
   
   if(!blkB && CountPositions(POSITION_TYPE_BUY)>0)
   {
      CleanOverlapPending(POSITION_TYPE_BUY);
      if(BB_Fill_Gap) FillGapSide(POSITION_TYPE_BUY); else GapCountOnly(POSITION_TYPE_BUY);
   }
   if(!blkS && CountPositions(POSITION_TYPE_SELL)>0)
   {
      CleanOverlapPending(POSITION_TYPE_SELL);
      if(BB_Fill_Gap) FillGapSide(POSITION_TYPE_SELL); else GapCountOnly(POSITION_TYPE_SELL);
   }
   
   if(!blkB) ManageBuySideGrid();
   if(!blkS) ManageSellSideGrid();
}

double CalcBasketTPTarget(ENUM_POSITION_TYPE t)
{ double tl=GetTotalLot(t); return (tl>0)?tl*TP_GLOBAL_PIPS*(TickValue/TickSize)*PipPoint:0; }

double CalcGlobalTPTarget()
{ double tl=GetTotalLotAll(); return (tl>0)?tl*TP_ALL_PROFIT*(TickValue/TickSize)*PipPoint:0; }

bool CheckBasketTPPerSide()
{
   if(!Enable_TP_Global_Pips) return false;
   if(BB_BlockExitSide()) return false;
   bool buyHit=false, sellHit=false;
   if(CountPositions(POSITION_TYPE_BUY)>0)
   { double bp=GetBasketProfit(POSITION_TYPE_BUY),t=CalcBasketTPTarget(POSITION_TYPE_BUY); if(t>0&&bp>=t) buyHit=true; }
   if(CountPositions(POSITION_TYPE_SELL)>0)
   { double sp=GetBasketProfit(POSITION_TYPE_SELL),t=CalcBasketTPTarget(POSITION_TYPE_SELL); if(t>0&&sp>=t) sellHit=true; }
   if(buyHit&&sellHit) FastClose(-1,true);
   if(buyHit)  HandleSideTP(POSITION_TYPE_BUY);
   if(sellHit) HandleSideTP(POSITION_TYPE_SELL);
   return (buyHit||sellHit);
}

bool CheckGlobalTP()
{
   if(!Enable_TP_All_Profit) return false;
   if(BB_BlockExitGlobal()) return false;
   double gt=CalcGlobalTPTarget();
   if(gt>0&&GetTotalProfit()>=gt)
   { CloseAll(); Sleep(300); SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit(); ResetEntryStates(); EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1); return true; }
   return false;
}

void OpenSideFresh(ENUM_POSITION_TYPE t)
{
   double lot=NormalizeLot(BASE_LOT);
   if(!OpenMarketWithRetry(t,lot)) return;
   Sleep(200);
   if(t==POSITION_TYPE_BUY){ BuyEntryCount=1; GV_Save("BuyEntryCount",1); }
   else{ SellEntryCount=1; GV_Save("SellEntryCount",1); }
   InitialEntryDone=true; GV_Save("InitialDone",1);
   if(BB_BlockLayersSide(t)) return;
   if(t==POSITION_TYPE_BUY) ManageBuySideGrid();
   else                     ManageSellSideGrid();
}

void ReopenMissingSide()
{
   if(EaOff||!InitialEntryDone) return;
   if(CountPositions(POSITION_TYPE_BUY)==0)
   {
      GapReset(POSITION_TYPE_BUY); DeletePendingBuySide(); BuyEntryCount=0; GV_Save("BuyEntryCount",0);
      Trailing_Active_Buy=false; HighestProfit_Buy=0; PricePeak_Buy=0;
      GV_Save("TrailingActiveBuy",0); GV_Save("HighestProfitBuy",0); GV_Save("PricePeakBuy",0);
      OpenSideFresh(POSITION_TYPE_BUY);
   }
   if(CountPositions(POSITION_TYPE_SELL)==0)
   {
      GapReset(POSITION_TYPE_SELL); DeletePendingSellSide(); SellEntryCount=0; GV_Save("SellEntryCount",0);
      Trailing_Active_Sell=false; HighestProfit_Sell=0; PricePeak_Sell=0;
      GV_Save("TrailingActiveSell",0); GV_Save("HighestProfitSell",0); GV_Save("PricePeakSell",0);
      OpenSideFresh(POSITION_TYPE_SELL);
   }
}

void HandleSideTP(ENUM_POSITION_TYPE t)
{
   CloseSide(t);
   if(t==POSITION_TYPE_BUY)
   { GapReset(POSITION_TYPE_BUY); DeletePendingBuySide(); BuyEntryCount=0; GV_Save("BuyEntryCount",0); Trailing_Active_Buy=false; HighestProfit_Buy=0; PricePeak_Buy=0; GV_Save("TrailingActiveBuy",0); GV_Save("HighestProfitBuy",0); GV_Save("PricePeakBuy",0); }
   else
   { GapReset(POSITION_TYPE_SELL); DeletePendingSellSide(); SellEntryCount=0; GV_Save("SellEntryCount",0); Trailing_Active_Sell=false; HighestProfit_Sell=0; PricePeak_Sell=0; GV_Save("TrailingActiveSell",0); GV_Save("HighestProfitSell",0); GV_Save("PricePeakSell",0); }
   Sleep(200); SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
   if(EaOff){ if(CountPositions(POSITION_TYPE_BUY)==0&&CountPositions(POSITION_TYPE_SELL)==0&&CountPendingOrders()==0) ResetEntryStates(); return; }
   if(Enable_News_Filter&&g_nfStandbyMode) return;
   OpenSideFresh(t);
}

void OnTradeTransaction(const MqlTradeTransaction &trans,const MqlTradeRequest &request,const MqlTradeResult &result)
{
   if(trans.type!=TRADE_TRANSACTION_DEAL_ADD) return;
   if(trans.deal_type!=DEAL_TYPE_BUY&&trans.deal_type!=DEAL_TYPE_SELL) return;
   ulong tk=trans.deal;
   if(!HistoryDealSelect(tk)) return;
   if(HistoryDealGetInteger(tk,DEAL_MAGIC)!=(long)MAGIC_NUMBER) return;
   if(HistoryDealGetString(tk,DEAL_SYMBOL)!=_Symbol) return;
   ENUM_DEAL_ENTRY entry=(ENUM_DEAL_ENTRY)HistoryDealGetInteger(tk,DEAL_ENTRY);
   if(entry==DEAL_ENTRY_IN){ if(SHOW_PANEL) DrawPanel(); return; }
   if(entry!=DEAL_ENTRY_OUT&&entry!=DEAL_ENTRY_INOUT) return;
   SyncClosedProfitFromHistory();
   SyncAllTimeProfit();
   if(DT_Locked){ DT_PostTargetProfit=GetDailyClosedProfit()-ProfitAtTargetHit; GV_Save("DT_PostTP",DT_PostTargetProfit); }
   UpdateWeeklyProfit();
   if(SHOW_PANEL) DrawPanel();
}

void OnChartEvent(const int id,const long &lparam,const double &dparam,const string &sparam)
{
   if(id!=CHARTEVENT_OBJECT_CLICK) return;
   if(sparam==PFX+"BtnCA"){ ObjectSetInteger(0,PFX+"BtnCA",OBJPROP_STATE,false); ExecuteCloseAllManual(); }
   else if(sparam==PFX+"BtnRS"){ ObjectSetInteger(0,PFX+"BtnRS",OBJPROP_STATE,false); ExecuteResetAll(); }
   else if(sparam==PFX+"BtnON"){ ObjectSetInteger(0,PFX+"BtnON",OBJPROP_STATE,false); ExecuteToggleEa(); }
   else if(sparam==PFX+"BtnCB"){ ObjectSetInteger(0,PFX+"BtnCB",OBJPROP_STATE,false); ExecuteCloseSideManual(POSITION_TYPE_BUY); }
   else if(sparam==PFX+"BtnCS"){ ObjectSetInteger(0,PFX+"BtnCS",OBJPROP_STATE,false); ExecuteCloseSideManual(POSITION_TYPE_SELL); }
}

void HandleTF_WaitCalm(int bc, int sc)
{
   double target      = DAILY_PROFIT_TARGET;
   double pct         = TF_WAIT_CALM_PERCENT;
   double threshold   = target * (1.0 + pct/100.0);
   double dailyProfit = GetDailyClosedProfit();
   double floatPL     = GetTotalProfit();
   double totalPL     = dailyProfit + floatPL;
   bool   shouldClose = false;
   string closeReason = "";

   if(pct >= 0)
   {
      if(totalPL >= threshold)
      {
         shouldClose  = true;
         closeReason  = StringFormat("TARGET LOCK: Total %.2f >= Threshold %.2f (Target %.2f +%.1f%%)",
                        totalPL, threshold, target, pct);
      }
   }
   else
   {
      if(totalPL <= threshold)
      {
         shouldClose  = true;
         closeReason  = StringFormat("CUT LOSS: Total %.2f <= Threshold %.2f (Target %.2f %.1f%%)",
                        totalPL, threshold, target, pct);
      }
   }

   if(shouldClose)
   {
      CloseAll(); Sleep(300);
      SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
      ResetEntryStates(); EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1);
      LockedUntilNextDay=true; GV_Save("LockedUntilNextDay",1);
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Mode    : <code>%s</code>\nAlasan  : <code>%s</code>\n"
         "P/L Open: <code>%.2f</code>\nTotal   : <code>%.2f</code>",
         ACCOUNT_LABEL, CHART_ID,
         pct>=0?"WAIT CALM (+)":"WAIT CUT (-)",
         closeReason, floatPL, totalPL));
   }
   else
   {
      if(!TF_SafeHold){ TF_SafeHold=true; GV_Save("TF_SafeHold",1); }
      CheckTrailingStop();
      if(!CheckGlobalTP()) CheckBasketTPPerSide();
      if(!EaOff) ManageGridExpansion(false);
   }
}

void HandleTF_HalfExit(int bc, int sc)
{
   if(!TF_SafeHold)
   {
      TF_SafeHold=true; GV_Save("TF_SafeHold",1);
      DeleteAllPending();
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>HALF EXIT MODE - Sesi OFF</b>\nPosisi  : <code>B:%d S:%d</code>\n"
         "P/L Open: <code>%.2f</code>\nTP/Trail: <code>%.0f%%</code> dari settingan awal",
         ACCOUNT_LABEL, CHART_ID, bc, sc, GetTotalProfit(), TF_HALF_EXIT_PERCENT));
   }

   if(BB_BlockExitGlobal()&&BB_BlockExitSide()) return;

   double halfRatio = TF_HALF_EXIT_PERCENT / 100.0;
   double totLot    = GetTotalLotAll();
   double bLot      = GetTotalLot(POSITION_TYPE_BUY);
   double sLot      = GetTotalLot(POSITION_TYPE_SELL);
   double totalPL   = GetTotalProfit();
   double bPL       = GetBasketProfit(POSITION_TYPE_BUY);
   double sPL       = GetBasketProfit(POSITION_TYPE_SELL);

   double halfGlobalTP = (Enable_TP_All_Profit && totLot>0)
      ? totLot*(TP_ALL_PROFIT*halfRatio)*(TickValue/TickSize)*PipPoint : 0;
   double halfBuyTP    = (Enable_TP_Global_Pips && bLot>0)
      ? bLot*(TP_GLOBAL_PIPS*halfRatio)*(TickValue/TickSize)*PipPoint  : 0;
   double halfSellTP   = (Enable_TP_Global_Pips && sLot>0)
      ? sLot*(TP_GLOBAL_PIPS*halfRatio)*(TickValue/TickSize)*PipPoint  : 0;
   double halfTrailGlobal = (Enable_Trailing_Global && totLot>0)
      ? totLot*(TRAILING_ACCUM_PIPS*halfRatio)*(TickValue/TickSize)*PipPoint : 0;

   bool closed=false;

   if(halfGlobalTP>0 && totalPL>=halfGlobalTP)
   {
      CloseAll(); Sleep(300);
      SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
      ResetEntryStates(); EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1);
      LockedUntilNextDay=true; GV_Save("LockedUntilNextDay",1);
      closed=true;
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>HALF EXIT - GLOBAL TP</b>\n"
         "Target  : <code>%.2f (%.0f%% dari %.2f)</code>\nP/L     : <code>%.2f</code>",
         ACCOUNT_LABEL, CHART_ID, halfGlobalTP, TF_HALF_EXIT_PERCENT,
         totLot*TP_ALL_PROFIT*(TickValue/TickSize)*PipPoint, totalPL));
   }

   if(!closed && halfBuyTP>0 && bPL>=halfBuyTP && bc>0)
   {
      HandleSideTP(POSITION_TYPE_BUY); Sleep(200);
      SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>HALF EXIT - BUY TP</b>\n"
         "Target  : <code>%.2f (%.0f%% dari %.2f)</code>\nP/L Buy : <code>%.2f</code>",
         ACCOUNT_LABEL, CHART_ID, halfBuyTP, TF_HALF_EXIT_PERCENT,
         bLot*TP_GLOBAL_PIPS*(TickValue/TickSize)*PipPoint, bPL));
   }

   if(!closed && halfSellTP>0 && sPL>=halfSellTP && sc>0)
   {
      HandleSideTP(POSITION_TYPE_SELL); Sleep(200);
      SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
      SendTelegram(StringFormat(
         "<b>SARIPINBOT</b>\nAkun    : <code>%s</code>\nChart ID: <code>%d</code>\n"
         "Status  : <b>HALF EXIT - SELL TP</b>\n"
         "Target  : <code>%.2f (%.0f%% dari %.2f)</code>\nP/L Sell: <code>%.2f</code>",
         ACCOUNT_LABEL, CHART_ID, halfSellTP, TF_HALF_EXIT_PERCENT,
         sLot*TP_GLOBAL_PIPS*(TickValue/TickSize)*PipPoint, sPL));
   }

   if(!closed && Enable_Trailing_Global && halfTrailGlobal>0)
   {
      if(totalPL>=halfTrailGlobal && !Trailing_Active_Global)
      {
         Trailing_Active_Global=true; HighestProfit_Global=totalPL;
         double bL2=GetTotalLot(POSITION_TYPE_BUY), sL2=GetTotalLot(POSITION_TYPE_SELL);
         Global_NetLong=(bL2>=sL2);
         PricePeak_Global=Global_NetLong?SymbolInfoDouble(_Symbol,SYMBOL_BID):SymbolInfoDouble(_Symbol,SYMBOL_ASK);
         GV_Save("TrailingActiveGlobal",1); GV_Save("HighestProfitGlobal",totalPL);
         GV_Save("GlobalNetLong",Global_NetLong?1:0); GV_Save("PricePeakGlobal",PricePeak_Global);
      }
   }

   if(!closed) CheckTrailingStop();

   if(!closed && !EaOff) ManageGridExpansion(false);
}

void OnTick()
{
   CheckTelegramCommand();
   NewsSkip_Update();
   CheckManualCloseAll(); CheckDailyReset();
   BB_Refresh();
   BB_PullbackTrack();
   GapTrack();
   if(LockedUntilNextDay)
   {
      bool isTesting=(bool)MQLInfoInteger(MQL_TESTER);
      if(!isTesting&&TimeCurrent()-LastPanelUpdate>3){ LastPanelUpdate=TimeCurrent(); if(SHOW_PANEL) DrawPanel(); }
      else if(isTesting&&TimeCurrent()-LastPanelUpdate>30){ LastPanelUpdate=TimeCurrent(); if(SHOW_PANEL) DrawPanel(); }
      return;
   }
   HandleNewsLogic();
   bool NewsHaltActive      =Enable_News_Filter&&g_nfStandbyMode&&g_nfLocked;
   bool NewsBlockFreshEntry =Enable_News_Filter&&g_nfStandbyMode;
   UpdateMaxDrawdown(); CheckDailyTarget();
   if(CheckMaxDrawdown()){ if(SHOW_PANEL) DrawPanel(); return; }
   if(DD_Locked){ if(SHOW_PANEL) DrawPanel(); return; }
   if(DT_Locked)
   {
      TryCoverFloatingAfterTarget();
      int pos=CountPositions(POSITION_TYPE_BUY)+CountPositions(POSITION_TYPE_SELL);
      if(pos>0)
      {
         if(TimeCurrent()-LastErrorTime<ErrorCooldown){ if(SHOW_PANEL) DrawPanel(); return; }
         CheckTrailingStop();
         if(!CheckGlobalTP()) CheckBasketTPPerSide();
         if(CountPositions(POSITION_TYPE_BUY)>0||CountPositions(POSITION_TYPE_SELL)>0)
         { if(IsWithinTradingTime()&&!EaOff) ManageGridExpansion(false); }
      }
      if(SHOW_PANEL) DrawPanel(); return;
   }
   if(TimeCurrent()-LastErrorTime<ErrorCooldown) return;
   if(NewsHaltActive){ if(SHOW_PANEL) DrawPanel(); return; }
   int bc=CountPositions(POSITION_TYPE_BUY), sc=CountPositions(POSITION_TYPE_SELL);
   bool timeOk=IsWithinTradingTime();
   if(bc==0&&sc==0&&!InitialEntryDone)
   {
      if(timeOk&&!EaOff&&!NewsBlockFreshEntry) OpenInitial();
      if(TF_SafeHold){ TF_SafeHold=false; GV_Save("TF_SafeHold",0); }
      if(SHOW_PANEL) DrawPanel(); return;
   }
   CheckTrailingStop();
   if(CheckGlobalTP()){ if(SHOW_PANEL) DrawPanel(); return; }
   if(BB_PullbackExit()){ if(SHOW_PANEL) DrawPanel(); return; }
   if(CheckBasketTPPerSide()){ if(SHOW_PANEL) DrawPanel(); return; }
   bc=CountPositions(POSITION_TYPE_BUY); sc=CountPositions(POSITION_TYPE_SELL);
   if(HandleNewsAction(bc,sc)){ if(SHOW_PANEL) DrawPanel(); return; }
   if(!timeOk&&(bc>0||sc>0))
   {
      if(!LockedUntilNextDay)
      {
         if(TF_ACTION_MODE==CLOSE_ALL)
         {
            CloseAll(); Sleep(300); SyncClosedProfitFromHistory(); SyncAllTimeProfit(); UpdateWeeklyProfit();
            ResetEntryStates(); EaActiveNotifSent=true; GV_Save("EaActiveNotifSent",1);
            LockedUntilNextDay=true; GV_Save("LockedUntilNextDay",1);
         }
         else if(TF_ACTION_MODE==WAIT_CALM)
         {
            HandleTF_WaitCalm(bc,sc);
         }
         else if(TF_ACTION_MODE==HALF_EXIT)
         {
            HandleTF_HalfExit(bc,sc);
         }
      }
      if(SHOW_PANEL) DrawPanel(); return;
   }
   if(TF_SafeHold){ TF_SafeHold=false; GV_Save("TF_SafeHold",0); }
   if(timeOk&&!EaOff&&(bc>0||sc>0)) ManageGridExpansion(!NewsBlockFreshEntry);
   if(SHOW_PANEL) DrawPanel();
}

string FormatIDR(double amount)
{
   long val=(long)MathRound(MathAbs(amount)); string s=IntegerToString(val); int l=StringLen(s);
   string res=""; int cnt=0;
   for(int i=l-1;i>=0;i--){ if(cnt>0&&cnt%3==0) res="."+res; res=StringSubstr(s,i,1)+res; cnt++; }
   if(amount<0) return "-Rp."+res;
   return "Rp."+res;
}

void DrawPanel()
{
   int    bc  =CountPositions(POSITION_TYPE_BUY);
   int    sc  =CountPositions(POSITION_TYPE_SELL);
   double bL  =GetTotalLot(POSITION_TYPE_BUY);
   double sL  =GetTotalLot(POSITION_TYPE_SELL);
   double totL=GetTotalLotAll();
   double bP  =GetBasketProfit(POSITION_TYPE_BUY);
   double sP  =GetBasketProfit(POSITION_TYPE_SELL);
   double tP  =GetTotalProfit();
   double bTP =CalcBasketTPTarget(POSITION_TYPE_BUY);
   double sTP =CalcBasketTPTarget(POSITION_TYPE_SELL);
   double gTP =CalcGlobalTPTarget();
   double bal =AccountInfoDouble(ACCOUNT_BALANCE);
   double dcp =GetDailyClosedProfit();
   int    bTier=CalcTierDisplay(bc>0?bc:1);
   int    sTier=CalcTierDisplay(sc>0?sc:1);
   datetime wib=ToWIB(TimeCurrent()); MqlDateTime w; TimeToStruct(wib,w);
   string wibStr=StringFormat("%02d/%02d/%04d %02d:%02d WIB",w.day,w.mon,w.year,w.hour,w.min);
   string onTxt; color onBg; color onFg;
   if(EaOff){ onTxt="EA OFF"; onBg=cBtnRed; onFg=clrWhite; }
   else if(DD_Locked){ onTxt="LOCK DD"; onBg=cWarn; onFg=clrBlack; }
   else if(DT_Locked){ onTxt="TARGET"; onBg=cTarget; onFg=clrBlack; }
   else{ onTxt="EA ON"; onBg=cBtnGrn; onFg=clrWhite; }
   string tfRange=StringFormat("%02d:%02d-%02d:%02d",Start_Hour,Start_Minute,End_Hour,End_Minute);
   string tfTxt; color tfClr;
   double flNow=GetMagicFloatingLoss();
   double tfThreshold=DAILY_PROFIT_TARGET*(1.0+TF_WAIT_CALM_PERCENT/100.0);
   double tfTotalPL=dcp+tP;
   double halfRatioNow=TF_HALF_EXIT_PERCENT/100.0;
   double totLotNow=GetTotalLotAll();
   double halfGlobalTPNow=(Enable_TP_All_Profit&&totLotNow>0)?totLotNow*(TP_ALL_PROFIT*halfRatioNow)*(TickValue/TickSize)*PipPoint:0;

   bool qtrPause=IsQuarterPauseActive();

   if(!Enable_Time_Filter&&!qtrPause){ tfTxt="OFF"; tfClr=cOff; }
   else if(IsWithinTradingTime()){ tfTxt=tfRange+" ACTIVE"; tfClr=cProfit; }
   else if(TF_SafeHold)
   {
      if(TF_ACTION_MODE==WAIT_CALM)
      {
         string modeTag=TF_WAIT_CALM_PERCENT>=0?"CALM":"CUT";
         tfTxt=StringFormat("%s %.1f/%.1f",modeTag,tfTotalPL,tfThreshold);
         tfClr=cWarn;
      }
      else if(TF_ACTION_MODE==HALF_EXIT)
      {
         tfTxt=StringFormat("HALF %.1f/%.1f",tP,halfGlobalTPNow);
         tfClr=cWarn;
      }
      else{ tfTxt=qtrPause?"QTR PAUSE":"PAUSE"; tfClr=cWarn; }
   }
   else{ tfTxt=qtrPause?"QTR PAUSE":"PAUSE"; tfClr=cWarn; }

   string newsTxt; color newsClr;
   if(Enable_News_Filter&&Enable_News_Skip_Day&&NS_IsSkipToday())
   { newsTxt=StringFormat("SKIP HARI INI (ON %02d:00)",ResetHour); newsClr=cLoss; }
   else if(Enable_News_Filter&&Enable_News_Skip_Day&&NS_IsSkipPending())
   { newsTxt="BESOK SKIP (ADA NEWS)"; newsClr=cWarn; }
   else if(!Enable_News_Filter){ newsTxt="OFF"; newsClr=cOff; }
   else if(g_nfStandbyMode){ newsTxt=g_nfStatusText; newsClr=(g_nfLocked?cLoss:cWarn); }
   else if(NF_IsWarningWindow())
   {
      datetime nx=NF_GetNextNewsTime(); long secLeft=(long)nx-(long)TimeCurrent();
      if(secLeft<0) secLeft=0; int minLeft=(int)(secLeft/60); int secRem=(int)(secLeft%60);
      newsTxt=StringFormat("IN %02d:%02d",minLeft,secRem); newsClr=cWarn;
   }
   else{ newsTxt="CLEAR"; newsClr=cProfit; }

   string holdTag="";
   if(BB_Pullback_Exit) holdTag="HOLD TP/TRL KUBU";
   else if(BB_Stop_TP_Trailing) holdTag="HOLD TP/TRL";
   string bbTxt,bbTxt2=""; color bbClr;
   if(!Enable_BB_Filter){ bbTxt="OFF"; bbClr=cOff; }
   else if(g_bbState>0){ bbTxt=StringFormat("%.1f%% TREND UP",g_bbPercent); bbTxt2=(BB_Add_With_Trend?"LAYER BUY ONLY":"STOP LAYER"); bbClr=cLoss; }
   else if(g_bbState<0){ bbTxt=StringFormat("%.1f%% TREND DOWN",g_bbPercent); bbTxt2=(BB_Add_With_Trend?"LAYER SELL ONLY":"STOP LAYER"); bbClr=cLoss; }
   else{ bbTxt=StringFormat("%.1f%% TENANG",g_bbPercent); bbTxt2="LAYER ON"; bbClr=cProfit; }
   if(Enable_BB_Filter&&g_bbState!=0&&holdTag!="") bbTxt2+=" | "+holdTag;
   if(g_pbArmed) bbTxt2+=StringFormat(" | PB %s %.1f/%d",(g_pbDir>0?"UP":"DN"),BB_PullbackLayersNow(),BB_Pullback_Layers);
   if(g_gapLeftBuy>0||g_gapLeftSell>0)
   {
      bbTxt2+=" | GAP";
      if(g_gapLeftBuy>0)  bbTxt2+=StringFormat(" B:%d",g_gapLeftBuy);
      if(g_gapLeftSell>0) bbTxt2+=StringFormat(" S:%d",g_gapLeftSell);
   }

   bool showDaily=Enable_Daily_Target; bool showTrailGlobal=Enable_Trailing_Global;
   bool showTrailKubu=Enable_Trailing; bool showTrailBlock=showTrailGlobal||showTrailKubu;
   bool showGlobalTP=Enable_TP_All_Profit; bool showTPKubu=Enable_TP_Global_Pips;
   int px=PNL_X,py=PNL_Y,pw=PNL_W,rh=ROW_H,ix=PNL_X+10;
   int pad=5,sep=1,btnH=18,barH=7; int SP=sep+pad;
   int dailyBlockH=showDaily?(rh+barH+4+rh+rh+SP):0;
   int trailGlobalRowH=showTrailGlobal?rh:0; int trailKubuRowH=showTrailKubu?rh:0;
   int trailBlockH=showTrailBlock?(trailGlobalRowH+trailKubuRowH+pad+SP):0;
   int globalTPBlockH=showGlobalTP?(rh+pad+SP):0;
   int atrBlockH=rh+pad+SP;
   int weeklyBlockH=SP*2+rh*10;
   int totalH=8+btnH+pad+SP+rh*3+pad+SP+rh+pad+SP+dailyBlockH+trailBlockH+globalTPBlockH+atrBlockH+rh+(showTPKubu?rh:0)+pad+SP+rh+(showTPKubu?rh:0)+weeklyBlockH+8;
   Rect("BG",px,py,pw,totalH,cBg,cBorder);
   int cy=py+8;
   int bCA=70,bRS=54,bON=58,btnGap=6;
   Btn("BtnCA","CLOSE ALL",ix,cy,bCA,btnH,cBtnRed,clrWhite,FS_NORMAL);
   Btn("BtnRS","RESET",ix+bCA+btnGap,cy,bRS,btnH,cBtnYel,clrBlack,FS_NORMAL);
   Btn("BtnON",onTxt,ix+bCA+bRS+btnGap*2,cy,bON,btnH,onBg,onFg,FS_NORMAL);
   int afterBtn=ix+bCA+bRS+bON+btnGap*3;
   Lbl("Akun",ACCOUNT_LABEL,afterBtn,cy+2,cText,FS_NORMAL,FONT_BOLD);
   Lbl("Title","SARIPINBOT v1.10",afterBtn+62,cy+2,cTitle,FS_HEAD,FONT_BOLD);
   cy+=btnH+pad;
   Rect("Sep0",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   int col1=ix,col2=ix+135,col3=ix+245;
   Lbl("BalL","Balance:",col1,cy,cSub); Lbl("BalV",StringFormat("%.2f",bal),col1+55,cy,cText,FS_NORMAL,FONT_BOLD);
   Lbl("ChIDL","Chart ID:",col2,cy,cSub); Lbl("ChIDV",StringFormat("%d",CHART_ID),col2+55,cy,cTarget,FS_NORMAL,FONT_BOLD);
   Lbl("TFL","TF:",col3,cy,cSub); Lbl("TFV",tfTxt,col3+23,cy,tfClr,FS_NORMAL,FONT_BOLD); cy+=rh;
   double ddCurrentPercent=(bal>0)?(flNow/bal)*100.0:0;
   string ddStr=(!Enable_Max_Drawdown)?StringFormat("%.2f%%/OFF",ddCurrentPercent):StringFormat("%.2f%%/%.0f",ddCurrentPercent,MAX_DRAWDOWN);
   string mlTxt=Enable_Max_Lot?StringFormat("ON %.2f",MAX_LOT):"OFF";
   bool capped=IsLotCapped(CalcLotForLevel(BuyEntryCount+1))||IsLotCapped(CalcLotForLevel(SellEntryCount+1));
   color mlClr=Enable_Max_Lot?(capped?cLoss:cWarn):cOff;
   Lbl("DDL","DD:",col1,cy,cDD,FS_NORMAL,FONT_BOLD); Lbl("DDV",ddStr,col1+25,cy,cDD,FS_NORMAL,FONT_BOLD);
   Lbl("MLL","Max Lot:",col2,cy,cSub); Lbl("MLV",mlTxt,col2+50,cy,mlClr,FS_NORMAL,FONT_BOLD);
   Lbl("PCAllL","All-Time:",col3,cy,cSub);
   Lbl("PCAllV",StringFormat("%.2f",TotalProfitClosedAllTime),col3+62,cy,(TotalProfitClosedAllTime>=0?cProfit:cLoss),FS_NORMAL,FONT_BOLD); cy+=rh;
   string lotLogicTxt=(TYPE_LOT_LOGIC==LOT_MARTINGALE)?"MARTINGALE":(TYPE_LOT_LOGIC==LOT_LINEAR)?"LINEAR":(TYPE_LOT_LOGIC==LOT_TANGGA_MARTINGALE)?"TANGGA MART":"TANGGA LINEAR";
   Lbl("DDMxL","DD Max:",col1,cy,cDD,FS_NORMAL,FONT_BOLD);
   Lbl("DDMxV",StringFormat("%.2f%%/%.0f",MaxDD_Percent,MaxDD_Money),col1+55,cy,cDD,FS_NORMAL,FONT_BOLD);
   Lbl("LLV",lotLogicTxt,col2,cy,cText);
   Lbl("PHL","Profit Today:",col3,cy,cSub);
   Lbl("PHV",Money(dcp),col3+90,cy,(dcp>=0?cProfit:cLoss),FS_NORMAL,FONT_BOLD); cy+=rh+pad;
   Rect("Sep1",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   Lbl("TPL","P/L Open:",ix,cy,cSub); Lbl("TPV",Money(tP),ix+70,cy,(tP>=0?cProfit:cLoss),FS_NORMAL,FONT_BOLD);
   Lbl("BPLabel","B:",ix+160,cy,cSub); Lbl("BPVal",Money(bP),ix+175,cy,(bP>=0?cProfit:cLoss),FS_NORMAL,FONT_BOLD);
   Lbl("SPLabel","S:",ix+255,cy,cSub); Lbl("SPVal",Money(sP),ix+270,cy,(sP>=0?cProfit:cLoss),FS_NORMAL,FONT_BOLD);
   cy+=rh+pad;
   Rect("Sep2",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   if(showDaily)
   {
      Lbl("DD_Date","Daily  "+wibStr,ix,cy,cSub,FS_NORMAL,FONT_BOLD); cy+=rh;
      double pct2=(DAILY_PROFIT_TARGET>0)?MathMin(MathMax(dcp/DAILY_PROFIT_TARGET,0),1.0):0;
      int fillW=(int)MathRound((pw-20)*pct2); color bFill=(dcp>=DAILY_PROFIT_TARGET)?cProfit:(dcp<0?cLoss:cTarget);
      Rect("DBg",ix,cy,pw-20,barH,C'40,43,55',cBorder); Rect("DFill",ix,cy,(fillW>0?fillW:1),barH,bFill,bFill); cy+=barH+4;
      double dpct=(DAILY_PROFIT_TARGET>0)?(dcp/DAILY_PROFIT_TARGET*100.0):0;
      Lbl("DPL","Profit CLOSED:",ix,cy,cSub);
      Lbl("DPV",StringFormat("%s  %.1f%%",Money(dcp),dpct),ix+110,cy,(dcp>=DAILY_PROFIT_TARGET?cProfit:dcp<0?cLoss:cTarget),FS_NORMAL,FONT_BOLD); cy+=rh;
      Lbl("DTL","Target Harian:",ix,cy,cSub); Lbl("DTV",DoubleToString(DAILY_PROFIT_TARGET,2),ix+110,cy,cTarget); cy+=rh;
      Rect("Sep3",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   }
   if(showTrailBlock)
   {
      if(showTrailGlobal)
      {
         double trigG=totL*TRAILING_ACCUM_PIPS*(TickValue/TickSize)*PipPoint; color trGC=Trailing_Active_Global?cProfit:cSub;
         string trGS=Trailing_Active_Global?StringFormat("AKTIF $%.2f",HighestProfit_Global):StringFormat("%.1fP=%.2f",TRAILING_ACCUM_PIPS,trigG);
         Lbl("TRGLabel","TRAILING GLOBAL:",ix,cy,cTitle,FS_NORMAL,FONT_BOLD); Lbl("TRGStatus",trGS,ix+110,cy,trGC,FS_NORMAL,FONT_BOLD);
         Lbl("TRGLot",StringFormat("%.2fLOT %.1fSTEP",totL,TRAILING_STEP_PIPS),ix+230,cy,trGC); cy+=rh;
      }
      if(showTrailKubu)
      {
         double trBL=(bL>0)?bL:BASE_LOT; double trSL=(sL>0)?sL:BASE_LOT;
         string buyStr=Trailing_Active_Buy?StringFormat("AKTIF $%.2f",HighestProfit_Buy):StringFormat("%.2f=%.2f",trBL,trBL*TRAILING_TRIGGER_PIPS*(TickValue/TickSize)*PipPoint);
         string sellStr=Trailing_Active_Sell?StringFormat("AKTIF $%.2f",HighestProfit_Sell):StringFormat("%.2f=%.2f",trSL,trSL*TRAILING_TRIGGER_PIPS*(TickValue/TickSize)*PipPoint);
         color trBC=Trailing_Active_Buy?cProfit:cSub; color trSC=Trailing_Active_Sell?cProfit:cSub;
         if(Trailing_Active_Global){ trBC=cOff; trSC=cOff; buyStr="OFF"; sellStr="OFF"; }
         Lbl("TRLabel",StringFormat("TRAI/KUBU: %.1fP",TRAILING_TRIGGER_PIPS),ix,cy,cSub);
         Lbl("TRBuyPips","B: "+buyStr,ix+150,cy,trBC,FS_NORMAL,FONT_BOLD);
         Lbl("TRSellPips","S: "+sellStr,ix+260,cy,trSC,FS_NORMAL,FONT_BOLD); cy+=rh;
      }
      cy+=pad; Rect("Sep4",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   }
   if(showGlobalTP)
   {
      Lbl("GTPL","Global TP:",ix,cy,cTitle,FS_NORMAL,FONT_BOLD);
      Lbl("GTPV",(gTP>0?StringFormat("%.2f  %.0fpips x %.2flot",gTP,TP_ALL_PROFIT,totL):"-"),ix+80,cy,cTarget);
      cy+=rh+pad; Rect("Sep5",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   }
   string atrTxt; color atrClr;
   double gridNow=GridBaseDist();
   if(!UseATRGrid)
   {
      atrTxt=StringFormat("FIXED %d",GRID_DISTANCE);
      atrClr=cOff;
   }
   else if(g_atrValue<=0)
   {
      atrTxt=StringFormat("FIXED %d (tunggu ATR)",GRID_DISTANCE);
      atrClr=cSub;
   }
   else
   {
      atrTxt=StringFormat("JARAK %.0f  ATR %.0f x%.3f",gridNow/PipPoint,g_atrValue/PipPoint,AtrMultiplier);
      atrClr=(gridNow/PipPoint>GRID_DISTANCE+0.5)?cWarn:cSub;
   }
   Lbl("ATL","Grid:",ix,cy,cSub);
   Lbl("ATV",atrTxt,ix+45,cy,atrClr,FS_NORMAL,FONT_BOLD);
   cy+=rh+pad; Rect("SepATR",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   int sideBtnW=66,sideBtnH=14; int sideBtnX=ix+(pw-20)-sideBtnW;
   string bLine=StringFormat("LOT %.2f  ENT %d/%d  LV %d/%d",bL,bc,MAX_LEVEL_EFFECTIVE,bTier,MAX_MULTIPLIER_LEVEL);
   Lbl("BH","BUY BASKET",ix,cy,cBuy,FS_HEAD,FONT_BOLD);
   Lbl("BLv",bLine,ix+95,cy,cText);
   Btn("BtnCB","CLOSE BUY",sideBtnX,cy,sideBtnW,sideBtnH,(bc>0?cBtnBuy:cOff),clrWhite,FS_SMALL); cy+=rh;
   if(showTPKubu){ Lbl("BTL","TP Target:",ix,cy,cSub); Lbl("BTV",(bTP>0?StringFormat("%.2f  %.0f pips",bTP,TP_GLOBAL_PIPS):"-"),ix+70,cy,cTarget); cy+=rh; }
   cy+=pad;
   Rect("Sep6",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   string sLine=StringFormat("LOT %.2f  ENT %d/%d  LV %d/%d",sL,sc,MAX_LEVEL_EFFECTIVE,sTier,MAX_MULTIPLIER_LEVEL);
   Lbl("SH","SELL BASKET",ix,cy,cSell,FS_HEAD,FONT_BOLD);
   Lbl("SLv",sLine,ix+95,cy,cText);
   Btn("BtnCS","CLOSE SELL",sideBtnX,cy,sideBtnW,sideBtnH,(sc>0?cBtnSel:cOff),clrWhite,FS_SMALL); cy+=rh;
   if(showTPKubu){ Lbl("STL","TP Target:",ix,cy,cSub); Lbl("STV",(sTP>0?StringFormat("%.2f  %.0f pips",sTP,TP_GLOBAL_PIPS):"-"),ix+70,cy,cTarget); cy+=rh; }
   Rect("Sep7",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   Lbl("WeekTitle","PERFORMA MINGGUAN (SENIN-JUMAT)",ix,cy,cTitle,FS_NORMAL,FONT_BOLD); cy+=rh;
   string dayNames[5]={"Senin ","Selasa","Rabu  ","Kamis ","Jumat "};
   double totalWeekProfit=0,worstDDPercent=0,worstDDMoney=0;
   double rateIDR=17700.0;
   int xDay=ix,xDD=ix+50,xProfit=ix+158;
   for(int d=0;d<5;d++)
   {
      totalWeekProfit+=WeekProfit[d];
      if(WeekDDPercent[d]>worstDDPercent){ worstDDPercent=WeekDDPercent[d]; worstDDMoney=WeekDDMoney[d]; }
      string strIDR=FormatIDR((WeekProfit[d]/100.0)*rateIDR);
      bool hasData=(WeekDDPercent[d]>0||WeekDDMoney[d]>0||WeekProfit[d]!=0);
      color clrDD=clrWhite;
      if(hasData){ if(WeekDDPercent[d]<10.0) clrDD=clrDodgerBlue; else if(WeekDDPercent[d]<=15.0) clrDD=clrYellow; else clrDD=clrRed; }
      color clrProfit=hasData?clrDodgerBlue:clrWhite;
      Lbl("WDay_"+IntegerToString(d),dayNames[d],xDay,cy,clrWhite);
      Lbl("WDD_"+IntegerToString(d),StringFormat("DD: %.2f%%/%.0f",WeekDDPercent[d],WeekDDMoney[d]),xDD,cy,clrDD);
      Lbl("WPrf_"+IntegerToString(d),StringFormat("Profit: %+.0f ->%s",WeekProfit[d],strIDR),xProfit,cy,clrProfit);
      cy+=rh;
   }
   Rect("Sep8",ix,cy,pw-20,sep,cBorder,cBorder); cy+=SP;
   double totalUSD=totalWeekProfit/100.0; string totalStrIDR=FormatIDR(totalUSD*rateIDR);
   bool hasWeekData=(worstDDPercent>0||worstDDMoney>0||totalWeekProfit!=0);
   color totalClrDD=clrWhite;
   if(hasWeekData){ if(worstDDPercent<10.0) totalClrDD=clrDodgerBlue; else if(worstDDPercent<=15.0) totalClrDD=clrYellow; else totalClrDD=clrRed; }
   color totalClrProfit=hasWeekData?clrDodgerBlue:clrWhite;
   Lbl("WTotalLbl","TOTAL ",xDay,cy,clrWhite,FS_NORMAL,FONT_BOLD);
   Lbl("WTotalDD",StringFormat("DD: %.2f%%/%.0f",worstDDPercent,worstDDMoney),xDD,cy,totalClrDD,FS_NORMAL,FONT_BOLD);
   Lbl("WTotalPrf",StringFormat("Profit: %+.0f ->$%.0f ->%s",totalWeekProfit,totalUSD,totalStrIDR),xProfit,cy,totalClrProfit,FS_NORMAL,FONT_BOLD);
   cy+=rh;
   Lbl("NWL","News:",ix,cy,cSub); Lbl("NWV",newsTxt,ix+45,cy,newsClr,FS_NORMAL,FONT_BOLD);
   cy+=rh;
   Lbl("BBL","BB:",ix,cy,cSub); Lbl("BBV",bbTxt,ix+45,cy,bbClr,FS_NORMAL,FONT_BOLD);
   cy+=rh;
   Lbl("BBV2",bbTxt2,ix+45,cy,bbClr,FONT_NORM);
   ChartRedraw(0);
}