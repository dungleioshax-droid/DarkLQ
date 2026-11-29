//
//  HUDMainApplicationDelegate.mm
//  DarkLQ ImGui HUD
//

#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <Metal/Metal.h>
#import <MetalKit/MetalKit.h>

#import "HUDMainApplicationDelegate.h"
#import "HUDMainWindow.h"
#import "SBSAccessibilityWindowHostingController.h"
#import "UIWindow+Private.h"

#import "../imgui/imgui.h"
#import "../imgui/imgui_impl_metal.h"
#import "../darksword/DSLQImGuiBridge.h"

#pragma mark - Touch-capable MTK view

@interface DSLQMTKView : MTKView
@property(nonatomic, copy) void (^dsTouchHandler)(CGPoint point, UITouchPhase phase);
@end

@implementation DSLQMTKView
- (void)dsForwardTouch:(UITouch *)touch {
    if (self.dsTouchHandler && touch) {
        self.dsTouchHandler([touch locationInView:self], touch.phase);
    }
}
- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self dsForwardTouch:[touches anyObject]];
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self dsForwardTouch:[touches anyObject]];
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self dsForwardTouch:[touches anyObject]];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self dsForwardTouch:[touches anyObject]];
}
@end

#pragma mark - ImGui frame hook (implemented with the LQ reader later)

extern "C" void DSLQ_DrawImGuiFrame(void) {
    ImGuiIO &io = ImGui::GetIO();

#pragma mark - ESP on the background draw list

    if (DSLQImGuiGetToggle(DSLQ_TOGGLE_SHOW_ENEMIES)) {
        ImDrawList *draw = ImGui::GetBackgroundDrawList();
        DSLQImGuiHero heroes[5] = {};
        int heroCount = DSLQImGuiCopyHeroes(heroes, 5);
        for (int i = 0; i < heroCount; i++) {
            const DSLQImGuiHero &hero = heroes[i];
            if (!hero.visible || hero.u < 0.0f || hero.u > 1.0f ||
                hero.v < 0.0f || hero.v > 1.0f) continue;
            ImVec2 center(hero.u * io.DisplaySize.x, hero.v * io.DisplaySize.y);
            ImColor color = hero.hpSampleValid && hero.hp < 1500
                ? ImColor(255, 90, 90, 240) : ImColor(38, 188, 156, 240);
            draw->AddCircle(center, 12.0f, color, 20, 2.0f);
            draw->AddCircleFilled(center, 3.0f, color, 12);
            if (hero.hpSampleValid) {
                char hp[24] = {};
                snprintf(hp, sizeof(hp), "%d", hero.hp);
                draw->AddText(ImVec2(center.x + 14.0f, center.y - 8.0f),
                              color, hp);
            }
        }

        DSLQImGuiMonster monsters[64] = {};
        int monsterCount = DSLQImGuiCopyMonsters(monsters, 64);
        for (int i = 0; i < monsterCount; i++) {
            const DSLQImGuiMonster &monster = monsters[i];
            if (!monster.visible || monster.u < 0.0f || monster.u > 1.0f ||
                monster.v < 0.0f || monster.v > 1.0f) continue;
            ImVec2 center(monster.u * io.DisplaySize.x,
                          monster.v * io.DisplaySize.y);
            ImGui::GetBackgroundDrawList()->AddCircle(
                center, 5.0f, ImColor(255, 170, 60, 220), 12, 1.5f);
        }
    }

#pragma mark - Floating menu

    ImGui::SetNextWindowPos(ImVec2(16.0f, 16.0f), ImGuiCond_Once);
    ImGui::SetNextWindowSize(ImVec2(300.0f, 0.0f), ImGuiCond_Once);
    ImGui::Begin("LQ Tools", nullptr,
                 ImGuiWindowFlags_AlwaysAutoResize | ImGuiWindowFlags_NoCollapse);

    if (ImGui::CollapsingHeader("Hiển thị", ImGuiTreeNodeFlags_DefaultOpen)) {
        bool show = DSLQImGuiGetToggle(DSLQ_TOGGLE_SHOW_ENEMIES);
        if (ImGui::Checkbox("Hiện Địch", &show))
            DSLQImGuiSetToggle(DSLQ_TOGGLE_SHOW_ENEMIES, show);
        bool zoomOn = DSLQImGuiGetToggle(DSLQ_TOGGLE_CAM_ZOOM);
        if (ImGui::Checkbox("Cam Xa", &zoomOn))
            DSLQImGuiSetToggle(DSLQ_TOGGLE_CAM_ZOOM, zoomOn);
    }

    if (ImGui::CollapsingHeader("Tự động", ImGuiTreeNodeFlags_DefaultOpen)) {
        bool smite = DSLQImGuiGetToggle(DSLQ_TOGGLE_AUTO_SMITE);
        if (ImGui::Checkbox("Auto TT", &smite))
            DSLQImGuiSetToggle(DSLQ_TOGGLE_AUTO_SMITE, smite);
        bool objectives = DSLQImGuiGetToggle(DSLQ_TOGGLE_AUTO_SMITE_OBJECTIVES);
        if (ImGui::Checkbox("Chỉ Rồng/Tà", &objectives))
            DSLQImGuiSetToggle(DSLQ_TOGGLE_AUTO_SMITE_OBJECTIVES, objectives);
    }

    if (ImGui::CollapsingHeader("Camera & Map", ImGuiTreeNodeFlags_DefaultOpen)) {
        float zoom = DSLQImGuiGetZoom();
        if (ImGui::SliderFloat("Zoom", &zoom, 1.0f, 10.0f, "%.2f"))
            DSLQImGuiSetZoom(true, zoom);

        float mx = 0.0f, my = 0.0f;
        DSLQImGuiGetMinimapOffset(&mx, &my);
        if (ImGui::SliderFloat("Map X", &mx, -200.0f, 200.0f, "%.0f") ||
            ImGui::SliderFloat("Map Y", &my, -200.0f, 200.0f, "%.0f"))
            DSLQImGuiSetMinimapOffset(mx, my);
    }

    if (ImGui::Button("Reset", ImVec2(-1.0f, 0.0f))) DSLQImGuiReset();
    ImGui::End();
}

#pragma mark - HUD ImGui view controller

@interface HUDImGuiViewController : UIViewController <MTKViewDelegate>
@end

@implementation HUDImGuiViewController {
    DSLQMTKView *_mtkView;
    id<MTLDevice> _device;
    id<MTLCommandQueue> _commandQueue;
    BOOL _imguiInited;
    CGPoint _lastTouchPoint;
    BOOL _touchDown;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;
    self.view.userInteractionEnabled = YES;

    _device = MTLCreateSystemDefaultDevice();
    _commandQueue = [_device newCommandQueue];

    _mtkView = [[DSLQMTKView alloc] initWithFrame:self.view.bounds device:_device];
    _mtkView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _mtkView.delegate = self;
    _mtkView.paused = NO;
    _mtkView.enableSetNeedsDisplay = NO;
    _mtkView.framebufferOnly = NO;
    _mtkView.opaque = NO;
    _mtkView.userInteractionEnabled = YES;
    _mtkView.clearColor = MTLClearColorMake(0.0, 0.0, 0.0, 0.0);
    _mtkView.backgroundColor = UIColor.clearColor;
    _mtkView.colorPixelFormat = MTLPixelFormatBGRA8Unorm;
    _mtkView.sampleCount = 1;
    _mtkView.preferredFramesPerSecond = 120;
    __weak typeof(self) weakSelf = self;
    _mtkView.dsTouchHandler = ^(CGPoint point, UITouchPhase phase) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) return;
        self->_lastTouchPoint = point;
        self->_touchDown = (phase == UITouchPhaseBegan || phase == UITouchPhaseMoved ||
                            phase == UITouchPhaseStationary);
    };
    [self.view addSubview:_mtkView];
    [self setupImGuiIfNeeded];
}

- (void)dealloc {
    if (_imguiInited) {
        ImGui_ImplMetal_Shutdown();
        ImGui::DestroyContext();
        _imguiInited = NO;
    }
}

- (void)setupImGuiIfNeeded {
    if (_imguiInited) return;
    IMGUI_CHECKVERSION();
    ImGui::CreateContext();
    ImGuiIO &io = ImGui::GetIO();
    io.IniFilename = NULL;
    io.LogFilename = NULL;
    io.BackendFlags |= ImGuiBackendFlags_RendererHasVtxOffset;
    ImFontConfig config;
    config.OversampleH = 2;
    config.OversampleV = 2;
    config.PixelSnapH = false;
    NSString *fontPath = @"/System/Library/Fonts/CoreAddition/ArialBold.ttf";
    io.Fonts->AddFontFromFileTTF(fontPath.UTF8String, 22.0f, &config,
                                 io.Fonts->GetGlyphRangesVietnamese());
    ImGui::StyleColorsDark();
    ImGui_ImplMetal_Init(_device);
    _imguiInited = YES;
}

- (void)drawInMTKView:(MTKView *)view {
    [self setupImGuiIfNeeded];
    id<CAMetalDrawable> drawable = view.currentDrawable;
    MTLRenderPassDescriptor *rpd = view.currentRenderPassDescriptor;
    if (!drawable || !rpd) return;

    ImGuiIO &io = ImGui::GetIO();
    CGFloat scale = UIScreen.mainScreen.nativeScale;
    io.DisplaySize = ImVec2(view.frame.size.width * scale,
                            view.frame.size.height * scale);
    io.DeltaTime = 1.0f / 120.0f;
    io.MousePos = ImVec2(_lastTouchPoint.x * scale, _lastTouchPoint.y * scale);
    io.MouseDown[0] = _touchDown;

    id<MTLCommandBuffer> cb = [_commandQueue commandBuffer];
    id<MTLRenderCommandEncoder> enc = [cb renderCommandEncoderWithDescriptor:rpd];
    ImGui_ImplMetal_NewFrame(rpd);
    ImGui::NewFrame();

    if (DSLQ_DrawImGuiFrame) DSLQ_DrawImGuiFrame();

    ImGui::Render();
    ImGui_ImplMetal_RenderDrawData(ImGui::GetDrawData(), cb, enc);
    [enc endEncoding];
    [cb presentDrawable:drawable];
    [cb commit];
}

- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskLandscape;
}
- (BOOL)shouldAutorotate { return YES; }
- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation {
    return UIInterfaceOrientationLandscapeRight;
}

@end

#pragma mark - HUDMainApplicationDelegate

@implementation HUDMainApplicationDelegate {
    SBSAccessibilityWindowHostingController *_windowHostingController;
}

- (instancetype)init {
    self = [super init];
    return self;
}

- (UIInterfaceOrientation)currentInterfaceOrientation {
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                UIWindowScene *ws = (UIWindowScene *)scene;
                if (ws.activationState == UISceneActivationStateForegroundActive ||
                    ws.activationState == UISceneActivationStateForegroundInactive) {
                    return ws.interfaceOrientation;
                }
            }
        }
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    UIInterfaceOrientation sb = [UIApplication sharedApplication].statusBarOrientation;
#pragma clang diagnostic pop
    if (sb != UIInterfaceOrientationUnknown) return sb;
    UIDeviceOrientation dev = [UIDevice currentDevice].orientation;
    if (UIDeviceOrientationIsLandscape(dev)) {
        return (dev == UIDeviceOrientationLandscapeLeft)
            ? UIInterfaceOrientationLandscapeRight
            : UIInterfaceOrientationLandscapeLeft;
    }
    return UIInterfaceOrientationLandscapeRight;
}

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    HUDImGuiViewController *container = [[HUDImGuiViewController alloc] init];
    self.window = [[HUDMainWindow alloc] initWithFrame:CGRectZero];
    [self.window setRootViewController:container];

    UIInterfaceOrientation orientation = [self currentInterfaceOrientation];
    CGRect bounds = [[UIScreen mainScreen] bounds];
    if (UIInterfaceOrientationIsLandscape(orientation)) {
        bounds = CGRectMake(0, 0, CGRectGetHeight(bounds), CGRectGetWidth(bounds));
    }
    [self.window setFrame:bounds];
    self.window.center = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds));

    SEL orientSel = NSSelectorFromString(@"_setInterfaceOrientation:");
    if ([self.window respondsToSelector:orientSel]) {
        NSMethodSignature *sig = [self.window methodSignatureForSelector:orientSel];
        if (sig) {
            NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
            [inv setSelector:orientSel];
            [inv setTarget:self.window];
            NSInteger value = (NSInteger)orientation;
            [inv setArgument:&value atIndex:2];
            [inv invoke];
        }
    }
    if (UIInterfaceOrientationIsLandscape(orientation)) {
        CGAffineTransform rot = (orientation == UIInterfaceOrientationLandscapeLeft)
            ? CGAffineTransformMakeRotation(-M_PI_2)
            : CGAffineTransformMakeRotation(M_PI_2);
        self.window.transform = rot;
        self.window.frame = bounds;
    } else {
        self.window.transform = CGAffineTransformIdentity;
        self.window.frame = bounds;
    }
    self.window.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.window setWindowLevel:10000010.0];
    [self.window setHidden:NO];
    [self.window makeKeyAndVisible];

    _windowHostingController = [[objc_getClass("SBSAccessibilityWindowHostingController") alloc] init];
    unsigned int contextId = [self.window _contextId];
    double windowLevel = [self.window windowLevel];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:"v@:Id"];
    NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
    [invocation setTarget:_windowHostingController];
    [invocation setSelector:NSSelectorFromString(@"registerWindowWithContextID:atLevel:")];
    [invocation setArgument:&contextId atIndex:2];
    [invocation setArgument:&windowLevel atIndex:3];
    [invocation invoke];
#pragma clang diagnostic pop

    return YES;
}

@end
