#ifndef DSLQ_IMGUI_BRIDGE_H
#define DSLQ_IMGUI_BRIDGE_H

#include <stdbool.h>
#include <stdint.h>

// Mirrors DSLQProjectedHero / DSLQProjectedMonster from DSBridge.mm.
typedef struct {
    float u;
    float v;
    uint32_t configId;
    uint32_t playerId;
    uint64_t actor;
    int32_t hp;
    bool hpSampleValid;
    int32_t ultimateCooldown;
    int32_t talentCooldown;
    bool ultimateCooldownValid;
    bool talentCooldownValid;
    bool minimapValid;
    float minimapCenterXPx;
    float minimapCenterYPx;
    float minimapWidthPx;
    float minimapHeightPx;
    float minimapScreenWidthPx;
    float minimapScreenHeightPx;
    float minimapFormCameraViewport[4];
    float minimapAnchorXPx;
    float minimapAnchorYPx;
    int32_t minimapStorePosMode;
    float minimapX;
    float minimapY;
    int32_t minimapRoomType;
    bool visible;
} DSLQImGuiHero;

typedef struct {
    float u;
    float v;
    uint32_t configId;
    uint64_t actor;
    int32_t hp;
    bool hpSampleValid;
    bool minimapValid;
    float minimapCenterXPx;
    float minimapCenterYPx;
    float minimapWidthPx;
    float minimapHeightPx;
    float minimapScreenWidthPx;
    float minimapScreenHeightPx;
    float minimapFormCameraViewport[4];
    float minimapAnchorXPx;
    float minimapAnchorYPx;
    int32_t minimapStorePosMode;
    float minimapX;
    float minimapY;
    int32_t minimapRoomType;
    bool visible;
} DSLQImGuiMonster;

enum {
    DSLQ_TOGGLE_SHOW_ENEMIES = 0,
    DSLQ_TOGGLE_CAM_ZOOM = 1,
    DSLQ_TOGGLE_AUTO_SMITE = 2,
    DSLQ_TOGGLE_AUTO_SMITE_OBJECTIVES = 3,
};

#ifdef __cplusplus
extern "C" {
#endif

bool DSLQImGuiGetToggle(int which);
void DSLQImGuiSetToggle(int which, bool value);
float DSLQImGuiGetZoom(void);
void DSLQImGuiSetZoom(bool enabled, float value);
void DSLQImGuiGetMinimapOffset(float *x, float *y);
void DSLQImGuiSetMinimapOffset(float x, float y);
void DSLQImGuiReset(void);
int DSLQImGuiCopyHeroes(DSLQImGuiHero *out, int max);
int DSLQImGuiCopyMonsters(DSLQImGuiMonster *out, int max);

#ifdef __cplusplus
}
#endif

#endif
