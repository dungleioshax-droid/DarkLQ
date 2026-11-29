#include "patches.h"

MonoString* (*get_text)(void* instance);
MonoString* (*Object_get_name)(void* instance);
void* (*GetInstanceID)(void* instance);
void* (*GetCurLvelContext)(void* instance);
int (*GetGameRoomType)(void* instance);
void* (*get_TheMinimapSys)(void* instance);
Vector2 (*CvtWorld2UISM)(void* instance, Vector3 pos);
Vector2 (*CvtWorld2UIBM)(void* instance, Vector3 pos);
MonoString* (*GetHero_Icon)(void* instance, int heroID, int SkinID);

void* (*get_actorManager)();
void* (*get_playerCenter)();
void* (*get_VHostLogic)();
void* (*get_tableManager)();
int (*GetSelfCamp)(void *instance);
int (*GetGameTime)(void *instance);
List<void**> *(*GetTeamHeroCommonInfoList)(void *instance,int camp); 
int (*ActorLinker_COM_PLAYERCAMP)(void *instance);
bool (*ActorLinker_IsHostPlayer)(void *instance);
bool (*ActorLinker_IsHostCamp)(void *instance);
int (*ActorLinker_get_playerId)(void *instance);
int (*ActorLinker_ActorTypeDef)(void *instance);
void* (*get_ValueCompChangeActor)(void *instance);
Vector3 (*ActorLinker_getPosition)(void *instance);
int (*ActorLinker_get_ObjID)(void *instance);
int (*ActorLinker_get_ConfigID)(void *instance);
bool (*ActorLinker_get_bVisible)(void *instance);
void* (*ActorLinker_AsHero)(void* instance);	

VInt3 (*LActorRoot_get_location)(void *instance);
VInt3 (*LActorRoot_get_forward)(void *instance);
void* (*LActorRoot_LHeroWrapper)(void *instance);
int (*LActorRoot_COM_PLAYERCAMP)(void *instance);
bool (*LActorRoot_get_bActive)(void *instance);
int (*LActorRoot_get_ObjID)(void *instance);
bool (*LObjWrapper_get_IsDeadState)(void *instance);
bool (*LObjWrapper_IsAutoAI)(void *instance);
int (*ValuePropertyComponent_get_actorHp)(void *instance);
int (*ValuePropertyComponent_get_actorHpTotal)(void *instance);
int (*ValueLinkerComponent_get_actorHp)(void *instance);
int (*ValueLinkerComponent_get_actorHpTotal)(void *instance);
int (*ValueLinkerComponent_get_actorSoulLevel)(void *instance);
void* (*LActorRoot_get_PlayerMovement)(void* instance);
int (*get_speed)(void* instance);
bool (*get_isMoving)(void* instance);
bool (*get_isExcuteMoving)(void* instance);
void (*LEquipComponent_BuyEquip)(void* instance,int equipID,bool InIsQuicklyBuy,bool InAutobuy);
void (*LEquipComponent_SellEquip)(void* instance,int equipindex);
Array<void*> *(*LEquipComponent_GetEquips)(void* instance);
int (*ValuePropertyComponent_get_actorEp)(void *instance);
int (*ValuePropertyComponent_get_actorEpTotal)(void *instance);
int (*ValuePropertyComponent_get_actorSoulLevel)(void *instance);
void* (*GetSkillSlot)(void* instance, int skillslottype);
void* (*get_RealSkillObj)(void* instance);
int (*get_SkillID)(void* instance);
int (*GetDuration)(void* instance);
bool (*Reqskill)(void *instance);
bool (*Reqskill2)(void *instance,bool bForce);

bool (*RequestUseSkillSlot)(void* instance,int slot, int mode, uint objID , int subSkillID);
bool (*CanRequestSkill)(void* instance,int slot);
bool (*get_IsCharging)(void *instance);
void* (*GetEquipInfo)(void* instance,int equipindex);
Dictionary<int,void*> *(*get_EquipPassiveSkillInfoMap)(void* instance);
void*(*get_curUpdatingDesk)(void* instance);

void (*ForceKillCrystal)(int camp);
void* (*GetMasterRoleInfo)(void* instance);
void (*SetPlayerName)(void* instance, MonoString* playerName, MonoString* prefixName, bool isGuideLevel,MonoString* Customname);
void* (*get_main)();
Vector3 (*WorldToScreenPoint)(void* instance, Vector3 worldPosition);
Vector3 (*WorldToViewportPoint)(void* instance, Vector3 worldPosition);
float (*get_fieldOfView)(void* instance);
void (*set_fieldOfView)(void* instance, float fieldOfView);
int (*GetCurrentSkillDamageValue)(void* instance,void* target);
VInt3 (*CalcDirectionByTouchPosition)(void* instance,Vector2 InFirstTouch,Vector2 InSecondTouch);
void (*SendBuyEquipFrameCommand)(void* instance,int equipID,bool InIsQuicklyBuy);
void (*SendSellEquipFrameCommand)(void* instance,int equipID);
void (*SendPlayerChoseEquipSkillCommand)(void* instance,int slot);
int (*GetEquipActiveSkillCD)(void* instance, int equipID);
void* (*get_CurSkillCD)(void* instance);
void* (*get_talentSystem)(void* instance);
int (*GetCDTime)(void* instance);
int (*GetGoldCoinInBattle)(void* instance);
void (*SendMoveDirection)(void *instance, Vector2 a, Vector2 b);
void(*RefreshSelectHeroInfo)(void* instance);
int (*GetSkillCDMax)(void* instance);
int (*get_SkillBeanAmount)(void* instance);

struct SkillInfo {
    int skillcd;
    int skillID;
    int skillLevel;
    int skillBeanAmount;
};
SkillInfo Skillcd(void* instance, int slot)
{
    SkillInfo result = {0, 0, 0, 0};
    void* check = GetSkillSlot(instance,slot);
    if(check != NULL)
    {
        void* check20 = get_RealSkillObj(check);
        if(check20 != NULL)
        {
            result.skillcd = GetObscuredIntValue((uintptr_t)check + LActorRootOffField[6]);
            result.skillID = *(int *)((uintptr_t)check20 + LActorRootOffField[12]);
            result.skillLevel = *(int *)((uintptr_t)check + LActorRootOffField[13]);
            result.skillBeanAmount = get_SkillBeanAmount(check);
        }
    }
    return result;
}
int* SkillControlAll1(void* instance) {
    int* cooldowns = (int*)malloc(9 * sizeof(int));
    if (cooldowns == NULL) {
        return NULL;
    }

    SkillInfo skillInfo1 = Skillcd(instance, 1);
    SkillInfo skillInfo2 = Skillcd(instance, 2);
    SkillInfo skillInfo3 = Skillcd(instance, 3);
    SkillInfo skillInfo5 = Skillcd(instance, 5);

    cooldowns[0] = (int)ceil(skillInfo1.skillcd / 1000.0);
    cooldowns[1] = (int)ceil(skillInfo2.skillcd / 1000.0);
    cooldowns[2] = (int)ceil(skillInfo3.skillcd / 1000.0);
    cooldowns[3] = (int)ceil(skillInfo5.skillcd / 1000.0);
    cooldowns[4] = skillInfo5.skillID > 3100000 ? (skillInfo5.skillID - 3100000) : skillInfo5.skillID;
    cooldowns[5] = skillInfo1.skillLevel;
    cooldowns[6] = skillInfo2.skillLevel;
    cooldowns[7] = skillInfo3.skillLevel;
    cooldowns[8] = skillInfo5.skillLevel;
    return cooldowns;
}
int* SkillControlAll(void* instance)
{
    void* SkillControl = ActorLinker_AsHero(instance);
    int* cooldowns = (int*)malloc(5 * sizeof(int));
    if(SkillControl != NULL)
    {
        int skill4 = *(int*) ((uintptr_t)SkillControl + ActorLinkerOffField[15]);
        uintptr_t Skill1Cd = (int)ceil(*(int *)((uintptr_t)SkillControl + ActorLinkerOffField[12] + ActorLinkerOffField[16] - oxoranyoffset("0x10")) / 1000.0);
        uintptr_t Skill2Cd = (int)ceil(*(int *) ((uintptr_t)SkillControl + ActorLinkerOffField[13] + ActorLinkerOffField[16] - oxoranyoffset("0x10")) / 1000.0);
        uintptr_t Skill3Cd = (int)ceil(*(int *) ((uintptr_t)SkillControl + ActorLinkerOffField[14] + ActorLinkerOffField[16] - oxoranyoffset("0x10")) / 1000.0);
        uintptr_t Skill4Cd = (int)ceil(*(int *) ((uintptr_t)SkillControl + ActorLinkerOffField[15] + ActorLinkerOffField[16] - oxoranyoffset("0x10")) / 1000.0);
        cooldowns[0] = Skill1Cd;
        cooldowns[1] = Skill2Cd;
        cooldowns[2] = Skill3Cd;
        cooldowns[3] = Skill4Cd;
        cooldowns[4] = skill4 > 3100000 ? (skill4 - 3100000) : skill4;
        return cooldowns;
    }
    free(cooldowns);
    return NULL;
}
ImVec2 GetPlayerPosition(Vector3 Pos){
    Vector3 PosSC = {0,0,0};
    CCamera *mainCamera1 = (CCamera*)mainCamera;
    mainCamera1->WorldToViewport(Pos, PosSC);
    ImVec2 Pos_Vec2 = ImVec2((kWidth - PosSC.X*kWidth), PosSC.Y*kHeight);
    if (PosSC.Z > 0) {
        Pos_Vec2 = ImVec2(PosSC.X*kWidth, (kHeight - PosSC.Y*kHeight));
    }
    return Pos_Vec2;
}
void DrawAngleX(ImDrawList* draw,Vector3 myPos,const ImVec2 myPosScreen, Vector3 dirNorm3D, float angleDeg,float bigLength = 500.0f, ImU32 color = IM_COL32(0, 255, 0, 100), float thickness = 0.5f)
{
    Vector3 endDir = myPos + dirNorm3D;
    ImVec2 endDirScreen = GetPlayerPosition(endDir);
    ImVec2 dirVecScreen = endDirScreen - myPosScreen;
    float len = sqrt(dirVecScreen.x * dirVecScreen.x + dirVecScreen.y * dirVecScreen.y);
    if (len == 0) return;
    ImVec2 dirNormScreen = ImVec2(dirVecScreen.x / len, dirVecScreen.y / len);
    float angleRad = angleDeg * (M_PI / 180.0f);
    // Xoay vector ±angleRad
    float cosA = cos(angleRad);
    float sinA = sin(angleRad);

    // +angle
    ImVec2 rotatedLeft = ImVec2(
        dirNormScreen.x * cosA - dirNormScreen.y * sinA,
        dirNormScreen.x * sinA + dirNormScreen.y * cosA
    );

    // -angle
    ImVec2 rotatedRight = ImVec2(
        dirNormScreen.x * cosA + dirNormScreen.y * sinA,
       -dirNormScreen.x * sinA + dirNormScreen.y * cosA
    );

    // Tính các điểm
    ImVec2 leftStart = myPosScreen - rotatedLeft * bigLength;
    ImVec2 leftEnd   = myPosScreen + rotatedLeft * bigLength;

    ImVec2 rightStart = myPosScreen - rotatedRight * bigLength;
    ImVec2 rightEnd   = myPosScreen + rotatedRight * bigLength;

    // Vẽ hai đường tạo hình chữ X
    draw->AddLine(myPosScreen, leftEnd, color, thickness);
    draw->AddLine(myPosScreen, rightEnd, color, thickness);
}
void Draw3DCircle(ImDrawList* draw, const Vector3& worldPos, ImVec2 centerScreen, float radius, int numSegments, float thickness, ImColor color = ImColor(Colorwhite))
{
    // Tính bán kính theo trục X
    ImVec2 screenRight = GetPlayerPosition({ worldPos.X + radius, worldPos.Y, worldPos.Z });
    ImVec2 screenLeft  = GetPlayerPosition({ worldPos.X - radius, worldPos.Y, worldPos.Z });
    float radiusX = (Vector2::Distance({centerScreen.x,centerScreen.y},{screenRight.x,screenRight.y}) + Vector2::Distance({centerScreen.x,centerScreen.y},{screenLeft.x,screenLeft.y})) * 0.5f;

    // Tính bán kính theo trục Z
    ImVec2 screenFront = GetPlayerPosition({ worldPos.X, worldPos.Y, worldPos.Z + radius });
    ImVec2 screenBack  = GetPlayerPosition({ worldPos.X, worldPos.Y, worldPos.Z - radius });
    float distanceFront = Vector2::Distance({centerScreen.x,centerScreen.y},{screenFront.x,screenFront.y});
    float distanceBack  = Vector2::Distance({centerScreen.x,centerScreen.y},{screenBack.x,screenBack.y});
    float radiusZ = (distanceFront + distanceBack) * 0.5f;

    // Trung bình để làm chuẩn, scale theo tỷ lệ để chỉnh méo
    float radiusAvg   = (radiusX + radiusZ) * 0.5f;
    float aspectFixX  = radiusX / radiusAvg;
    float aspectFixY  = radiusZ / radiusAvg;

    // Tính offset Y để trùng đúng điểm đáy (góc -90°)
    float angleBottom = -IM_PI / 2.0f; // -90 độ
    ImVec2 bottomPoint = {
        centerScreen.x + cosf(angleBottom) * radiusAvg * aspectFixX,
        centerScreen.y - sinf(angleBottom) * radiusAvg * aspectFixY
    };
    float drawnRadiusZ = Vector2::Distance({centerScreen.x,centerScreen.y},{bottomPoint.x,bottomPoint.y});
    float offsetY = distanceFront - drawnRadiusZ;
    if(myTeam == 2)
        offsetY = -offsetY;
    // Vẽ elip đã hiệu chỉnh offsetY
    float step = 2 * IM_PI / numSegments;
    ImDrawList* drawList = ImGui::GetBackgroundDrawList();

    for (int i = 0; i < numSegments; ++i)
    {
        float angle1 = step * i;
        float angle2 = step * (i + 1);

        ImVec2 p1 = {
            centerScreen.x + cosf(angle1) * radiusAvg * aspectFixX,
            centerScreen.y - sinf(angle1) * radiusAvg * aspectFixY - offsetY
        };

        ImVec2 p2 = {
            centerScreen.x + cosf(angle2) * radiusAvg * aspectFixX,
            centerScreen.y - sinf(angle2) * radiusAvg * aspectFixY - offsetY
        };

        drawList->AddLine(p1, p2, color, thickness);
    }
}

void DrawHealthBar(ImDrawList* draw, ImVec2 rootPos_Vec2, int EnemyHp, int EnemyHpTotal, int EnemyEp, int EnemyEpTotal, string heroname, int GetLever) {
    ImVec2 namePos(rootPos_Vec2.x - 45, rootPos_Vec2.y + 22);

    float backgroundWidth = 90.0f;
    float healthBarWidth = backgroundWidth - 7.2f;
    float healthBarHeight = 4.3f;
    float ManaBarHeight = 2.5f; 
    float manaBarWidth = backgroundWidth - 6.0f;
    ImVec2 nameSize = ImGui::CalcTextSize(heroname.c_str());
    ImVec2 levelSize = ImGui::CalcTextSize(to_string(GetLever).c_str());
    // Vẽ nền đen
    ImVec2 rectPos = ImVec2(namePos.x, namePos.y);
    ImVec2 rectSize = ImVec2(namePos.x + backgroundWidth, namePos.y + 13 + ManaBarHeight);
    draw->AddRectFilled(rectPos, rectSize, IM_COL32(0, 0, 0, 150));

    // Vẽ hình thoi và level
    ImVec2 diamondCenter(namePos.x, namePos.y + levelSize.y / 2);
    float diamondSize = 12.0f;
    float borderThickness = 2.5f;

    // Tên
    draw->AddText(ImVec2(namePos.x + (backgroundWidth - nameSize.x) / 2, namePos.y), IM_COL32(255, 255, 0, 255), heroname.c_str());

    // Vị trí thanh máu và năng lượng
    ImVec2 healthBarBackgroundPos(namePos.x + 7.2, namePos.y + 9);
    ImVec2 manaBarBackgroundPos(namePos.x + 6.0, namePos.y + 13);

    // Vẽ thanh máu
    draw->AddRectFilled(healthBarBackgroundPos, ImVec2(healthBarBackgroundPos.x - 7.3 + backgroundWidth, healthBarBackgroundPos.y + healthBarHeight), IM_COL32(0, 0, 0, 150));
    draw->AddRectFilled(healthBarBackgroundPos, ImVec2(healthBarBackgroundPos.x + healthBarWidth * ((float)EnemyHp / (float)EnemyHpTotal), healthBarBackgroundPos.y + healthBarHeight), IM_COL32(0, 255, 0, 150));

    // Vẽ thanh năng lượng
    draw->AddRectFilled(manaBarBackgroundPos, ImVec2(manaBarBackgroundPos.x - 7.3 + backgroundWidth, manaBarBackgroundPos.y + ManaBarHeight), IM_COL32(0, 0, 0, 150));
    if (EnemyEpTotal > 0) {
        draw->AddRectFilled(manaBarBackgroundPos, ImVec2(manaBarBackgroundPos.x + manaBarWidth * ((float)EnemyEp / (float)EnemyEpTotal), manaBarBackgroundPos.y + ManaBarHeight), IM_COL32(50, 104, 168, 255));
    } else {
        draw->AddRectFilled(manaBarBackgroundPos, ImVec2(manaBarBackgroundPos.x + manaBarWidth, manaBarBackgroundPos.y + ManaBarHeight), IM_COL32(255, 255, 255, 150));
    }
    // Viền trắng
    for (float i = 0; i < borderThickness; i++) {
        draw->AddQuad(
            ImVec2(diamondCenter.x, diamondCenter.y - diamondSize - i),
            ImVec2(diamondCenter.x + diamondSize + i, diamondCenter.y),
            ImVec2(diamondCenter.x, diamondCenter.y + diamondSize + i),
            ImVec2(diamondCenter.x - diamondSize - i, diamondCenter.y),
            IM_COL32(255, 255, 255, 255)
        );
    }

    // Hình thoi đen
    draw->AddQuadFilled(
        ImVec2(diamondCenter.x, diamondCenter.y - diamondSize),
        ImVec2(diamondCenter.x + diamondSize, diamondCenter.y),
        ImVec2(diamondCenter.x, diamondCenter.y + diamondSize),
        ImVec2(diamondCenter.x - diamondSize, diamondCenter.y),
        IM_COL32(0, 0, 0, 255)
    );

    // Level
    draw->AddText(ImVec2(diamondCenter.x - levelSize.x / 2, diamondCenter.y - levelSize.y / 2), IM_COL32(255, 255, 255, 255), to_string(GetLever).c_str());
}

void DrawTextureFixed(ImDrawList *draw,ImVec2 point, Texture &tex, float scale) {
    float width = scale;
    float height = scale;
    ImVec2 topLeft = ImVec2(point.x - width / 2, point.y - height / 2);
    draw->AddImage((ImTextureID)(intptr_t)tex.texture, topLeft, ImVec2(topLeft.x + width, topLeft.y + height), ImVec2(0, 0), ImVec2(1, 1));
}
void DrawCircleHealthMiniMap(ImDrawList *draw, ImVec2 position, int health, int max_health, float radius, float size) {

    if (health > max_health) {
        health = max_health;
    }
    if (health < 0) {
        health = 0;
    }

    float a_max = 6.28318530718f; // 2*PI
    ImU32 healthColor = IM_COL32(200, 0, 0, 255);
    ImU32 borderColor = IM_COL32(68, 18, 20, 255);

    // Vẽ viền tròn
    draw->PathArcTo(position, radius + size / 2, 0.0f, a_max);
    draw->PathStroke(borderColor, ImDrawFlags_None, size + 1.5f);


    // Tính toán góc cho phần máu (tụt từ đỉnh xuống)
    float health_ratio = static_cast<float>(health) / max_health;
    float angle = a_max * health_ratio / 2.0f;

    // Đặt điểm bắt đầu vẽ ở đỉnh ( -PI/2 )
    float start_angle = a_max / 4.0f;

    // Vẽ phần máu
    draw->PathArcTo(position, radius + size/2 , start_angle + angle, start_angle - angle);
    draw->PathStroke(healthColor, ImDrawFlags_None, size);
}
void DrawCd(ImDrawList *draw, ImVec2 position, float size, ImU32 color, int cd) {
    string skill_cd = "[" + to_string(cd) + "]";
    ImVec2 textSize = ImGui::CalcTextSize(skill_cd.c_str());
    ImVec2 textPos = {position.x - (textSize.x)/2, position.y - (textSize.y)/2};
    
    draw->AddText(textPos, cd > 0 ? color : IM_COL32(128,128,128,128), skill_cd.c_str());
}
void DrawCircleHealth(ImVec2 position, int health, int max_health, float radius, int width) {
    float a_max = ((3.14159265359f * 2.0f));
    ImU32 healthColor = IM_COL32(45, 180, 45, 255);
    if (health <= (max_health * 0.6)) {
        healthColor = IM_COL32(180, 180, 45, 255);
    }
    if (health < (max_health * 0.3)) {
        healthColor = IM_COL32(180, 45, 45, 255);
    }
    ImGui::GetForegroundDrawList()->PathArcTo(position, radius, (-(a_max / 4.0f)) + (a_max / max_health) * (max_health - health), a_max - (a_max / 4.0f));
    ImGui::GetForegroundDrawList()->PathStroke(healthColor, ImDrawFlags_None, width);
}
void DrawPlayerAlert(ImDrawList *draw, ImVec2 rootPos, SaveImage heroData, int hp, int maxHp, string dist) {
    const float borderOffset = -50.0f;
    ImVec2 screenSize(kWidth, kHeight);
    
    ImVec2 hintPos = pushToScreenBorder(rootPos, screenSize, borderOffset);
    draw->AddCircleFilled(hintPos, 1.7f*kHeight/39.0f, IM_COL32(0,0,0,110));
    DrawCircleHealth(hintPos, hp, maxHp, ((float)1.7*kHeight / 39.0f),3.0f);
    if(heroData.index != -1) {
        DrawTextureFixed(draw, hintPos, heroData.texture, 2.6f*kHeight/39.0f);
    }
    
    ImVec2 textSize = ImGui::CalcTextSize(dist.c_str());
    ImVec2 textPos = {
        hintPos.x - (textSize.x)/2,
        hintPos.y - (textSize.y)/2
    };
    draw->AddText(textPos, IM_COL32_WHITE, dist.c_str());
}
void DrawIconHero(ImDrawList *draw,ImVec2 HeroScreenPos,Texture &tex,float width)
{
    
    ImVec2 imageSize = ImVec2(width, width);
    if(iconradius >0) 
       imageSize = ImVec2(iconradius*2*customIconSize, iconradius*2*customIconSize);

    ImVec2 iconPos = ImVec2(HeroScreenPos.x - imageSize.x / 2, static_cast<float>(HeroScreenPos.y - imageSize.y / 2 - customIconPOS));
    ImVec2 center = ImVec2(iconPos.x + imageSize.x / 2.0f, iconPos.y + imageSize.y / 2.0f);
    float radius = (imageSize.x/2) + 2.0f;
    draw->AddCircleFilled(center, radius, IM_COL32(255, 0, 0,255)); 
    draw->AddImage((ImTextureID)(intptr_t)tex.texture, iconPos, ImVec2(iconPos.x + imageSize.x, iconPos.y + imageSize.y));
    
}


void DrawIconBT(ImDrawList *draw, SaveImage heroData, int* cooldowns, int Heroindex, int EnemyHp, int EnemyHpTotal ,bool dead) {
    const float baseScale = kScale == 2 && kHeight < 500 ? 12.0f :42.0f/kScale;
    const float iconScale = 1.5f * baseScale;
    if(!CustomIconBT)
    {
        CustomX = MinimapX + kWidth/8.0f;
        CustomY = iconScale / 2 + 10;
    }
    ImVec2 IconheroPos = ImVec2(CustomX + (Heroindex + 5) * iconScale + round(kHeight/60) * Heroindex, CustomY);
    
    if (heroData.index != -1) {
        float borderThickness = 1.0f ;
        ImU32 borderColor = IM_COL32(139, 0, 0, 255); // Màu đỏ
        draw->AddCircleFilled(IconheroPos, iconScale / 2 + borderThickness, borderColor, 120); 
        DrawTextureFixed(draw, IconheroPos, heroData.texture, iconScale - 2 * borderThickness);
        if(dead)
            draw->AddCircleFilled(IconheroPos, iconScale / 2 + borderThickness, IM_COL32(0, 0, 0, 128), 120); 
    }

    

    ImVec2 IconCenterPos = ImVec2(IconheroPos.x, (IconheroPos.y - iconScale / 2) - 2.0f);
    if (cooldowns != NULL) {
        float radius = iconScale / 8;
        float size = 1.0f ;
        ImU32 greenColor = IM_COL32(0, 200, 0, 255);
        ImU32 borderColor = IM_COL32(175, 238, 238, 255);
        float diamondSize = radius * 1.5f;
        float borderThickness = 1.5f ;
        if (cooldowns[2] > 0) {
            float cooldown_ratio = static_cast<float>(cooldowns[2]);

            for (float i = 0; i < borderThickness; i++) {
                draw->AddQuad(
                    ImVec2(IconCenterPos.x, IconCenterPos.y - diamondSize - i),
                    ImVec2(IconCenterPos.x + diamondSize + i, IconCenterPos.y),
                    ImVec2(IconCenterPos.x, IconCenterPos.y + diamondSize + i),
                    ImVec2(IconCenterPos.x - diamondSize - i, IconCenterPos.y),
                    borderColor
                );
            }
            draw->AddQuadFilled(
                ImVec2(IconCenterPos.x, IconCenterPos.y - diamondSize),
                ImVec2(IconCenterPos.x + diamondSize, IconCenterPos.y),
                ImVec2(IconCenterPos.x, IconCenterPos.y + diamondSize),
                ImVec2(IconCenterPos.x - diamondSize, IconCenterPos.y),
                IM_COL32(30, 30, 30, 255) 
            );

            string skill_cd = to_string(static_cast<int>(cooldowns[2]));
            
            ImVec2 textSize = ImGui::CalcTextSize(skill_cd.c_str());
            if (cooldowns[2] <= 9) {

            draw->AddText(ImVec2(IconCenterPos.x - textSize.x / 2 + 0.8f, IconCenterPos.y - textSize.y / 2), greenColor, skill_cd.c_str());
            }

        } else {

            for (float i = 0; i < borderThickness; i++) {
                draw->AddQuad(
                    ImVec2(IconCenterPos.x, IconCenterPos.y - diamondSize - i),
                    ImVec2(IconCenterPos.x + diamondSize + i, IconCenterPos.y),
                    ImVec2(IconCenterPos.x, IconCenterPos.y + diamondSize + i),
                    ImVec2(IconCenterPos.x - diamondSize - i, IconCenterPos.y),
                    borderColor
                );
            }
            draw->AddQuadFilled(
                ImVec2(IconCenterPos.x, IconCenterPos.y - diamondSize),
                ImVec2(IconCenterPos.x + diamondSize, IconCenterPos.y),
                ImVec2(IconCenterPos.x, IconCenterPos.y + diamondSize),
                ImVec2(IconCenterPos.x - diamondSize, IconCenterPos.y),
                greenColor
            );
        }
    }



    // Vẽ thanh máu
    float healthBarWidth = iconScale;
    float healthBarHeight = 2.75f ;
    ImVec2 healthBarPos = ImVec2(IconheroPos.x - healthBarWidth / 2, IconheroPos.y + iconScale /2 + healthBarHeight); // Điều chỉnh vị trí thanh máu

    // Vẽ nền thanh máu
    draw->AddRectFilled(healthBarPos, ImVec2(healthBarPos.x + healthBarWidth, healthBarPos.y + healthBarHeight), IM_COL32(0, 0, 0, 150));

    // Vẽ thanh máu
    if (EnemyHpTotal > 0) {
    float healthRatio = (float)EnemyHp / EnemyHpTotal;
    ImU32 healthColor = IM_COL32(102, 207, 252, 255);
    draw->AddRectFilled(healthBarPos, ImVec2(healthBarPos.x + healthBarWidth * healthRatio, healthBarPos.y + healthBarHeight), healthColor);
    }
    // Vẽ icon bổ trợ
    ImVec2 IconBTPos = ImVec2(IconheroPos.x, IconheroPos.y + iconScale + healthBarHeight + 2.0f); 
    if (cooldowns != NULL) {
        if (cooldowns[4] > 0) {
            SaveImage temp = GetHeroImageF(cooldowns[4]);
            int indexbt = temp.index;
            if (indexbt != -1) {
                DrawTextureFixed(draw, IconBTPos, temp.texture, baseScale - 1);
            }
            if (cooldowns[3] > 0) {
                draw->AddCircleFilled(IconBTPos, baseScale / 2, IM_COL32(0, 0, 0, 128));
                string cooldownText = to_string(cooldowns[3]);
                
                ImVec2 textSize = ImGui::CalcTextSize(cooldownText.c_str());
                ImVec2 textPos = ImVec2(IconBTPos.x - textSize.x / 2, IconBTPos.y - textSize.y / 2);
                draw->AddText(textPos, IM_COL32(255, 255, 255, 255), cooldownText.c_str());
            }
        }
    }
}
void DrawSkillCD(ImDrawList *draw,ImVec2 rootPos_Vec2,void* Enemy)
{
    float boxHeight = kHeight  / 10;
    float boxWidth = boxHeight * 0.375f;
    ImVec2 vStart = {rootPos_Vec2.x - boxWidth - 6.0f, rootPos_Vec2.y - boxHeight};
    ImVec2 vEnd = {vStart.x + 2*boxWidth, vStart.y + boxHeight};
    void* SkillControl = *(void**)((uintptr_t)Enemy + LActorRootOffField[4]);
    if(SkillControl != NULL)
    {
        int* cooldowns = SkillControlAll1(SkillControl);
        if(cooldowns != NULL)
        {
            float size = boxHeight / 8;
            ImVec2 position = ImVec2(vStart.x - size - boxWidth  + 20.0f , vStart.y + (size / 2) );

            ImVec2 position2 = ImVec2(vStart.x - size - boxWidth  + 20.0f, position.y + size * 2);

            ImVec2 position3 = ImVec2(vStart.x - size - boxWidth  + 20.0f, position2.y + size * 2);

            ImVec2 position4 = ImVec2(vStart.x - size - boxWidth  + 20.0f, vEnd.y - size / 2);

            ImU32 color = ImColor(1.0f, 0.5f, 0.0f, 1.0f);
            int cd1 = cooldowns[0];
            int cd2 = cooldowns[1];
            int cd3 = cooldowns[2];
            int cd4 = cooldowns[3];
            DrawCd(draw,position,size,color, cd1);
            DrawCd(draw,position2,size,color, cd2);
            DrawCd(draw,position3,size,color, cd3);
            DrawCd(draw,position4,size,color, cd4);
        }
        free(cooldowns);
    }
}
ImVec2 calMinimapPos(Vector3 EnemyPos)
{
    ImVec2 enemyiconPos = {0,0};
    float scalemapX = 109;
    float scalemapY = scalemapX;
    if(roomtype == 5){ // map 1v1
        if(MapType == 1)
        {
            scalemapX = 82.5;
            scalemapY = 78.8;
        }
        else if(MapType == 2)
        {
            scalemapX = 84;
            scalemapY = 87.5;
        }
    }
    if(MinimapSize.X > 1.5*MinimapSize.Y){ // map 3v3
        if(MapType == 1)
        {
            scalemapX = 135;
            scalemapY = scalemapX/3;
        }
        else if(MapType == 2)
        {
            scalemapX = 130;
            scalemapY = scalemapX/3;
        }

    }
    if(MapType == 1) // minimap
    {
        enemyiconPos = {
        MinimapX + EnemyPos.X*MinimapSizeX/scalemapX,
        MinimapY - EnemyPos.Z*MinimapSizeY/scalemapY
        };
        if(myTeam == 2){
            enemyiconPos.x = MinimapX - EnemyPos.X*MinimapSizeX/scalemapX;
            enemyiconPos.y = MinimapY + EnemyPos.Z*MinimapSizeY/scalemapY;
        }
        if(MinimapSize.X > 1.5*MinimapSize.Y && myTeam == 2){
            enemyiconPos.x = MinimapX - EnemyPos.X*MinimapSizeX/scalemapX;
            enemyiconPos.y = MinimapY - EnemyPos.Z*MinimapSizeY/scalemapY;
        }
        return enemyiconPos;
    }
    else if(MapType == 2) // bigmap
    {
        enemyiconPos = {
            BigmapCenterX + EnemyPos.X*BigmapSize.X/scalemapX,
            BigmapCenterY - EnemyPos.Z*BigmapSize.Y/scalemapY
        };
        if(myTeam == 2){
            enemyiconPos.x = BigmapCenterX - EnemyPos.X*BigmapSize.X/scalemapX;
            enemyiconPos.y = BigmapCenterY + EnemyPos.Z*BigmapSize.Y/scalemapY;
        }
        if(MinimapSize.X > 1.5*MinimapSize.Y && myTeam == 2){
            enemyiconPos.x = BigmapCenterX - EnemyPos.X*BigmapSize.X/scalemapX;
            enemyiconPos.y = BigmapCenterY - EnemyPos.Z*BigmapSize.Y/scalemapY;
        }
    }
    return enemyiconPos;
}
void DrawIconMap(ImDrawList *draw,ImVec2 enemyiconPos,SaveImage heroData, int EnemyHp, int EnemyHpTotal)
{
    float scaleicon = 42.0f/kScale;
    if(kScale == 2 && kHeight < 500) {
        scaleicon = 14;
    }
    if(MapType == 1) // minimap
    {
        if (heroData.index != -1) {
            DrawCircleHealthMiniMap(ImGui::GetForegroundDrawList(), enemyiconPos, EnemyHp, EnemyHpTotal, scaleicon/2,1.4f);
            DrawTextureFixed(ImGui::GetForegroundDrawList(),enemyiconPos,heroData.texture,scaleicon);
        }
    }
    else if(MapType == 2) // bigmap
    {
        if (heroData.index != -1) { 
            DrawCircleHealthMiniMap(ImGui::GetForegroundDrawList(), enemyiconPos, EnemyHp, EnemyHpTotal,scaleicon,kScale); // Thay đổi ở đây
            DrawTextureFixed(ImGui::GetForegroundDrawList(),enemyiconPos,heroData.texture,2*scaleicon);
        }
    }
}
void DrawIconMapMonster(ImDrawList *draw,ImVec2 enemyiconPos, int EnemyHp,int ConfigID)
{
    if(MapType == 1) // minimap
    {
        if(ConfigID == 7010 || ConfigID == 7011 || ConfigID == 7012 || ConfigID == 70093 || ConfigID == 70092 || ConfigID == 7024 || ConfigID == 7009)
            draw->AddCircleFilled(enemyiconPos, (float)kHeight/150, ImColor(255, 0, 0));
        else
            draw->AddCircleFilled(enemyiconPos, (float)kHeight/300, ImColor(255, 0, 0));

    }
    else if(MapType == 2) // bigmap
    {
        if(ConfigID == 7010 || ConfigID == 7011 || ConfigID == 7012 || ConfigID == 70093 || ConfigID == 70092 || ConfigID == 7024 || ConfigID == 7009)
            draw->AddCircleFilled(enemyiconPos, (float)kHeight/70, ImColor(255, 0, 0));
        else
            draw->AddCircleFilled(enemyiconPos, (float)kHeight/150, ImColor(255, 0, 0));
    }
}
void BugSkillNoHook(ImDrawList *draw,Vector3 myPos,ImVec2 MyposScreen,int SkillSlotType)
{
    void* skillUse = nullptr;
    BugSkillInfo enemyInfo = GetEnemySkillRangeByID(EnemyTarget1.ConfigID);
    if(enemyInfo.skillID > 0)
    {
        if(enemyInfo.skillID ==7)
        {
            if(SkillSlotType == 1)
            {
                skillUse = Req1;
            }
            else if(SkillSlotType == 2)
            {
                skillUse = Req2;
            }
            else if(SkillSlotType == 3)
            {
                skillUse = Req3;
            }
        }
        else if(enemyInfo.skillID == 6 )
        {
            if(EnemyTarget1.ConfigID == DArcy)
            {
                if(SkillSlotType == 2)
                {
                    skillUse = Req2;
                    enemyInfo.skillID = 2;
                    enemyInfo.rangeOrigin = 8.9f;
                    enemyInfo.rangeFuture = 10.9f;
                }
                else if(SkillSlotType == 3)
                {
                    skillUse = Req3;
                    enemyInfo.skillID = 3;
                    enemyInfo.rangeOrigin = 7.9f;
                    enemyInfo.rangeFuture = 8.7f;
                }
            }
            else
            {
                if(enemyInfo.skillID == 2)
                {
                    skillUse = Req2;
                }
                else if(enemyInfo.skillID == 3)
                {
                    skillUse = Req3;
                }
            }
        }
        else if(enemyInfo.skillID == 4)
        {
            if(SkillSlotType == 1)
            {
                skillUse = Req1;
                enemyInfo.skillID = 1;
            }
            else if(SkillSlotType == 2)
            {
                skillUse = Req2;
                enemyInfo.skillID = 2;
            }
        }
        else if(enemyInfo.skillID == 1)
        {
            skillUse = Req1;
        }
        else if(enemyInfo.skillID == 2)
        {
            skillUse = Req2;
        }
        else if(enemyInfo.skillID == 3)
        {
            skillUse = Req3;
        }
        if(skillUse != nullptr)
        {
            void* skillControl1 = *(void**) ((uintptr_t)skillUse + ActorLinkerOffField[7]);
            Vector3 useOffsetPosition = *(Vector3*)((uintptr_t)skillControl1 + ActorLinkerOffField[30]);
            float Distance = Vector2::Distance({0, 0}, {useOffsetPosition.X, useOffsetPosition.Z});
            Vector3 newOffset = useOffsetPosition;
            //draw->AddText(ImVec2(kWidth/2, 10), ImColor(255, 0, 0), to_string(Distance).c_str());
            static Vector3 lastOffset = Vector3::Zero();
            static Vector3 lastNormalized = Vector3::Zero();
            if(Distance >= enemyInfo.rangeOrigin)
            {
                if (useOffsetPosition != lastOffset) {
                    lastOffset = useOffsetPosition;
                    lastNormalized = Vector3::Normalized(useOffsetPosition);
                }
                newOffset = lastNormalized * enemyInfo.rangeFuture;
            }
            Vector3 skillposition = myPos + newOffset;
            if(SkillSlotType == enemyInfo.skillID)
            {
                ImVec2 ScreenPosFuture = GetPlayerPosition(skillposition);
                draw->AddLine(MyposScreen, ScreenPosFuture, ImColor(255, 255, 255), 0.1f);
            }
            if(!Aimhook)
            {
                //*(Vector3*) ((uintptr_t)skillControl1 + ActorLinkerOffField[30]) =  newOffset;
                *(Vector3*) ((uintptr_t)skillControl1 + ActorLinkerOffField[10]) =  skillposition;
            }
        }
    }
}
void HandleSkillPrediction(ImDrawList *draw,Vector3 myPos, ImVec2 MyposScreen, int drawType, int SkillSlotType, bool Aimhook, void* Entity1,void* Entity2,void* Entity3)
{
    struct SkillInfo {
        EntityInfo* target;
        void* req;
        void* entity;
        int skillSlot;
        bool skillEnabled;
    };

    std::vector<SkillInfo> skills = {
        {&EnemyTarget1, Req1, Entity1, 1, enableSkill1},
        {&EnemyTarget2, Req2, Entity2, 2, enableSkill2},
        {&EnemyTarget3, Req3, Entity3, 3, enableSkill3},
    };
    float deltaTime = ImGui::GetIO().DeltaTime;
    for (auto& skill : skills)
    {
        EntityInfo* target = skill.target;

        if (target->bullettime > 0.0f && skill.entity && AimbotEnable && (!MANUALAIM || skill.skillEnabled))
        {
            Vector3 skillPos =  calculateSkillPosition(myPos, target->enemyPos, target->moveForward, target->currentSpeed,target->bullettime, target->Ranger, target->chargetime
            ); 
            if (!Aimhook)
            {
                void* skillControl = *(void**)((uintptr_t)skill.req + ActorLinkerOffField[7]);
                *(Vector3*)((uintptr_t)skillControl + ActorLinkerOffField[9]) = Vector3::Normalized(skillPos - myPos);
                *(Vector3*)((uintptr_t)skillControl + ActorLinkerOffField[10]) = skillPos;
            }

            if ((SkillSlotType == skill.skillSlot && drawType == 2) || drawType == 1)
            {
                if (previousEnemyPositions.find((uintptr_t)10) == previousEnemyPositions.end()) {
                    previousEnemyPositions[(uintptr_t)10] = skillPos;
                }
                skillPos = Lerp(previousEnemyPositions[(uintptr_t)10], skillPos, 0.2f);
                previousEnemyPositions[(uintptr_t)10] = skillPos;
                ImVec2 screenPos = GetPlayerPosition(skillPos);
                
                draw->AddLine(MyposScreen, screenPos, ImColor(255, 255, 255), 0.1f);
            }
        }
        else
        {
            if (Aimhook)
            {
                target->enemyPos = Vector3::Zero();
                target->moveForward = Vector3::Zero();
            }
        }
    }
}
int lastmaptype = 0;
void HandleMiniMapSys()
{
    void* MinimapSys = get_TheMinimapSys(CBattle_Instance);
    void* CMapTransferData = *(void**)((uintptr_t)MinimapSys + MinimapOffField[0]);
    if(CMapTransferData)
    {
        MapType = *(int*)((uintptr_t)MinimapSys + MinimapOffField[1]);
    } 
    if(MinimapSys!= NULL)
    {
        void* actorManager = get_actorManager();
        if (actorManager == nullptr) return;
        List<void**> *GetAllOrgans = *(List<void**>**)((uint64_t)actorManager + MinimapOffField[7] );
        if (GetAllOrgans == nullptr) return;
        void* **actorLinkers = (void* **) GetAllOrgans->getItems();
        for(int i = 0;i < GetAllOrgans->getSize();i++)
        {
            void* actorLinker = actorLinkers[(i *2) + 1];
            if(actorLinker)
            {
                void* ObjLinker = *(void**)((uintptr_t)actorLinker + ActorLinkerOffField[3]);
                int OrganID = *(int*)((uintptr_t)ObjLinker + ActorLinkerOffField[11]);
                if(( OrganID == 7510 ||OrganID == 68  || OrganID == 3) && myTeam ==1)
                {
                    OrganPos= ActorLinker_getPosition(actorLinker);
                    minimap3v3 = false;
                    break;
                }
                if(( OrganID == 7520 ||OrganID == 72  || OrganID == 4) && myTeam ==2)
                {
                    minimap3v3 = false;
                    OrganPos= ActorLinker_getPosition(actorLinker);
                    if(OrganID == 72)
                        minimap3v3 = true;
                    break;
                }
                
            }
        }
        ImVec2 Minimapcenter;
        CGameObject *m_Object = *(CGameObject **)((uintptr_t)MinimapSys + MinimapOffField[8]);
        if(m_Object)
        {
            Vector3 position = GetGameObjectPosition(m_Object);
            Vector2 Pos = Vector2::Zero();
            CCamera* Current = Camera::GetCurrent();
            if(Current)
            {
                Vector3 position = GetGameObjectPosition(m_Object);
                Vector3 Pos = Vector3::Zero();
                CCamera* Current = Camera::GetCurrent();
                if(Current)
                {
                    Current->WorldToViewport(position, Pos);
                    Minimapcenter = ImVec2((kWidth - Pos.X * kWidth), Pos.Y * kHeight);
                    if (Pos.Z > 0)
                    {
                        Minimapcenter = ImVec2(Pos.X * kWidth, (kHeight - Pos.Y * kHeight));
                    }
                }
                MinimapX = Minimapcenter.x;
                MinimapY = Minimapcenter.y; 
            }
        } 
        if(m_BaseAlice == nullptr)
        {
            m_BaseAlice = GameObject::Find("Map_BaseAlice(Clone)");
        }
        if(m_BaseAlice)
        {
            Vector3 position = GetGameObjectPosition(m_BaseAlice);
            Vector3 Pos = Vector3::Zero();
            CCamera* Current = Camera::GetCurrent();
            if(Current)
            {
                Current->WorldToViewport(position, Pos);
                ImVec2 MinimapOrganPos = ImVec2((kWidth - Pos.X * kWidth), Pos.Y * kHeight);
                if (Pos.Z > 0)
                {
                    MinimapOrganPos = ImVec2(Pos.X * kWidth, (kHeight - Pos.Y * kHeight));
                }
                scaleMinimap = CalculateScaleAOV(OrganPos, MinimapOrganPos, {MinimapX,MinimapY});
            }
        } 
    }
}
int TrySellAndBuy(ItemData owned, ItemData candidate,
    int goldcoin, float currentTimer,
    bool hetGiapHoiSinh, bool checktime,
    void* CBattleEquipSystem,
    std::vector<ItemData>& items,
    std::unordered_map<int, int> itemCooldownMap,
    bool& semua) {

    if (semua) return 0 ;
    if (!CBattleEquipSystem) return 0;
    if (owned.index == -1 || owned.cdRemain < 1) return 0;
    if (hetGiapHoiSinh && candidate.id == GiapHoiSinh) return 0;
    if (candidate.index != -1 || candidate.cdRemain > 0) return 0;
    if (checktime && (owned.cdRemain + 12 <= owned.cdmax/1000)) return 0;
    int totalGold = goldcoin + owned.sellPrice;
    if (totalGold < candidate.cost) return 0;

    semua = true;
    float dutien = 0.3f;
    if(goldcoin >= candidate.cost)
        dutien = 0.1f;
    int ownedId = owned.id;
    int candidateId = candidate.id;
    timer(0.05f) {
        SendSellEquipFrameCommand(CBattleEquipSystem, owned.index);
        int cdRemain = 0;
        auto it = itemCooldownMap.find(ownedId);
        if (it != itemCooldownMap.end()) {
            cdRemain = std::max(0, (int)std::ceil(it->second / 1000.0f - 1));
        }

        for (auto& item : items) {
            if (item.id == ownedId) {
                item.cdRemain = cdRemain;
                item.index = -1;
                break;
            }
        }

        timer(dutien) {
            SendBuyEquipFrameCommand(CBattleEquipSystem, candidateId, false);
            for (auto& item : items) {
                if (item.id == candidateId) {
                    item.cdRemain = 0;
                    break;
                }
            }
            semua = false;
        });
    });

    return 7;
}
void TryChooseBestEquipSkill(unordered_map<int, EquipSkill> equipSkillMap,
               void* CBattleEquipSystem,
               int& lastId,
               bool chooseitem) {
    if (!chooseitem || !CBattleEquipSystem) return;

    std::vector<EquipSkill> validEquipSkills;
    validEquipSkills.reserve(equipSkillMap.size());

    for (const auto& pair : equipSkillMap) {
        const EquipSkill& s = pair.second;
        if (s.index != -1 && s.cooldown == 0) {
            validEquipSkills.push_back(s);
        }
    }

    if (validEquipSkills.empty()) return;

    std::sort(validEquipSkills.begin(), validEquipSkills.end(), [](const EquipSkill& a, const EquipSkill& b) {
        return a.index < b.index;
    });

    const EquipSkill& topSkill = validEquipSkills.front();

    if (topSkill.id != lastId) {
        bool shouldSelect = topSkill.skillBeanAmount > 0 ||
                    (topSkill.id != DaiDiaHoiHuyet && topSkill.id != LietHoaHoiHuyet);
        if (shouldSelect) {
            SendPlayerChoseEquipSkillCommand(CBattleEquipSystem, topSkill.index);
            lastId = topSkill.id;
        }
    }
}
float Round1(float value) {
    return roundf(value * 10.0f)/10.0f;
}
void DrawESP(ImDrawList *draw)
{
    if(daloadoffset == false) return;
    bool ingame = false;
    if(!CBattle_Instance)
        CBattle_Instance = GetInstance(oxorany("Project_d.dll"),oxorany("Assets.Scripts.GameSystem"),oxorany("CBattleSystem"));
    if(CBattle_Instance)
    {
        ingame = *(bool*)((uint64_t)CBattle_Instance + EspField[15]);
        
    }
    void* CHeroSelectBaseSystem_Instance = GetInstance(oxorany("Project_d.dll"),oxorany("Assets.Scripts.GameSystem"),oxorany("CHeroSelectBaseSystem"));
    if(CHeroSelectBaseSystem_Instance && !ingame)
    {
        m_isInHeroSelectState = *(bool*)((uintptr_t)CHeroSelectBaseSystem_Instance + ModSkinOffField[5]);
        if(m_isInHeroSelectState)
        {
            if (unlockskin)
            {
                if (!isHookedSkin && !Hacksaoenable)
                {
                    hook_no_org(); 
                    checkhook = false;
                }
                
            }
            if (unlocknut)
            {
                
                if (!isHookedButton && !Hacksaoenable && !hookshowhistory)
                {
                    hook_no_orgbutton();
                }
            }
        }
    }
    if(!unlockskin)
    {
        if(isHookedSkin)
        {
            un_hook_no_org();
        }
    }
    if(!unlocknut)
    {
        if(isHookedButton)
        {
            un_hook_no_orgbutton();
        }
    }
    /* if(!checkhook)
    {
        hook_Anogs();
    } */
    if(GameInput_Instance == nullptr)
    {
        GameInput_Instance = GetInstance(oxorany("Project_d.dll"),oxorany("Assets.Scripts.GameLogic"),oxorany("GameInput"));
    }
    
    if(!ingame)
    {
        void* CHeroSelectNormalSystem_Instance = GetInstance(oxorany("Project_d.dll"),oxorany("Assets.Scripts.GameSystem"),oxorany("CHeroSelectNormalSystem"));
        if(CHeroSelectNormalSystem_Instance)
        {
            void* HeroSelectNormalWindow = *(void**)((uintptr_t)CHeroSelectNormalSystem_Instance + ModSkinOffField[2]);
            if(HeroSelectNormalWindow)
            {
                if(unlockskin && isHookedSkin)
                {
                    RefreshHeroPanel(HeroSelectNormalWindow,true,true,true);
                }
            }
        }
    }
    if(fakerank && !ingame)
    {
        if(CRoleInfoManager_Instance == nullptr)
        {
            CRoleInfoManager_Instance = GetInstance(oxorany("Project_d.dll"),oxorany("Assets.Scripts.GameSystem"),oxorany("CRoleInfoManager"));
        }
        if(CRoleInfoManager_Instance)
        {
            void* MasterRoleInfo = GetMasterRoleInfo(CRoleInfoManager_Instance);
            if(MasterRoleInfo)
            {
                if(fakerank)
                {
                    //*(MonoString**)((uintptr_t)MasterRoleInfo + ModRankOffField[9]) = (MonoString*)CreateMonoString("Không Biết");
                    *(int*)((uintptr_t)MasterRoleInfo + ModRankOffField[0]) = sosao; // số lượng sao
                    *(int*)((uintptr_t)MasterRoleInfo + ModRankOffField[1]) = sosao;
                    *(uint8_t*)((uintptr_t)MasterRoleInfo + ModRankOffField[2]) = rankht; // rank hiện tại
                    *(uint8_t*)((uintptr_t)MasterRoleInfo + ModRankOffField[3]) = rankht; // rank lịch sử cao nhất
                    *(uint8_t*)((uintptr_t)MasterRoleInfo + ModRankOffField[4]) = rankht; // rank mùa này cao nhất
                    *(int*)((uintptr_t)MasterRoleInfo + ModRankOffField[5]) = 30; // số lượng mùa cao thủ trở lên
                    *(int*)((uintptr_t)MasterRoleInfo + ModRankOffField[6]) = topnumber;// top thách đấu
                    *(int*)((uintptr_t)MasterRoleInfo + ModRankOffField[7]) = topnumber; // top thách đấu
                    *(int*)((uintptr_t)MasterRoleInfo + ModRankOffField[8]) = topnumber;// top thách đấu
                }
                
            }
        }
        void* CLadderSystem_Instance = GetInstance(oxorany("Project_d.dll"),oxorany("Assets.Scripts.GameSystem"),oxorany("CLadderSystem"));
        if(CLadderSystem_Instance)
        {
            void* COMDT_RANKDETAIL = *(void**)((uintptr_t)CLadderSystem_Instance + ModRankOffField[10]);
            if(COMDT_RANKDETAIL)
            {
                *(int*)((uintptr_t)COMDT_RANKDETAIL + ModRankOffField[11]) = sosao;
            }
        }
    }
    if(!ingame)
    {
        void* Profilesystem = GetInstance(oxorany("AovUISys.dll"),oxorany("Assets.Scripts.GameSystem"),oxorany("CPlayerInfoSystems"));
        if(Profilesystem && checkrank)
        {
            void* CPlayerProfile = *(void**)((uint64_t)Profilesystem + ModRankOffField[12]);
            
            if(CPlayerProfile)
            {
                List<void**> *COMDT_MOST_USED_HERO_INFO_List = ListView((uintptr_t)CPlayerProfile + ModRankOffField[13]);
                if(COMDT_MOST_USED_HERO_INFO_List)
                {
                    for(int i = 0;i< COMDT_MOST_USED_HERO_INFO_List->getSize();i++)
                    {
                        void* COMDT_MOST_USED_HERO_INFO = COMDT_MOST_USED_HERO_INFO_List->getItems()[i];
                        if(COMDT_MOST_USED_HERO_INFO)
                        {
                            int HeroID = *(int*)((uintptr_t)COMDT_MOST_USED_HERO_INFO + ModRankOffField[14]);
                            HeroData *heroData = heroMap[HeroID];
                            if(HeroID > 0 && heroData->index != -1)
                            {
                                if(!checkqk && !checkht)
                                { 
                                    heroRankInfoMap.clear();
                                }
                                if(checkqk)
                                {
                                    checkht = false;
                                    void* COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO = *(void**)((uint64_t)COMDT_MOST_USED_HERO_INFO + ModRankOffField[15]);// đây là top cũ
                                    if(COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO)
                                    {
                                        int dwIsTop = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO + ModRankOffField[17]);
                                        int dwAdCode = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO + ModRankOffField[18]); // 24010505 thái bình, 19030505 bà rịa vũng tàu ,, 505 :top vn
                                        int dwRank = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO + ModRankOffField[19]); // vị trí hiện tại 
                                        int iTitleFlag = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO + ModRankOffField[20]);
                                        int iShowType = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO + ModRankOffField[21]); 
                                        if(iTitleFlag > 0)
                                        {
                                            HeroRankInfo& info = heroRankInfoMap[HeroID];

                                            info.heroName = string(heroData->name);
                                            info.isTop = dwIsTop;
                                            info.adCode = dwAdCode;
                                            info.rank = dwRank;
                                            info.titleFlag = iTitleFlag;
                                            info.showType = iShowType;
                                        }
                                    }   
                                }
                                if(checkht)
                                {
                                    checkqk = false;
                                    void* COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO1 = *(void**)((uint64_t)COMDT_MOST_USED_HERO_INFO + ModRankOffField[16]); // đây là top tướng hiện tại
                                    if(COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO1)
                                    {
                                        int dwIsTop = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO1 + ModRankOffField[17]);
                                        int dwAdCode = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO1 + ModRankOffField[18]); // 24010505 thái bình, 19030505 bà rịa vũng tàu ,, 505 
                                        int dwRank = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO1 + ModRankOffField[19]); // vị trí hiện tại 
                                        int iTitleFlag = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO1 + ModRankOffField[20]);
                                        int iShowType = *(int*)((uintptr_t)COMDT_TOP_OR_AREA_LEGEND_TITLE_INFO1 + ModRankOffField[21]); 
                                        if(iTitleFlag > 0)
                                        {
                                            HeroRankInfo& info = heroRankInfoMap[HeroID];

                                            info.heroName = string(heroData->name);
                                            info.isTop = dwIsTop;
                                            info.adCode = dwAdCode;
                                            info.rank = dwRank;
                                            info.titleFlag = iTitleFlag;
                                            info.showType = iShowType;
                                        }
                                        
                                    }
                                }
                            }
                            
                        }
                    }
                }
            }
        }
        int playerID = 0;
        void* VHostLogic = get_VHostLogic();
        if(VHostLogic != nullptr)
        {
            playerID = *(int*)((uintptr_t)VHostLogic + EspField[13]);
        }
        void* playerCenter = get_playerCenter();
        if(playerCenter != nullptr)
        {
            List<void**> *GetAllPlayers = ListView((uintptr_t)playerCenter + EspField[0]);
            if(GetAllPlayers != nullptr)
            {
                for(int i = 0; i < GetAllPlayers->getSize(); i++)
                {
                    void* playerbase = GetAllPlayers->getItems()[i];
                    if(playerbase != nullptr)
                    {
                        int playbaseID = *(int*)((uintptr_t)playerbase + EspField[1]);
                        if(playbaseID == playerID)
                        {
                            int heroId = (heroid2 == 0) ? CspHeroID : heroid2; 
                            int skinId = (skinid2 == 0) ? (dungao ? skinidao : CspSkinID) : skinid2;
                            int killmode2 = GetTypeKill(heroId, skinId);
                            *(int*)((uintptr_t)playerbase + EspField[2]) = KillMode == 0 ? killmode2 : KillMode;
                            if (unlocknut) {
                                *(int*)((uintptr_t)playerbase + EspField[23]) = heroId * 100 + skinId;
                            } 
                        }
                    }
                }
            }        
        }
        /* void* tableManager = get_tableManager();
        if(tableManager && fakerank)
        {
            void* personalButtonDatabin = *(void**)((uintptr_t)tableManager + EspField[24]);
            if(personalButtonDatabin)
            {
                Dictionary<int,void*> *personalButtonData = (Dictionary<int,void*>*)((uintptr_t)personalButtonDatabin + 0x0);
                if(personalButtonData)
                {
                    saveToFile("personalButtonData " + to_string(personalButtonData->getSize()));
                }
            }
        } */
    }
    
    if (!mainCamera || !ingame) {
        mainCamera = Camera::GetMain();
    }
    
    if(!ingame)
    {
        CBattle_Instance = nullptr;
        LLogicCore_Instance = nullptr;
        LBattleLogic_Instance = nullptr;
        LGameActorMgr_Instance = nullptr;
        GameInput_Instance = nullptr;
        BattleLogic_Instance = nullptr;
        CameraSystem_Instance = nullptr;
        myActorLinker = nullptr;
        myLactorRoot = nullptr;
        isFirst = true;
        isFirstrun = true;
        CeaserOnly = false;
        currentTimer = 0;
        lastmaptype = 0;
        Req0 = nullptr;
        FPSusing = 60;
        //enemyTrackerManager.clear();
        EnemyTarget1.Ranger = 0.0f;
        EnemyTarget1.bullettime = 0.0f;
        EnemyTarget2.Ranger = 0.0f;
        EnemyTarget2.bullettime = 0.0f;
        EnemyTarget3.Ranger = 0.0f;
        EnemyTarget3.bullettime = 0.0f;
        EnemyTarget1.chargetime = 0.0f;
        EnemyTarget2.chargetime = 0.0f;
        EnemyTarget3.chargetime = 0.0f;
        scaleMinimap = 1;
        Req1 = Req2 = Req3 = Req5 = Req9 = nullptr;
        if(hookaim)
        {
            unhook_one_point(Esp[37]);
            unhook_one_point(Esp[38]);
            hookaim = false;
        }
        if(hookcamera)
        {
            unhook_one_point(offset[4]);
            hookcamera = false;
        }
        unhook_SkillElsu();
        if(hookskill)
        {
            unhook_Skill();
            hookskill = false;
        }
        if(!isHookedSkin && !isHookedButton)
        {
            if(showhistoryenable)
            {
                hook_one_point(offset[11],(void*)_get_IsHostProfile);
                hookshowhistory = true;
            }
            else
            {
                if(hookshowhistory)
                {
                    unhook_one_point(offset[11]);
                    hookshowhistory = false;
                }
            }
        }
        previousEnemyPositions.clear();
        items = {
            {GiapHoiSinh, itemBuySell[GiapHoiSinh].price, itemBuySell[GiapHoiSinh].sellPrice, 0, -1,  true,150000},  // Giáp hồi sinh
            {CauBangSuong, itemBuySell[CauBangSuong].price, itemBuySell[CauBangSuong].sellPrice,  0, -1,  true,75000}, // Cầu băng sương
            {LiemDoatMenh, itemBuySell[LiemDoatMenh].price, itemBuySell[LiemDoatMenh].sellPrice, 0, -1,  true,90000}, // Liềm đoạt mệnh
            {ThuongKhungKiem, itemBuySell[ThuongKhungKiem].price, itemBuySell[ThuongKhungKiem].sellPrice, 0, -1,  true,90000}, // Thương khung kiếm
            {ThuanNhamThach, itemBuySell[ThuanNhamThach].price, itemBuySell[ThuanNhamThach].sellPrice, 0, -1,  true,60000},  // Thuẫn Nham Thạch
            {HerculesThinhNo, itemBuySell[HerculesThinhNo].price, itemBuySell[HerculesThinhNo].sellPrice, 0, -1,  true,60000}, // Hercules thịnh nộ
            {CungTaMa, itemBuySell[CungTaMa].price, itemBuySell[CungTaMa].sellPrice, 0, -1,  true,60000},
            {XaNhatCung, itemBuySell[XaNhatCung].price, itemBuySell[XaNhatCung].sellPrice, 0, -1,  true,60000},
        };
        lastId = -1;
        semua = false;
        daban = false;
        itemsold = ItemData();
        itembuy = ItemData();
        myTeam =0;
        GiapHoiSinhTime = -1;// get cooldown giáp hồi sinh
        LiemDoatMenhTime = -1;// get cooldown giáp liềm đoạt mệnh
        HerculesThinhNoTime = -1;// get cooldown hercules thịnh nộ 
        m_BaseAlice = nullptr;
        return;
    }
    if(ingame)
    {
        if(isHookedSkin)
        {
            un_hook_no_org();
        }
        if(isHookedButton)
        {
            un_hook_no_orgbutton();
        }
       /*  if(unlockskin)
        {
            hook_one_point(ModSkin[15],(void*)_GetSkin);
            checkhook = true;
        }
        else
        {
            if(checkhook)
            {
                unhook_one_point(ModSkin[15]);
                checkhook = false;
            }
        } */
        HandleMiniMapSys();
        int* mySkillCooldown;
        ImVec2 MyposScreen = ImVec2(0,0);
        void* actorManager = get_actorManager();
        if (actorManager == nullptr) return;
        List<void**> *GetAllheros = *(List<void**>**)((uint64_t)actorManager + EspField[3]);
        if(GetAllheros == nullptr) return;
        if(!LLogicCore_Instance)
            LLogicCore_Instance = GetInstance(oxorany("Project.Plugins_d.dll"),oxorany("NucleusDrive.Logic"),oxorany("LLogicCore"));
        if(LLogicCore_Instance == nullptr) return;
        List<void**> *List_LDeskBase = ListView((uintptr_t)LLogicCore_Instance + EspField[7]);
        if(List_LDeskBase != nullptr && LGameActorMgr_Instance == nullptr)
        {
            for(int i = 0; i < List_LDeskBase->getSize(); i++)
            {
                void* LDeskBase = List_LDeskBase->getItems()[i];
                if(LDeskBase != nullptr)
                {
                    void* LBattleLogic = *(void**)((uintptr_t)LDeskBase + EspField[8]);
                    if(LBattleLogic)
                    {
                        void* LGameActorMgr = *(void**)((uintptr_t)LBattleLogic + EspField[9]);
                        if(LGameActorMgr)
                        {
                            LGameActorMgr_Instance = LGameActorMgr;
                            LBattleLogic_Instance = LBattleLogic;
                        }
                    }
                }
            }
        }
        if(LBattleLogic_Instance)
        {
            void* BattleStatistic = *(void**)((uintptr_t)LBattleLogic_Instance + LActorRootOffField[17]);
            if(BattleStatistic)
            {
                FPSusing = *(int*)((uintptr_t)BattleStatistic + LActorRootOffField[18]);
                if(FPSusing <60)
                {
                    FPSusing = 60;
                }
            }
        }
        if(LGameActorMgr_Instance == nullptr) return;
        List<void**> *GetAllheros_Root = *(List<void**>**)((uint64_t)LGameActorMgr_Instance + EspField[10]);
        if(GetAllheros_Root == nullptr) return;
        if(!BattleLogic_Instance)
            BattleLogic_Instance = GetInstance(oxorany("Project_d.dll"),oxorany("Assets.Scripts.GameLogic"),oxorany("BattleLogic"));
        if(BattleLogic_Instance)
        {
            void* SLevelContext = GetCurLvelContext(BattleLogic_Instance);
            if(SLevelContext)
            {
                roomtype = GetGameRoomType(SLevelContext);
            }
        }
        void* **actorLinkers = (void* **) GetAllheros->getItems();
        void* **LactorRoots = (void* **) GetAllheros_Root->getItems();
        Vector3 myPos = Vector3::Zero();
        float ElsuRange = 0.0f;
        if(myLactorRoot && myActorLinker)
        {
            if(myTeam == 1)
            {
                switch (todaynum)
                {
                case 1:
                    static uint64_t check1 = join_high_nibbles(5,  Il2cppData[CheckF],  Il2cppData[Check6],  Il2cppData[CheckB],  Il2cppData[Check1],  Il2cppData[CheckD]);
                    if(ChongCrack[ChongHack10] != check1 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 2:
                    static uint64_t check2 = join_high_nibbles(5,  Il2cppData[Check6],  Il2cppData[Check7],  Il2cppData[CheckB],  Il2cppData[Check1],  Il2cppData[CheckF]);
                    if(ChongCrack[ChongHack9] != check2 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 3:
                    static uint64_t check3 = join_high_nibbles(5,  Il2cppData[Check4],  Il2cppData[CheckC],  Il2cppData[Check9],  Il2cppData[CheckF],  Il2cppData[Check8]);
                    if(ChongCrack[ChongHack8] != check3 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 4:
                    static uint64_t check4= join_high_nibbles(5,  Il2cppData[Check6],  Il2cppData[Check1],  Il2cppData[CheckB],  Il2cppData[Check2],  Il2cppData[CheckF]);
                    if(ChongCrack[ChongHack2] != check4 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 5:
                    static uint64_t check5 = join_high_nibbles(5,  Il2cppData[Check9],  Il2cppData[CheckC],  Il2cppData[Check2],  Il2cppData[Check1],  Il2cppData[CheckE]);
                    if(ChongCrack[ChongHack15] != check5 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 6:
                    static uint64_t check6 = join_high_nibbles(5,  Il2cppData[CheckE],  Il2cppData[Check1],  Il2cppData[CheckF],  Il2cppData[Check6],  Il2cppData[Check2]);
                    if(ChongCrack[ChongHack12] != check6 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 7:
                    static uint64_t check7 = join_high_nibbles(5,  Il2cppData[Check4],  Il2cppData[Check1],  Il2cppData[CheckB],  Il2cppData[Check6],  Il2cppData[Check0]);
                    if(ChongCrack[ChongHack4] != check7)
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                default:
                    void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                    *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    break;
                }
            }
            else if(myTeam == 2)
            {
                switch (todaynum)
                {
                case 1:
                    static uint64_t check8 = join_high_nibbles(5,  Il2cppData[CheckB],  Il2cppData[Check8],  Il2cppData[CheckE],  Il2cppData[Check6],  Il2cppData[Check2]);
                    if(ChongCrack[ChongHack15] != check8 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 2:
                    static uint64_t check9 = join_high_nibbles(5,  Il2cppData[CheckC],  Il2cppData[Check8],  Il2cppData[CheckD],  Il2cppData[Check2],  Il2cppData[CheckE]);
                    if(ChongCrack[ChongHack7] != check9 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 3:
                    static uint64_t check10 = join_high_nibbles(5,  Il2cppData[CheckD],  Il2cppData[CheckE],  Il2cppData[Check4],  Il2cppData[Check8],  Il2cppData[Check9]);
                    if(ChongCrack[ChongHack4] != check10 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 4:
                    static uint64_t check11 = join_high_nibbles(5,  Il2cppData[Check8],  Il2cppData[Check5],  Il2cppData[CheckC],  Il2cppData[Check1],  Il2cppData[Check9]);
                    if(ChongCrack[ChongHack9] != check11 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 5:
                    static uint64_t check12 = join_high_nibbles(5,  Il2cppData[Check7],  Il2cppData[Check4],  Il2cppData[CheckB],  Il2cppData[Check2],  Il2cppData[Check3]);
                    if(ChongCrack[ChongHack11] != check12 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 6:
                    static uint64_t check13 = join_high_nibbles(5,  Il2cppData[Check5],  Il2cppData[CheckE],  Il2cppData[CheckB],  Il2cppData[Check2],  Il2cppData[Check4]);
                    if(ChongCrack[ChongHack1] != check13 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                case 7:
                    static uint64_t check14 = join_high_nibbles(5,  Il2cppData[Check3],  Il2cppData[Check7],  Il2cppData[CheckE],  Il2cppData[Check8],  Il2cppData[CheckC]);
                    if(ChongCrack[ChongHack14] != check14 )
                    {
                        void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                        *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    }
                    break;
                default:
                    void* LObjWrapper = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[1]);
                    *(bool*)((uintptr_t)LObjWrapper + LActorRootOffField[16]) = true;
                    break;
                }
            }
            void* LHeroWrapper = LActorRoot_LHeroWrapper(myLactorRoot);
            if(LHeroWrapper)
            {
                void* CommunicateAgent = *(void**)((uintptr_t)LHeroWrapper + LActorRootOffField[10]);
                if(CommunicateAgent)
                {
                    currentTimer = GetGameTime(CommunicateAgent);
                    if(currentTimer > 870) // 14p30
                    {
                        CeaserOnly = true;
                    }
                }
            }
            void* SkillControl = *(void**)((uintptr_t)myLactorRoot + LActorRootOffField[4]);
            void* myObjLinker = *(void**)((uintptr_t)myActorLinker + ActorLinkerOffField[3]);
            int myheroID = *(int*)((uintptr_t)myObjLinker + ActorLinkerOffField[11]);
            if(SkillControl != NULL && myheroID == Elsu)
            {
                int chargingTime = *(int*)((uintptr_t)SkillControl + EspField[25] + EspField[26] - 0x10);
                if(chargingTime > 2000)
                {
                    chargingTime = 2000;
                }
                ElsuRange = (9000 + chargingTime * 8) / 1000.0f;
            }
            void* EquipComponent = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[2]);
            void* EquipLinkerComp = *(void**)((uint64_t)myActorLinker + ActorLinkerOffField[4]);
            void* CBattleEquipSystem = *(void**)((uint64_t)CBattle_Instance + EspField[21]);
            if(EquipComponent != NULL && EquipLinkerComp != NULL && SkillControl != NULL && CBattleEquipSystem != NULL && (buyitem || chooseitem))
            {
                equipSkillMap.clear();
                equipSkillMap.reserve(15);
                equipSkillMap = {
                    {CauBangSuong, {CauBangSuong, 0, -1, 0}},
                    {ThuongKhungKiem, {ThuongKhungKiem, 0, -1, 0}},
                    {ThuanNhamThach, {ThuanNhamThach, 0, -1, 0}},
                    {CungTaMa, {CungTaMa, 0, -1, 0}},
                    {XaNhatCung, {XaNhatCung, 0, -1, 0}},
                    {DaiDiaThanKhien, {DaiDiaThanKhien, 0, -1, 0}},
                    {DaiDiaMaNhan, {DaiDiaMaNhan, 0, -1, 0}},
                    {DaiDiaThanToc, {DaiDiaThanToc, 0, -1, 0}},
                    {DaiDiaMoTroi, {DaiDiaMoTroi, 0, -1, 0}},
                    {DaiDiaHoiHuyet, {DaiDiaHoiHuyet, 0, -1, 0}},

                    {LietHoaThanKhien, {LietHoaThanKhien, 0, -1, 0}},
                    {LietHoaMaNhan, {LietHoaMaNhan, 0, -1, 0}},
                    {LietHoaThanToc, {LietHoaThanToc, 0, -1, 0}},
                    {LietHoaMoTroi, {LietHoaMoTroi, 0, -1, 0}},
                    {LietHoaHoiHuyet, {LietHoaHoiHuyet, 0, -1, 0}},  
                };
                void* TalentSystem = get_talentSystem(SkillControl);
                if(TalentSystem != NULL)
                {
                    int cdItems[COMBO_COUNT] = {0};
                    cdItems[1] = GetEquipActiveSkillCD(EquipLinkerComp,items[1].id);// get cooldown cầu băng sương
                    cdItems[3] = GetEquipActiveSkillCD(EquipLinkerComp,items[3].id); // get cooldown thương khung kiếm
                    cdItems[4] = GetEquipActiveSkillCD(EquipLinkerComp,items[4].id);//get cooldown thuẫn nham thạch
                    cdItems[6] = GetEquipActiveSkillCD(EquipLinkerComp,items[6].id); // get cooldown cung tà ma
                    cdItems[7] = GetEquipActiveSkillCD(EquipLinkerComp,items[7].id); // get cooldown xạ nhật cung 
                    equipSkillMap[CauBangSuong].cooldown = cdItems[1];
                    equipSkillMap[ThuongKhungKiem].cooldown = cdItems[3];
                    equipSkillMap[ThuanNhamThach].cooldown = cdItems[4];
                    equipSkillMap[CungTaMa].cooldown = cdItems[6];
                    equipSkillMap[XaNhatCung].cooldown = cdItems[7];

                    cdItems[0] = items[0].cdmax - GiapHoiSinhTime ;// get cooldown giáp hồi sinh
                    if(GiapHoiSinhTime == -1 || cdItems[0] < 0)
                    {
                        cdItems[0] = 0;  
                    }
                    cdItems[2] = items[2].cdmax - LiemDoatMenhTime;// get cooldown giáp liềm đoạt mệnh
                    if(LiemDoatMenhTime == -1 || cdItems[2] < 0)
                    {
                        cdItems[2] = 0;
                    }
                    cdItems[5] = items[5].cdmax - HerculesThinhNoTime;// get cooldown hercules thịnh nộ 
                    if(HerculesThinhNoTime == -1 || cdItems[5]  < 0)
                    {
                        cdItems[5]  = 0;
                    }
                    bool nanh = false;
                    bool haveitem[COMBO_COUNT] = {false};
                    vector<EquipID> inventory;
                    auto ID = LEquipComponent_GetEquips(EquipComponent);
                    if(ID != NULL)
                    {
                        for (int i = 0; i < 6; i++) {
                            memcpy(&ItemID[i], (void*)((uint64_t)ID + 0x20 + i * 0xC), sizeof(uint16_t));
                            int item = ItemID[i];
                            if (item == 0) continue;
                            inventory.push_back(static_cast<EquipID>(item));
                            if (item == Nanh) nanh = true;
                            bool find = false;
                            for (int j = 0; j < COMBO_COUNT; j++) {
                                if (item == items[j].id) {
                                    items[j].index = i;
                                    equipSkillMap[items[j].id].index = i;
                                    haveitem[j] = true;
                                    find = true;
                                    break;
                                }
                            }
                            if(!find)
                            {
                                switch (item)
                                {
                                    case DaiDiaThanKhien:
                                        equipSkillMap[DaiDiaThanKhien].index = i;
                                        equipSkillMap[DaiDiaThanKhien].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,DaiDiaThanKhien); // get cooldown đại địa thần khiên
                                        break;
                                    case DaiDiaMaNhan:
                                        equipSkillMap[DaiDiaMaNhan].index = i;
                                        equipSkillMap[DaiDiaMaNhan].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,DaiDiaMaNhan); // get cooldown đại địa ma nhãn
                                        break;
                                    case DaiDiaThanToc:
                                        equipSkillMap[DaiDiaThanToc].index = i;
                                        equipSkillMap[DaiDiaThanToc].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,DaiDiaThanToc); // get cooldown đại địa thần tốc
                                        break;
                                    case DaiDiaMoTroi:
                                        equipSkillMap[DaiDiaMoTroi].index = i;
                                        equipSkillMap[DaiDiaMoTroi].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,DaiDiaMoTroi); // get cooldown đại địa mở trói
                                        break;
                                    case DaiDiaHoiHuyet:
                                    {
                                        equipSkillMap[DaiDiaHoiHuyet].index = i;
                                        equipSkillMap[DaiDiaHoiHuyet].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,DaiDiaHoiHuyet); // get cooldown đại địa hồi huyết
                                        SkillInfo skillInfo9 = Skillcd(SkillControl, 9);
                                        int skillBeanAmountHoiHuyet = 0;
                                        switch (skillInfo9.skillID)
                                        {
                                            case 916216:
                                                skillBeanAmountHoiHuyet = skillInfo9.skillBeanAmount;
                                                break;
                                            case 916236:
                                                skillBeanAmountHoiHuyet = skillInfo9.skillBeanAmount;
                                                break;
                                            default:
                                                break;
                                        }
                                        equipSkillMap[DaiDiaHoiHuyet].skillBeanAmount = skillBeanAmountHoiHuyet;
                                        break;
                                    }
                                    case LietHoaThanKhien:
                                        equipSkillMap[LietHoaThanKhien].index = i;
                                        equipSkillMap[LietHoaThanKhien].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,LietHoaThanKhien); // get cooldown Liệt hỏa thần khiên
                                        break;
                                    case LietHoaMaNhan:
                                        equipSkillMap[LietHoaMaNhan].index = i;
                                        equipSkillMap[LietHoaMaNhan].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,LietHoaMaNhan); // get cooldown Liệt hỏa ma nhãn
                                        break;
                                    case LietHoaThanToc:
                                        equipSkillMap[LietHoaThanToc].index = i;
                                        equipSkillMap[LietHoaThanToc].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,LietHoaThanToc); // get cooldown Liệt hỏa thần tốc
                                        break;
                                    case LietHoaMoTroi:
                                        equipSkillMap[LietHoaMoTroi].index = i;
                                        equipSkillMap[LietHoaMoTroi].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,LietHoaMoTroi); // get cooldown Liệt hỏa mở trói
                                        break;
                                    case LietHoaHoiHuyet:
                                    {
                                        equipSkillMap[LietHoaHoiHuyet].index = i;
                                        equipSkillMap[LietHoaHoiHuyet].cooldown = GetEquipActiveSkillCD(EquipLinkerComp,LietHoaHoiHuyet); // get cooldown Liệt hỏa hồi huyết
                                        SkillInfo skillInfo9 = Skillcd(SkillControl, 9);
                                        int skillBeanAmountHoiHuyet = 0;
                                        switch (skillInfo9.skillID)
                                        {
                                            case 916216:
                                                skillBeanAmountHoiHuyet = skillInfo9.skillBeanAmount;
                                                break;
                                            case 916236:
                                                skillBeanAmountHoiHuyet = skillInfo9.skillBeanAmount;
                                                break;
                                            default:
                                                break;
                                        }
                                        equipSkillMap[LietHoaHoiHuyet].skillBeanAmount = skillBeanAmountHoiHuyet;
                                        break;
                                    }
                                    default:
                                        break;
                                }
                            }
                        }
                        haveNanh = nanh;
                        for (int i = 0; i < COMBO_COUNT; i++) {
                            if (!haveitem[i]) {
                                items[i].index = -1;
                            }
                            items[i].cost = calculateRemainingCost(items[i].id, inventory);
                            items[i].cdRemain = max(0, (int)ceil(cdItems[i] / 1000 - 1));
                        }
                        if(hetGiapHoiSinh)
                        {
                            items[0].cdRemain = 150;
                            cdItems[0] = 150000;
                        }
                        
                        void* ValuePropertyComponent = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[0]);
                        if(ValuePropertyComponent)
                        {
                            goldcoin = GetGoldCoinInBattle(ValuePropertyComponent);
                        }
                        bool check6 = false;
                        if(fullslot)
                        {
                            for(int i = 0; i < 6; i++)
                            {
                                if(ItemID[i] == 0)
                                {
                                    check6 = true;
                                    break;
                                }
                            }
                        }
                        if (buyitem && !check6)
                        {
                            auto selectedItems = BuildSelectedItemsVector(items, selectedIndices, isEnabled);
                            std::unordered_map<int, int> itemCooldownMap = {
                                {items[0].id, cdItems[0]},
                                {items[1].id, cdItems[1]},
                                {items[2].id, cdItems[2]},
                                {items[3].id, cdItems[3]},
                                {items[4].id, cdItems[4]},
                                {items[5].id, cdItems[5]},
                                {items[6].id, cdItems[6]},
                                {items[7].id, cdItems[7]},
                            };
                            for (auto& owned : selectedItems) {
                                for (auto& candidate : selectedItems) {
                                    if (owned.index == -1 || owned.cdRemain < 1) break;
                                    int a = TrySellAndBuy(owned, candidate, goldcoin, currentTimer, hetGiapHoiSinh, checktime,CBattleEquipSystem, items, itemCooldownMap, semua);
                                    NSLog(@"[buysellitem]a: %d", a);
                                    if ( a>6) {
                                        break;
                                    }
                                }
                                if (semua) break;
                            }
                        }
                        TryChooseBestEquipSkill(equipSkillMap, CBattleEquipSystem, lastId, chooseitem);
                    }
                }
            }
        }
        if(myActorLinker != NULL)
        {
            if(AimbotEnable && Aimhook)
            {
                if(!hookaim)
                {
                    hook_one_point(Esp[37],(void*)_GetUseSkillPosition);
                    hook_one_point(Esp[38],(void*)_GetUseSkillDirection);
                    hookaim = true;
                }
            } 
            else 
            {
                if(hookaim)
                {
                    unhook_one_point(Esp[37]);
                    unhook_one_point(Esp[38]);
                    hookaim = false;
                }
            }
            if(AimbotEnable && bugElsu)
            {
                if(EnemyTarget1.ConfigID == Elsu || EnemyTarget1.ConfigID == Enzo)
                {
                    hook_SkillElsu();
                }
            }
            else
            {
                unhook_SkillElsu();
            }
            if(HookRangeSkill)
            {
                if(!hookskill)
                {
                    hook_Skill();
                    hookskill = true;
                }
            }
            else
            {
                if(hookskill)
                {
                    unhook_Skill();
                    hookskill = false;
                }
            }
            if(SliderCamera)
            {
                
                if(mainCamera != NULL)
                {
                    if(CameraSystem_Instance == nullptr)
                    {
                        CameraSystem_Instance = GetInstance(oxorany("Project_d.dll"),oxorany(""),oxorany("CameraSystem"));
                    }
                    if(CameraSystem_Instance)
                    {
                        if(!Camstraight)
                        {
                            float zoomeage = *(float*)((uintptr_t)CameraSystem_Instance + EspField[22]);
                            static float giatricam = CameraHeight;
                            if((zoomeage <CameraHeight)|| (giatricam != CameraHeight))
                            {
                                *(float*)((uintptr_t)CameraSystem_Instance + EspField[22]) = CameraHeight;
                                giatricam = CameraHeight;
                            }
                            if(hookcamera)
                            {
                                unhook_one_point(offset[4]);
                                hookcamera = false;
                            }
                        }
                        else
                        {
                            if(!hookcamera)
                            {
                                *(float*)((uintptr_t)CameraSystem_Instance + EspField[22]) = 1.0f;
                                hook_one_point(offset[4],(void*)_GetZoomRate);
                                hookcamera = true;
                            }
                        }
                        if(resetcam)
                        {
                            CameraHeight = 1.0f;
                            isFirstrun = true;
                        }
                        float zoomeage = *(float*)((uintptr_t)CameraSystem_Instance + EspField[22]);
                        if(ImGuiWindow.show_window || isFirstrun || zoomeage == 1.0f || zoomeage == 1.2f || zoomeage == 1.5f)
                        {
                            OnCameraHeightChanged(CameraSystem_Instance);
                            isFirstrun = false;
                        }
                        resetcam = false;
                    }
                }
            }
            void* mySkillControl = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[4]);
            mySkillCooldown = SkillControlAll1(mySkillControl);
            myPos = ActorLinker_getPosition(myActorLinker);
            MyposScreen = GetPlayerPosition(myPos);
            //draw->AddText(MyposScreen,ImColor(Colorwhite) , string(to_string(myPos.X) + " " +to_string(myPos.Z)).c_str());
            void* skillcomponent = *(void**)((uint64_t)myActorLinker + ActorLinkerOffField[5]);
            if(skillcomponent != NULL) 
            {
                void* skillslotArray = *(void**)((uint64_t)skillcomponent + ActorLinkerOffField[6]);
                if(skillslotArray)
                {
                    int maxslot = *(int*)((uint64_t)skillslotArray + 0x18);// số lượng skillslot
                    if(maxslot > 9)
                    {
                        Req0 = *(void**)((uint64_t)skillslotArray + 0x20    );  // đánh thường
                        Req1 = *(void**)((uint64_t)skillslotArray + 0x20 + 8);  // skill 1
                        Req2 = *(void**)((uint64_t)skillslotArray + 0x20 + 16); // skill 2
                        Req3 = *(void**)((uint64_t)skillslotArray + 0x20 + 24); // ultimate
                        Req5 = *(void**)((uint64_t)skillslotArray + 0x20 + 40); // bổ trợ
                        Req9 = *(void**)((uint64_t)skillslotArray + 0x20 + 72); // đồ
                        void* skillControl1 = *(void**) ((uintptr_t)Req1 + ActorLinkerOffField[7]);
                        void* skillControl2 = *(void**) ((uintptr_t)Req2 + ActorLinkerOffField[7]);
                        void* skillControl3 = *(void**) ((uintptr_t)Req3 + ActorLinkerOffField[7]);
                        RangeSkill1auto = *(int*) ((uintptr_t)skillControl1 + ActorLinkerOffField[8]);
                        RangeSkill2auto = *(int*) ((uintptr_t)skillControl2 + ActorLinkerOffField[8]);
                        RangeSkill3auto = *(int*) ((uintptr_t)skillControl3 + ActorLinkerOffField[8]);
                        useSkillDirection1 = *(Vector3*) ((uintptr_t)skillControl1 + ActorLinkerOffField[9]);
                        useSkillDirection2 = *(Vector3*) ((uintptr_t)skillControl2 + ActorLinkerOffField[9]);
                        useSkillDirection3 = *(Vector3*) ((uintptr_t)skillControl3 + ActorLinkerOffField[9]);
                    }
                }
            }
        }
        int index = 0;
        int lowestHp1 = INT_MAX;
        int lowestHp12 = INT_MAX;
        float lowestHpPercent1 = FLT_MAX;
        float closestEnemyDistance1 = FLT_MAX;
        float closestEnemyDistanceView1 = FLT_MAX;
        int lowestHp2 = INT_MAX;
        int lowestHp22 = INT_MAX;
        float lowestHpPercent2 = FLT_MAX;
        float closestEnemyDistance2 = FLT_MAX;
        float closestEnemyDistanceView2 = FLT_MAX;
        int lowestHp3 = INT_MAX;
        int lowestHp32 = INT_MAX;
        float lowestHpPercent3 = FLT_MAX;
        float closestEnemyDistance3 = FLT_MAX;
        float closestEnemyDistanceView3 = FLT_MAX;
        void* Entity1 = NULL;
        void* Entity2 = NULL;
        void* Entity3 = NULL;
        EnemyTarget1.bullettime =0;
        EnemyTarget2.bullettime = 0;
        EnemyTarget3.bullettime =0;
        EnemyTarget1.ConfigID = 0;
        EnemyTarget2.ConfigID = 0;
        EnemyTarget3.ConfigID = 0;
        EnemyTarget1.myPos = myPos;
        EnemyTarget2.myPos = myPos;
        EnemyTarget3.myPos = myPos;
        if(myActorLinker != NULL && myLactorRoot != NULL)
        {
            isBuff1 = false;
            isBuff2 = false;
            bool skill1Stuart = false;
            bool hetGiap = false;
            bool lilianafox = false;
            ButterElandor =false;
            void* myObjLinker = *(void**)((uintptr_t)myActorLinker + ActorLinkerOffField[3]);
            int myheroID = *(int*)((uintptr_t)myObjLinker + ActorLinkerOffField[11]);
            void* BuffLinkerComponent = *(void**)((uintptr_t)myActorLinker + ActorLinkerOffField[17]);
            if (BuffLinkerComponent) {
                List<void**>* SpawnedBuffList = *(List<void**>**)((uintptr_t)BuffLinkerComponent + ActorLinkerOffField[18]);
                if(SpawnedBuffList != NULL)
                {
                    if(SpawnedBuffList->getSize() > 0)
                    {
                        const unordered_set<int> debuff1IDs = {7012920, 7012921};
                        const unordered_set<int> debuff2IDs = {7024910, 7024930, 7012930};
                        for (int i = 0; i < SpawnedBuffList->getSize(); i++)
                        {
                            void* BuffSkill = SpawnedBuffList->getItems()[i];
                            if (BuffSkill == nullptr) continue;
                            int skillID = get_SkillID(BuffSkill);
                            if ((skillID > 1000000 && skillID < 7000000) || skillID > 7100000) continue;
                            //draw->AddText(ImVec2(kWidth/2, 10*(i+1)), ImColor(255, 255, 255), to_string(skillID).c_str());
                            int Duration = GetDuration(BuffSkill);
                            if (debuff1IDs.count(skillID)) {
                                isBuff1 = true;
                            }
                            else if (debuff2IDs.count(skillID)) {
                                isBuff2 = true;
                            }
                            else {
                                switch (skillID)
                                {
                                    case 174905:    skill1Stuart = true; break;
                                    case 913374:    hetGiap = true; break;
                                    case 913371:    GiapHoiSinhTime = Duration; break;
                                    case 911272:    LiemDoatMenhTime = Duration; break;
                                    case 913282:    HerculesThinhNoTime = Duration; break;
                                    case 510903:    lilianafox = true; break;
                                    case 199050:    ButterElandor = true; break;
                                    default:        break;
                                }
                            }
                        }
                    }
                }
            }
            hetGiapHoiSinh = hetGiap;
            Buffskill1Stuart = skill1Stuart;
            LilianaFoxmode = lilianafox;
        }
        for(int i = 0; i< GetAllheros->getSize();i++)
        {
            void* actorLinker = actorLinkers[(i *2) + 1];
            void* LactorRoot = LactorRoots[(i *2) + 1];
            void* ValuePropertyComponent = *(void**)((uint64_t)LactorRoot + LActorRootOffField[0]);
            void* LObjWrapper = *(void**)((uint64_t)LactorRoot + LActorRootOffField[1]);
            void* ObjLinker = *(void**)((uintptr_t)actorLinker + ActorLinkerOffField[3]);
            int sheroID = *(int*)((uintptr_t)ObjLinker + ActorLinkerOffField[11]);
            SaveImage heroData = GetHeroImageF(sheroID);
            if(ActorLinker_IsHostPlayer(actorLinker))
            {
                myActorLinker = actorLinker;
                myLactorRoot = LactorRoot;
                //*(bool*)((uintptr_t)(LObjWrapper) + 0x3D8) = true;
            }
            if(myActorLinker != NULL)
            {
                void* HudControl = *(void**) ((uintptr_t)actorLinker + ActorLinkerOffField[1]);
                if(ChangeName) 
                {
                    if(NameMode == 0)// tên gốc
                    {
                        void* playerCenter = get_playerCenter();
                        if(playerCenter != nullptr)
                        {
                            List<void**> *GetAllPlayers = ListView((uintptr_t)playerCenter + EspField[0]);
                            if(GetAllPlayers != nullptr)
                            {
                                void* playerbase = GetAllPlayers->getItems()[i];
                                if(playerbase != nullptr)
                                {
                                    MonoString* orgName = *(MonoString**)((uint64_t)playerbase + EspField[12]);
                                    SetPlayerName(HudControl, orgName, (MonoString*)CreateMonoString(""), false,(MonoString*)CreateMonoString(""));
                                }
                            }       
                            
                        }
                    }

                    if(NameMode == 1) // tên cooldown
                    {
                        void* SkillControl = *(void**)((uint64_t)LactorRoot + LActorRootOffField[4]);
                        int* skillCooldowns = SkillControlAll1(SkillControl);
                        int cd1 = skillCooldowns[0];
                        int cd2 = skillCooldowns[1];
                        int cd3 = skillCooldowns[2];
                        int cd4 = skillCooldowns[3];
                        int skillLevel1 = skillCooldowns[5];
                        int skillLevel2 = skillCooldowns[6];
                        int skillLevel3 = skillCooldowns[7];

                        auto formatSkill = [](int cd, int lvl) -> std::string {
                            return (lvl == 0) ? "X" : std::to_string(cd);
                        };
                        std::string openSk = "[", closeSk = "]  ";
                        std::string ShowSkill =
                            openSk + formatSkill(cd1, skillLevel1) + closeSk +
                            openSk + formatSkill(cd2, skillLevel2) + closeSk +
                            openSk + formatSkill(cd3, skillLevel3) + closeSk;
                        std::string ShowSkill2 = openSk + std::to_string(cd4) + closeSk;

                        MonoString* playerName = (MonoString*)CreateMonoString(ShowSkill.c_str());
                        MonoString* prefixName = (MonoString*)CreateMonoString(ShowSkill2.c_str());
                        SetPlayerName(HudControl, playerName, prefixName,false, (MonoString*)CreateMonoString(""));
                    }
                    if(NameMode == 2) // all tên tùy chọn
                    {
                        MonoString *playerName = (MonoString*)CreateMonoString(customname.c_str());
                        MonoString *prefixName = (MonoString*)CreateMonoString("");
                        SetPlayerName(HudControl, playerName, prefixName, false,(MonoString*)CreateMonoString(""));
                    }
                    if(NameMode == 3) // all tên tướng
                    {
                        MonoString *playerName = (MonoString*)CreateMonoString(heroData.name);
                        MonoString *prefixName = (MonoString*)CreateMonoString("");
                        SetPlayerName(HudControl, playerName, prefixName, false,(MonoString*)CreateMonoString(""));
                    }
                    if(NameMode == 4 && ActorLinker_IsHostPlayer(actorLinker)) // chỉ mình
                    {
                        MonoString *playerName = (MonoString*)CreateMonoString(customname.c_str());
                        MonoString *prefixName = (MonoString*)CreateMonoString("");
                        SetPlayerName(HudControl, playerName, prefixName, false,(MonoString*)CreateMonoString(""));
                    }
                }
                myTeam = ActorLinker_COM_PLAYERCAMP(myActorLinker);
                if(AutoWin)
                {
                    int teamkill = myTeam == 1 ? 2 : 1;
                    ForceKillCrystal(teamkill);
                    AutoWin = false;
                }
                if (myTeam == ActorLinker_COM_PLAYERCAMP(actorLinker)) 
                {
                    continue;
                }
                index++;
                int EnemyHp = ValuePropertyComponent_get_actorHp(ValuePropertyComponent);
                int EnemyHpTotal = ValuePropertyComponent_get_actorHpTotal(ValuePropertyComponent);
                if(AutoBS)// auto băng sương
                {
                    void* myValuePropertyComponent = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[0]);
                    int myHp = ValuePropertyComponent_get_actorHp(myValuePropertyComponent);
                    int myHpTotal = ValuePropertyComponent_get_actorHpTotal(myValuePropertyComponent);
                    float myEpPercent = (float)myHp/myHpTotal;
                    void* FightForm = get_FightForm(CBattle_Instance);
                    void* CSkillButtonManager = nullptr;
                    if(FightForm)
                    {
                        CSkillButtonManager = *(void**)((uint64_t)FightForm + EspField[11]);
                    }
                    if(CSkillButtonManager)
                    {
                        if(myEpPercent <= AutoBSHp/100.0f && CanRequestSkill(CSkillButtonManager,9))
                        {
                            RequestUseSkillSlot(CSkillButtonManager,9,0,0,0);
                        }
                        
                    }
                }
                void* SkillControl = *(void**)((uint64_t)LactorRoot + LActorRootOffField[4]);
                bool dead =  LObjWrapper_get_IsDeadState(LObjWrapper);
                if(SkillControl != NULL && PlayerTalent && ESPEnable)
                {
                    int* cooldowns = SkillControlAll1(SkillControl);
                    DrawIconBT(draw, heroData, cooldowns, index, EnemyHp, EnemyHpTotal,dead);
                    free(cooldowns);
                }
                if (dead) continue;
                Vector3 HeroPos = Vector3::Zero();
                VInt3 NowLocation = LActorRoot_get_location(LactorRoot);
                VInt3 forwardEnemy = LActorRoot_get_forward(LactorRoot);
                bool isVisible = ActorLinker_get_bVisible(actorLinker);
                
                if(isVisible){
                    HeroPos = ActorLinker_getPosition(actorLinker);
                    previousEnemyPositions[(uintptr_t)LactorRoot] = HeroPos;
                }
                else
                {
                    HeroPos = VInt2Vector(NowLocation, forwardEnemy);
                    
                    if (previousEnemyPositions.find((uintptr_t)LactorRoot) == previousEnemyPositions.end()) {
                        previousEnemyPositions[(uintptr_t)LactorRoot] = HeroPos;
                    }
                    HeroPos = Lerp(previousEnemyPositions[(uintptr_t)LactorRoot], HeroPos, 0.2f);
                    previousEnemyPositions[(uintptr_t)LactorRoot] = HeroPos;
                    if(showMinimap && ESPEnable)
                    {
                        ImVec2 PlayerMinimapPos = world_to_minimapAOV({MinimapX,MinimapY},scaleMinimap,HeroPos,myTeam);
                        DrawIconMap(draw, PlayerMinimapPos, heroData, EnemyHp, EnemyHpTotal);
                    }
                }
                
                float Distance = Vector2::Distance({myPos.X, myPos.Z}, {HeroPos.X, HeroPos.Z});
                void *PlayerMovement = LActorRoot_get_PlayerMovement(LactorRoot);
                int speed = get_speed(PlayerMovement);
                float EpPercent = (float)EnemyHp/EnemyHpTotal;
                if(AutoBP) // bộc phá
                {
                    void* mySkillControl = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[4]);
                    int* cooldowns = mySkillCooldown;
                    if(EpPercent <= AutoBPHp/100.0f && Distance < 5.3f && EnemyHp > 0 && cooldowns[4] == Bocpha)
                    {
                        Reqskill2(Req5,false);
                        Reqskill(Req5);
                    }
                }
                float distancess1 = ClosestDistanceEnemy(myPos, HeroPos, useSkillDirection1);
                float distancess2 = ClosestDistanceEnemy(myPos, HeroPos, useSkillDirection2);
                float distancess3 = ClosestDistanceEnemy(myPos, HeroPos, useSkillDirection3);
                float angle1 = 0.0f;
                float angle2 = 0.0f;
                float angle3 = 0.0f;
                if(AimAngle)
                {
                    angle1 = AngleBetweenVectors(myPos, HeroPos, useSkillDirection1);
                    angle2 = AngleBetweenVectors(myPos, HeroPos, useSkillDirection2);
                    angle3 = AngleBetweenVectors(myPos, HeroPos, useSkillDirection3);
                }
                void* myObjLinker = *(void**)((uintptr_t)myActorLinker + ActorLinkerOffField[3]);
                int myheroID = *(int*)((uintptr_t)myObjLinker + ActorLinkerOffField[11]);
                if(AimbotEnable)
                {
                    AimBotFunction(myheroID,ElsuRange);
                
                    float deltaTimeThisFrame = ImGui::GetIO().DeltaTime;
                    Vector3 enemyPos = VIntVector(NowLocation);
                    /* enemyTrackerManager.updateEnemy((uintptr_t)LactorRoot,enemyPos, deltaTimeThisFrame);
                    //UpdateEnemyPosition((uintptr_t)LactorRoot,enemyPos);
                    EnemyTracker* tracker = enemyTrackerManager.getTracker((uintptr_t)LactorRoot); */
                    Vector3 V3forwardEnemy = VIntVector(forwardEnemy);//tracker->getSmoothedDirection();
                    float currentSpeed = (float)speed/1000.0f  ;//tracker->getSmoothedSpeed();
                    Vector3 Checkpos1 = Vector3::Zero();
                    Vector3 Checkpos2 = Vector3::Zero();
                    Vector3 Checkpos3 = Vector3::Zero();
                    float Distance1 = 999.0f;
                    float Distance2 = 999.0f;
                    float Distance3 = 999.0f;
                    if (AimbotNew) {
                        Distancepos(Distance1, Distance2, Distance3, currentSpeed, myPos, enemyPos, V3forwardEnemy);
                    } else {
                        Distance1 = Distance2 = Distance3 = Distance;
                    }
                    evaluateTarget(angle1, Distance1, EnemyTarget1, lowestHp1, lowestHpPercent1, lowestHp12, closestEnemyDistance1, closestEnemyDistanceView1, Entity1, distancess1, distancess1, enableSkill1, EnemyHp, EpPercent, enemyPos, V3forwardEnemy, currentSpeed, LactorRoot);
                    evaluateTarget(angle2, Distance2, EnemyTarget2, lowestHp2, lowestHpPercent2, lowestHp22, closestEnemyDistance2, closestEnemyDistanceView2, Entity2, distancess2, distancess2, enableSkill2, EnemyHp, EpPercent, enemyPos, V3forwardEnemy, currentSpeed, LactorRoot);
                    evaluateTarget(angle3, Distance3, EnemyTarget3, lowestHp3, lowestHpPercent3, lowestHp32, closestEnemyDistance3, closestEnemyDistanceView3, Entity3, distancess3, distancess3, enableSkill3, EnemyHp, EpPercent, enemyPos, V3forwardEnemy, currentSpeed, LactorRoot);
                }
                ImVec2 HeroScreenPos = GetPlayerPosition(HeroPos);
                bool outscreen = isOutsideScreen(ImVec2(HeroScreenPos.x, HeroScreenPos.y), ImVec2(kWidth, kHeight));
                if(IgnoreInvisible && isVisible)
                {
                    continue;
                }
                
                int EnemyEp = ValuePropertyComponent_get_actorEp(ValuePropertyComponent);
                int EnemyEpTotal = ValuePropertyComponent_get_actorEpTotal(ValuePropertyComponent);
                int GetLever = ValuePropertyComponent_get_actorSoulLevel(ValuePropertyComponent);
                string heroname;
                heroname = string(heroData.name);
                float boxHeight = kHeight / 8;
                float boxWidth1 = boxHeight * 0.55f;
                if(CustomBox)
                {
                    boxHeight = boxHeight *CustomBoxHeight;
                    boxWidth1 = boxWidth1*CustomBoxWidth;
                }
                ImVec2 vStart = {HeroScreenPos.x - (boxWidth1 / 2), HeroScreenPos.y};
                ImVec2 vEnd = {vStart.x + boxWidth1, vStart.y - boxHeight};
                if(PlayerLine && ESPEnable && !PlayerBox)
                    draw->AddLine(ImVec2(kWidth / 2, 45), ImVec2(HeroScreenPos.x, HeroScreenPos.y),ImColor(Colorwhite) , 0.5f);
                if (PlayerLine && ESPEnable && PlayerBox)
                {
                    ImVec2 topLeft = {HeroScreenPos.x - (boxWidth1 / 2), HeroScreenPos.y - boxHeight};
                    if (PlayerName)
                        draw->AddLine(ImVec2(kWidth / 2, 45), topLeft, ImColor(Colorwhite), 0.5f);
                    else
                    {
                        ImVec2 topCenter = {HeroScreenPos.x, HeroScreenPos.y - boxHeight};
                        draw->AddLine(ImVec2(kWidth / 2, 45), topCenter, ImColor(Colorwhite), 0.5f);
                    }
                }
                if(Circle3D && !outscreen && ESPEnable)
                {
                    Draw3DCircle(draw,HeroPos,HeroScreenPos, 0.8f, 32, 0.2f);
                }
                if(PlayerBox && !outscreen && ESPEnable)
                {
                    ImVec2 vStart = {HeroScreenPos.x - (boxWidth1 / 2), HeroScreenPos.y};
                    ImVec2 vEnd = {vStart.x + boxWidth1, vStart.y - boxHeight};
                    draw->AddRect(vStart, vEnd, ImColor(Colorwhite), 0, 240, 0.5f);
                }
                ostringstream oss;
                oss << fixed << setprecision(1) << Distance << "m";
                string strDistance = oss.str();
                
                ImVec2 textSize1 = ImGui::CalcTextSize(strDistance.c_str());
                if(PlayerDistance && !outscreen && ESPEnable)
                {
                    draw->AddText({HeroScreenPos.x - (float)(textSize1.x/2), HeroScreenPos.y + static_cast<float>(10)}, IM_COL32(0, 180, 255, 255), strDistance.c_str());
                }
                if(PlayerName && !outscreen && ESPEnable)
                {
                    string strHp = to_string(EnemyHp);
                    ImFont* fontToUse = Ipadsize ? _espFontBigiPad : _espFontBig;
                    ImGui::PushFont(fontToUse);
                    ImVec2 textSize = ImGui::CalcTextSize(strHp.c_str());
                    ImVec2 hpPos;
                    float fontSize = ImGui::GetFontSize();
                    if (Circle3D && !PlayerBox)
                    {
                        float offset = fontSize * 1.9f;
                        if(customIcon)
                        {
                            offset = offset + customIconPOS;
                        }
                        hpPos = {HeroScreenPos.x, HeroScreenPos.y - offset};
                        
                    }
                    else
                    {
                        float yOffset = fontSize * 0.25f;
                        if(customIcon)
                        {
                            yOffset = yOffset + customIconPOS;
                        }
                        hpPos = {vStart.x + (boxWidth1 / 2), vEnd.y - yOffset};
                    }
                    ImVec2 centerPos = {hpPos.x - (textSize.x / 2), hpPos.y - textSize.y};
                    if(!Ipadsize)
                    {
                        centerPos = {hpPos.x - (textSize.x *0.75f), hpPos.y - textSize.y};
                    }
                    draw->AddText(nullptr, ImGui::GetFontSize() * (Ipadsize ? 1.0f : 1.5f),centerPos, ImColor(255,0,0), strHp.c_str());
                    //draw->AddText(centerPos, ImColor(255,0,0), strHp.c_str());
                    ImGui::PopFont();

                }
                if(Drawicon && !outscreen && ESPEnable && heroData.index != -1)
                {
                    if(Circle3D && !PlayerBox)
                    {
                        DrawIconHero(draw,HeroScreenPos,heroData.texture,boxWidth1);
                    }
                    else
                    {
                        ImVec2 boxCenter = {
                            HeroScreenPos.x,
                            HeroScreenPos.y - boxHeight * 0.5f
                        };
                        DrawIconHero(draw,boxCenter,heroData.texture,boxWidth1);
                    }
                }
                if(PlayerAlert && outscreen && ESPEnable)
                    DrawPlayerAlert(draw,HeroScreenPos, heroData, EnemyHp, EnemyHpTotal, strDistance);
            }
        }
        int SkillSlotType = 0;
        void* FightForm = get_FightForm(CBattle_Instance);
        void* CSkillButtonManager = nullptr;
        if(FightForm)
        {
            CSkillButtonManager = *(void**)((uintptr_t)FightForm + EspField[11]);
        }
        if(CSkillButtonManager)
        {
            SkillSlotType = *(int*)((uintptr_t)CSkillButtonManager + EspField[16]);

        }
       /*  if(EnemyTarget1.ConfigID == Elsu && SkillSlotType == 2 && false)
        {
            Draw3DCircle(draw,myPos,MyposScreen, ElsuRange, 64, 0.2f, ImColor(128, 128, 128));
        } */
        if( AimbotEnable && myActorLinker && Req2 && Req1 && Req3 && !Aimhook  && !HookRangeSkill)
        {
            BugSkillNoHook(draw,myPos,MyposScreen,SkillSlotType);
        }
        if(AimAngle)
        {
            if(EnemyTarget1.bullettime > 0.0f && ((SkillSlotType == 1 && drawType ==2) || drawType ==1))
            {
                DrawAngleX(draw,myPos,MyposScreen,useSkillDirection1,aimAngle);
            }
            if(EnemyTarget2.bullettime > 0.0f && ((SkillSlotType == 2 && drawType ==2) || drawType ==1))
            {
                DrawAngleX(draw,myPos,MyposScreen,useSkillDirection2,aimAngle);
            }
            if(EnemyTarget3.bullettime > 0.0f &&((SkillSlotType == 3 && drawType ==2) || drawType ==1))
            {
                DrawAngleX(draw,myPos,MyposScreen,useSkillDirection3,aimAngle);
            }
        }
        HandleSkillPrediction(draw,myPos, MyposScreen, drawType, SkillSlotType, Aimhook, Entity1, Entity2, Entity3);
        if((EspMonster || AutoTT ) && Req5) // AutoTT is not used in this function, but kept for compatibility
        { 
            if(!myActorLinker) return;
            if( haveNanh && TTScreenPos.x ==0 && TTScreenPos.y == 0)
            {
                auto objects = Object::FindObjectsOfType<CComponent>("SkillButtonView");
                if (objects) {
                    for (int i = 0; i < objects->m_uMaxLength; i++) {
                        if (auto component = objects->operator[](i)) {
                            if (auto gameObject = component->GetGameObject()) {
                                MonoString *name = (MonoString *)gameObject->GetName();
                                if(name->toString() == "SkillBtn5")
                                {
                                    Vector3 ObjectPos = Vector3::Zero();
                                    Vector3 position = IL2CPP::Helper::GetGameObjectPosition(gameObject);
                                    CCamera* Current = Camera::GetCurrent();
                                    if(!Current) continue;
                                    Current->WorldToViewport(position, ObjectPos);
                                    ImVec2 Pos_Vec2 = ImVec2((kWidth - ObjectPos.X * kWidth), ObjectPos.Y * kHeight);
                                    if (ObjectPos.Z > 0)
                                    {
                                        Pos_Vec2 = ImVec2(ObjectPos.X * kWidth, (kHeight - ObjectPos.Y * kHeight));
                                    }
                                    TTScreenPos = Pos_Vec2;
                                    break;
                                }
                            }
                        }
                    }
                }
            }
            List<void**> *GetAllMonster = *(List<void**>**)((uintptr_t)actorManager + EspField[6]);
            List<void**> *GetAllmonster_Root = *(List<void**>**)((uintptr_t)LGameActorMgr_Instance + EspField[19]);
            if (GetAllmonster_Root == nullptr) return;
            if (GetAllMonster == nullptr) return;
            void* **LactorrootMonstersm = (void* **) GetAllmonster_Root->getItems();
            void* **actorLinkersm = (void* **) GetAllMonster->getItems();
            void* mySkillControl = *(void**)((uint64_t)myLactorRoot + LActorRootOffField[4]);
            if(mySkillControl == nullptr) return;
            int* skillCooldowns = mySkillCooldown;
            bool ve = false;
            for(int i = 0; i< GetAllmonster_Root->getSize();i++)
            {
                void* LactorrootMonster = LactorrootMonstersm[(i *2) + 1];
                void* actorLinkerMonster = actorLinkersm[(i *2) + 1];
                
                int damage = GetCurrentSkillDamageValue(Req5,actorLinkersm[i]);
                if(Req5 && (skillCooldowns[4] == Trungtri1 || skillCooldowns[4] == Trungtri) && skillCooldowns[3] == 0)
                {
                    if(haveNanh)
                    {
                        damage = round(damage * 1.3f);
                        if(!ve)
                        {
                            ve = true;
                            string checkdamageStr = to_string(damage);
                            ImVec2 textSize = ImGui::CalcTextSize(checkdamageStr.c_str());
                            float baseScale = kScale == 2 && kHeight < 500 ? 14.52f :50.82f/kScale;
                            if(CustomeTT)
                            {
                                baseScale *= CustomeTTSize;
                            }
                            draw->AddCircleFilled(TTScreenPos, baseScale*1.2f, IM_COL32(0, 0, 0, 150), 100);
                            draw->AddText(nullptr, ImGui::GetFontSize() * 1.3f,{TTScreenPos.x - (textSize.x *0.65f),TTScreenPos.y -(textSize.y *0.65f)}, ImColor(255, 255, 255), checkdamageStr.c_str());
                        }
                    }
                }
                
                if (LactorrootMonster == nullptr) continue;
                if (actorLinkerMonster == nullptr) continue;
                int team = ActorLinker_COM_PLAYERCAMP(actorLinkerMonster);
                if(team == myTeam) continue;
                void* ValuePropertyComponent = *(void**)((uintptr_t)LactorrootMonster + LActorRootOffField[0]);
                void* LObjWrapper = *(void**)((uintptr_t)LactorrootMonster + LActorRootOffField[1]);
                void* ObjLinker = *(void**)((uintptr_t)actorLinkerMonster + ActorLinkerOffField[3]);
                void* LVActorLinker = *(void**)((uintptr_t)LactorrootMonster + LActorRootOffField[5]);
                int ConfigID = *(int*)((uintptr_t)ObjLinker + ActorLinkerOffField[11]);
                if(ConfigID >= 7300 && ConfigID <= 70000) continue;
                if(ConfigID == 21) continue;
                const  unordered_set<int> BlueRedMonster = {7010, 7011, 49};
                const  unordered_set<int> RongCaesar = {7012, 70093, 123, 124};
                const  unordered_set<int> BaoChua = {70092, 7024,7009};
                if(VipMon && !(BlueRedMonster.count(ConfigID) || RongCaesar.count(ConfigID) || BaoChua.count(ConfigID)))
                    continue;     
                int MonsterHp = ValuePropertyComponent_get_actorHp(ValuePropertyComponent);
                if(MonsterHp < 1) continue;
                Vector3 MonPos = Vector3::Zero();
                VInt3 NowLocation = LActorRoot_get_location(LactorrootMonster);
                VInt3 forwardEnemy = LActorRoot_get_forward(LactorrootMonster);
                bool isVisible = ActorLinker_get_bVisible(actorLinkerMonster);
                if(isVisible){
                    MonPos = ActorLinker_getPosition(actorLinkerMonster);
                    previousEnemyPositions[(uintptr_t)LactorrootMonster] = MonPos;
                }
                else
                {
                    MonPos = VInt2Vector(NowLocation, forwardEnemy);
                    
                    if (previousEnemyPositions.find((uintptr_t)LactorrootMonster) == previousEnemyPositions.end()) {
                        previousEnemyPositions[(uintptr_t)LactorrootMonster] = MonPos;
                    }
                    MonPos = Lerp(previousEnemyPositions[(uintptr_t)LactorrootMonster], MonPos, 0.2f);
                    previousEnemyPositions[(uintptr_t)LactorrootMonster] = MonPos;
                    
                }
                if(showMinimapMon)
                {
                    ImVec2 PlayerMinimapPos = world_to_minimapAOV({MinimapX,MinimapY},scaleMinimap,MonPos,myTeam);
                    DrawIconMapMonster(draw, PlayerMinimapPos, MonsterHp,ConfigID);
                }
                float distance = Vector2::Distance({myPos.X, myPos.Z}, {MonPos.X, MonPos.Z});
                if(AutoTT &&  (skillCooldowns[4] == Trungtri1 || skillCooldowns[4] == Trungtri) && skillCooldowns[3] == 0)// auto Trừng Trị
                {
                    if(BlueRedMonster.count(ConfigID)) // xanh đỏ
                    {
                        if(distance <= 6.4f)
                        {
                            if(MonsterHp<= damage && CSkillButtonManager && !CeaserOnly && !rongta)
                            {
                                int objID = ActorLinker_get_ObjID(actorLinkerMonster);
                                RequestUseSkillSlot(CSkillButtonManager,5,1,objID,0);
                            }
                        }
                        
                    }
                    else if(RongCaesar.count(ConfigID))
                    {
                        if(distance <= 6.4f)
                        {
                            if(((MonsterHp<= damage && !isBuff1) || (2*MonsterHp <= damage && isBuff1) && CSkillButtonManager))
                            {
                                int objID = ActorLinker_get_ObjID(actorLinkerMonster);
                                RequestUseSkillSlot(CSkillButtonManager,5,1,objID,0);
                            }
                        }
                    }
                    else if(BaoChua.count(ConfigID))
                    {
                        if(distance <= 6.4f)
                        {
                            if(((MonsterHp<= damage && !isBuff2) || (2*MonsterHp <= damage && isBuff2) && CSkillButtonManager))
                            {
                                int objID = ActorLinker_get_ObjID(actorLinkerMonster);
                                RequestUseSkillSlot(CSkillButtonManager,5,1,objID,0);
                            }
                        }
                    }
                }
                if(IgnoreInvisibleMon && isVisible) continue;
                ImVec2 MonScreenPos;
                ImVec2 MonScreenPos1;
                if(BlueRedMonster.count(ConfigID) || RongCaesar.count(ConfigID) || BaoChua.count(ConfigID))
                {
                    MonScreenPos1 = GetPlayerPosition(Vector3(MonPos.X, MonPos.Y+2.0f, MonPos.Z));
                    MonScreenPos = GetPlayerPosition(Vector3(MonPos.X, MonPos.Y+1.0f, MonPos.Z)); 
                }
                else
                    MonScreenPos = GetPlayerPosition(Vector3(MonPos.X, MonPos.Y, MonPos.Z)); 
                    
                bool outscreen = isOutsideScreen(MonScreenPos, ImVec2(kWidth, kHeight));
                if(EspMonster)
                {
                    if(RongCaesar.count(ConfigID) || BaoChua.count(ConfigID))
                        draw->AddCircleFilled(MonScreenPos, (float)kHeight/100, ImColor(255, 0, 0));
                    else if(BlueRedMonster.count(ConfigID))
                        draw->AddCircleFilled(MonScreenPos, (float)kHeight/150, ImColor(255, 0, 0));
                    else
                        draw->AddCircleFilled(MonScreenPos, (float)kHeight/200, ImColor(255, 0, 0));
                }
                if(showMonsterHp && EspMonster && !outscreen)
                {
                    ImVec2 MonScreenPos2 = MonScreenPos;
                    if(BlueRedMonster.count(ConfigID) || RongCaesar.count(ConfigID) || BaoChua.count(ConfigID))
                    MonScreenPos2 = MonScreenPos1;
                    float boxHeight = 30;
                    float boxWidth1 = boxHeight * 0.55f;
                    ImVec2 vStart = {MonScreenPos2.x - (boxWidth1 / 2), MonScreenPos2.y};
                    ImVec2 vEnd = {vStart.x + boxWidth1, vStart.y - boxHeight};
                    string strHp = to_string(MonsterHp);
                    ImVec2 textSize2 = ImGui::CalcTextSize(strHp.c_str());
                    ImVec2 topCenter = { vStart.x + (boxWidth1 / 2), vEnd.y };
                    ImU32 colorEspMonster = ImColor(Colorwhite);
                    if(RongCaesar.count(ConfigID))
                        draw->AddText(nullptr, ImGui::GetFontSize() * 2.6f,{topCenter.x - (float)(textSize2.x)*1.3f, topCenter.y - 10.0f}, colorEspMonster, strHp.c_str()); 
                    else if(BaoChua.count(ConfigID))
                        draw->AddText(nullptr, ImGui::GetFontSize() * 2.2f,{topCenter.x - (float)(textSize2.x*1.3f), topCenter.y - 10.0f}, colorEspMonster, strHp.c_str());
                    else if(BlueRedMonster.count(ConfigID))
                        draw->AddText(nullptr, ImGui::GetFontSize() * 1.5f,{topCenter.x - (float)(textSize2.x*0.75f), topCenter.y + 15.0f}, colorEspMonster, strHp.c_str());
                    else 
                        draw->AddText({topCenter.x - (float)(textSize2.x/2), topCenter.y + 15.0f}, colorEspMonster, strHp.c_str());
                }
                if(showMonsterdistance && EspMonster && !outscreen)
                {
                    ostringstream oss;
                    oss << fixed << setprecision(1) << distance << "m";
                    string strDistance = oss.str();
                    ImVec2 textSize3 = ImGui::CalcTextSize(strDistance.c_str());
                    ImVec2 textPos = {MonScreenPos.x - (textSize3.x / 2), MonScreenPos.y + 10.0f};
                    draw->AddText(textPos, ImColor(Colorwhite), strDistance.c_str());
                }
            }
        }
        if(myActorLinker != NULL && myLactorRoot != NULL && DrawElandorS2)
        {
            void* myObjLinker = *(void**)((uintptr_t)myActorLinker + ActorLinkerOffField[3]);
            int myheroID = *(int*)((uintptr_t)myObjLinker + ActorLinkerOffField[11]);
            /* float angleRad = alpha * (IM_PI / 180.0f);
            float newX = myPos.X - cos(angleRad) * 7.0f;
            float newY = myPos.Z + sin(angleRad) * 7.0f;
            ImVec2 VtScreenPos = GetPlayerPosition(Vector3(newX, 0.2,newY));
            draw->AddLine(MyposScreen,VtScreenPos,ImColor(255,255,255),1.0f); */
            //if(myheroID == Elandorr && !ButterElandor)
            if(myheroID == Elandorr)
            {
                int vitriElandor = getIndex(myPos.X);
                DirectionInfo dir;
                if(myTeam == 1)
                    dir = GetDirectionInfoFromIndex(vitriElandor);
                else
                    dir = GetDirectionInfoFromIndex2(vitriElandor);
                float newX = 0;
                float newY = 0;
                newX = myPos.X + dir.dx * dir.R;
                newY = myPos.Z + dir.dy * dir.R;
                ImVec2 VtScreenPos = GetPlayerPosition(Vector3(newX, 0.2,newY));
                if(DrawVongElandorS2)
                    Draw3DCircle(draw,myPos,MyposScreen, 7.0f, 64, 0.1f,ImColor(200,200,200,150));
                static int nhapnhay = 0;
                static float size = Ipadsize ? 10.0f : 5.0f;
                if(nhapnhay/30 ==0)
                    draw->AddCircleFilled(VtScreenPos, size, ImColor(Colorwhite));
                else 
                    draw->AddCircleFilled(VtScreenPos, size, ImColor(255,0,0));
                nhapnhay++;
                if(nhapnhay >= 60)
                    nhapnhay = 0;
            }
        }
    }
}