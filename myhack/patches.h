#include "Include.h"
bool EnableSkin = false;
int CspHeroID = 0;
int CspSkinID = 0;
int skinidao = 0;
bool dungao = false;
void* (*get_FightForm)(void* instance);
void (*RefreshHeroPanel)(void *instance,bool v1,bool v2,bool v3);
bool (*IsSkinAvailable)(int configID);
bool _IsSkinAvailable(int configID)
{
    return true;
}
bool (*CanUseSkin)(void *instance,int heroID,int skinID);
bool _CanUseSkin(void *instance,int heroID,int skinID)
{
	if(instance != NULL && unlockskin)
	{
        if(skilltranao(heroID,skinID))
        {
            skinidao = skinID;
            dungao = true;
            EnableSkin = true;
            CspHeroID = heroID;
            if(skinID==1) CspSkinID = 2;
            else CspSkinID = 1;
            if(heroID == Hayate) CspSkinID = 12;
            else if(heroID == Violet && skinID >= 19 ) CspSkinID = 16;
            else if(heroID == Capheny) CspSkinID = 11;
            else if(heroID == Nakroth) CspSkinID = 12;
        }
        else
        {
            EnableSkin = true;
            CspHeroID = heroID;
            CspSkinID = skinID;
            dungao = false;
        } 
		return true;
    }
    return true;  
}
int (*GetHeroWearSkinId)(void *instance,int heroID);
int _GetHeroWearSkinId(void *instance,int heroID)
{
	if(instance != NULL &&  unlockskin)
	{
        if(EnableSkin && CspHeroID == heroID)
        {
            if(dungao)
            {
                return skinidao;
            }
            return CspSkinID;
        }
	}
    return 0;
}
void* (*unpack)(void *instance,void* srcBuf,long cutVer);
void* _unpack(void *instance,void* srcBuf,long cutVer)
{
    __asm__ volatile (
        "stp x24, x23, [sp, #-0x40]!\n\t"
        :
        :
        : "memory"
    );
    void * call = unpack(instance,srcBuf,cutVer);
    uint32_t heroID = *(uint32_t *)((uint64_t)instance + ModSkinOffField[0]);
    if(EnableSkin)
    {
        if(heroID == CspHeroID && CspSkinID > 0)
        {
            *(int *)((uint64_t)instance + ModSkinOffField[1]) = CspSkinID;
        }
    }
    return call;
}
void* (*unpackAwake)(void *instance,void* srcBuf,long cutVer);
void* _unpackAwake(void *instance,void* srcBuf,long cutVer)
{
    __asm__ volatile (
        "stp x24, x23, [sp, #-0x40]!\n\t"
        :
        :
        : "memory"
    );
    void * call = unpackAwake(instance,srcBuf,cutVer);
    void* COMDT_HEROINFO = *(void**)((uint64_t)instance + ModSkinOffField[7]);
    if(COMDT_HEROINFO)
    {
        void* COMDT_HERO_COMMON_INFO = *(void* *)((uint64_t)COMDT_HEROINFO + ModSkinOffField[6]);
        if(COMDT_HERO_COMMON_INFO)
        {
            uint32_t heroID = *(uint32_t *)((uint64_t)COMDT_HERO_COMMON_INFO +  ModSkinOffField[0]);
            if(heroID == CspHeroID)
            {
                *(uint8_t *)((uint64_t)instance + ModSkinOffField[8]) = 5;
                *(uint8_t *)((uint64_t)instance + ModSkinOffField[9]) = 2147483647;
            }
        }
    }
    return call;
}
bool (*IsCanUseLimitFreeSkin)(void* instance,int heroID,int skinID);
bool (*IsLimitFreeSkin)(void* instance,int heroID,int skinID);
bool _IsCanUseLimitFreeSkin(void* instance,int heroID,int skinID)
{
    if(instance != NULL && unlockskin)
    {
        EnableSkin = true;
        CspHeroID = heroID;
        CspSkinID = skinID;
    }
    return IsLimitFreeSkin(instance,heroID,skinID);
}
void* (*GetHeroSkin)(int heroID,int skinID);
void* (*GetSkin)(void* instance,int skinID);
void* _GetSkin(void* instance,int skinID)
{
    MonoString* lobbycamera = *(MonoString**)((uintptr_t)instance + 0x48);
    NSString* str = [NSString stringWithUTF8String:lobbycamera->toString().c_str()];
    NSError *error = nil;
    // Tạo regex để tìm Prefab_Characters/Prefab_Hero/(number)_
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"Prefab_Characters/Prefab_Hero/(\\d+)_"
                                                                            options:0
                                                                                error:&error];
    // Tìm số hero ID trong chuỗi
    NSTextCheckingResult *match = [regex firstMatchInString:str options:0 range:NSMakeRange(0, str.length)];
    if (match && match.numberOfRanges > 1) {
        NSRange range = [match rangeAtIndex:1]; // Lấy giá trị số
        NSString *skinIDStr = [str substringWithRange:range];
        int heroID = skinIDStr.intValue;
        if(heroID == CspHeroID)
        {
            int id= CspSkinID;
            int checkhero = CspSkinID;
            if(dungao)
            {   
                if((heroID == Hayate) || (heroID == Violet && skinidao >= 19 ) || (heroID == Capheny)) checkhero = skinidao;
                skinID = skinidao;
                id = skinidao;
            }
            void* forskin = GetHeroSkin(heroID,checkhero);
            if(forskin)
            {
                *(int*)((uintptr_t)forskin + ModSkinOffField[10]) = heroID*100 + id;
            }
        }
    }
    asm volatile (
            "STP X20, X19, [SP,#-0x20]!\n\t"
            :
            :
            : "memory"
        );
    void* result = GetSkin(instance,skinID);
    return result;
}
void (*LoadSoundConfig)(void *sounds,void *databin,int actorType,int configId,int skinId,bool awakenSoundLevel);
void _LoadSoundConfig(void *sounds,void *databin,int actorType,int configId,int skinId,bool awakenSoundLevel)
{
    if(configId == CspHeroID)
    {
        skinId = 15;
    } 
    if(LoadSoundConfig)
    {
        __asm__ volatile (
            "SUB SP, SP, #0x130\n\t"
            :
            :
            : "memory"
        );
        LoadSoundConfig(sounds,databin,actorType,configId,skinId,awakenSoundLevel);
    }
    NSLog(@"LoadSoundConfig %d %d %d %d %d",actorType,configId,skinId,awakenSoundLevel);
}
MonoString* (*get_ResPath)(void* instance);
MonoString* _get_ResPath(void* instance)
{
    if(get_ResPath)
    {
        __asm__ volatile (
            "STP X22, X21, [SP,#-0x30]!\n\t"
            :
            :
            : "memory"
        );
        MonoString* result = get_ResPath(instance);
        NSLog(@"get_ResPath %s",result->toString().c_str());
        return result;
    }
    NSLog(@"get_ResPath1");
    return nullptr;
}
void hook_no_org()
{
    hook_reset(
    (void *[]) {
        (void *)((uintptr_t)ModSkin[1]),
        (void *)((uintptr_t)ModSkin[2]),
        (void *)((uintptr_t)ModSkin[6]),
        (void *)((uintptr_t)ModSkin[14]),
        (void *)((uintptr_t)ModSkin[15]),
    },
    (void *[]) {
        (void *)_CanUseSkin,
        (void *)_GetHeroWearSkinId,
        (void *)_unpack,
        (void *)_unpackAwake,  
        (void *)_GetSkin
        },
    5);
    isHookedSkin = true;
    isHookedSkin2 = true;
}
void un_hook_no_org()
{
    unhook(
    (void *[]) {
        (void *)((uintptr_t)ModSkin[1]),
        (void *)((uintptr_t)ModSkin[2]),
        (void *)((uintptr_t)ModSkin[6]),
        (void *)((uintptr_t)ModSkin[14]),
        (void *)((uintptr_t)ModSkin[15])
    },
    5);
    isHookedSkin = false;
}
void un_hook_no_org2()
{
    unhook(
    (void *[]) {
        (void *)((uintptr_t)ModSkin[15]),
    },
    1);
    isHookedSkin2 = false;
}
int (*get_PersonalBtnId)(); 
int _get_PersonalBtnId() { 
    int heroId = (heroid2 == 0) ? CspHeroID : heroid2; 
    int skinId = (skinid2 == 0) ? (dungao ? skinidao : CspSkinID) : skinid2; 
    if (unlocknut) {
        int rdwbutton2 = heroId * 100 + skinId;
        return rdwbutton2; 
    } 
    return 0; 
}
void (*OnCameraHeightChanged)(void *instance);
float(*GetCameraHeightRateValue)(void* instance,int type);
float _GetCameraHeightRateValue(void* instance,int type)
{
    NSLog(@"GetCameraHeightRateValue");
    return CameraHeight;
}
float(*GetZoomRate)(void* instance);
float(*GetZoomRate1)(void* instance);
float _GetZoomRate(void* instance)
{ 
	if(instance != NULL)
	{	
        float StartZoom = *(float*)((uintptr_t)instance + EspField[22]);
        return StartZoom + CameraHeight;
	}
    return 1.0f;
}
void (*FPSDrop)(void* instance,float dropval,float curFPS);
void _FPSDrop(void* instance,float dropval,float curFPS)
{
    if(instance)
    {
        __asm__ volatile (
            "SUB SP, SP, #0x80\n\t"
            :
            :
            : "memory"
        );
        return FPSDrop(instance,0.0f,curFPS);
    }
    return;
}
Vector3 (*GetUseSkillDirection)(void* instance,bool isUseSkill);
Vector3 _GetUseSkillDirection(void* instance,bool isUseSkill)
{
    if(instance != NULL && AimbotEnable)
    {
        void* SkillSlot = *(void**)((uintptr_t)instance + EspField[17]);
        if(SkillSlot != NULL)
        {
            int SkillSlotType = *(int*)((uintptr_t)SkillSlot + EspField[18]);
            if(SkillSlotType == 1)
            {
                if (EnemyTarget1.bullettime > 0.0f && EnemyTarget1.myPos != Vector3::Zero() && EnemyTarget1.enemyPos != Vector3::Zero() && (!MANUALAIM || (MANUALAIM && enableSkill1))) {
                    return calculateSkillDirection(EnemyTarget1.myPos,EnemyTarget1.enemyPos,EnemyTarget1.moveForward,EnemyTarget1.currentSpeed,EnemyTarget1.bullettime,EnemyTarget1.Ranger,EnemyTarget1.chargetime);
                }
            }
            else if(SkillSlotType == 2)
            {
                if (EnemyTarget2.bullettime > 0.0f && EnemyTarget2.myPos != Vector3::Zero() && EnemyTarget2.enemyPos != Vector3::Zero() && (!MANUALAIM || (MANUALAIM && enableSkill2))) {
                    return  calculateSkillDirection(EnemyTarget2.myPos,EnemyTarget2.enemyPos,EnemyTarget2.moveForward,EnemyTarget2.currentSpeed,EnemyTarget2.bullettime,EnemyTarget2.Ranger,EnemyTarget2.chargetime);
                }
            }
            else if(SkillSlotType == 3)
            {
                if (EnemyTarget3.bullettime > 0.0f && EnemyTarget3.myPos != Vector3::Zero() && EnemyTarget3.enemyPos != Vector3::Zero() && (!MANUALAIM || (MANUALAIM && enableSkill3))) {
                    return calculateSkillDirection(EnemyTarget3.myPos,EnemyTarget3.enemyPos,EnemyTarget3.moveForward,EnemyTarget3.currentSpeed,EnemyTarget3.bullettime,EnemyTarget3.Ranger,EnemyTarget3.chargetime);
                }
            }
        }
    }
    return *(Vector3*) ((uintptr_t)instance + ActorLinkerOffField[9]);
}
Vector3 (*GetUseSkillPosition)(void* instance,bool isUseSkill);
Vector3 _GetUseSkillPosition(void* instance,bool isUseSkill)
{
    if(instance != NULL && AimbotEnable)
    {
        void* SkillSlot = *(void**)((uintptr_t)instance + EspField[17]);
        if(SkillSlot != NULL)
        {
             int usingslot = 0;
            int SkillSlotType = *(int*)((uintptr_t)SkillSlot + EspField[18]);
            if(!HookRangeSkill)
            {
                BugSkillInfo enemyInfo = GetEnemySkillRangeByID(EnemyTarget1.ConfigID);
                if(enemyInfo.skillID > 0)
                {
                    usingslot = enemyInfo.skillID;
                    if(enemyInfo.skillID == 6 && EnemyTarget1.ConfigID == DArcy)
                    {
                        if(SkillSlotType == 2)
                        {
                            enemyInfo.rangeOrigin = RangeSkill2auto -0.1f;
                            enemyInfo.rangeFuture = 10.9f;
                            usingslot = 2;
                        }
                        else if(SkillSlotType == 3)
                        {
                            enemyInfo.rangeOrigin = RangeSkill3auto -0.1f;
                            enemyInfo.rangeFuture = 8.7f;
                            usingslot = 3;
                        }
                    }
                    else if(enemyInfo.skillID == 7)
                    {
                        if(SkillSlotType == 1)
                        {
                            usingslot = 1;
                        }
                        else if(SkillSlotType == 2)
                        {
                            usingslot = 2;
                        }
                        else if(SkillSlotType == 3)
                        {
                            usingslot = 3;
                        }
                    }
                    else if(enemyInfo.skillID == 4)
                    {
                        if(SkillSlotType == 1)
                        {
                            usingslot = 1;
                        }
                        else if(SkillSlotType == 2)
                        {
                            usingslot = 2;
                        }
                    }
                    if(usingslot == SkillSlotType)
                    {
                        /* void* FightForm = get_FightForm(CBattle_Instance);
                        void* CSkillButtonManager = nullptr;
                        if(FightForm)
                        {
                            CSkillButtonManager = *(void**)((uintptr_t)FightForm + EspField[11]);
                        } */
                        if(true)
                        {
                            Vector3 useOffsetPosition = *(Vector3*)((uintptr_t)instance + ActorLinkerOffField[30]);
                            float Distance = Vector2::Distance({0, 0}, {useOffsetPosition.X, useOffsetPosition.Z});
                            Vector3 newOffset = useOffsetPosition;
                            if(Distance >= enemyInfo.rangeOrigin)
                            {
                                useOffsetPosition.Normalize();
                                newOffset = useOffsetPosition * enemyInfo.rangeFuture;
                            }
                            *(Vector3*)((uintptr_t)instance + ActorLinkerOffField[30]) =  newOffset;
                            Vector3 skillpos = EnemyTarget1.myPos + newOffset;
                            *(Vector3*)((uintptr_t)instance + ActorLinkerOffField[10]) =  skillpos;
                            /* Vector2 m_currentSkillCursorPosition = *(Vector2*)((uintptr_t)CSkillButtonManager + 0x8C);
                            Vector2 newOffset = m_currentSkillCursorPosition * enemyInfo.rangeFuture;
                            Vector3 Vec3NewOffset = {newOffset.X, 0, newOffset.Y};
                            if(myTeam == 2)
                            {
                                Vec3NewOffset = {-newOffset.X, 0, -newOffset.Y};
                            }
                            *(Vector3*)((uintptr_t)instance + ActorLinkerOffField[30]) =  Vec3NewOffset;
                            Vector3 SkillPos = EnemyTarget1.myPos + Vec3NewOffset;
                            *(Vector3*)((uintptr_t)instance + ActorLinkerOffField[10]) =  SkillPos; */
                        }
                    }
                    
                }
            }
            if(SkillSlotType == 1)
            {
                if (EnemyTarget1.bullettime > 0.0f && EnemyTarget1.myPos != Vector3::Zero() && EnemyTarget1.enemyPos != Vector3::Zero() && (!MANUALAIM || (MANUALAIM && enableSkill1))) {
                    return calculateSkillPosition(EnemyTarget1.myPos,EnemyTarget1.enemyPos,EnemyTarget1.moveForward,EnemyTarget1.currentSpeed,EnemyTarget1.bullettime,EnemyTarget1.Ranger,EnemyTarget1.chargetime);
                }
            }
            else if(SkillSlotType == 2)
            {
                if (EnemyTarget2.bullettime > 0.0f && EnemyTarget2.myPos != Vector3::Zero() && EnemyTarget2.enemyPos != Vector3::Zero() && (!MANUALAIM || (MANUALAIM && enableSkill2))) {
                    return calculateSkillPosition(EnemyTarget2.myPos,EnemyTarget2.enemyPos,EnemyTarget2.moveForward,EnemyTarget2.currentSpeed,EnemyTarget2.bullettime,EnemyTarget2.Ranger,EnemyTarget2.chargetime);
                }
            }
            else if(SkillSlotType == 3)
            {
                if (EnemyTarget3.bullettime > 0.0f && EnemyTarget3.myPos != Vector3::Zero() && EnemyTarget3.enemyPos != Vector3::Zero() && (!MANUALAIM || (MANUALAIM && enableSkill3))) {
                    return calculateSkillPosition(EnemyTarget3.myPos,EnemyTarget3.enemyPos,EnemyTarget3.moveForward,EnemyTarget3.currentSpeed,EnemyTarget3.bullettime,EnemyTarget3.Ranger,EnemyTarget3.chargetime);
                }
            }
        }
    }
    return *(Vector3*) ((uintptr_t)instance + ActorLinkerOffField[10]);
}
bool (*get_IsHostProfile)(void* instance);
bool _get_IsHostProfile(void* instance)
{
    if(instance != NULL && showhistoryenable)
    {
        *(bool*)((uintptr_t)instance + ActorLinkerOffField[31]) = false;
        return true;
    }
    return true;
}
void (*OneGameEnd)(void* instance,bool isFightOver,void* a1,void* a3,void* a4,void* a5,void* a6);
void _OneGameEnd(void* instance,bool isFightOver,void* a1,void* a3,void* a4,void* a5,void* a6)
{
    if(instance != NULL)
    {
        exit(0);
    }
    unhook_one_point(offset[16]);
    OneGameEnd(instance,isFightOver,a1,a3,a4,a5,a6);
    hook_one_point(offset[16],(void*)_OneGameEnd);
}
void (*LateUpdate)(void* instance,int ndelta);
void _LateUpdate(void* instance,int ndelta)
{
    __asm__ volatile (
            "STP D11, D10, [SP,#-0x50]!\n\t"
            :
            :
            : "memory"
        );
    LateUpdate(instance,ndelta);
    if( AimbotEnable && myActorLinker)
    {
        void* SkillSlot = *(void**)((uintptr_t)instance + EspField[17]);
        if(SkillSlot != NULL)
        {
            int usingslot = 0;
            int SkillSlotType = *(int*)((uintptr_t)SkillSlot + EspField[18]);
            BugSkillInfo enemyInfo = GetEnemySkillRangeByID(EnemyTarget1.ConfigID);
            if(enemyInfo.skillID > 0)
            {
                usingslot = enemyInfo.skillID;
                if(enemyInfo.skillID == 6 && EnemyTarget1.ConfigID == DArcy)
                {
                    if(SkillSlotType == 2)
                    {
                        enemyInfo.rangeOrigin = 8.9f;
                        enemyInfo.rangeFuture = 10.9f;
                        usingslot = 2;
                    }
                    else if(SkillSlotType == 3)
                    {
                        enemyInfo.rangeOrigin = 7.9f;
                        enemyInfo.rangeFuture = 8.7f;
                        usingslot = 3;
                    }
                }
                else if(enemyInfo.skillID == 7)
                {
                    if(SkillSlotType == 1)
                    {
                        usingslot = 1;
                    }
                    else if(SkillSlotType == 2)
                    {
                        usingslot = 2;
                    }
                    else if(SkillSlotType == 3)
                    {
                        usingslot = 3;
                    }
                }
                else if(enemyInfo.skillID == 4)
                {
                    if(SkillSlotType == 1)
                    {
                        usingslot = 1;
                    }
                    else if(SkillSlotType == 2)
                    {
                        usingslot = 2;
                    }
                }
                if(usingslot == SkillSlotType)
                {
                    Vector3 useOffsetPosition = *(Vector3*)((uintptr_t)instance + ActorLinkerOffField[30]);
                    float Distance = Vector2::Distance({0, 0}, {useOffsetPosition.X, useOffsetPosition.Z});
                    Vector3 newOffset = useOffsetPosition;
                    if(Distance >= enemyInfo.rangeOrigin)
                    {
                        useOffsetPosition.Normalize();
                        newOffset = useOffsetPosition * enemyInfo.rangeFuture;
                    }
                    *(Vector3*)((uintptr_t)instance + ActorLinkerOffField[30]) =  newOffset;
                    Vector3 skillpos = EnemyTarget1.myPos + newOffset;
                    *(Vector3*)((uintptr_t)instance + ActorLinkerOffField[10]) =  skillpos;
                }
                
            }
        }
    }
    
}

void hook_Exit()
{
    if(!hookexit)
    {
        hook_one_point(offset[16],(void*)_OneGameEnd);
        hookexit = true;
    }
}
void unhook_Exit()
{
    if(hookexit)
    {
        unhook_one_point(offset[16]);
        hookexit = false;
    }
}
void hook_Skill()
{
    hook(
    (void *[]) {
        (void *)((uintptr_t)Esp[51]),
    },
    (void *[]) {
        (void *)_LateUpdate,
        },
    1);
    hookskill = true;
}
void unhook_Skill()
{
    unhook(
    (void *[]) {
        (void *)((uintptr_t)Esp[51]),
    },
    1);
    hookskill = false;
}
void hook_no_orgbutton()
{
    hook(
    (void *[]) {
        //(void *)((uintptr_t)ModSkin[8]),
        (void *)((uintptr_t)ModSkin[9])
    },
    (void *[]) {
        //(void *)_IsOpenButton,
        (void *)_get_PersonalBtnId
        },
    1);
    isHookedButton = true;
}
void un_hook_no_orgbutton()
{
    unhook(
    (void *[]) {
        //(void *)((uintptr_t)ModSkin[8]),
        (void *)((uintptr_t)ModSkin[9])
    },
    1);
    isHookedButton = false;
}
int (*GetTalentCDTime)(void* instance, int _talentID);
int (*get_SkinCfgId)(void* instance);

void* ret1(void* instance)
{
    return NULL;
}
void SetResolution(int width,int height,void* fullScreenMode,void* refreshRate)
{
    return;
}
void SetResolution_Injected(int width,int height,void* fullScreenMode,void* refreshRate)
{
    return;
}
void(*set_targetFrameRate)(int value);
void _set_targetFrameRate(int value)
{
    __asm__ volatile (
        "STP X20, X19, [SP,#-0x20]!\n\t"
        :
        :
        : "memory"
    );
    set_targetFrameRate(frametarget);
}
void hook_FPS()
{
    if(!hookfps)
    {
        hook_one_point(Antiban[2],(void*)_set_targetFrameRate);
        hookfps = true;
    }
}
void unhook_FPS()
{
    if(hookfps)
    {
        unhook_one_point(Antiban[2]);
        hookfps = false;
    }
}
int HostPlayerId = 0;

void (*RegisterHostPlayer)(void *instance, int playerId);
void _RegisterHostPlayer(void *instance, int playerId) {
    if (instance != nullptr) {
        //NSLogC(@"RegisterHostPlayer called, playerId : %d\n", playerId);
        HostPlayerId = playerId;
        return;
    }
    __asm__ volatile (
        "SUB SP, SP, #0x40\n\t"
        :
        :
        : "memory"
    );
    return RegisterHostPlayer(instance, playerId);
}

void* (*CreateReportData)(void *instance, int playerId, unsigned long playerUid, bool bGMWin, bool bWin, bool isMultiGame);
void* _CreateReportData(void *instance, int playerId, unsigned long playerUid, bool bGMWin, bool bWin, bool isMultiGame) {
    if (instance != nullptr && playerId == HostPlayerId) {
       // NSLogC(@"CreateReportData called, playerId %u, playerUid %lu, bGmWin %d, bWin %d, isMultiGame %d\n", playerId, playerUid, bGMWin, bWin, isMultiGame);
        return NULL;
    }
    __asm__ volatile (
        "SUB SP, SP, #0x70\n\t"
        :
        :
        : "memory"
    );
    return CreateReportData(instance, playerId, playerUid, bGMWin, bWin, isMultiGame);
}

void (*ReportResult)(void *instance);
void _ReportResult(void *instance) {
    if (instance != nullptr) {
        //NSLogC(@"ReportResult called\n");
        return;
    }
    __asm__ volatile (
        "SUB SP, SP, #0x50\n\t"
        :
        :
        : "memory"
    );
    return ReportResult(instance);
}
void hook_Anogs()
{
    hook(
    (void *[]) {
        (void *)((uintptr_t)Antiban[6]),
        (void *)((uintptr_t)Antiban[5]),
        (void *)((uintptr_t)Antiban[4]),
    },
    (void *[]) {
        (void *)_RegisterHostPlayer,
        (void *)_CreateReportData,
        (void *)_ReportResult,
        },
    3);
    checkhook = true;

}
void Unhook_Anogs()
{
    unhook(
    (void *[]) {
        (void *)((uintptr_t)Antiban[6]),
        (void *)((uintptr_t)Antiban[5]),
        (void *)((uintptr_t)Antiban[4]),
    },
    3);
    checkhook = false;

}
void (*CancleChargeSkill)(void* instance, int skillSlot);
void (*SkillButtonDown)(void* instance, void* formScript, int skillSlot, Vector2 downScreenPosition);
void (*DragSkillButton)(void* instance, void* formScript, int skillSlot, Vector2 dragScreenPosition);

void _SkillButtonDown(void* instance, void* formScript, int skillSlot, Vector2 downScreenPosition) {
    if(SkillButtonDown)
    {
        __asm__ volatile (
            "SUB SP, SP, #0x80\n\t"
            :
            :
            : "memory"
        );
        SkillButtonDown(instance, formScript, skillSlot, downScreenPosition);
    }
    if ((skillSlot == 2 && EnemyTarget1.ConfigID == Elsu) || (skillSlot == 2 && EnemyTarget1.ConfigID == Enzo)) {
        Vector2 secondPosition = downScreenPosition;
        secondPosition.X += 5.0f;
        if(SkillButtonDown)
        {
            __asm__ volatile (
                "SUB SP, SP, #0x80\n\t"
                :
                :
                : "memory"
            );
            SkillButtonDown(instance, formScript, skillSlot, secondPosition);
        }
        Vector2 outOfRangePosition = downScreenPosition;
        outOfRangePosition.X += 100.0f;
        outOfRangePosition.Y += 100.0f;
        if(DragSkillButton)
        {
            DragSkillButton(instance, formScript, skillSlot, outOfRangePosition);
        }
/*         if(EnemyTarget1.ConfigID == Elsu && movedbug)
        {
            if(CancleChargeSkill)
            {
                CancleChargeSkill(instance, skillSlot);
            }
        } */
    }
}
void hook_SkillElsu()
{
    if(!hookskillelsu)
    {
        hook(
        (void *[]) {
            (void *)((uintptr_t)Esp[54]),
        },
        (void *[]) {
            (void *)_SkillButtonDown,
            },
        1);
        hookskillelsu = true;
    }
}
void unhook_SkillElsu()
{
    if(hookskillelsu)
    {
        unhook(
        (void *[]) {
            (void *)((uintptr_t)Esp[54]),
        },
        1);
        hookskillelsu = false;
    }
}