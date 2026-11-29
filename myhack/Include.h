#include <Foundation/Foundation.h>
#include <UIKit/UIKit.h>
#include <Metal/Metal.h>
#include <MetalKit/MetalKit.h>
#include <iostream>
#include <fstream>
#include <libgen.h>
#include <sstream>
#include <mach-o/dyld.h>
#include <mach-o/fat.h>
#include <mach-o/loader.h>
#include <mach/vm_page_size.h>
#include <unistd.h>
#include <array>
#include <deque>
#include <map>
#include <vector>
#include <atomic>
#include <queue>
#include <functional>
#include <mutex>
#include <unordered_set>
#include <regex>
#include <CoreFoundation/CoreFoundation.h>
#include <limits>
#include <chrono>
#include <objc/runtime.h>
#include <objc/message.h>
#include <unordered_map>
#include <set>
#include <iomanip>
#include <unordered_set>
#include <algorithm>

#include "ImGui/stb_image.h"
#include "ImGui/imgui.h"
#include "ImGui/imgui_internal.h"
#include "ImGui/imgui_impl_metal.h"
#include "CustomView/HeeeNoScreenShotView.h"
#include "../ImGuiDrawView.h"

#include "../fonts/Icon.h"
#include "../fonts/Iconcpp.h"
#include "../fonts/ico_font.h"
#include "../fonts/zzz.h"
#include "../oxorany/oxorany_include.h"
#include "mylib/mahoa.h"
#include "../mylib/MonoString.h"
#include "../mylib/hook.h"
#include "../mylib/Herolib.h"
#include "../mylib/NSLOGC.h"
#include "../mylib/Il2cpp/IL2CPP_Resolver.hpp"
#include "../mod/modfile.h"
#include "../mod/ModSkin.h"
#include "../mod/Backup.h"
#include "API/Quang.h"
#include "../mod/CustomTextField.h"
#include "../hok/NakanoYotsuba.h"

#import <ReplayKit/ReplayKit.h>
#ifndef HACKKHOA
#define HACKKHOA 0
#endif
#include "../mylib/MerO.h"
extern bool AntiHooK;
bool hackkhoa = HACKKHOA;
NSString * const __setLang = NSSENCRYPT("vi"); // Ngôn ngữ mặc định là "vi" (có thể đổi thành "eng")

// Đặt các giá trị mã hóa cần thiết
NSString * const __kHashDefaultValue = hackkhoa ? NSSENCRYPT("quangcha-f12dd48878328947fe73e2a3d9e0dc65dad5887e6d499276e833ab8fe631a711ed00d02a6cfc7f9bf722ec62fb8ba6ff") : NSSENCRYPT("quangcha-a28187195ec2a8b7942ff339269104616d286f776d2ded643f0973665fc634b777abe227d01758224195c7d58bbe6d8a"); // Token package
NSString * const __kBaseURL = NSSENCRYPT("https://root.xyris.space");  // link server
NSString * const __Input = NSSENCRYPT("Nhập Key Ở Đây");
id<MTLDevice> mydevice;

using namespace std::chrono;
using namespace std;
using namespace Unity;
using namespace IL2CPP::Helper;
using namespace IL2CPP::Class::Utils;
using namespace Object;
static inline ImVec2  operator*(const ImVec2& lhs, const float rhs) { return ImVec2(lhs.x * rhs, lhs.y * rhs); }
static inline ImVec2  operator/(const ImVec2& lhs, const float rhs) { return ImVec2(lhs.x / rhs, lhs.y / rhs); }
static inline ImVec2  operator+(const ImVec2& lhs, const float rhs) { return ImVec2(lhs.x + rhs, lhs.y + rhs); }
static inline ImVec2  operator+(const ImVec2& lhs, const ImVec2& rhs) { return ImVec2(lhs.x + rhs.x, lhs.y + rhs.y); }
static inline ImVec2  operator-(const ImVec2& lhs, const ImVec2& rhs) { return ImVec2(lhs.x - rhs.x, lhs.y - rhs.y); }
static inline ImVec2  operator-(const ImVec2& lhs, const float rhs) { return ImVec2(lhs.x - rhs, lhs.y - rhs); }
static inline ImVec2  operator*(const ImVec2& lhs, const ImVec2& rhs) { return ImVec2(lhs.x * rhs.x, lhs.y * rhs.y); }
static inline ImVec2  operator/(const ImVec2& lhs, const ImVec2& rhs) { return ImVec2(lhs.x / rhs.x, lhs.y / rhs.y); }
static inline ImVec2& operator*=(ImVec2& lhs, const float rhs) { lhs.x *= rhs; lhs.y *= rhs; return lhs; }
static inline ImVec2& operator/=(ImVec2& lhs, const float rhs) { lhs.x /= rhs; lhs.y /= rhs; return lhs; }
static inline ImVec2& operator+=(ImVec2& lhs, const ImVec2& rhs) { lhs.x += rhs.x; lhs.y += rhs.y; return lhs; }
static inline ImVec2& operator-=(ImVec2& lhs, const ImVec2& rhs) { lhs.x -= rhs.x; lhs.y -= rhs.y; return lhs; }
static inline ImVec2& operator*=(ImVec2& lhs, const ImVec2& rhs) { lhs.x *= rhs.x; lhs.y *= rhs.y; return lhs; }
static inline ImVec2& operator/=(ImVec2& lhs, const ImVec2& rhs) { lhs.x /= rhs.x; lhs.y /= rhs.y; return lhs; }
static inline ImVec4  operator+(const ImVec4& lhs, const ImVec4& rhs) { return ImVec4(lhs.x + rhs.x, lhs.y + rhs.y, lhs.z + rhs.z, lhs.w + rhs.w); }
static inline ImVec4  operator-(const ImVec4& lhs, const ImVec4& rhs) { return ImVec4(lhs.x - rhs.x, lhs.y - rhs.y, lhs.z - rhs.z, lhs.w - rhs.w); }
static inline ImVec4  operator*(const ImVec4& lhs, const ImVec4& rhs) { return ImVec4(lhs.x * rhs.x, lhs.y * rhs.y, lhs.z * rhs.z, lhs.w * rhs.w); }
#define Color1 ImVec4(160.0f / 255.0f, 200.0f / 255.0f, 0.0f / 255.0f, 1.0f)
#define Color2 ImVec4(120.0f / 255.0f, 120.0f / 255.0f, 120.0f / 255.0f, 1.0f)
#define Color3 ImVec4(0.0f / 255.0f, 0.0f / 255.0f, 0.0f / 255.0f, 1.0f)
#define Color4 ImVec4(0.38f, 0.38f, 0.38f, 1.0f)
#define Color5 ImVec4(155.0f / 255.0f, 192.0f / 255.0f, 0.0f / 255.0f, 1.0f)
#define Color6 ImVec4(205.0f / 255.0f, 250.0f / 255.0f, 0.0f / 255.0f, 1.0f)
#define Color7 ImVec4(160.0f / 255.0f, 160.0f / 255.0f, 160.0f / 255.0f, 1.0f)
#define Color8 ImVec4(50.0f / 255.0f, 50.0f / 255.0f, 50.0f / 255.0f, 1.0f)
#define Color9 ImVec4(0.38f, 0.38f, 0.38f, 1.00f)
#define Color10 ImColor(205 / 255.0f,249 / 255.0f, 0 / 255.0f)
#define Colorwhite ImVec4(1.0f, 1.0f, 1.0f, 1.0f)
#define timer(sec) dispatch_after(dispatch_time(DISPATCH_TIME_NOW, sec * NSEC_PER_SEC), dispatch_get_main_queue(), ^
#define iPhonePlus ([UIScreen instancesRespondToSelector:@selector(currentMode)] ? CGSizeEqualToSize(CGSizeMake(1242, 2208), [[UIScreen mainScreen] currentMode].size) : NO)
#define kWidth [UIScreen mainScreen].bounds.size.width
#define kHeight [UIScreen mainScreen].bounds.size.height
#define kScale [UIScreen mainScreen].nativeScale
#define screenHeight [UIScreen mainScreen].bounds.size.height
#define screenWidth [UIScreen mainScreen].bounds.size.width
#define Ipadsize (kScale == 2.0f && kHeight >500)
static Window ImGuiWindow;
CGameObject* m_BaseAlice;
static ImGuiDrawView *subview;
bool checkunpack = false;
bool daloadoffset = false;
void* myActorLinker = nullptr;
void* myLactorRoot = nullptr;
int counttime = 0;
bool movedbug = false;
static int refreshRate = 0;
NSTimer *updateTimer;
ImFont *_espFont;
ImFont *_espFontBig;
ImFont *_espFontBigiPad;
ImFont *_iconFont;
bool MenDeal = false;
int todaynum = 0;
extern bool UnlockSkinVip;
extern int UnlockedHeroID;
extern int UnlockedSkinID;
extern int skinconfig;
UIWindow *mainWindow1;
NSUserDefaults *saveSetting = [NSUserDefaults standardUserDefaults];
void* mainCamera;
void* CBattle_Instance = nullptr;
void* CRoleInfoManager_Instance = nullptr;
void* GameInput_Instance = nullptr;
void* LLogicCore_Instance = nullptr;
void* LBattleLogic_Instance = nullptr;
void* LGameActorMgr_Instance = nullptr;
void* BattleLogic_Instance = nullptr;
void* CameraSystem_Instance = nullptr;
bool m_isInHeroSelectState = false;
bool sellitem = false;
bool buyitem = false;
bool checktime = false;
bool chooseitem = false;
bool buttonbuyitem = false;
bool showhistoryenable = false;
bool hookshowhistory = false;
void *Req5 = nullptr;
void *Req6 = nullptr;
void *Req0 = nullptr;
void *Req1 = nullptr;
void *Req2 = nullptr;
void *Req3 = nullptr;
void *Req9 = nullptr;
void *Req5_Root = nullptr;
void *Req6_Root = nullptr;
void *Req0_Root = nullptr;
void *Req1_Root = nullptr;
void *Req2_Root = nullptr;
void *Req3_Root = nullptr;
void *Req9_Root = nullptr;
int counttimethread = 10;
bool ActiveFlorentino = false;
bool Flo_Only = false;
bool moveFlo = false;
bool skill1Flo = false;
bool skill3Flo = false;
bool ketthuc = false;
int Req6_slotype = 0;
Vector3 useSkillDirection1,useSkillDirection2,useSkillDirection3;
bool HackSao = false;
bool wingame = false;
bool Hacksaoenable = false;
bool killapp =false;
bool ingame = false;
bool resetcam = false;
bool isFirst = true;
bool isFirstrun = true;
bool hookaim = false;
bool hookcamera = false;
bool Camstraight = false;    
bool load_offset = false;
int ActiveTab = 1;
bool EspMonster = false;
bool IgnoreInvisibleMon = false;
bool showMinimapMon = false;
bool showMonsterHp = false;
bool showMonsterdistance = false;
bool VipMon = false;
bool ESPEnable = false;
bool StreamerMode = false;
bool PlayerLine = false;
bool PlayerTalent = false;
bool CustomIconBT = false;
bool AimbotNew = false;
bool HookRangeSkill = false;
float CustomX = 1.0f;
float CustomY = 1.0f;
bool Drawicon = false;
static ImVec2 manhinh;
bool customIcon = false;
float customIconSize = 1.0f;
float boxWidthScreen = 0;
float customIconPOS = 0;
float iconradius =0;
bool PlayerBox = false;
bool CustomHP = false;
float CustomHPSize = 1.0f;
float CustomHPY = 0;
bool CustomBox = false;
bool CustomeTT = false;
float CustomeTTSize = 1.0f;
float CustomBoxHeight  = 1.0f;
float CustomBoxWidth = 1.0f;
bool Circle3D = false;
bool unlocknut = false;
bool unlockskin = false;
bool isBanpick = false;
bool hookskill = false;
bool hookskillelsu = false;
bool bugElsu = false;
bool hookexit = false;
int heroid = 0;
int Skinid = 0;
int heroid2 = 0;
int skinid2 = 0;
bool PlayerDistance = false;
bool PlayerName = false;
bool showMinimap = false;
bool hiencooldowns = false;
bool PlayerAlert = false;
bool IgnoreInvisible = false;
float MinimapX = 1;
float MinimapY = 1;
float MinimapSizeX = 1;
float MinimapSizeY = 1;
bool AimbotEnable = false;
bool Aimhook = false;
bool MANUALAIM = false;
bool enableSkill1 = false;
bool enableSkill2 = false;
bool enableSkill3 = false;
bool RangeSkill = false;
float speedSkill1 = 1.0f;
float speedSkill2 = 1.0f;
float speedSkill3 = 1.0f;
float RangeSkill1 = 1.0f;
float RangeSkill2 = 1.0f;
float RangeSkill3 = 1.0f;
bool Rangeauto = false;
float RangeSkill1auto = 1.0f;
float RangeSkill2auto = 1.0f;
float RangeSkill3auto = 1.0f;
bool AutoBP = false;
bool AutoBS = false;
bool AutoTT = false;
bool rongta = false;
bool buttonrongta = false;
int currentTimer = 0;
bool CeaserOnly = false;
bool SliderCamera = false;
float CameraHeight = 0;
float AutoBPHp = 13.7f;
float AutoBSHp = 50.0f;
size_t MinimapOffField[10];
void* Cam[10];
void* offset[60];
void* Esp[60];
size_t EspField[60];
void* ActorLinkerOff[60];
size_t ActorLinkerOffField[60];
void* LActorRootOff[60];
size_t LActorRootOffField[60];
void* ModSkin[30];
size_t ModSkinOffField[30];
size_t ModRankOffField[30];
void* Antiban[20]; 
size_t ChongCrack[60];
size_t Il2cppData[60];
int MapType = 1;
bool ManualMinimap = false;
Vector2 MinimapOrg;
Vector2 MinimapPos;
Vector2 MinimapSizeImGUi;
Vector2 BigmapSizeImGUi;
Vector2 BigmapPos;
Vector2 MinimapSize;
Vector2 BigmapSize;
Vector2 minimapPos;
Vector2 bigmapPos;
Vector3 OrganPos = Vector3::Zero();
float scaleMinimap = 1;
bool minimap3v3 = false;
float MinimapCenterX;
float MinimapCenterY;
float BigmapCenterX;
float BigmapCenterY;
float MinimapScale = 1;
int roomtype = 0;
bool isFliped = false;
int settingmode = 1;
int myTeam = 1;
int KillMode = 0,NameMode = 0;
int mode = 0, aimType = 0, drawType = 2, skillSlot;
bool fakerank = false;
bool checkrank = false;
bool checkqk = false;
bool checkht = false;
int sosao = 1;
int rankht = 1;
int topnumber = 1;
bool ChangeName = false;
bool checkall = false;
static bool showname = true;
string customname;
string checkname = "";
bool AutoWin = false;
map<uint64_t, Vector3> previousEnemyPositions;
bool isHookedSkin = false;
bool isHookedSkin2 = false;
bool isHookedButton = false;
bool antiban = false;
bool checkhook = false;
bool checkhook2 = false;
string namewindow;
string namewindow2;
uintptr_t InstanceID;
uint16_t ItemID[6];
bool haveNanh = false;
bool haveGiapHoiSinh = false;
ImVec2 TTScreenPos = ImVec2(0, 0);
int GiapHoiSinhTime = -1;// get cooldown giáp hồi sinh
int LiemDoatMenhTime = -1;// get cooldown giáp liềm đoạt mệnh
int HerculesThinhNoTime = -1;// get cooldown hercules thịnh nộ 
int solan = 0;
bool isBuff1 = false;
bool isBuff2 = false;
bool hetGiapHoiSinh = false;
int goldcoin = 0;
int lastId = -1;
bool fullslot = false;
static bool semua = false;
static bool daban = false;
bool Kloadgame = false;
bool Buffskill1Stuart = false;
bool LilianaFoxmode = false;
bool DrawElandorS2 = false;
bool DrawVongElandorS2 = false;
bool ButterElandor = false;
int FPSusing =60;
int frametarget = 60;
bool fixfps = false;
bool hookfps = false;
bool Fps120 = false;
bool AimAngle = false;
bool AimElsu = false;
float aimAngle = 30.0f;
static HeeeNoScreenShotView *noScreenShotView;
bool buttonBugskill = false;
CustomTextField *textField;
UIView *view;
CustomTextField *textField2;
UIView *view2;
CustomTextField *textField3;
UIView *view3;
CustomTextField *textField4;
UIView *view4;
void StyleImGui2(){
    ImVec4* colors = ImGui::GetStyle().Colors;
    colors[ImGuiCol_Text]                   = ImVec4(1.00f, 1.00f, 1.00f, 1.00f);
    colors[ImGuiCol_TextDisabled]           = ImVec4(0.50f, 0.50f, 0.50f, 1.00f);
    colors[ImGuiCol_WindowBg]               = ImVec4(0.01f, 0.01f, 0.06f, 0.6f);
    colors[ImGuiCol_ChildBg]                = ImVec4(0.00f, 0.00f, 0.00f, 0.00f);
    colors[ImGuiCol_PopupBg]                = ImVec4(0.08f, 0.08f, 0.08f, 0.94f);
    colors[ImGuiCol_Border]                 = ImVec4(0.43f, 0.43f, 0.50f, 0.50f);
    colors[ImGuiCol_BorderShadow]           = ImVec4(0.00f, 0.00f, 0.00f, 0.00f);
    colors[ImGuiCol_FrameBg]                = ImVec4(0.44f, 0.44f, 0.44f, 0.60f);
    colors[ImGuiCol_FrameBgHovered]         = ImVec4(0.57f, 0.57f, 0.57f, 0.70f);
    colors[ImGuiCol_FrameBgActive]          = ImVec4(0.76f, 0.76f, 0.76f, 0.80f);
    colors[ImGuiCol_TitleBg]                = ImVec4(0.04f, 0.04f, 0.04f, 0.6f);
    colors[ImGuiCol_TitleBgActive]          = ImVec4(0.16f, 0.16f, 0.16f, 1.00f);
    colors[ImGuiCol_TitleBgCollapsed]       = ImVec4(0.00f, 0.00f, 0.00f, 0.60f);
    colors[ImGuiCol_MenuBarBg]              = ImVec4(0.14f, 0.14f, 0.14f, 1.00f);
    colors[ImGuiCol_ScrollbarBg]            = ImVec4(0.02f, 0.02f, 0.02f, 0.53f);
    colors[ImGuiCol_ScrollbarGrab]          = ImVec4(0.31f, 0.31f, 0.31f, 1.00f);
    colors[ImGuiCol_ScrollbarGrabHovered]   = ImVec4(0.41f, 0.41f, 0.41f, 1.00f);
    colors[ImGuiCol_ScrollbarGrabActive]    = ImVec4(0.51f, 0.51f, 0.51f, 1.00f);
    colors[ImGuiCol_CheckMark]              = ImVec4(0.13f, 0.75f, 0.55f, 0.80f);
    colors[ImGuiCol_SliderGrab]             = ImVec4(0.13f, 0.75f, 0.75f, 0.80f);
    colors[ImGuiCol_SliderGrabActive]       = ImVec4(0.13f, 0.75f, 1.00f, 0.80f);
    colors[ImGuiCol_Button]                 = ImVec4(0.13f, 0.75f, 0.55f, 0.40f);
    colors[ImGuiCol_ButtonHovered]          = ImVec4(0.13f, 0.75f, 0.75f, 0.60f);
    colors[ImGuiCol_ButtonActive]           = ImVec4(0.13f, 0.75f, 1.00f, 0.80f);
    colors[ImGuiCol_Header]                 = ImVec4(0.13f, 0.75f, 0.55f, 0.40f);
    colors[ImGuiCol_HeaderHovered]          = ImVec4(0.13f, 0.75f, 0.75f, 0.60f);
    colors[ImGuiCol_HeaderActive]           = ImVec4(0.13f, 0.75f, 1.00f, 0.80f);
    colors[ImGuiCol_Separator]              = ImVec4(0.13f, 0.75f, 0.55f, 0.40f);
    colors[ImGuiCol_SeparatorHovered]       = ImVec4(0.13f, 0.75f, 0.75f, 0.60f);
    colors[ImGuiCol_SeparatorActive]        = ImVec4(0.13f, 0.75f, 1.00f, 0.80f);
    colors[ImGuiCol_ResizeGrip]             = ImVec4(0.13f, 0.75f, 0.55f, 0.40f);
    colors[ImGuiCol_ResizeGripHovered]      = ImVec4(0.13f, 0.75f, 0.75f, 0.60f);
    colors[ImGuiCol_ResizeGripActive]       = ImVec4(0.13f, 0.75f, 1.00f, 0.80f);
    colors[ImGuiCol_Tab]                    = ImVec4(0.13f, 0.75f, 0.55f, 0.80f);
    colors[ImGuiCol_TabHovered]             = ImVec4(0.13f, 0.75f, 0.75f, 0.80f);
    colors[ImGuiCol_TabActive]              = ImVec4(0.13f, 0.75f, 1.00f, 0.80f);
    colors[ImGuiCol_TabUnfocused]           = ImVec4(0.18f, 0.18f, 0.18f, 1.00f);
    colors[ImGuiCol_TabUnfocusedActive]     = ImVec4(0.36f, 0.36f, 0.36f, 0.54f);
    // colors[ImGuiCol_DockingPreview]         = ImVec4(0.13f, 0.75f, 0.55f, 0.80f);
    // colors[ImGuiCol_DockingEmptyBg]         = ImVec4(0.13f, 0.13f, 0.13f, 0.80f);
    colors[ImGuiCol_PlotLines]              = ImVec4(0.61f, 0.61f, 0.61f, 1.00f);
    colors[ImGuiCol_PlotLinesHovered]       = ImVec4(1.00f, 0.43f, 0.35f, 1.00f);
    colors[ImGuiCol_PlotHistogram]          = ImVec4(0.90f, 0.70f, 0.00f, 1.00f);
    colors[ImGuiCol_PlotHistogramHovered]   = ImVec4(1.00f, 0.60f, 0.00f, 1.00f);
    colors[ImGuiCol_TableHeaderBg]          = ImVec4(0.19f, 0.19f, 0.20f, 1.00f);
    colors[ImGuiCol_TableBorderStrong]      = ImVec4(0.31f, 0.31f, 0.35f, 1.00f);
    colors[ImGuiCol_TableBorderLight]       = ImVec4(0.23f, 0.23f, 0.25f, 1.00f);
    colors[ImGuiCol_TableRowBg]             = ImVec4(0.00f, 0.00f, 0.00f, 0.00f);
    colors[ImGuiCol_TableRowBgAlt]          = ImVec4(1.00f, 1.00f, 1.00f, 0.07f);
    colors[ImGuiCol_TextSelectedBg]         = ImVec4(0.26f, 0.59f, 0.98f, 0.35f);
    colors[ImGuiCol_DragDropTarget]         = ImVec4(1.00f, 1.00f, 0.00f, 0.90f);
    colors[ImGuiCol_NavHighlight]           = ImVec4(0.26f, 0.59f, 0.98f, 1.00f);
    colors[ImGuiCol_NavWindowingHighlight]  = ImVec4(1.00f, 1.00f, 1.00f, 0.70f);
    colors[ImGuiCol_NavWindowingDimBg]      = ImVec4(0.80f, 0.80f, 0.80f, 0.20f);
    colors[ImGuiCol_ModalWindowDimBg]       = ImVec4(0.80f, 0.80f, 0.80f, 0.35f);
}
void StyleImGui(){
    ImVec4* colors = ImGui::GetStyle().Colors;
    colors[ImGuiCol_Text]                  = ImVec4(0.0f, 0.0f, 0.0f, 1.00f);  // Text tối để tương phản
    colors[ImGuiCol_TextDisabled]          = ImVec4(0.40f, 0.40f, 0.40f, 1.00f);
    colors[ImGuiCol_WindowBg]              = ImVec4(0.90f, 0.95f, 1.00f, 1.00f);  // Nền xanh rất nhạt
    colors[ImGuiCol_ChildBg]               = ImVec4(0.87f, 0.94f, 1.00f, 1.00f);
    colors[ImGuiCol_PopupBg]               = ImVec4(0.80f, 0.90f, 1.00f, 1.00f);
    colors[ImGuiCol_Border]                = ImVec4(0.60f, 0.80f, 1.00f, 0.70f);
    colors[ImGuiCol_BorderShadow]          = ImVec4(0.00f, 0.00f, 0.00f, 0.00f);
    colors[ImGuiCol_FrameBg]               = ImVec4(0.75f, 0.88f, 1.00f, 1.00f);
    colors[ImGuiCol_FrameBgHovered]        = ImVec4(0.65f, 0.85f, 1.00f, 1.00f);
    colors[ImGuiCol_FrameBgActive]         = ImVec4(0.55f, 0.80f, 1.00f, 1.00f);
    colors[ImGuiCol_TitleBg]               = ImVec4(0.30f, 0.60f, 0.90f, 1.00f);
    colors[ImGuiCol_TitleBgActive]         = ImVec4(0.20f, 0.60f, 0.95f, 1.00f);
    colors[ImGuiCol_TitleBgCollapsed]      = ImVec4(0.70f, 0.85f, 1.00f, 0.75f);
    colors[ImGuiCol_MenuBarBg]             = ImVec4(0.80f, 0.90f, 1.00f, 1.00f);
    colors[ImGuiCol_ScrollbarBg]           = ImVec4(0.90f, 0.95f, 1.00f, 0.50f);
    colors[ImGuiCol_ScrollbarGrab]         = ImVec4(0.40f, 0.70f, 1.00f, 1.00f);
    colors[ImGuiCol_ScrollbarGrabHovered]  = ImVec4(0.30f, 0.65f, 1.00f, 1.00f);
    colors[ImGuiCol_ScrollbarGrabActive]   = ImVec4(0.20f, 0.60f, 1.00f, 1.00f);
    colors[ImGuiCol_CheckMark]             = ImVec4(0.00f, 0.50f, 1.00f, 1.00f);
    colors[ImGuiCol_SliderGrab]            = ImVec4(0.30f, 0.70f, 1.00f, 1.00f);
    colors[ImGuiCol_SliderGrabActive]      = ImVec4(0.20f, 0.60f, 1.00f, 1.00f);
    colors[ImGuiCol_Button]                = ImVec4(0.60f, 0.80f, 1.00f, 1.00f);
    colors[ImGuiCol_ButtonHovered]         = ImVec4(0.45f, 0.75f, 1.00f, 1.00f);
    colors[ImGuiCol_ButtonActive]          = ImVec4(0.30f, 0.65f, 1.00f, 1.00f);
    colors[ImGuiCol_Header]                = ImVec4(0.60f, 0.80f, 1.00f, 1.00f);
    colors[ImGuiCol_HeaderHovered]         = ImVec4(0.45f, 0.75f, 1.00f, 1.00f);
    colors[ImGuiCol_HeaderActive]          = ImVec4(0.30f, 0.65f, 1.00f, 1.00f);
    colors[ImGuiCol_Separator]             = colors[ImGuiCol_Border];
    colors[ImGuiCol_SeparatorHovered]      = ImVec4(0.40f, 0.70f, 1.00f, 1.00f);
    colors[ImGuiCol_SeparatorActive]       = ImVec4(0.20f, 0.60f, 1.00f, 1.00f);
    colors[ImGuiCol_ResizeGrip]            = ImVec4(0.40f, 0.70f, 1.00f, 1.00f);
    colors[ImGuiCol_ResizeGripHovered]     = ImVec4(0.30f, 0.65f, 1.00f, 1.00f);
    colors[ImGuiCol_ResizeGripActive]      = ImVec4(0.20f, 0.60f, 1.00f, 1.00f);
    colors[ImGuiCol_Tab]                   = ImVec4(0.70f, 0.85f, 1.00f, 0.90f);
    colors[ImGuiCol_TabHovered]            = ImVec4(0.45f, 0.75f, 1.00f, 1.00f);
    colors[ImGuiCol_TabActive]             = ImVec4(0.30f, 0.65f, 1.00f, 1.00f);
    colors[ImGuiCol_TabUnfocused]          = ImVec4(0.80f, 0.90f, 1.00f, 1.00f);
    colors[ImGuiCol_TabUnfocusedActive]    = ImVec4(0.70f, 0.85f, 1.00f, 1.00f);
    colors[ImGuiCol_PlotLines]             = ImVec4(0.30f, 0.60f, 1.00f, 1.00f);
    colors[ImGuiCol_PlotLinesHovered]      = ImVec4(0.00f, 0.40f, 0.90f, 1.00f);
    colors[ImGuiCol_PlotHistogram]         = ImVec4(0.20f, 0.60f, 0.90f, 1.00f);
    colors[ImGuiCol_PlotHistogramHovered]  = ImVec4(0.00f, 0.50f, 0.90f, 1.00f);
    colors[ImGuiCol_TextSelectedBg]        = ImVec4(0.20f, 0.60f, 1.00f, 0.35f);
    colors[ImGuiCol_DragDropTarget]        = ImVec4(0.00f, 0.60f, 1.00f, 1.00f);
    colors[ImGuiCol_NavHighlight]          = ImVec4(0.00f, 0.60f, 1.00f, 1.00f);
    colors[ImGuiCol_NavWindowingHighlight] = ImVec4(1.00f, 1.00f, 1.00f, 0.70f);
    colors[ImGuiCol_NavWindowingDimBg]     = ImVec4(0.60f, 0.80f, 1.00f, 0.20f);
    colors[ImGuiCol_ModalWindowDimBg]      = ImVec4(0.60f, 0.80f, 1.00f, 0.35f);
}
void CustomText(const char* label) {
    // ImGui::PushStyleColor(ImGuiCol_Text, Color7);
    //màu xanh lá cây đậm
     ImGui::PushStyleColor(ImGuiCol_Text, ImVec4(0.13f, 0.75f, 0.55f, 1.00f));
    //ImGui::Text("");
    ImGui::Text(label);
    ImGui::PopStyleColor(1);
}
bool CustomTextInput(const char* label, string& text, bool integerOnly)
{
    // Create a unique ID using both the label and the memory address of the text string
    string textInputID = "##textInput_" + string(label) + "_" + to_string((uintptr_t)&text);
    static unordered_map<string, array<char, 256>> buffers;
    auto& buffer = buffers[textInputID];
    if (buffer[0] == '\0') {
        strncpy(buffer.data(), text.c_str(), buffer.size() - 1);
        buffer[buffer.size() - 1] = '\0';
    }
    
    ImGuiInputTextFlags flags = ImGuiInputTextFlags_None;
    if (integerOnly)
        flags |= ImGuiInputTextFlags_CharsDecimal;

    bool changed = ImGui::InputText(textInputID.c_str(), buffer.data(), buffer.size(), flags);
    
    if (changed)
        text = buffer.data();

    return changed;
}
NSString* GetDocumentsPath() {
    return NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES)[0];
}
void SaveToFile(const string& content) {
    NSString *filePath = [GetDocumentsPath() stringByAppendingPathComponent:@"Test.txt"];
    ofstream outFile([filePath UTF8String], ios::app);
    if (outFile.is_open()) {
        outFile << content << endl;
    }
}
void SaveToFile(int value) {
    SaveToFile("giatri: " + to_string(value));
}
struct KillOption {
    const char* name;
    int killMode;
};
KillOption killOptions[] = {
    { "Mặc Định Theo Skin", 0 },
    { "Airi Thứ Nguyên Vệ Thần", 12 },
    { "Alice Eternal Sailor Chibi Moon", 5 },
    { "Allain Lân Sư Vũ Thần", 30 },
    { "Aya Công Chúa Cầu Vồng", 17 },
    { "Biron Yuji Itadori", 24 },
    { "Butterfly Thánh Nữ Khởi Nguyên", 7 },
    { "Capheny Càn Nguyên Điện Chủ", 29 },
    { "Điêu Thuyền Eternal Salor Moon", 4 },
    { "Eland'orr Tuxedo", 6 },
    { "Enzo Kurapika", 8 },
    { "Grakk Thần Ẩm Thực", 14 },
    { "Hayate Tu Di Thánh Đế", 2 },
    {"Hayate Siêu Đạo Chích Kid", 36},
    { "Ilumia Lưỡng Nghi Long Hậu", 26 },
    { "Krixi Phù Thuỷ Thời Không", 19 },
    { "Liliana Ma Pháp Tối Thượng", 23 },
    { "Murad Thiên Luân Kiếm Thánh", 21 },
    { "Murad Tuyệt Thế Thần Binh", 13 },
    { "Nakroth Bạch Diện Chiến Thương", 20 },
    { "Nakroth Killua", 9 },
    { "Nakroth Producer Tia Chớp", 18 },
    { "Nakroth Quỷ Thương Liệp Đế", 16 },
    { "Ngộ Không Tân Niên Võ Thánh", 3 },
    { "Paine Megumi Fushiguro", 34 },
    { "Raz Gon", 10 },
    { "Tel'Annas Lân Quang Thánh Điệu", 31 },
    { "Triệu Vân Thần Tài", 1 },
    { "Tulen Satoru Gojo", 25 },
    { "Veera Phù Thuỷ Hội Hoạ", 22 },
    { "Veres Lưu Ly Long Mẫu", 15 },
    { "VioLet Thứ Nguyên Vệ Thần", 28 },
    { "Violet Nobara Kugisaki", 33 },
    { "Yena Huyền Cửu Thiên", 11 },
    { "Butterfly Bình Minh Tận Thế", 32 },
    { "Valhein Thứ Nguyên Vệ Thần", 27 },
    { "Kaine Thợ Săn Chính Nghĩa", 37 },
    { "Stuart Siêu Trùm Phản Diện", 42 },
    { "Tel'Annas Thứ Nguyên Vệ Thần", 38 },
    { "Rouie Linh Sứ Thời Không", 40 },
    {"Yorn Conan Edogawa",35},
};
int selectedValue2 = 0;
int selectedValue = 0; 
struct HeroSkinOption {
    const char* name; // Option name
    int heroId;       // Hero ID
    int skinId;       // Skin ID
};
HeroSkinOption heroOptions[] = {
{("Mặc Định Theo Skin"), 0, 0 },
{("Airi Thứ Nguyên Vệ Thần"), 130, 15 },
{("Alice Eternal Sailor Chibi Moon"), 118, 12 },
{("Aya Công Chúa Cầu Vồng"), 543, 7 },
{("Bijan Thời Chi Kì Lữ"), 548, 5 },
{("Billow Thiên Tướng - Độ Ách"), 599, 1 },
{("Biron Itadori Yuji"), 597, 2 },
{("Bolt Baron Thiên Phủ - Tư Mệnh"), 598, 2 },
{("Butterfly Bình Minh Tận Thế"), 116, 20 },
{("Butterfly Kim Ngư Thần Nữ"), 116, 14 },
{("Butterfly Thánh Nữ Khởi Nguyên"), 116, 16 },
{("Capheny Càn Nguyên Điện Chủ"), 524, 14 },
{("Điêu Thuyền Eternal Sailor Moon"), 152, 12 },
{("Eland'orr Tuxedo"), 199, 6 },
{("Enzo Kurapika"), 195, 8 },
{("Florentino Kỷ Nguyên Hổ Phách"), 521, 13 },
{ "Hayate Siêu Đạo Chích Kid", 132, 13 },
{("Ilumia Lưỡng Nghi Long Hậu"), 136, 13 },
{("Krixi Phù Thủy Thời Không"), 106, 20 },
{("Lauriel Thứ Nguyên Vệ Thần"), 141, 11 },
{("Liliana Ma Pháp Tối Thượng"), 510, 15 },
{("Murad Thiên Luân Kiếm Thánh"), 131, 18 },
{("Murad Tuyệt Thế Thần Binh"), 131, 16 },
{("Nakroth Bạch Diện Chiến Thương"), 150, 15 },
{("Nakroth Killua"), 150, 12 },
{("Nakroth Quỷ Thương Liệp Đế"), 150, 13 },
{("Paine Megumi Fushiguro"), 137, 6 },
{("Raz Gon"), 157, 11 },
{("Rouie Linh Sứ Thời Không"), 191, 9 },
{("Telannas Kỷ Nguyên Hổ Phách"), 501, 20 },
{("Telannas Lân Quang Thánh Điệu"), 501, 19 },
{("Telannas Thứ Nguyên Vệ Thần"), 501, 8 },
{("Tulen Satoru Gojo"), 190, 15 },
{("Veera Thất Sát - Thượng Sinh"), 109, 15 },
{("Veres Lưu Ly Long Mẫu"), 520, 11 },
{("Violet Nobara Kugisaki"), 111, 20 },
{("Violet Thần Long Tỷ Tỷ"), 111, 15 },
{("Violet Thứ Nguyên Vệ Thần"), 111, 7 },
{("Yena Huyền Cửu Thiên"), 154, 12 },
{("Yena Trấn Yêu Thần Lộc"), 154, 13 },
{("Zephys Kỷ Nguyên Hổ Phách"), 107, 14 },
{("Valhein Thứ Nguyên Vệ Thần"), 133, 14 },
{("Stuart Siêu Trùm Phản Diện"), 174, 8 },
{("Bijan Lữ Hành Thời Không"), 548, 5 },
{("Rouie Linh Sứ Thời Không"), 191, 9 },
{ "Yorn Edogawa Conan", 112, 15 },

};

enum EquipID {
    CauBangSuong  = 1242,  // Cầu Băng Sương
    ThuanNhamThach  = 1340,  // Thuẫn Nham Thạch
    ThuongKhungKiem  = 1149,  // Thương Khung Kiếm
    GiapHoiSinh  = 1337,  // Giáp Hồi Sinh
    LiemDoatMenh  = 11271, // Liềm Đoạt Mệnh
    HerculesThinhNo  = 1328,  // Hercules Thịnh Nộ

    DaiDiaThanKhien  = 16211, // Đại Địa Thần Khiên
    DaiDiaMaNhan  = 16212, // Đại Địa Ma Nhãn
    DaiDiaThanToc  = 16213, // Đại Địa Thần Tốc
    DaiDiaMoTroi  = 16214, // Đại Địa Mở Trói
    DaiDiaHoiHuyet  = 16215, // Đại Địa Hồi Huyết

    LietHoaThanKhien  = 16231, // Liệt Hỏa Thần Khiên
    LietHoaMaNhan  = 16232, // Liệt Hỏa Ma Nhãn
    LietHoaThanToc  = 16233, // Liệt Hỏa Thần Tốc
    LietHoaMoTroi  = 16234, // Liệt Hỏa Mở Trói
    LietHoaHoiHuyet  = 16235, // Liệt Hỏa Hồi Huyết

    CungTaMa  = 1145,  // Cung Tà Ma
    XaNhatCung  = 1148,   // Xạ Nhật Cung

    
    KiemNgan = 1111, // Kiếm Ngắn
    DaoGam = 1112, // Dao Găm
    GangTay = 1113, // Găng Tay
    ChuyMau = 1114, // Chuỳ Máu
    ChuyXich = 1115, // Chuỳ Xích
    KiemDai = 1121, // Kiếm Dài
    ChuyCo = 1122, // Chuỳ Cổ
    SongDao = 1123, // Song Đao
    ThuongDauSi = 1124, // Thương Đầu Sĩ
    GuomUriel = 1125, // Gươm Uriel
    PhiTieu = 1129, // Phi Tiêu
    HuyetCung = 1130, // Huyết Cung
    
    ThuongLonginus = 1137, // Thương Longinus
    KiemFefnir = 1126, // Kiếm Fefnir
    ThanhKiem = 1133, // Thánh Kiếm
    KiemMuramasa = 1127, // Kiếm Muramasa
    QuyKiem = 1132, // Quỷ Kiếm
    PhucHopKiem = 1134, // Phục Hợp Kiếm
    SongDaoBaoTap = 1136, // Song Đao Bão Táp
    Nanh = 1138,     // Nanh Fenrir
    DietThanCung = 1141, // Diệt Thần Cung
    GuomSamSet = 1142, // Gươm Samset
    ThuongXuyenPha = 1144, // Thương Xuyên Phá
    VuotHungTan = 11361, // Vượt Hung Tàn

    DaoTruyHon = 11210, // Đao Truy Hồn

    SachPhep = 1211, // Sách Phép
    NhanLaPis = 1212, // Nhẫn Lã Phí
    DayChuyenMaThuat = 1213, // Dây Chuyền Ma Thuật
    SachCo = 1214, // Sách Cổ
    NhanMaPhap = 1215, // Nhẫn Ma Pháp
    SoMaThuat = 1221, // Sớ Ma Thuật
    GuomNguyenTo = 1223, // Gươm Nguyên Tố
    MatNaMaQuai =1224, // Mặt Nạ Ma Quái
    PhuongHoangLe = 1225, // Phượng Hoàng Lệ
    VongDucHanh = 1226, // Vòng Đức Hạnh
    HuyetTruong = 1222, // Huyết Trượng
    TruongHonMang = 1231,// Trượng Hỗn Mang
    XuyenTamLenh = 1240, // Xuyên Tâm Lệnh
    SachTruyHon = 12211, // Sách Truy Hồn
    DayChuyenLucBao = 1244, // Dây Chuyền Lục Bảo
    CauChiemTinh = 1247, // Cầu Chiêm Tinh
    TruongBungNo = 1233, // Trượng Bùng Nổ
    VuongMienHecate = 1232, //Vương Miện Hecate
    NgocDaiPhapSu = 1237, // Ngọc Đại Pháp Sư
    QuyenTruongRhea = 1227, // Quyên Trượng Rhea
    ThapTuKiem = 1228, // Thập Tự Kiếm
    TruongBang = 1234, //Trượng Băng
    MatNaBerith = 1235, // Mặt Nạ Berith
    GuomTanThe = 1236, // Gươm Tận Thế
    GuomHienTriet = 1239, // Gươm Hiền Triết
    SachThanh = 1238, // Sách Thánh
    BangNhanSkadi = 1243, // Băng Nhẫn Skadi




    NhanHongNgoc = 1311, // Nhẫn Hồng Ngọc
    GiapNhe = 1312, // Giáp Nhẹ
    GangGiacDau = 1313, // Găng Giác Đấu
    BuaSucManh = 1314, //Bùa Sức Mạnh
    DayChuyenHongNgoc = 1315, // Dây Chuyền Hồng Ngọc
    GiapChan = 1321, // Giáp Chân
    TimIncubus = 1322, // Tim Incubus
    DaiKhangPhep = 1323, // Đại Khang Phép
    GangBachKim = 1324, // Găng Bạch Kim
    GiapHiepSi = 1325, // Giáp Hiệp Sĩ
    GiapThongKho = 1327, // Giáp Thông Khổ
    GiapCuongNo = 1338, // Giáp Cuồng Nộ
    AoChoangThanRa = 1331, // Áo Chống Thần Ra
    KhienThatTruyen = 1336, // Khiên Thất Truyền
    KhienHuyenThoai = 1333, // Khiên Huyền Thoại
    GiapGaia = 1334, // Giáp Gaia
    HuanChuongTroy = 1335, // Huân Chương Troy
    RiuHyoga = 1128, // Rìu Hyoga
    AoChoangBangGia = 13310, // Áo Choàng Băng Giá
    PhuChuTruongSinh =1339, // Phù Chú Trường Sinh

    GiayThep = 1411, // Giày Thép
    GiayHoVe = 1421, // Giày Hộ Vệ
    GiayKienCuong = 1422, // Giày Kiên Cường
    GiayThuatSi = 1423, // Giày Thuật Sĩ
    GiayPhuThuy = 1424, // Giày Phù Thủy
    GiayDuMuc = 1425, // Giày Dụ Mục
    GiayHermes = 1426, // Giày Hermes

    RuaThoSan = 1511, // Rưa Thợ Săn
    GuomHienTe = 1521, // Gươm Hiến Tế
    RiuGnoll = 1522, // Rưa Gnoll
    DaoTruyKich = 1523, // Đao Truy Kích
    CungGioLoc = 1524, // Cung Gió Lộc
    GuomLoki  = 1531, // Gươm Loki
    RiuLeviathan = 1532, // Rưa Leviathan
    KiemTruyHon = 1533, // Kiếm Truy Hồn
    CungBaoTo = 1534, // Cung Bao Tố

    NguyenToBaoThach = 1611, // Nguyên Tố Bảo Thạch
    ThoHeBaoThach = 1621, // Thổ Hệ Bảo Thạch
    HoaHeBaoThach = 1622, // Hỏa Hệ Bảo Thạch
};
struct EquipSkill {
    int id;
    int cooldown;
    int index;
    int skillBeanAmount;
};

struct ItemInfo {
    EquipID id;
    int price;
    int sellPrice;
};
unordered_map<EquipID, ItemInfo> itemBuySell;
struct ChildItem {
    ItemInfo item;
    int count;
    ChildItem(EquipID id, int c) : item(itemBuySell[id]), count(c) {}
};
struct DadItem {
    vector<ChildItem> items;
    int CosthaveItem;
}; 
unordered_map<EquipID, DadItem> Daditem;

void initItemBuySell() {
    itemBuySell[GiapHoiSinh] = {GiapHoiSinh, 2400, 1440};
    itemBuySell[CauBangSuong] = {CauBangSuong, 2200, 1320};
    itemBuySell[LiemDoatMenh] = {LiemDoatMenh, 2000, 1200};
    itemBuySell[ThuongKhungKiem] = {ThuongKhungKiem, 2120, 1272};
    itemBuySell[ThuanNhamThach] = {ThuanNhamThach, 1980, 1188};
    itemBuySell[HerculesThinhNo] = {HerculesThinhNo, 2080, 1248};

    itemBuySell[CungTaMa] = {CungTaMa, 2250, 1350};
    itemBuySell[XaNhatCung] = {XaNhatCung, 2000, 1200};

    itemBuySell[KiemNgan] = {KiemNgan, 250, 150};
    itemBuySell[DaoGam] = {DaoGam, 290, 174};
    itemBuySell[GangTay] = {GangTay, 300, 180};
    itemBuySell[ChuyMau] = {ChuyMau, 410, 246};
    itemBuySell[ChuyXich] = {ChuyXich, 450, 270};
    itemBuySell[KiemDai] = {KiemDai, 910, 546};
    itemBuySell[ChuyCo] = {ChuyCo, 740, 444};
    itemBuySell[SongDao] = {SongDao, 780, 468};
    itemBuySell[ThuongDauSi] = {ThuongDauSi, 830, 498};
    itemBuySell[PhiTieu] = {PhiTieu, 750, 450};
    itemBuySell[GuomUriel] = {GuomUriel, 2020, 1212};
    itemBuySell[DietThanCung] = {DietThanCung, 2980, 1788};
    itemBuySell[DaoTruyHon] = {DaoTruyHon, 1900, 1788};
    itemBuySell[ThuongLonginus] = {ThuongLonginus, 2030, 1218};
    itemBuySell[KiemFefnir] = {KiemFefnir, 2040, 1224};
    itemBuySell[ThanhKiem] = {ThanhKiem, 2120, 1272};
    itemBuySell[KiemMuramasa] = {KiemMuramasa, 2020, 1212};
    itemBuySell[QuyKiem] = {QuyKiem, 1740, 1044};
    itemBuySell[PhucHopKiem] = {PhucHopKiem, 2150, 1290};
    itemBuySell[SongDaoBaoTap] = {SongDaoBaoTap, 1920, 1152};
    itemBuySell[Nanh] = {Nanh, 2950, 1770};
    itemBuySell[GuomSamSet] = {GuomSamSet, 1900, 1140};
    itemBuySell[VuotHungTan] = {VuotHungTan, 1960, 1176};
    itemBuySell[ThuongXuyenPha] = {ThuongXuyenPha, 1900, 1140};

    itemBuySell[SachPhep] = {SachPhep, 300, 180};
    itemBuySell[NhanLaPis] = {NhanLaPis, 220, 132};
    itemBuySell[DayChuyenMaThuat] = {DayChuyenMaThuat, 120, 72};
    itemBuySell[SachCo] = {SachCo, 540, 324};
    itemBuySell[NhanMaPhap] = {NhanMaPhap, 300, 180};
    itemBuySell[SoMaThuat] = {SoMaThuat, 820, 492};
    itemBuySell[GuomNguyenTo] = {GuomNguyenTo, 820, 492};
    itemBuySell[MatNaMaQuai] = {MatNaMaQuai, 960, 576};
    itemBuySell[PhuongHoangLe] = {PhuongHoangLe, 500, 300};
    itemBuySell[VongDucHanh] = {VongDucHanh, 720, 432};
    itemBuySell[HuyetTruong] = {HuyetTruong, 900, 540};
    itemBuySell[TruongHonMang] = {TruongHonMang, 2050, 1230};
    itemBuySell[XuyenTamLenh] = {XuyenTamLenh, 1980, 1188};
    itemBuySell[DayChuyenLucBao] = {DayChuyenLucBao, 1800, 1080};
    itemBuySell[TruongBungNo] = {TruongBungNo, 1800, 1080};
    itemBuySell[VuongMienHecate] = {VuongMienHecate, 2400, 1440};
    itemBuySell[NgocDaiPhapSu] = {NgocDaiPhapSu, 1800, 1080};
    itemBuySell[QuyenTruongRhea] = {QuyenTruongRhea, 2050, 1230};
    itemBuySell[ThapTuKiem] = {ThapTuKiem, 1900, 1140};
    itemBuySell[TruongBang] = {TruongBang, 2020, 1212};
    itemBuySell[MatNaBerith] = {MatNaBerith, 1800, 1080};
    itemBuySell[GuomTanThe] = {GuomTanThe, 1800, 1080};
    itemBuySell[GuomHienTriet] = {GuomHienTriet, 2100, 1260};
    itemBuySell[SachThanh] = {SachThanh, 2990, 1794};
    itemBuySell[BangNhanSkadi] = {BangNhanSkadi, 2100, 1260};

    itemBuySell[NhanHongNgoc] = {NhanHongNgoc, 300, 180};
    itemBuySell[GiapNhe] = {GiapNhe, 220, 132};
    itemBuySell[GangGiacDau] = {GangGiacDau, 220, 132};
    itemBuySell[BuaSucManh] = {BuaSucManh, 140, 84};
    itemBuySell[DayChuyenHongNgoc] = {DayChuyenHongNgoc, 540, 324};
    itemBuySell[GiapChan] = {GiapChan, 900, 540};
    itemBuySell[TimIncubus] = {TimIncubus, 720, 432};
    itemBuySell[DaiKhangPhep] = {DaiKhangPhep, 1000, 600};
    itemBuySell[GangBachKim] = {GangBachKim, 660, 396};
    itemBuySell[GiapHiepSi] = {GiapHiepSi, 730, 438};
    itemBuySell[GiapThongKho] = {GiapThongKho, 1940, 1164};
    itemBuySell[GiapCuongNo] = {GiapCuongNo, 1900, 1140};
    itemBuySell[AoChoangThanRa] = {AoChoangThanRa, 1900, 1140};
    itemBuySell[KhienThatTruyen] = {KhienThatTruyen, 2100, 1260};
    itemBuySell[KhienHuyenThoai] = {KhienHuyenThoai, 2180, 1308};
    itemBuySell[GiapGaia] = {GiapGaia, 1960, 1176};
    itemBuySell[HuanChuongTroy] = {HuanChuongTroy, 2320, 1392};
    itemBuySell[RiuHyoga] = {RiuHyoga, 1920, 1152};
    itemBuySell[AoChoangBangGia] = {AoChoangBangGia, 1970, 1182};
    itemBuySell[PhuChuTruongSinh] = {PhuChuTruongSinh, 1980, 1188};

    itemBuySell[GiayThep] = {GiayThep, 250, 150};

    itemBuySell[GiayHoVe] = {GiayHoVe, 700, 420};
    itemBuySell[GiayKienCuong] = {GiayKienCuong, 700, 420};
    itemBuySell[GiayThuatSi] = {GiayThuatSi, 700, 420};
    itemBuySell[GiayPhuThuy] = {GiayPhuThuy, 700, 420};
    itemBuySell[GiayDuMuc] = {GiayDuMuc, 700, 420};
    itemBuySell[GiayHermes] = {GiayHermes, 700, 420};

    itemBuySell[RuaThoSan] = {RuaThoSan, 250, 150};

    itemBuySell[GuomHienTriet] = {GuomHienTriet, 750, 450};
    itemBuySell[RiuGnoll] = {RiuGnoll, 750, 450};
    itemBuySell[DaoTruyKich] = {DaoTruyKich, 750, 450};
    itemBuySell[CungGioLoc] = {CungGioLoc, 750, 450};

    itemBuySell[GuomLoki] = {GuomLoki, 1750, 1050};
    itemBuySell[RiuLeviathan] = {RiuLeviathan, 1750, 1050};
    itemBuySell[KiemTruyHon] = {KiemTruyHon, 1750, 1050};
    itemBuySell[CungBaoTo] = {CungBaoTo, 1750, 1050};

    itemBuySell[NguyenToBaoThach] = {NguyenToBaoThach, 300, 180};
    itemBuySell[ThoHeBaoThach] = {ThoHeBaoThach, 900, 540};
    itemBuySell[HoaHeBaoThach] = {HoaHeBaoThach, 900, 540};

    itemBuySell[DaiDiaThanKhien] = {DaiDiaThanKhien, 1600, 960};
    itemBuySell[DaiDiaMaNhan] = {DaiDiaMaNhan, 1600, 960};
    itemBuySell[DaiDiaThanToc] = {DaiDiaThanToc, 1600, 960};
    itemBuySell[DaiDiaMoTroi] = {DaiDiaMoTroi, 1600, 960};
    itemBuySell[DaiDiaHoiHuyet] = {DaiDiaHoiHuyet, 1600, 960};
    itemBuySell[LietHoaThanKhien] = {LietHoaThanKhien, 1600, 960};
    itemBuySell[LietHoaMaNhan] = {LietHoaMaNhan, 1600, 960};
    itemBuySell[LietHoaThanToc] = {LietHoaThanToc, 1600, 960};
    itemBuySell[LietHoaMoTroi] = {LietHoaMoTroi, 1600, 960};
    itemBuySell[LietHoaHoiHuyet] = {LietHoaHoiHuyet, 1600, 960};
}
struct ItemData {
    EquipID id;
    int cost;
    int sellPrice;
    int cdRemain;
    int index; // slot hiện tại (-1 nếu chưa có)
    bool shouldBuy;
    int cdmax;
};
static ItemData itemsold;
static ItemData itembuy;
vector<ItemData> items = {
    {GiapHoiSinh, itemBuySell[GiapHoiSinh].price, itemBuySell[GiapHoiSinh].sellPrice, 0, -1,  true,150000},  // Giáp hồi sinh
    {CauBangSuong, itemBuySell[CauBangSuong].price, itemBuySell[CauBangSuong].sellPrice,  0, -1,  true,75000}, // Cầu băng sương
    {LiemDoatMenh, itemBuySell[LiemDoatMenh].price, itemBuySell[LiemDoatMenh].sellPrice, 0, -1,  true,90000}, // Liềm đoạt mệnh
    {ThuongKhungKiem, itemBuySell[ThuongKhungKiem].price, itemBuySell[ThuongKhungKiem].sellPrice, 0, -1,  true,90000}, // Thương khung kiếm
    {ThuanNhamThach, itemBuySell[ThuanNhamThach].price, itemBuySell[ThuanNhamThach].sellPrice, 0, -1,  true,60000},  // Thuẫn Nham Thạch
    {HerculesThinhNo, itemBuySell[HerculesThinhNo].price, itemBuySell[HerculesThinhNo].sellPrice, 0, -1,  true,60000}, // Hercules thịnh nộ
    {CungTaMa, itemBuySell[CungTaMa].price, itemBuySell[CungTaMa].sellPrice, 0, -1,  true,60000},
    {XaNhatCung, itemBuySell[XaNhatCung].price, itemBuySell[XaNhatCung].sellPrice, 0, -1,  true,60000},
    
};
vector<EquipSkill> validEquipSkills;
unordered_map<int, EquipSkill> equipSkillMap;
struct ItemOption {
    const char* name;
    ItemData item;
};
static const ItemOption itemOptions[] = {
    {("Giáp Hồi sinh"), items[0]},
    {("Cầu Băng Sương"), items[1]},
    {("Liềm Đoạt Mệnh"), items[2]},
    {("Thương Khung Kiếm"), items[3]},
    {("Thuẫn Nham Thạch"), items[4]},
    {("Hercules Thịnh Nộ"), items[5]},
    {("Cung Tà Ma"), items[6]},
    {("Xạ Nhật Cung"), items[7]}
};
const int ITEM_COUNT = sizeof(itemOptions) / sizeof(ItemOption);
const int COMBO_COUNT = 8;
static int selectedIndices[COMBO_COUNT] = { 0, 1, 2, 3, 4, 5, 6, 7 };
static bool isEnabled[COMBO_COUNT] = { true, true, true, true, true, true,true,true};
vector<ItemData> BuildSelectedItemsVector(vector<ItemData>& items,int selectedIndices[COMBO_COUNT],bool isEnabled[COMBO_COUNT]) 
{
    vector<ItemData> selectedItems;
    for (int i = 0; i < COMBO_COUNT; ++i) {
        if (isEnabled[i] && selectedIndices[i] >= 0) {
            int indexInItems = selectedIndices[i];
            if (indexInItems >= 0 && indexInItems < items.size()) {
                selectedItems.push_back(items[indexInItems]);
            }
        }
    }
    return selectedItems;
}

void initDaditem() {
    Daditem[GiapHoiSinh] = DadItem{
    { ChildItem(KiemDai, 1), ChildItem(GiapNhe, 1) }, 1270
    };

    Daditem[CauBangSuong] = DadItem{
        { ChildItem(SoMaThuat, 1), ChildItem(SachPhep, 2) }, 780
    };

    Daditem[LiemDoatMenh] = DadItem{
        { ChildItem(ChuyXich, 1), ChildItem(KiemNgan, 1) }, 1300
    };

    Daditem[ThuongKhungKiem] = DadItem{
        { ChildItem(KiemDai, 1), ChildItem(NhanMaPhap, 1), ChildItem(NhanHongNgoc, 1) }, 610
    };

    Daditem[ThuanNhamThach] = DadItem{
        { ChildItem(DayChuyenHongNgoc, 1), ChildItem(GiapNhe, 2) }, 1000
    };

    Daditem[HerculesThinhNo] = DadItem{
        { ChildItem(ChuyXich, 1), ChildItem(GiapNhe, 2) }, 1190
    };

    Daditem[CungTaMa] = DadItem{
        { ChildItem(ChuyMau, 1), ChildItem(GangTay, 1), ChildItem(KiemDai, 1) }, 630
    };

    Daditem[XaNhatCung] = DadItem{
        { ChildItem(PhiTieu, 1), ChildItem(GangTay, 1), ChildItem(DaoGam, 1) }, 660
    };

    Daditem[KiemDai] = DadItem{
        { ChildItem(KiemNgan, 1) }, 660
    };

    Daditem[ChuyCo] = DadItem{
        { ChildItem(KiemNgan, 1), ChildItem(DaoGam, 1) }, 200
    };

    Daditem[SongDao] = DadItem{
        { ChildItem(DaoGam, 2) }, 200
    };

    Daditem[ThuongDauSi] = DadItem{
        { ChildItem(KiemNgan, 2) }, 330
    };

    Daditem[PhiTieu] = DadItem{
        { ChildItem(DaoGam, 2) }, 170
    };

    Daditem[SoMaThuat] = DadItem{
        { ChildItem(SachPhep, 2) }, 220
    };

    


    /* Daditem[GuomUriel] = {{ChuyCo, 1},{KiemNgan,1},{GangGiacDau,1}, 1060};
    Daditem[DietThanCung] = {{HuyetTruong, 1},{PhiTieu,1},{GangTay,1}, 830};
    Daditem[DaoTruyHon] = {{KiemDai, 1},{NhanMaPhap,1},{DayChuyenHongNgoc,1}, 150};
    Daditem[ThuongLonginus] = {{ThuongDauSi, 1},{NhanMaPhap,1},{NhanHongNgoc,1}, 1430};
    Daditem[KiemFefnir] = {{PhiTieu, 1},{ChuyMau,1},{ChuyXich,1}, 430};
    Daditem[ThanhKiem] = {{KiemDai, 1},{GangTay,2}, 610};
    Daditem[KiemMuramasa] = {{ThuongDauSi, 1},{KiemNgan,1},{NhanMaPhap,1}, 890};
    Daditem[QuyKiem] = {{KiemDai, 1},{GangTay,1},{DaoGam,1}, 660};
    Daditem[PhucHopKiem] = {{KiemDai, 1},{GangTay,1},{DaoGam,1}, 660};
    Daditem[SongDaoBaoTap] = {{KiemDai, 1},{GangTay,1},{DaoGam,1}, 660};
    Daditem[Nanh] = {{KiemDai, 1},{GangTay,1},{DaoGam,1}, 660};
    Daditem[GuomSamSet] = {{KiemDai, 1},{GangTay,1},{DaoGam,1}, 660}; */
    
    
    
    
}
namespace std {
    template <>
    struct hash<std::pair<EquipID, std::string>> {
        std::size_t operator()(const std::pair<EquipID, std::string>& p) const {
            return std::hash<EquipID>()(p.first) ^ std::hash<std::string>()(p.second);
        }
    };
}
string makeInventoryKey(const vector<EquipID>& inventory) {
    unordered_map<EquipID, int> count;
    for (EquipID id : inventory) count[id]++;
    vector<pair<EquipID, int>> sorted(count.begin(), count.end());
    sort(sorted.begin(), sorted.end());

    string key;
    for (auto& [id, c] : sorted) {
        key += to_string(id) + ":" + to_string(c) + "|";
    }
    return key;
}

int calculateRemainingCostRecursive(EquipID target,unordered_map<EquipID, int>& invCount) 
{
    auto it = Daditem.find(target);
    if (it == Daditem.end()) {
        auto buyIt = itemBuySell.find(target);
        if (buyIt != itemBuySell.end()) return buyIt->second.price;
        return 0;
    }

    const DadItem& dad = it->second;
    int cost = 0;

    for (const ChildItem& child : dad.items) {
        int& available = invCount[child.item.id];
        int need = child.count;

        int used = min(available, need);
        available -= used;
        int missing = need - used;

        if (missing > 0) {
            if (Daditem.count(child.item.id)) {
                for (int i = 0; i < missing; ++i) {
                    cost += calculateRemainingCostRecursive(child.item.id, invCount);
                }
            } else {
                auto buyIt = itemBuySell.find(child.item.id);
                if (buyIt != itemBuySell.end()) {
                    cost += missing * buyIt->second.price;
                }
            }
        }
    }
    cost += dad.CosthaveItem;
    return cost;
}

int calculateRemainingCost(EquipID target, const std::vector<EquipID>& inventory) {
    static std::unordered_map<std::pair<EquipID, std::string>, int> costCache;
    std::string invKey = makeInventoryKey(inventory);
    std::pair<EquipID, std::string> cacheKey = {target, invKey};

    auto it = costCache.find(cacheKey);
    if (it != costCache.end()) {
        return it->second; // ✅ dùng kết quả cũ
    }

    std::unordered_map<EquipID, int> invCount;
    for (EquipID id : inventory) invCount[id]++;

    int cost = calculateRemainingCostRecursive(target, invCount);
    costCache[cacheKey] = cost;
    return cost;
}
enum chongcrackdata
{
    ChongHack1,
    ChongHack2,
    ChongHack3,
    ChongHack4,
    ChongHack5,
    ChongHack6,
    ChongHack7,
    ChongHack8,
    ChongHack9,
    ChongHack10,
    ChongHack11,
    ChongHack12,
    ChongHack13,
    ChongHack14,
    ChongHack15

};
enum il2cppdata{
    Check0,
    Check1,
    Check2,
    Check3,
    Check4,
    Check5,
    Check6,
    Check7,
    Check8,
    Check9,
    CheckA,
    CheckB,
    CheckC,
    CheckD,
    CheckE,
    CheckF,
};

static inline const char* IL2CPP_FRAMEWORK(const char* NAME) {
    NSString *appPath = [[NSBundle mainBundle] bundlePath];
    NSString *binaryPath = [NSString stringWithFormat:@"%s", NAME];
    if ([binaryPath isEqualToString:@"UnityFramework"])
    {
        binaryPath = [appPath stringByAppendingPathComponent:@"Frameworks/UnityFramework.framework/UnityFramework"];
    }
    else
    {
        binaryPath = [appPath stringByAppendingPathComponent:binaryPath];
    }
    return [binaryPath UTF8String];
}
bool Showposition = false;
vector<string> gameObjectNames;
vector<Unity::Vector3> gameObjectPositions;
vector<char> gameObjectChecked;
vector<vector<string>> gameObjectComponents;
struct HeroRankInfo {
    string heroName;
    int isTop;
    int adCode;
    int rank;
    int titleFlag;
    int showType;
};
unordered_map<int, HeroRankInfo> heroRankInfoMap;
Unity::List<void**> *ListView(uintptr_t instance)
{
    void* listplayer = *(void**)((uintptr_t)instance);
    if(listplayer != nullptr)
    {
        return *(Unity::List<void**>**)((uintptr_t)listplayer + EspField[20]);
    }
    return nullptr;
}
monoString *CreateMonoString(const char *str) {
    int length = (int)strlen(str);
    int startIndex = 0;
    monoString *(*String_CreateString)(void *instance, const char *value, int startIndex, int length) =(monoString *(*)(void *, const char *, int, int))((uintptr_t)offset[14]);

    return String_CreateString(NULL, str, startIndex, length);
}
struct EntityInfo {
    Vector3 myPos;
	Vector3 enemyPos;
	Vector3 moveForward;
	int ConfigID;
	float bullettime;
    float Ranger;
    int currentSpeed; 
    float chargetime;
    void* entity;
    float ElsuRange;
};
EntityInfo EnemyTarget1;
EntityInfo EnemyTarget2;
EntityInfo EnemyTarget3;
struct Texture {
    id<MTLTexture> texture; 
    float height;
    float width;
};
id<MTLTexture> LoadImageFromMemory(id<MTLDevice> device, unsigned char* image_data, size_t image_size) {
    CFDataRef imageData = CFDataCreate(kCFAllocatorDefault, image_data, image_size);
    CGDataProviderRef dataProvider = CGDataProviderCreateWithCFData(imageData);
    CGImageRef cgImage = CGImageCreateWithPNGDataProvider(dataProvider, NULL, false, kCGRenderingIntentDefault);
    CFRelease(imageData);
    CGDataProviderRelease(dataProvider);
    if (!cgImage) {
        return nil;
    }
    NSError *error = nil;
    MTKTextureLoader *textureLoader = [[MTKTextureLoader alloc] initWithDevice:device];
    NSDictionary *options = @{MTKTextureLoaderOptionSRGB : @(NO)};
    id<MTLTexture> texture = [textureLoader newTextureWithCGImage:cgImage options:options error:&error];

    if (error) {
        CGImageRelease(cgImage);
        return nil;
    }
    CGImageRelease(cgImage);
    return texture;
}
vector<unsigned char> Base64Decode(const string &in) {
    string base64_chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    vector<unsigned char> out;
    vector<int> T(256, -1);
    for (int i = 0; i < 64; i++) T[base64_chars[i]] = i;

    int val = 0, valb = -8;
    for (unsigned char c : in) {
        if (T[c] == -1) break;
        val = (val << 6) + T[c];
        valb += 6;
        if (valb >= 0) {
            out.push_back(char((val >> valb) & 0xFF));
            valb -= 8;
        }
    }
    return out;
}
id<MTLTexture> LoadTextureFromBase64(id<MTLDevice> device, const string& base64) {
    // 1. Giải mã Base64 thành dữ liệu nhị phân
    vector<unsigned char> decodedData = Base64Decode(base64);

    // 2. Load ảnh từ bộ nhớ
    int width, height, channels;
    unsigned char* imageData = stbi_load_from_memory(decodedData.data(), decodedData.size(), &width, &height, &channels, 4);
    if (!imageData) {
        NSLog(@"[Error] Failed to load image from Base64");
        return nil;
    }

    // 3. Tạo descriptor cho texture
    MTLTextureDescriptor* descriptor = [[MTLTextureDescriptor alloc] init];
    descriptor.pixelFormat = MTLPixelFormatRGBA8Unorm;
    descriptor.width = width;
    descriptor.height = height;
    descriptor.usage = MTLTextureUsageShaderRead;

    // 4. Tạo texture Metal
    id<MTLTexture> texture = [device newTextureWithDescriptor:descriptor];
    if (texture) {
        // Sao chép dữ liệu ảnh vào texture
        MTLRegion region = {{0, 0, 0}, {static_cast<NSUInteger>(width), static_cast<NSUInteger>(height), 1}};
        [texture replaceRegion:region mipmapLevel:0 withBytes:imageData bytesPerRow:width * 4];
    } else {
        NSLog(@"[Error] Failed to create texture");
    }

    // 5. Giải phóng bộ nhớ ảnh
    stbi_image_free(imageData);

    return texture;
}
struct SaveImage {
    int index;
    int HeroID;
    const char* name;
    Texture texture;
};
vector<SaveImage> NetImage;
unordered_map<int, SaveImage> SaveImageMap;
vector<Texture> textures;
void AddTexturesFromImageData(id<MTLDevice> device) {
    for (const auto& heroData : heroArray) {
        Texture tex;
        tex.texture = LoadImageFromMemory(device, heroData.data, heroData.size);
        if(tex.texture == nil) continue;
        tex.width = tex.texture.width;
        tex.height = tex.texture.height;
        SaveImage Temp;
        Temp.HeroID =static_cast<int>(heroData.heroid);
        Temp.index = heroData.index;
        Temp.name = heroData.name;
        Temp.texture = tex;
        SaveImageMap[Temp.HeroID] = Temp;
    }
}

SaveImage GetHeroImageF(int HeroID)
{ 
    auto it = SaveImageMap.find(HeroID);
    if (it != SaveImageMap.end()) return it->second;
    return {-1, -1, "Unknown", {nil, 0, 0}};
}
void saveToFile(string str)
{
    NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES);
    NSString *documentsDirectory = paths[0];
    NSString *filePath = [documentsDirectory stringByAppendingPathComponent:@"Test.txt"];
    ofstream outFile([filePath UTF8String], ios::app);
    if (!outFile.is_open()) {
        return;
    }
	outFile << str << endl;
    outFile.close();
}
float NormalizeAngle(float angle) {
    while (angle > 360)
        angle -= 360;
    while (angle < 0)
        angle += 360;
    return angle;
}

Vector3 NormalizeAngles(Vector3 angles) {
    angles.X = NormalizeAngle(angles.X);
    angles.Y = NormalizeAngle(angles.Y);
    angles.Z = NormalizeAngle(angles.Z);
    return angles;
}
Vector3 Lerp(Vector3 &a,const Vector3 &b, float t) {
    if(Vector3::Distance(a,b) > 1) a = b;
    return Vector3{
        a.X + (b.X - a.X) * t,
        a.Y + (b.Y - a.Y) * t,
        a.Z + (b.Z - a.Z) * t
    };
}
int dem(int num) {
    return (num == 0) ? 1 : (int)pow(10, (int)log10(num) + 1);
}
Vector3 VInt2Vector(VInt3 location, VInt3 forward){
    float demForwardX = dem(forward.X);
    float demForwardY = dem(forward.Y);
    float demForwardZ = dem(forward.Z);
    return Vector3(
        (float)(location.X * demForwardX + forward.X) / (1000 * demForwardX),
        (float)(location.Y * demForwardY + forward.Y) / (1000 * demForwardY),
        (float)(location.Z * demForwardZ + forward.Z) / (1000 * demForwardZ)
    );
}
Vector3 VIntVector(VInt3 location){
    return Vector3((float)(location.X)/(1000), (float)(location.Y)/(1000), (float)(location.Z)/(1000));
}
Vector3 calculateSkillPosition(
    const Vector3& myPosi,
    const Vector3& enemyPosi,
    const Vector3& moveDir,    // Đã chuẩn hóa
    float currentSpeed,
    float bullettime,
    float maxRange,
    float chargetime = 0.0f
) {
    if
    float bulletSpeed = maxRange / bullettime;
    Vector3 enemyStartPos = enemyPosi + moveDir * currentSpeed * chargetime;
    Vector3 relativePos = enemyStartPos - myPosi;
    Vector3 relativeVel = moveDir * currentSpeed;

    float a = Vector3::Dot(relativeVel, relativeVel) - bulletSpeed * bulletSpeed;
    float b = 2.0f * Vector3::Dot(relativePos, relativeVel);
    float c = Vector3::Dot(relativePos, relativePos);

    float t = 0.0f;
    const float EPS = 1e-6f;

    if (fabs(a) < EPS) {
        if (fabs(b) > EPS) {
            t = -c / b;
            if (t < 0.0f) t = 0.0f;
        }
    } else {
        float discriminant = b * b - 4.0f * a * c;
        if (discriminant >= 0.0f) {
            float sqrtDisc = sqrtf(discriminant);
            float t1 = (-b + sqrtDisc) / (2.0f * a);
            float t2 = (-b - sqrtDisc) / (2.0f * a);

            if (t1 > 0.0f && t2 > 0.0f)
                t = (t1 < t2) ? t1 : t2;
            else if (t1 > 0.0f)
                t = t1;
            else if (t2 > 0.0f)
                t = t2;
        }
    }

    return enemyStartPos + relativeVel * t;
}
Vector3 calculateSkillDirection(Vector3 myPosi, Vector3 enemyPosi, Vector3 moveForward, float currentSpeed, float bullettime, float maxRange, float chargetime = 0.0f) {
    Vector3 futureEnemyPos = calculateSkillPosition(myPosi,enemyPosi,moveForward,currentSpeed,bullettime,maxRange,chargetime);
    return Vector3::Normalized(futureEnemyPos - myPosi);
}
float ClosestDistanceEnemy(Vector3 myPos, Vector3 enemyPos, Vector3 direction) {
    Vector3 AC = enemyPos - myPos;
    Vector3 AB = direction*-1;
    float t = Vector3::Dot(AC, AB);
    Vector3 projectionPoint = myPos + AB * t;
    return Vector3::Distance(projectionPoint, enemyPos);
}
bool isOutsideScreen(ImVec2 pos, ImVec2 screen) {
    if (pos.y < 0) {
        return true;
    }
    if (pos.x > screen.x) {
        return true;
    }
    if (pos.y > screen.y) {
        return true;
    }
    return pos.x < 0;
}
ImVec2 pushToScreenBorder(ImVec2 Pos, ImVec2 screen, int offset) {
    int x = (int) Pos.x;
    int y = (int) Pos.y;
    
    if (Pos.y < 0) {
        y = -offset;
    }
    
    if (Pos.x > screen.x) {
        x = (int) screen.x + offset;
    }
    
    if (Pos.y > screen.y) {
        y = (int) screen.y + offset;
    }
    
    if (Pos.x < 0) {
        x = -offset;
    }
    return ImVec2(x, y);
}
float AngleBetweenVectors(Vector3 myPos, Vector3 enemyPos,Vector3 direction) {
    Vector3 toEnemy = enemyPos - myPos;

    float dot = Vector3::Dot(direction, toEnemy);
    float magA = Vector3::Magnitude(direction);
    float magB = Vector3::Magnitude(toEnemy);

    float cosTheta = dot / (magA * magB);
    cosTheta = clamp(cosTheta, -1.0f, 1.0f);

    float angleRad = acos(cosTheta);
    float angleDeg = angleRad * (180.0f / M_PI);

   angleDeg = fmod((angleDeg + 360.0f), 360.0f);

    // Nếu lớn hơn 120 độ → đảo lại thành góc nhỏ hơn
    if (angleDeg > 120.0f) {
        angleDeg = 180.0f - angleDeg;
    }
    return angleDeg;
}
float CalculateScale(Vector3 world, ImVec2 minimap, ImVec2 center) {
    float dx = minimap.x - center.x;
    float dy = minimap.y - center.y;
    float a = world.X - world.Z;
    float b = world.X + world.Z;
    float sqrt2 = sqrt(2.0);

    float s1 = dx * sqrt2 / a;
    float s2 = dy * sqrt2 / b;
    return (fabsf(s1) + fabsf(s2)) / 2.0f;
}
ImVec2 world_to_minimap(ImVec2 center,float scale,Vector3 Pos, int myteam)
{
    float root2_inv = 1.0f / sqrt(2.0f);
    float dx = scale * root2_inv * (Pos.X - Pos.Z);
    float dy = scale * root2_inv * (Pos.X + Pos.Z);
    float minimap_x = center.x + dx;
    float minimap_y = center.y - dy;
    if (myteam != 1) {
        minimap_x = center.x - dx;
        minimap_y = center.y + dy;
    }

    return ImVec2(minimap_x, minimap_y);
}
float CalculateScaleAOV(Vector3 world, ImVec2 minimap, ImVec2 center) {
    float dx = minimap.x - center.x;
    float dy = center.y - minimap.y;

    float s1 = dx / world.X;  // world.X tương ứng trục ngang
    float s2 = dy / world.Z;  // world.Z tương ứng trục dọc
    return (fabsf(s1) + fabsf(s2)) / 2.0f;
}
/* ImVec2 world_to_minimapAOV(ImVec2 center, float scale, Vector3 Pos, int myteam) {
    float dx = scale * Pos.X;
    float dy = scale * Pos.Z;

    float minimap_x = center.x + dx;
    float minimap_y = center.y - dy;
    if (myteam != 1) {
        
        minimap_x = center.x - dx;
        if(!minimap3v3)
            minimap_y = center.y + dy;
    }

    return ImVec2(minimap_x, minimap_y);
} */
struct BugSkillInfo {
    int skillID = 0;
    float rangeOrigin = 0.0f;
    float rangeFuture = 0.0f;
};
BugSkillInfo GetEnemySkillRangeByID(int ConfigID)
{
    BugSkillInfo info;

    switch (ConfigID)
    {
        case Thane:       info = {2, 3.4f, 7.4f}; break;
        case Keera:       info = {1, 4.9f, 7.0f}; break;
        case Zuka:        info = {3, 5.4f, 7.4f}; break;
        case Maloch:      info = {3, 11.9f, 13.0f}; break;
        case Tachi:       info = {3, 7.9f, 8.5f}; break;
        case Paine:       info = {3, 19.9f, 21.7f}; break;
        case Nakroth:     info = {1, 5.4f, 6.8f}; break;
        case Zill:        info = {2, 6.9f, 7.5f}; break;
        case Slimz:       info = {2, 5.9f, 6.3f}; break;
        case Aoi:         info = {1, 5.4f, 7.1f}; break;
        case Xeniel:      info = {2, 5.9f, 6.4f}; break;
        case Kriknak:     info = {3, 6.9f, 7.5f}; break;
        case Zephys:      info = {3, 6.4f, 7.0f}; break;
        case Taara:       info = {1, 6.4f, 8.0f}; break;
        case Lorion:      info = {1, 8.9f, 11.5f}; break;
        case Azzenka:     info = {1, 8.9f, 10.9f}; break;
        case Krixi:       info = {2, 6.9f, 8.4f}; break;
        case Kahlii:      info = {1, 7.9f, 8.5f}; break;
        case Alice:       info = {1, 8.9f, 9.8f}; break;
        case Mganga:      info = {1, 7.4f, 9.5f}; break;
        case Dirak:       info = {2, 10.4f, 11.5f}; break;
        case Fennik:      info = {3, 8.9f, 9.7f}; break;
        case DieuThuyen:  info = {7, 7.9f, 8.6f}; break;
        case Annette:     info = {1, 7.9f, 9.5f}; break;
        case Celica:      info = {2, 8.9f, 9.7f}; break;
        case Preyta:      info = {2, 7.9f, 8.7f}; break;
        case Moren:       info = {3, 7.4f, 8.2f}; break;
        case Ishar:       info = {3, 7.9f, 8.6f}; break;
        case Liliana:     if(!LilianaFoxmode)info = {4, 7.9f, 8.7f}; else info = {0,0.0f, 0.0f}; break;
        case Sinestrea:   info = {2, 8.4f, 9.2f}; break;
        case DArcy:       info = {6, 8.4f, 9.2f}; break;
        case Ignis:       info = {6, 8.4f, 9.2f}; break;
        default:          info = {0, 0.0f, 0.0f}; break;
    }

    return info;
}
const  unordered_set<int> BlueRedMonster = {7010, 7011, 49};
const  unordered_set<int> RongCaesar = {7012, 70093, 123, 124};
const  unordered_set<int> BaoChua = {70092, 7024,7009};

uint64_t join_high_nibbles(size_t count, ...) {
    va_list args;
    va_start(args, count);

    uint64_t result = 0;

    for (size_t i = 0; i < count; ++i) {
        uint8_t offset = (uint8_t)va_arg(args, int);
        uint8_t high = (offset & 0xF0) >> 4;
        result = (result << 4) | high;
    }

    va_end(args);
    return result;
}
void UpdateSpeedandRange()
{
    switch (EnemyTarget1.ConfigID)
    {
    case Elsu:
        EnemyTarget2.Ranger = 25.0f;
        EnemyTarget2.bullettime = 0.44f;
        break;
    case Yue:
        EnemyTarget1.Ranger = 9.0f;
        EnemyTarget1.bullettime = 0.6f;
        
        EnemyTarget2.Ranger = 13.0f;
        EnemyTarget2.bullettime = 0.77f;
        break;
    case Natalya:
        EnemyTarget1.Ranger = 11.5f;
        EnemyTarget1.bullettime = 0.84f;
    
        EnemyTarget2.Ranger = 9.5f;
        EnemyTarget2.bullettime = 0.87f;
        break;
    case Krixi:
        /* EnemyTarget1.Ranger = 11.0f;
        EnemyTarget1.bullettime = 1.00f; */
    
       /*  EnemyTarget2.Ranger = 8.4f;
        EnemyTarget2.bullettime = 0.37f; */
        break;
    case Gildur:
        EnemyTarget2.Ranger = 15.0f;
        EnemyTarget2.bullettime = 0.4f;
        EnemyTarget2.chargetime = 0.4f;
        break;
    case Violet:
        EnemyTarget3.Ranger = 15.5f;
        EnemyTarget3.bullettime = 0.8f;
        break;
    case Alice:
        EnemyTarget1.Ranger = 9.8f;
        EnemyTarget1.bullettime = 0.87f;
        break;
    case Marja:
        EnemyTarget2.Ranger = 8.7f;
        EnemyTarget2.bullettime = 0.57f;
        break;
    case Ignis:
        EnemyTarget1.Ranger = 9.5f;
        EnemyTarget1.bullettime = 0.77f;
    
        EnemyTarget2.Ranger = 11.5f;
        EnemyTarget2.bullettime = 0.4f;
    
        EnemyTarget3.Ranger = 12.7f;
        EnemyTarget3.bullettime = 1.17f;
        break;
    case Azzenka:
        EnemyTarget1.Ranger = 10.9f;
        EnemyTarget1.bullettime = 0.84f;
    
        EnemyTarget3.Ranger = 9.0f;
        EnemyTarget3.bullettime = 1.12f;
        break;
    case Airi:
        EnemyTarget1.Ranger = 11.5f;
        EnemyTarget1.bullettime = 1.04f;
        break;
    case Ilumia:
        EnemyTarget1.Ranger = 10.7f;
        EnemyTarget1.bullettime = 1.04f;
        break;
    case Raz:
        EnemyTarget2.Ranger = 11.7f;
        EnemyTarget2.bullettime = 0.75f;
        break;

    case DieuThuyen:
        EnemyTarget1.Ranger = 8.6f;
        EnemyTarget1.bullettime = 0.37f;

        EnemyTarget2.Ranger = 8.6f;
        EnemyTarget2.bullettime = 1.14f;
        break;
    case Kaine:
        EnemyTarget2.Ranger = 9.5f;
        EnemyTarget2.bullettime = 0.67f;
        break;

    case Lumburr:
        EnemyTarget3.Ranger = 12.5f;
        EnemyTarget3.bullettime = 1.04f;
        break;

    case Slimz:
        EnemyTarget1.Ranger = 19.2f;
        EnemyTarget1.bullettime = 1.67f;
        break;

    case Stuart:
        
        if(Buffskill1Stuart)
        {
            EnemyTarget1.bullettime = 0.55f;
            EnemyTarget1.Ranger = 16.0f;
            EnemyTarget1.chargetime = 0.0f;
        }
        else
        {
            EnemyTarget1.bullettime = 0.0f;
            EnemyTarget1.Ranger = 0.0f;
            EnemyTarget1.chargetime = 1.0f;
        }
        break;

    case Grakk:
        EnemyTarget2.Ranger = 12.0f;
        EnemyTarget2.bullettime = 0.67f;
        break;

    case Enzo:
        EnemyTarget2.Ranger = 9.7f;
        EnemyTarget2.bullettime = 0.27f;
        break;

    case Charlotte:
        EnemyTarget1.Ranger = 12.2f;
        EnemyTarget1.bullettime = 0.9f;
        break;

    case Telannas:
        EnemyTarget2.Ranger = 12.2f;
        EnemyTarget2.bullettime = 0.7f;
    
        EnemyTarget3.Ranger = 15.5f;
        EnemyTarget3.bullettime = 0.77f;
        break;

    case WonderWoman:
        EnemyTarget2.Ranger = 9.5f;
        EnemyTarget2.bullettime = 0.44f;
        break;

    /* case Liliana:
        if(!LilianaFoxmode)
        {
            EnemyTarget1.Ranger = 8.7f;
            EnemyTarget1.bullettime = 0.4f;
        
            EnemyTarget2.Ranger = 8.7f;
            EnemyTarget2.bullettime = 0.6f;
            break;
        } */

    case Florentino:
        EnemyTarget1.Ranger = 7.7f;
        EnemyTarget1.bullettime = 0.44f;
        break;

    case Ishar:
        EnemyTarget1.Ranger = 9.5f;
        EnemyTarget1.bullettime = 0.7f;
        break;

    case Volkath:
        EnemyTarget2.Ranger = 10.2f;
        EnemyTarget2.bullettime = 0.72f;
        break;

    case Iggy:
        EnemyTarget1.Ranger = 12.0f;
        EnemyTarget1.bullettime = 0.87f;
    
        //EnemyTarget3.Ranger = 20.7f;
        //EnemyTarget3.bullettime = 1.3f;
        break;

    case Bright:
        EnemyTarget1.Ranger = 10.7f;
        EnemyTarget1.bullettime = 0.74f;
        break;

    case Bonnie:
        EnemyTarget1.Ranger = 11.7f;
        EnemyTarget1.bullettime = 0.57f;
        break;

    case Erin:
        EnemyTarget1.Ranger = 11.2f;
        EnemyTarget1.bullettime = 0.64f;
        break;

    case Heino:
        EnemyTarget1.Ranger = 12.5f;
        EnemyTarget1.bullettime = 0.87f;
        break;

    default:
        EnemyTarget1.Ranger = 0.0f;
        EnemyTarget1.bullettime = 0.0f;
        EnemyTarget2.Ranger = 0.0f;
        EnemyTarget2.bullettime = 0.0f;
        EnemyTarget3.Ranger = 0.0f;
        EnemyTarget3.bullettime = 0.0f;
        break;
    }
}
void AimBotFunction(int myheroID,float ElsuRange)
{
    if(!MANUALAIM)
    {
        
        EnemyTarget1.ConfigID = myheroID;
        UpdateSpeedandRange();
        speedSkill1 = EnemyTarget1.bullettime;
        speedSkill2 = EnemyTarget2.bullettime;
        speedSkill3 = EnemyTarget3.bullettime;
        RangeSkill1 = EnemyTarget1.Ranger;
        RangeSkill2 = EnemyTarget2.Ranger;
        RangeSkill3 = EnemyTarget3.Ranger;
        if(myheroID == Elsu && AimElsu)
        {
            RangeSkill2 = ElsuRange;
            EnemyTarget2.Ranger = ElsuRange;
        }
    }
    else
    {
        EnemyTarget1.bullettime = speedSkill1;
        EnemyTarget2.bullettime = speedSkill2;
        EnemyTarget3.bullettime = speedSkill3;
        if(!Rangeauto && RangeSkill)
        {
            EnemyTarget1.Ranger = RangeSkill1;
            EnemyTarget2.Ranger = RangeSkill2;
            EnemyTarget3.Ranger = RangeSkill3;
        }
        if(Rangeauto && RangeSkill)
        {
            EnemyTarget1.Ranger = RangeSkill1auto/1000.0f;
            EnemyTarget2.Ranger = RangeSkill2auto/1000.0f;
            EnemyTarget3.Ranger = RangeSkill3auto/1000.0f;
            RangeSkill1 = RangeSkill1auto/1000.0f;
            RangeSkill2 = RangeSkill2auto/1000.0f;
            RangeSkill3 = RangeSkill3auto/1000.0f;
        }
    }
}
void Distancepos(float& Distance1, float& Distance2, float& Distance3, float currentSpeed, Vector3 myPos, Vector3 enemyPos, Vector3 forwardEnemy)
{
    auto setDistance = [&](float& distance,EntityInfo& target, bool skillEnabled) {
        if (target.bullettime > 0.0f && AimbotEnable && (!MANUALAIM || skillEnabled)) {
            Vector3 predictedPos = calculateSkillPosition(myPos, enemyPos, forwardEnemy, currentSpeed, target.bullettime, target.Ranger, target.chargetime);
            distance = Vector2::Distance({myPos.X, myPos.Z}, {predictedPos.X, predictedPos.Z});
        }
    };

    setDistance(Distance1, EnemyTarget1, enableSkill1);
    setDistance(Distance2, EnemyTarget2, enableSkill2);
    setDistance(Distance3, EnemyTarget3, enableSkill3);
}
void evaluateTarget(float angle, float dist, EntityInfo& target, int& lowestHp, float& lowestPercent, int& secondLowestHp,
    float& closestDist, float& closestDistView, void*& entity, float skillDistance, float viewDistance, bool skillEnabled,
    int EnemyHp, float EpPercent,
    Vector3 NowLocation, Vector3 forwardEnemy, float speed,
    void* LactorRoot) 
{
    if (angle > aimAngle || dist > target.Ranger || target.bullettime <= 0.0f || !AimbotEnable || (MANUALAIM && !skillEnabled)) return;

    if (aimType == 0 && EnemyHp < lowestHp && EnemyHp > 0) {
        target.enemyPos = NowLocation;
        target.moveForward = forwardEnemy;
        target.currentSpeed = speed;
        lowestHp = EnemyHp;
        entity = LactorRoot;
        target.entity = LactorRoot;
    }

    if (aimType == 1 && EnemyHp > 0) {
        if (EpPercent < lowestPercent) {
            target.enemyPos = NowLocation;
            target.moveForward = forwardEnemy;
            target.currentSpeed = speed;
            lowestPercent = EpPercent;
            entity = LactorRoot;
            target.entity = LactorRoot;
        } else if (EpPercent == lowestPercent && EnemyHp < secondLowestHp) {
            target.enemyPos = NowLocation;
            target.moveForward = forwardEnemy;
            target.currentSpeed = speed;
            secondLowestHp = EnemyHp;
            entity = LactorRoot;
            target.entity = LactorRoot;
        }
    }

    if (aimType == 2 && dist < closestDist && EnemyHp > 0) {
        target.enemyPos = NowLocation;
        target.moveForward = forwardEnemy;
        target.currentSpeed = speed;
        closestDist = dist;
        entity = LactorRoot;
        target.entity = LactorRoot;
    }

    if (aimType == 3 && skillDistance < closestDistView && EnemyHp > 0) {
        target.enemyPos = NowLocation;
        target.moveForward = forwardEnemy;
        target.currentSpeed = speed;
        closestDistView = skillDistance;
        entity = LactorRoot;
        target.entity = LactorRoot;
    }
}
ImVec2 world_to_minimapAOV(ImVec2 center, float scale, Vector3 Pos, int myteam) {
    float dx = scale * Pos.X;
    float dy = scale * Pos.Z;

    float minimap_x = center.x + dx;
    float minimap_y = center.y - dy;
    if (myteam != 1) {
        
        minimap_x = center.x - dx;
        if(!minimap3v3)
            minimap_y = center.y + dy;
    }

    return ImVec2(minimap_x, minimap_y);
}
int getIndex(float x) {
    return static_cast<int>((x + 66.0f) / 12.0f);
}
struct DirectionInfo {
    float dx;  // unit direction X
    float dy;  // unit direction Y
    float R;   // bán kính / khoảng cách
};
float alpha = 0.0f;
DirectionInfo GetDirectionInfoFromIndex(int index) {
    switch (index) {
        case 0:  return { -0.3256f,  0.9455f, 7.0f }; // 109.5°
        case 1:  return {  0.7771f, -0.6293f, 7.0f }; // -39°
        case 2:  return { -0.6293f,  0.7771f, 7.0f }; // 129°
        case 3:  return {  0.9903f, -0.1392f, 7.0f }; // -8°
        case 4:  return { -0.8480f,  0.5299f, 7.0f }; // 148°
        case 5:  return {  0.9724f,  0.2334f, 7.0f }; // 13.8°
        case 6:  return { -0.9903f,  0.1392f, 7.0f }; // 172°
        case 7:  return {  0.8090f,  0.5878f, 7.0f }; // 36°
        case 8:  return { -0.9397f, -0.3420f, 7.0f }; // 200°
        case 9:  return {  0.5736f,  0.8192f, 7.0f }; // 55°
        case 10: return { -0.6428f, -0.7660f, 7.0f }; // 230°
        default: return { 0.0f, 0.0f, 0.0f };
    }
}

DirectionInfo GetDirectionInfoFromIndex2(int index) {
    switch (index) {
        case 0:  return { -0.5299f,  0.8480f, 7.0f }; // 122°
        case 1:  return {  0.5000f, -0.8660f, 7.0f }; // -60°
        case 2:  return { -0.9063f,  0.4226f, 7.0f }; // 155°
        case 3:  return {  0.7660f, -0.6428f, 7.0f }; // 320°
        case 4:  return { -0.9986f,  0.0523f, 7.0f }; // 183°
        case 5:  return {  0.9397f, -0.3420f, 7.0f }; // -20°
        case 6:  return { -0.8910f, -0.4540f, 7.0f }; // 206°
        case 7:  return {  0.9903f,  0.1392f, 7.0f }; // 8°
        case 8:  return { -0.6293f, -0.7771f, 7.0f }; // 226°
        case 9:  return {  0.8660f,  0.5000f, 7.0f }; // 30°
        case 10: return { -0.4695f, -0.8829f, 7.0f }; // 242°
        default: return { 0.0f, 0.0f, 0.0f };
    }
}
unordered_map<int, unordered_set<int>> excludedSkins = {
    {Bijan,        {5}},
    {Billow,       {1}},
    {Nakroth,      {15, 13,9}},
    {Airi,         {11,15}},
    {Lauriel,      {11}},
    {Violet,       {7, 10, 13, 15, 19, 20}},
    {Ngokhong,     {11}},
    {Ilumia,       {9, 13}},
    {Hayate,       {10,13}},
    {Krixi,        {20, 11}},
    {Paine,        {6}},
    {Veera,        {15}},
    {Aleister,     {11}},
    {BoltBaron,    {2}},
    {Capheny,      {14}},
    {Telannas,     {8,12,17,19}},
    {Raz,          {10}},
    {Florentino,   {13}},
    {Enzo,         {9}},
    {Tulen,        {7,9,13,15}},
    {Natalya,      {13}},
    {Aya,          {7}},
    {Stuart,       {8}},
    {Yorn,         {15}},
};
bool skilltranao(int heroID, int skinID) {
    auto it = excludedSkins.find(heroID);
    return it != excludedSkins.end() && it->second.count(skinID);
}
int GetTypeKill(int heroID, int skinID) {
    static const std::map<std::pair<int,int>, int> table = {
        {{TrieuVan, 10}, 1},
        {{Hayate, 10}, 2},
        {{Ngokhong, 10}, 3},
        {{DieuThuyen, 12}, 4},
        {{Alice, 12}, 5},
        {{Elandorr, 6}, 6},
        {{Butterfly, 16}, 7},
        {{Enzo, 8}, 8},
        {{Nakroth, 12}, 9},
        {{Raz, 11}, 10},
        {{Yena, 12}, 11},
        {{Airi, 15}, 12},
        {{Murad, 16}, 13},
        {{Grakk, 17}, 14},
        {{Veres, 11}, 15},
        {{Nakroth, 13}, 16},
        {{Aya, 7}, 17},
        {{Nakroth, 14}, 18},
        {{Krixi, 20}, 19},
        {{Nakroth, 15}, 20},
        {{Murad, 18}, 21},
        {{Veera, 14}, 22},
        {{Liliana, 15}, 23},
        {{Biron, 2}, 24},
        {{Tulen, 15}, 25},
        {{Ilumia, 13}, 26},
        {{Valhein, 14}, 27},
        {{Violet, 7}, 28},
        {{Capheny, 14}, 29},
        {{Allain, 8}, 30},
        {{Telannas, 19}, 31},
        {{Butterfly, 20}, 32},
        {{Violet, 20}, 33},
        {{Paine, 6}, 34},
        {{Stuart, 8}, 36},
        {{Kaine, 6}, 37},
        {{Telannas, 8}, 38},
        {{Yorn, 15}, 45},
        {{Hayate, 13}, 46},
    };
    auto it = table.find({heroID, skinID});
    return (it != table.end()) ? it->second : 0;
}
void startFakeBroadcast() {
    RPScreenRecorder *recorder = [RPScreenRecorder sharedRecorder];
    
    if (@available(iOS 12.0, *)) {
        [recorder startCaptureWithHandler:^(CMSampleBufferRef sampleBuffer, RPSampleBufferType bufferType, NSError * _Nullable error) {
            // Không cần xử lý gì cả
        } completionHandler:^(NSError * _Nullable error) {
            //NSLog(@"Fake broadcast started");
        }];
    } else {
       // NSLog(@"ReplayKit not supported on this iOS version");
    }
}
static bool gFakeLiveEnabled = false;
static bool gFakeLiveRunning = false;

void StartFakeLive() {
    RPScreenRecorder *rec = [RPScreenRecorder sharedRecorder];
    if (@available(iOS 12.0, *)) {
        [rec startCaptureWithHandler:^(CMSampleBufferRef sampleBuffer, RPSampleBufferType bufferType, NSError * _Nullable error) {
            // Không cần xử lý gì cả
        } completionHandler:^(NSError * _Nullable error) {
            //NSLog(@"Fake broadcast started");
        }];
    } else {
       // NSLog(@"ReplayKit not supported on this iOS version");
    }
}

void StopFakeLive() {
    RPScreenRecorder *rec = [RPScreenRecorder sharedRecorder];
    if (@available(iOS 12.0, *)) {
        [rec stopCaptureWithHandler:^(NSError * _Nullable error) {
            if (error) {
                //NSLog(@"[FakeLive] ❌ Lỗi khi dừng fake live: %@", error);
            } else {
               // NSLog(@"[FakeLive] ❌ Đã dừng fake live.");
            }
        }];
    }
}
void StartDiscordBroadcastFake(UIView *parentView) {
    if (@available(iOS 12.0, *)) {
        RPSystemBroadcastPickerView *picker = [[RPSystemBroadcastPickerView alloc] initWithFrame:CGRectMake(0, 0, 40, 40)];
        picker.preferredExtension = @"com.hammerandchisel.discord.BroadcastExtension"; // Bundle ID của Discord broadcast extension
        picker.showsMicrophoneButton = NO;
        picker.backgroundColor = UIColor.clearColor;

        [parentView addSubview:picker];
    }
}
