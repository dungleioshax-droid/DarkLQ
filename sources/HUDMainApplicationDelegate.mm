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
    ImGui::SetNextWindowPos(ImVec2(20.0f, 20.0f), ImGuiCond_Once);
    ImGui::Begin("LQ ImGui");
    ImGui::TextUnformatted("ImGui HUD ready");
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
