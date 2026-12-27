#import "MadnessMenuView.h"
#import "MADSW.h"
#import "MenuWidgets.h"
#import "MadnessMascotData.h"
#import <QuartzCore/QuartzCore.h>
#import "DSTheme.h"

static const CGFloat kMadnessPanelW = 500.0f;
static const CGFloat kMadnessPanelH = 272.0f;
static const CGFloat kMadnessSidebarExpandedW = 104.0f;
static const CGFloat kMadnessSidebarCollapsedW = 48.0f;
static const CGFloat kMadnessHeaderH = 52.0f;

static inline UIColor *DSLiquidAccent(void) {
    return [UIColor colorWithRed:0.36 green:0.88 blue:1.0 alpha:1.0];
}
static inline UIColor *DSLiquidAccentAlpha(CGFloat a) {
    return [UIColor colorWithRed:0.36 green:0.88 blue:1.0 alpha:a];
}

@interface MadnessMenuView () <UIScrollViewDelegate, UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIButton *panel;
@property (nonatomic, strong) UIVisualEffectView *glassBlurView;
@property (nonatomic, strong) UIView *glassTintView;
@property (nonatomic, strong) CAGradientLayer *glassSheenLayer;
@property (nonatomic, strong) CAGradientLayer *glassAmbientGlow;
@property (nonatomic, strong) UIView *glassTopSpecular;

@property (nonatomic, strong) UIView *titleBox;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIImageView *mascotView;
@property (nonatomic, strong) UIPanGestureRecognizer *panGesture;
@property (nonatomic, strong) UIPanGestureRecognizer *titlePan;

// Header top bar items
@property (nonatomic, strong) UIButton *btnEng;
@property (nonatomic, strong) UIButton *btnVie;
@property (nonatomic, copy) NSString *currentLang;
@property (nonatomic, strong) UIButton *contactBtn;
@property (nonatomic, strong) UILabel *handleMajed;
@property (nonatomic, strong) UILabel *handleChan;

// Subheader line items
@property (nonatomic, strong) UILabel *clockLabel;
@property (nonatomic, strong) UILabel *batteryLabel;
@property (nonatomic, strong) UILabel *sloganLabel;

// Left Sidebar (3 tabs: ESP / AIM / MISC + collapse arrow)
@property (nonatomic, strong) UIView *sidebarView;
@property (nonatomic, strong) UIView *sidebarDivider;
@property (nonatomic, strong) UIView *sidebarIndicator;
@property (nonatomic, strong) UIButton *sidebarToggleBtn;
@property (nonatomic, assign) BOOL sidebarExpanded;
@property (nonatomic, strong) NSArray<UIButton *> *tabButtons;
@property (nonatomic, strong) NSArray<NSString *> *tabTitles;
@property (nonatomic, strong) NSArray<UIView *> *tabPages;
@property (nonatomic, assign) NSUInteger selectedTabIndex;

// Scrolling & toggling
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIButton *handle;
@property (nonatomic, strong) UIVisualEffectView *handleBlurView;
@property (nonatomic, strong) UIImageView *handleIcon;
@property (nonatomic, strong) UITapGestureRecognizer *handleTap;
@property (nonatomic, strong) UILongPressGestureRecognizer *handleLong;
@property (nonatomic, strong) NSDateFormatter *ttime;
@property (nonatomic, strong) NSTimer *clockTimer;

@property (nonatomic, strong) UIButton *dragMap;
@property (nonatomic) BOOL asize;
@property (nonatomic, strong) UIImpactFeedbackGenerator *haptic;

// Tab 0: ESP widgets
@property (nonatomic, strong) UILabel *headerEsp;
@property (nonatomic, strong) UILabel *headerMinimap;
@property (nonatomic, strong) MenuToggleButton *btnShowEnemies;
@property (nonatomic, strong) MenuToggleButton *btnEspMinimap;
@property (nonatomic, strong) MenuToggleButton *btnShowSummoner;
@property (nonatomic, strong) MenuToggleButton *btnEspHealth;
@property (nonatomic, strong) MenuToggleButton *btnEspHeroIcon;
@property (nonatomic, strong) MenuToggleButton *btnEspCooldowns;
@property (nonatomic, strong) MenuToggleButton *btnEspMonsters;
@property (nonatomic, strong) MenuToggleButton *btnEspMinimapMonsters;
@property (nonatomic, strong) MenuToggleButton *btnEspHideInSight;
@property (nonatomic, strong) MenuToggleButton *btnResetMap;
@property (nonatomic, strong) MenuSliderRow *sliderMapX;
@property (nonatomic, strong) MenuSliderRow *sliderMapY;

// Tab 1: Aim widgets
@property (nonatomic, strong) UILabel *headerAimElsu;
@property (nonatomic, strong) UILabel *headerAimOptions;
@property (nonatomic, strong) MenuToggleButton *btnAimElsu;
@property (nonatomic, strong) MenuToggleButton *btnAimPredict;
@property (nonatomic, strong) UIButton *btnAimTargetDropdown;
@property (nonatomic, strong) UIView *aimTargetDropdownBox;
@property (nonatomic, assign) BOOL aimTargetDropdownOpen;
@property (nonatomic, strong) MenuToggleButton *btnAimElsuLowPct;
@property (nonatomic, strong) MenuToggleButton *btnAimElsuLowHp;
@property (nonatomic, strong) MenuToggleButton *btnAimElsuNearAim;
@property (nonatomic, strong) MenuToggleButton *btnAimRangeLine;

// Tab 2: Misc widgets
@property (nonatomic, strong) UILabel *headerMisc;
@property (nonatomic, strong) UILabel *headerCamera;
@property (nonatomic, strong) MenuToggleButton *btnAutoSmite;
@property (nonatomic, strong) MenuToggleButton *btnBossOnly;
@property (nonatomic, strong) MenuToggleButton *btnAutoExecute;
@property (nonatomic, strong) MenuToggleButton *btnAutoArcticOrb;
@property (nonatomic, strong) MenuSliderRow *sliderArcticOrbHp;
@property (nonatomic, strong) MenuToggleButton *btnStreamerMode;
@property (nonatomic, strong) MenuToggleButton *btnReportCheck;
@property (nonatomic, strong) UIView *reportStatusBox;
@property (nonatomic, strong) UILabel *reportStatusLabel;
@property (nonatomic, strong) MenuToggleButton *btnCamZoom;
@property (nonatomic, strong) MenuToggleButton *btnResetAll;
@property (nonatomic, strong) MenuSliderRow *sliderCamZoom;
@end

@implementation MadnessMenuView

- (instancetype)initWithFrame:(CGRect)frame {
    if (!(self = [super initWithFrame:frame])) return nil;
    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = YES;
    self.haptic = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];

    // Seed persisted Lien Quan settings
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults removeObjectForKey:@"lq_camxa_straight"];
    if (![defaults objectForKey:kDSHostedShowEnemiesEnabledKey]) {
        [defaults setBool:YES forKey:kDSHostedShowEnemiesEnabledKey];
    }
    if (![defaults objectForKey:kDSHostedShowSummonerEnabledKey]) {
        [defaults setBool:YES forKey:kDSHostedShowSummonerEnabledKey];
    }
    NSArray<NSString *> *defaultOnEspKeys = @[
        kDSHostedEspMinimapEnabledKey,
        kDSHostedEspHealthEnabledKey,
        kDSHostedEspHeroIconEnabledKey,
        kDSHostedEspCooldownsEnabledKey,
        kDSHostedEspMonstersEnabledKey,
        kDSHostedEspMinimapMonstersEnabledKey,
        kDSHostedEspHideInSightEnabledKey,
        kDSHostedAimElsuPredictEnabledKey,
        kDSHostedAimElsuRangeLineEnabledKey,
    ];
    for (NSString *k in defaultOnEspKeys) {
        if (![defaults objectForKey:k]) [defaults setBool:YES forKey:k];
    }

    BOOL showEnemies = [defaults boolForKey:kDSHostedShowEnemiesEnabledKey];
    BOOL showSummoner = [defaults boolForKey:kDSHostedShowSummonerEnabledKey];
    BOOL espMinimap = [defaults boolForKey:kDSHostedEspMinimapEnabledKey];
    BOOL espHealth = [defaults boolForKey:kDSHostedEspHealthEnabledKey];
    BOOL espHeroIcon = [defaults boolForKey:kDSHostedEspHeroIconEnabledKey];
    BOOL espCooldowns = [defaults boolForKey:kDSHostedEspCooldownsEnabledKey];
    BOOL espMonsters = [defaults boolForKey:kDSHostedEspMonstersEnabledKey];
    BOOL espMinimapMonsters = [defaults boolForKey:kDSHostedEspMinimapMonstersEnabledKey];
    BOOL espHideInSight = [defaults boolForKey:kDSHostedEspHideInSightEnabledKey];
    BOOL autoSmite = [defaults boolForKey:kDSHostedAutoSmiteEnabledKey];
    BOOL bossOnly = [defaults boolForKey:kDSHostedAutoSmiteObjectivesOnlyKey];
    BOOL autoExecute = [defaults boolForKey:kDSHostedAutoExecuteEnabledKey];
    BOOL streamerMode = [defaults boolForKey:kDSHostedStreamerModeEnabledKey];
    BOOL reportCheck = [defaults boolForKey:kDSHostedReportCheckEnabledKey];
    BOOL autoArcticOrb = [defaults boolForKey:kDSHostedAutoArcticOrbEnabledKey];
    id storedOrbHp = [defaults objectForKey:kDSHostedAutoArcticOrbHpPctKey];
    float initialOrbHp = storedOrbHp ? (float)[storedOrbHp doubleValue] : kDSHostedAutoArcticOrbHpDefault;
    if (!isfinite(initialOrbHp)) initialOrbHp = kDSHostedAutoArcticOrbHpDefault;
    initialOrbHp = fminf(fmaxf(initialOrbHp, kDSHostedAutoArcticOrbHpMin), kDSHostedAutoArcticOrbHpMax);
    BOOL aimElsu = [defaults boolForKey:kDSHostedAimElsuEnabledKey];
    BOOL aimPredict = [defaults boolForKey:kDSHostedAimElsuPredictEnabledKey];
    BOOL aimRangeLine = [defaults boolForKey:kDSHostedAimElsuRangeLineEnabledKey];
    int32_t aimElsuMode = (int32_t)[defaults integerForKey:kDSHostedAimElsuTargetModeKey];
    BOOL camEnabled = [defaults boolForKey:kDSHostedCamZoomEnabledKey];
    id storedZoom = [defaults objectForKey:kDSHostedCamZoomValueKey];
    float initialZoom = storedZoom ? (float)[storedZoom doubleValue] : 1.0f;
    if (!isfinite(initialZoom)) initialZoom = 1.0f;
    initialZoom = fminf(fmaxf(initialZoom, kDSHostedCamZoomMin), kDSHostedCamZoomMax);

    ds_lq_show_enemies_set(showEnemies);
    ds_lq_show_summoner_set(showSummoner);
    ds_lq_esp_minimap_set(espMinimap);
    ds_lq_esp_health_set(espHealth);
    ds_lq_esp_hero_icon_set(espHeroIcon);
    ds_lq_esp_cooldowns_set(espCooldowns);
    ds_lq_esp_monsters_set(espMonsters);
    ds_lq_esp_minimap_monsters_set(espMinimapMonsters);
    ds_lq_esp_hide_in_sight_set(espHideInSight);
    ds_lq_auto_smite_set(autoSmite);
    ds_lq_auto_smite_objectives_only_set(bossOnly);
    ds_lq_auto_execute_set(autoExecute);
    ds_lq_streamer_mode_set(streamerMode);
    ds_lq_report_check_set(reportCheck);
    ds_lq_auto_arctic_orb_set(autoArcticOrb, initialOrbHp);
    ds_lq_aim_elsu_set(aimElsu);
    ds_lq_aim_elsu_predict_set(aimPredict);
    ds_lq_aim_elsu_range_line_set(aimRangeLine);
    ds_lq_aim_elsu_target_mode_set(aimElsuMode);
    ds_lq_camera_zoom_set(camEnabled, initialZoom);

    id savedSidebar = [defaults objectForKey:@"madness_sidebar_expanded"];
    self.sidebarExpanded = savedSidebar ? [savedSidebar boolValue] : YES;

    [self buildChrome];
    [self buildSidebar];
    [self buildTabPages];
    [self applySidebarStateAnimated:NO];
    [self selectTabIndex:0 animated:NO];
    [self updateLanguage:self.currentLang];
    [self startClock];
    return self;
}

#pragma mark - Helpers

- (MenuToggleButton *)btn:(NSString *)t frame:(CGRect)f inView:(UIView *)p italic:(BOOL)it {
    MenuToggleButton *b = [[MenuToggleButton alloc] initWithTitle:t frame:f italic:it];
    [p addSubview:b];
    return b;
}

- (UILabel *)addSectionHeader:(NSString *)title atY:(CGFloat)y inView:(UIView *)parent {
    UIView *pill = [[UIView alloc] initWithFrame:CGRectMake(6, y + 3, 3, 12)];
    pill.backgroundColor = DSLiquidAccent();
    pill.layer.cornerRadius = 1.5;
    pill.layer.shadowColor = DSLiquidAccent().CGColor;
    pill.layer.shadowOpacity = 0.7;
    pill.layer.shadowRadius = 3.0;
    pill.layer.shadowOffset = CGSizeZero;
    [parent addSubview:pill];

    UILabel *tit = [[UILabel alloc] initWithFrame:CGRectMake(15, y, 280, 18)];
    tit.text = title;
    tit.textColor = [UIColor colorWithWhite:0.96 alpha:0.95];
    tit.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightBold];
    tit.textAlignment = NSTextAlignmentLeft;
    [parent addSubview:tit];
    return tit;
}

- (UIButton *)makeSidebarTabButtonWithTitle:(NSString *)title
                                 symbolName:(NSString *)symbolName
                                        tag:(NSInteger)tag
                                      frame:(CGRect)frame {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.frame = frame;
    btn.tag = tag;
    btn.backgroundColor = UIColor.clearColor;
    btn.layer.cornerRadius = 11.0;
    btn.layer.cornerCurve = kCACornerCurveContinuous;

    UIImageSymbolConfiguration *cfg =
        [UIImageSymbolConfiguration configurationWithPointSize:13.0 weight:UIImageSymbolWeightSemibold];
    UIImage *icon = [UIImage systemImageNamed:symbolName withConfiguration:cfg];
    [btn setImage:icon forState:UIControlStateNormal];
    [btn setTitle:[NSString stringWithFormat:@"  %@", title] forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont systemFontOfSize:11.5 weight:UIFontWeightBold];
    btn.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    btn.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 8);
    btn.tintColor = [UIColor colorWithWhite:0.86 alpha:0.78];
    [btn setTitleColor:[UIColor colorWithWhite:0.86 alpha:0.78] forState:UIControlStateNormal];
    [btn addTarget:self action:@selector(sidebarTabTapped:) forControlEvents:UIControlEventTouchUpInside];
    return btn;
}

#pragma mark - Chrome (Liquid Glass Header & Panel)

- (void)buildChrome {
    CGFloat startX = 60.0;
    CGFloat startY = 15.0;
    id sx = [NSUserDefaults.standardUserDefaults objectForKey:@"madness_menu_x"];
    id sy = [NSUserDefaults.standardUserDefaults objectForKey:@"madness_menu_y"];
    if (sx && sy) {
        CGFloat x = [sx floatValue];
        CGFloat y = [sy floatValue];
        if (x > 20 && x < 1500 && y > 10 && y < 1000) {
            startX = x - 102.0;
            startY = y - 15.0;
        }
    }

    // Panel container: start collapsed as compact Liquid Glass orb (32 x 32)
    self.panel = [UIButton buttonWithType:UIButtonTypeCustom];
    self.panel.frame = CGRectMake(startX, startY, 32, 32);
    self.panel.backgroundColor = UIColor.clearColor;
    self.panel.layer.cornerRadius = 16.0;
    self.panel.layer.cornerCurve = kCACornerCurveContinuous;
    self.panel.clipsToBounds = YES;
    [self addSubview:self.panel];

    // Liquid Glass backdrop layers (shown when expanded)
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
    self.glassBlurView = [[UIVisualEffectView alloc] initWithEffect:blur];
    self.glassBlurView.frame = self.panel.bounds;
    self.glassBlurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.glassBlurView.userInteractionEnabled = NO;
    self.glassBlurView.hidden = YES;
    [self.panel addSubview:self.glassBlurView];

    self.glassTintView = [[UIView alloc] initWithFrame:self.panel.bounds];
    self.glassTintView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.glassTintView.backgroundColor = [UIColor colorWithRed:0.05 green:0.09 blue:0.16 alpha:0.38];
    self.glassTintView.userInteractionEnabled = NO;
    self.glassTintView.hidden = YES;
    [self.panel addSubview:self.glassTintView];

    // Subtle iridescent ambient glow inside the glass
    self.glassAmbientGlow = [CAGradientLayer layer];
    self.glassAmbientGlow.colors = @[
        (id)[UIColor colorWithRed:0.25 green:0.80 blue:1.0 alpha:0.16].CGColor,
        (id)[UIColor colorWithRed:0.45 green:0.40 blue:1.0 alpha:0.08].CGColor,
        (id)[UIColor colorWithRed:0.10 green:0.65 blue:0.95 alpha:0.05].CGColor,
    ];
    self.glassAmbientGlow.startPoint = CGPointMake(0.0, 0.0);
    self.glassAmbientGlow.endPoint = CGPointMake(1.0, 1.0);
    [self.glassTintView.layer addSublayer:self.glassAmbientGlow];

    // Specular glass sheen
    self.glassSheenLayer = [CAGradientLayer layer];
    self.glassSheenLayer.colors = @[
        (id)[UIColor colorWithWhite:1.0 alpha:0.20].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.03].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.00].CGColor,
        (id)[UIColor colorWithWhite:1.0 alpha:0.08].CGColor,
    ];
    self.glassSheenLayer.locations = @[@0.0, @0.28, @0.72, @1.0];
    self.glassSheenLayer.startPoint = CGPointMake(0.1, 0.0);
    self.glassSheenLayer.endPoint = CGPointMake(0.9, 1.0);
    [self.glassTintView.layer addSublayer:self.glassSheenLayer];

    // Top specular glass highlight edge
    self.glassTopSpecular = [[UIView alloc] initWithFrame:CGRectZero];
    self.glassTopSpecular.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.38];
    self.glassTopSpecular.userInteractionEnabled = NO;
    self.glassTopSpecular.hidden = YES;
    [self.panel addSubview:self.glassTopSpecular];

    self.panGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelPan:)];
    self.panGesture.delegate = self;
    self.panGesture.cancelsTouchesInView = NO;
    [self.panel addGestureRecognizer:self.panGesture];

    // Collapse / Expand handle button (Liquid Glass orb)
    self.handle = [UIButton buttonWithType:UIButtonTypeCustom];
    self.handle.frame = CGRectMake(2, 2, 28, 28);
    self.handle.backgroundColor = [UIColor colorWithRed:0.08 green:0.14 blue:0.22 alpha:0.55];
    self.handle.layer.cornerRadius = 14.0;
    self.handle.layer.cornerCurve = kCACornerCurveContinuous;
    self.handle.layer.masksToBounds = YES;
    self.handle.layer.borderWidth = 1.1;
    self.handle.layer.borderColor = [UIColor colorWithRed:0.60 green:0.93 blue:1.0 alpha:0.70].CGColor;
    [self.panel addSubview:self.handle];

    self.handleBlurView = [[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark]];
    self.handleBlurView.frame = self.handle.bounds;
    self.handleBlurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    self.handleBlurView.userInteractionEnabled = NO;
    [self.handle insertSubview:self.handleBlurView atIndex:0];

    self.handleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTapped:)];
    [self.handleTap requireGestureRecognizerToFail:self.panGesture];
    [self.handle addGestureRecognizer:self.handleTap];
    self.handleLong = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    self.handleLong.minimumPressDuration = 0.5;
    [self.handle addGestureRecognizer:self.handleLong];

    self.handleIcon = [[UIImageView alloc] initWithFrame:self.handle.bounds];
    self.handleIcon.contentMode = UIViewContentModeCenter;
    self.handleIcon.tintColor = DSLiquidAccent();
    self.handleIcon.userInteractionEnabled = NO;
    self.handleIcon.image = [UIImage systemImageNamed:@"chevron.right"
                                    withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:12.0
                                                                                                      weight:UIImageSymbolWeightBold]];
    [self.handle addSubview:self.handleIcon];

    // Top Liquid Glass Header Capsule Bar (hidden when collapsed)
    self.titleBox = [[UIView alloc] initWithFrame:CGRectMake(38, 6, 120, 26)];
    self.titleBox.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.09];
    self.titleBox.layer.cornerRadius = 13.0;
    self.titleBox.layer.cornerCurve = kCACornerCurveContinuous;
    self.titleBox.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.22].CGColor;
    self.titleBox.layer.borderWidth = 0.9;
    self.titleBox.clipsToBounds = YES;
    self.titleBox.userInteractionEnabled = YES;
    self.titleBox.hidden = YES;
    [self.panel addSubview:self.titleBox];

    self.titlePan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelPan:)];
    self.titlePan.delegate = self;
    self.titlePan.cancelsTouchesInView = NO;
    [self.titleBox addGestureRecognizer:self.titlePan];

    UITapGestureRecognizer *titleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(titleBoxTapped:)];
    [self.titleBox addGestureRecognizer:titleTap];

    // 1. Title: DARKSWORD
    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(10, 4, 82, 18)];
    self.titleLabel.text = @"DARKSWORD";
    self.titleLabel.textColor = DSLiquidAccent();
    self.titleLabel.font = [UIFont fontWithName:@"AvenirNextCondensed-HeavyItalic" size:12.5]
                           ?: [UIFont boldSystemFontOfSize:12.5];
    self.titleLabel.textAlignment = NSTextAlignmentLeft;
    self.titleLabel.lineBreakMode = NSLineBreakByClipping;
    self.titleLabel.numberOfLines = 1;
    self.titleLabel.userInteractionEnabled = NO;
    [self.titleBox addSubview:self.titleLabel];

    // 2. Mascot icon
    self.mascotView = [[UIImageView alloc] initWithFrame:CGRectMake(92, 2, 22, 22)];
    self.mascotView.image = MadnessMascotImage();
    self.mascotView.contentMode = UIViewContentModeScaleAspectFit;
    self.mascotView.userInteractionEnabled = NO;
    [self.titleBox addSubview:self.mascotView];

    // 3. Language Selector: [ ENG ] [ VIE ]
    self.btnEng = [UIButton buttonWithType:UIButtonTypeCustom];
    self.btnEng.frame = CGRectMake(120, 4, 30, 18);
    self.btnEng.layer.cornerRadius = 6.0;
    self.btnEng.clipsToBounds = YES;
    [self.btnEng setTitle:@"ENG" forState:UIControlStateNormal];
    self.btnEng.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold];
    [self.btnEng addTarget:self action:@selector(selectEng) forControlEvents:UIControlEventTouchUpInside];
    self.btnEng.hidden = YES;
    [self.titleBox addSubview:self.btnEng];

    self.btnVie = [UIButton buttonWithType:UIButtonTypeCustom];
    self.btnVie.frame = CGRectMake(154, 4, 28, 18);
    self.btnVie.layer.cornerRadius = 6.0;
    self.btnVie.clipsToBounds = YES;
    [self.btnVie setTitle:@"VIE" forState:UIControlStateNormal];
    self.btnVie.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightSemibold];
    [self.btnVie addTarget:self action:@selector(selectVie) forControlEvents:UIControlEventTouchUpInside];
    self.btnVie.hidden = YES;
    [self.titleBox addSubview:self.btnVie];

    // 4. Contact button: [ Dũng Lê ]
    self.contactBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.contactBtn.frame = CGRectMake(188, 4, 56, 18);
    self.contactBtn.backgroundColor = DSLiquidAccentAlpha(0.88);
    self.contactBtn.layer.cornerRadius = 9.0;
    self.contactBtn.clipsToBounds = YES;
    [self.contactBtn setTitle:@"Dũng Lê" forState:UIControlStateNormal];
    [self.contactBtn setTitleColor:[UIColor colorWithRed:0.04 green:0.10 blue:0.16 alpha:1.0] forState:UIControlStateNormal];
    self.contactBtn.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightBold];
    [self.contactBtn addTarget:self action:@selector(contactTapped) forControlEvents:UIControlEventTouchUpInside];
    self.contactBtn.hidden = YES;
    [self.titleBox addSubview:self.contactBtn];

    // 5. Handles
    self.handleMajed = [[UILabel alloc] initWithFrame:CGRectMake(250, 4, 72, 18)];
    self.handleMajed.text = @"Dũng Lê";
    self.handleMajed.textColor = [UIColor colorWithWhite:0.95 alpha:0.92];
    self.handleMajed.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
    self.handleMajed.textAlignment = NSTextAlignmentLeft;
    self.handleMajed.hidden = YES;
    [self.titleBox addSubview:self.handleMajed];

    self.handleChan = [[UILabel alloc] initWithFrame:CGRectMake(328, 4, 130, 18)];
    self.handleChan.text = @"DARKLQ~KERNEL";
    self.handleChan.textColor = [UIColor colorWithRed:0.75 green:0.94 blue:1.0 alpha:0.85];
    self.handleChan.font = [UIFont systemFontOfSize:8.5 weight:UIFontWeightSemibold];
    self.handleChan.textAlignment = NSTextAlignmentLeft;
    self.handleChan.hidden = YES;
    [self.titleBox addSubview:self.handleChan];

    // Load persisted language (default VIE)
    NSString *savedLang = [NSUserDefaults.standardUserDefaults stringForKey:@"madness_lang"];
    if (!savedLang || (![savedLang isEqualToString:@"ENG"] && ![savedLang isEqualToString:@"VIE"])) {
        savedLang = @"VIE";
    }
    self.currentLang = savedLang;
    [self updateLanguageDisplayOnly];

    // Subheader Line
    self.clockLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 35, 145, 14)];
    self.clockLabel.backgroundColor = UIColor.clearColor;
    self.clockLabel.textColor = [UIColor colorWithWhite:0.90 alpha:0.85];
    self.clockLabel.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
    self.clockLabel.textAlignment = NSTextAlignmentLeft;
    self.clockLabel.userInteractionEnabled = NO;
    self.clockLabel.hidden = YES;
    [self.panel addSubview:self.clockLabel];

    self.batteryLabel = [[UILabel alloc] initWithFrame:CGRectMake(160, 35, 36, 14)];
    self.batteryLabel.backgroundColor = UIColor.clearColor;
    self.batteryLabel.textColor = DSLiquidAccent();
    self.batteryLabel.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightBold];
    self.batteryLabel.textAlignment = NSTextAlignmentLeft;
    self.batteryLabel.userInteractionEnabled = NO;
    self.batteryLabel.hidden = YES;
    [self.panel addSubview:self.batteryLabel];

    self.sloganLabel = [[UILabel alloc] initWithFrame:CGRectMake(200, 35, 288, 14)];
    self.sloganLabel.backgroundColor = UIColor.clearColor;
    self.sloganLabel.text = @"DARKSWORD KERNEL • CHÚC BẠN CHƠI VUI VẺ ;)";
    self.sloganLabel.textColor = [UIColor colorWithRed:0.78 green:0.94 blue:1.0 alpha:0.85];
    self.sloganLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
    self.sloganLabel.textAlignment = NSTextAlignmentRight;
    self.sloganLabel.userInteractionEnabled = NO;
    self.sloganLabel.hidden = YES;
    [self.panel addSubview:self.sloganLabel];

    // Right Content Scroll View
    CGFloat sidebarW = self.sidebarExpanded ? kMadnessSidebarExpandedW : kMadnessSidebarCollapsedW;
    CGFloat contentX = sidebarW + 14.0f;
    CGFloat contentW = kMadnessPanelW - contentX - 8.0f;
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(contentX, kMadnessHeaderH, contentW, kMadnessPanelH - kMadnessHeaderH - 8.0f)];
    self.scroll.contentSize = CGSizeMake(contentW, 204.0f);
    self.scroll.alwaysBounceVertical = YES;
    self.scroll.showsHorizontalScrollIndicator = NO;
    self.scroll.showsVerticalScrollIndicator = YES;
    self.scroll.indicatorStyle = UIScrollViewIndicatorStyleWhite;
    self.scroll.directionalLockEnabled = YES;
    self.scroll.delegate = self;
    self.scroll.backgroundColor = UIColor.clearColor;
    self.scroll.clipsToBounds = YES;
    self.scroll.hidden = YES;
    [self.panel addSubview:self.scroll];

    self.ttime = [[NSDateFormatter alloc] init];
    self.ttime.dateFormat = @"yyyy/MM/dd • HH:mm:ss";
}

#pragma mark - Left Sidebar (ESP / AIM / MISC + Collapsible Arrow)

- (CGFloat)currentSidebarWidth {
    return self.sidebarExpanded ? kMadnessSidebarExpandedW : kMadnessSidebarCollapsedW;
}

- (void)buildSidebar {
    CGFloat sideW = [self currentSidebarWidth];
    CGFloat bodyH = kMadnessPanelH - kMadnessHeaderH - 8.0f;

    self.sidebarView = [[UIView alloc] initWithFrame:CGRectMake(8, kMadnessHeaderH, sideW, bodyH)];
    self.sidebarView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.06];
    self.sidebarView.layer.cornerRadius = 14.0;
    self.sidebarView.layer.cornerCurve = kCACornerCurveContinuous;
    self.sidebarView.layer.borderWidth = 0.9;
    self.sidebarView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.16].CGColor;
    self.sidebarView.clipsToBounds = YES;
    self.sidebarView.hidden = YES;
    [self.panel addSubview:self.sidebarView];

    self.sidebarDivider = [[UIView alloc] initWithFrame:CGRectMake(sideW + 11.0f, kMadnessHeaderH + 6.0f, 0.8f, bodyH - 12.0f)];
    self.sidebarDivider.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.14];
    self.sidebarDivider.hidden = YES;
    [self.panel addSubview:self.sidebarDivider];

    // Animated sliding glass indicator behind active tab
    self.sidebarIndicator = [[UIView alloc] initWithFrame:CGRectMake(6, 8, sideW - 12, 42)];
    self.sidebarIndicator.backgroundColor = DSLiquidAccentAlpha(0.24);
    self.sidebarIndicator.layer.cornerRadius = 11.0;
    self.sidebarIndicator.layer.cornerCurve = kCACornerCurveContinuous;
    self.sidebarIndicator.layer.borderWidth = 1.0;
    self.sidebarIndicator.layer.borderColor = [UIColor colorWithRed:0.55 green:0.93 blue:1.0 alpha:0.85].CGColor;
    self.sidebarIndicator.layer.shadowColor = DSLiquidAccent().CGColor;
    self.sidebarIndicator.layer.shadowOpacity = 0.40;
    self.sidebarIndicator.layer.shadowRadius = 7.0;
    self.sidebarIndicator.layer.shadowOffset = CGSizeZero;
    self.sidebarIndicator.userInteractionEnabled = NO;
    [self.sidebarView addSubview:self.sidebarIndicator];

    const CGFloat btnW = sideW - 12.0f;
    const CGFloat btnH = 42.0f;
    const CGFloat gap = 6.0f;
    const CGFloat topY = 8.0f;

    self.tabTitles = @[@"ESP", @"AIM", @"MISC"];

    UIButton *tabEsp = [self makeSidebarTabButtonWithTitle:@"ESP"
                                                symbolName:@"eye.fill"
                                                       tag:0
                                                     frame:CGRectMake(6, topY + 0 * (btnH + gap), btnW, btnH)];
    UIButton *tabAim = [self makeSidebarTabButtonWithTitle:@"AIM"
                                                symbolName:@"scope"
                                                       tag:1
                                                     frame:CGRectMake(6, topY + 1 * (btnH + gap), btnW, btnH)];
    UIButton *tabMisc = [self makeSidebarTabButtonWithTitle:@"MISC"
                                                 symbolName:@"slider.horizontal.3"
                                                        tag:2
                                                      frame:CGRectMake(6, topY + 2 * (btnH + gap), btnW, btnH)];

    [self.sidebarView addSubview:tabEsp];
    [self.sidebarView addSubview:tabAim];
    [self.sidebarView addSubview:tabMisc];
    self.tabButtons = @[tabEsp, tabAim, tabMisc];

    // Bottom arrow button to expand / collapse sidebar labels
    self.sidebarToggleBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.sidebarToggleBtn.frame = CGRectMake(6, bodyH - 34.0f, btnW, 28.0f);
    self.sidebarToggleBtn.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    self.sidebarToggleBtn.layer.cornerRadius = 9.0;
    self.sidebarToggleBtn.layer.cornerCurve = kCACornerCurveContinuous;
    self.sidebarToggleBtn.layer.borderWidth = 0.8;
    self.sidebarToggleBtn.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
    self.sidebarToggleBtn.tintColor = DSLiquidAccent();
    [self.sidebarToggleBtn addTarget:self action:@selector(sidebarToggleTapped:) forControlEvents:UIControlEventTouchUpInside];
    [self.sidebarView addSubview:self.sidebarToggleBtn];
}

- (void)sidebarToggleTapped:(UIButton *)sender {
    (void)sender;
    [self.haptic impactOccurred];
    self.sidebarExpanded = !self.sidebarExpanded;
    [NSUserDefaults.standardUserDefaults setBool:self.sidebarExpanded forKey:@"madness_sidebar_expanded"];
    [self applySidebarStateAnimated:YES];
}

- (void)layoutTabPagesForWidth:(CGFloat)pageW {
    const CGFloat pad = 6.0f;
    const CGFloat gap = 10.0f;
    const CGFloat colW = MAX(60.0f, (pageW - pad * 2.0f - gap) * 0.5f);
    const CGFloat x0 = pad;
    const CGFloat x1 = pad + colW + gap;
    const CGFloat btnH = 30.0f;
    const CGFloat fullW = MAX(120.0f, pageW - pad * 2.0f);

    CGFloat dropdownBoxH = self.aimTargetDropdownOpen ? 112.0f : 0.0f;
    CGFloat rangeLineY = self.aimTargetDropdownOpen ? (130.0f + dropdownBoxH + 8.0f) : 138.0f;
    CGFloat pageAimH = MAX(200.0f, rangeLineY + btnH + 14.0f);

    CGFloat pageMiscH = self.btnReportCheck.on ? 344.0f : 268.0f;
    if (self.tabPages.count >= 3) {
        self.tabPages[0].frame = CGRectMake(0, 0, pageW, 344.0f);
        self.tabPages[1].frame = CGRectMake(0, 0, pageW, pageAimH);
        self.tabPages[2].frame = CGRectMake(0, 0, pageW, pageMiscH);
    }

    // Tab 0: ESP
    self.btnShowEnemies.frame = CGRectMake(x0, 26, colW, btnH);
    self.btnEspMinimap.frame = CGRectMake(x1, 26, colW, btnH);
    self.btnShowSummoner.frame = CGRectMake(x0, 62, colW, btnH);
    self.btnEspHealth.frame = CGRectMake(x1, 62, colW, btnH);
    self.btnEspHeroIcon.frame = CGRectMake(x0, 98, colW, btnH);
    self.btnEspCooldowns.frame = CGRectMake(x1, 98, colW, btnH);
    self.btnEspMonsters.frame = CGRectMake(x0, 134, colW, btnH);
    self.btnEspMinimapMonsters.frame = CGRectMake(x1, 134, colW, btnH);
    self.btnEspHideInSight.frame = CGRectMake(x0, 170, fullW, btnH);
    self.sliderMapX.frame = CGRectMake(x0, 232, fullW, 28);
    self.sliderMapY.frame = CGRectMake(x0, 266, fullW, 28);
    self.btnResetMap.frame = CGRectMake(x0, 302, colW, btnH);

    // Tab 1: AIM
    self.btnAimElsu.frame = CGRectMake(x0, 26, colW, btnH);
    self.btnAimPredict.frame = CGRectMake(x1, 26, colW, btnH);
    self.btnAimTargetDropdown.frame = CGRectMake(x0, 94, fullW, 32);
    self.aimTargetDropdownBox.frame = CGRectMake(x0, 130, fullW, dropdownBoxH);
    self.aimTargetDropdownBox.alpha = self.aimTargetDropdownOpen ? 1.0f : 0.0f;
    self.aimTargetDropdownBox.hidden = !self.aimTargetDropdownOpen;
    CGFloat optW = MAX(80.0f, fullW - 12.0f);
    self.btnAimElsuLowPct.frame = CGRectMake(6, 6, optW, 30);
    self.btnAimElsuLowHp.frame = CGRectMake(6, 41, optW, 30);
    self.btnAimElsuNearAim.frame = CGRectMake(6, 76, optW, 30);
    self.btnAimRangeLine.frame = CGRectMake(x0, rangeLineY, fullW, btnH);

    // Tab 2: MISC
    self.btnAutoSmite.frame = CGRectMake(x0, 26, colW, btnH);
    self.btnBossOnly.frame = CGRectMake(x1, 26, colW, btnH);
    self.btnAutoExecute.frame = CGRectMake(x0, 62, colW, btnH);
    self.btnAutoArcticOrb.frame = CGRectMake(x1, 62, colW, btnH);
    self.sliderArcticOrbHp.frame = CGRectMake(x0, 98, fullW, 28);
    self.btnCamZoom.frame = CGRectMake(x0, 158, colW, btnH);
    self.btnStreamerMode.frame = CGRectMake(x1, 158, colW, btnH);
    self.sliderCamZoom.frame = CGRectMake(x0, 194, fullW, 28);
    self.btnReportCheck.frame = CGRectMake(x0, 228, colW, btnH);
    self.btnResetAll.frame = CGRectMake(x1, 228, colW, btnH);
    self.reportStatusBox.frame = CGRectMake(x0, 264, fullW, 70);
    self.reportStatusBox.hidden = !self.btnReportCheck.on;
    self.reportStatusLabel.frame = CGRectMake(10, 6, MAX(80.0f, fullW - 20.0f), 58);
}

- (void)applySidebarStateAnimated:(BOOL)animated {
    CGFloat sideW = [self currentSidebarWidth];
    CGFloat panelW = self.asize ? self.panel.bounds.size.width : kMadnessPanelW;
    CGFloat panelH = self.asize ? self.panel.bounds.size.height : kMadnessPanelH;
    if (panelW < 200.0f) panelW = kMadnessPanelW;
    if (panelH < 150.0f) panelH = kMadnessPanelH;

    CGFloat bodyH = MAX(140.0f, panelH - kMadnessHeaderH - 8.0f);
    CGFloat contentX = sideW + 14.0f;
    CGFloat contentW = MAX(160.0f, panelW - contentX - 8.0f);

    const CGFloat btnW = sideW - 12.0f;
    const CGFloat btnH = 42.0f;
    const CGFloat gap = 6.0f;
    const CGFloat topY = 8.0f;

    NSString *arrowName = self.sidebarExpanded ? @"chevron.left" : @"chevron.right";
    UIImageSymbolConfiguration *arrowCfg =
        [UIImageSymbolConfiguration configurationWithPointSize:11.5 weight:UIImageSymbolWeightBold];
    [self.sidebarToggleBtn setImage:[UIImage systemImageNamed:arrowName withConfiguration:arrowCfg]
                           forState:UIControlStateNormal];

    for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
        UIButton *b = self.tabButtons[i];
        if (self.sidebarExpanded) {
            NSString *t = (i < self.tabTitles.count) ? self.tabTitles[i] : @"";
            [b setTitle:[NSString stringWithFormat:@"  %@", t] forState:UIControlStateNormal];
            b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
            b.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 8);
        } else {
            [b setTitle:@"" forState:UIControlStateNormal];
            b.contentHorizontalAlignment = UIControlContentHorizontalAlignmentCenter;
            b.contentEdgeInsets = UIEdgeInsetsZero;
        }
    }

    void (^layoutBlock)(void) = ^{
        self.sidebarView.frame = CGRectMake(8, kMadnessHeaderH, sideW, bodyH);
        self.sidebarDivider.frame = CGRectMake(sideW + 11.0f, kMadnessHeaderH + 6.0f, 0.8f, MAX(20, bodyH - 12.0f));
        for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
            self.tabButtons[i].frame = CGRectMake(6, topY + i * (btnH + gap), btnW, btnH);
        }
        if (self.selectedTabIndex < self.tabButtons.count) {
            self.sidebarIndicator.frame = self.tabButtons[self.selectedTabIndex].frame;
        }
        self.sidebarToggleBtn.frame = CGRectMake(6, bodyH - 34.0f, btnW, 28.0f);

        self.scroll.frame = CGRectMake(contentX, kMadnessHeaderH, contentW, bodyH);
        [self layoutTabPagesForWidth:contentW];
        if (self.selectedTabIndex < self.tabPages.count) {
            UIView *activePage = self.tabPages[self.selectedTabIndex];
            self.scroll.contentSize = CGSizeMake(contentW, MAX(activePage.frame.size.height, bodyH));
        }
        [self.scroll layoutIfNeeded];
    };

    if (animated) {
        [UIView animateWithDuration:0.28
                              delay:0
             usingSpringWithDamping:0.82
              initialSpringVelocity:0.5
                            options:UIViewAnimationOptionAllowUserInteraction
                         animations:layoutBlock
                         completion:nil];
    } else {
        layoutBlock();
    }
}

- (void)sidebarTabTapped:(UIButton *)sender {
    [self.haptic impactOccurred];
    [self selectTabIndex:(NSUInteger)sender.tag animated:YES];
}

- (void)selectTabIndex:(NSUInteger)index animated:(BOOL)animated {
    if (index >= self.tabButtons.count) index = 0;
    self.selectedTabIndex = index;

    UIButton *activeBtn = self.tabButtons[index];
    CGRect targetIndicatorFrame = activeBtn.frame;

    void (^updateTabStyles)(void) = ^{
        self.sidebarIndicator.frame = targetIndicatorFrame;
        for (NSUInteger i = 0; i < self.tabButtons.count; i++) {
            UIButton *b = self.tabButtons[i];
            BOOL selected = (i == index);
            UIColor *col = selected ? UIColor.whiteColor : [UIColor colorWithWhite:0.84 alpha:0.68];
            b.tintColor = selected ? DSLiquidAccent() : col;
            [b setTitleColor:col forState:UIControlStateNormal];
        }
    };

    if (animated) {
        [UIView animateWithDuration:0.32
                              delay:0
             usingSpringWithDamping:0.78
              initialSpringVelocity:0.6
                            options:UIViewAnimationOptionAllowUserInteraction
                         animations:updateTabStyles
                         completion:nil];
    } else {
        updateTabStyles();
    }

    // Show selected page with subtle glass fade + slide animation
    for (NSUInteger i = 0; i < self.tabPages.count; i++) {
        UIView *page = self.tabPages[i];
        BOOL show = (i == index);
        if (show) {
            page.hidden = NO;
            if (animated) {
                page.alpha = 0.0;
                page.transform = CGAffineTransformMakeTranslation(0, 8.0);
                [UIView animateWithDuration:0.22
                                      delay:0
                                    options:UIViewAnimationOptionCurveEaseOut | UIViewAnimationOptionAllowUserInteraction
                                 animations:^{
                    page.alpha = 1.0;
                    page.transform = CGAffineTransformIdentity;
                } completion:nil];
            } else {
                page.alpha = 1.0;
                page.transform = CGAffineTransformIdentity;
            }
            self.scroll.contentSize = CGSizeMake(self.scroll.bounds.size.width, MAX(page.frame.size.height, self.scroll.bounds.size.height));
            [self.scroll setContentOffset:CGPointZero animated:NO];
        } else {
            page.hidden = YES;
            page.alpha = 0.0;
        }
    }
}

#pragma mark - Tab Pages Content

- (void)buildTabPages {
    __weak typeof(self) weakSelf = self;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;

    const CGFloat sideW = [self currentSidebarWidth];
    const CGFloat pageW = kMadnessPanelW - (sideW + 14.0f) - 8.0f;
    const CGFloat pad = 6.0f;
    const CGFloat gap = 10.0f;
    const CGFloat colW = (pageW - pad * 2.0f - gap) * 0.5f; // ~176
    const CGFloat x0 = pad;
    const CGFloat x1 = pad + colW + gap;
    const CGFloat btnH = 30.0f;
    const CGFloat fullW = pageW - pad * 2.0f;

    // =========================================================================
    // TAB 0: ESP (Hiện Địch, Phụ Trợ, Minimap Sliders, Đặt Lại Map)
    // =========================================================================
    UIView *pageEsp = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pageW, 344.0f)];
    pageEsp.backgroundColor = UIColor.clearColor;
    [self.scroll addSubview:pageEsp];

    self.headerEsp = [self addSectionHeader:@"HIỂN THỊ ESP" atY:4.0 inView:pageEsp];

    self.btnShowEnemies = [self btn:@"BẬT ESP" frame:CGRectMake(x0, 26, colW, btnH) inView:pageEsp italic:NO];
    self.btnShowEnemies.on = [defaults boolForKey:kDSHostedShowEnemiesEnabledKey];
    self.btnShowEnemies.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedShowEnemiesEnabledKey];
        ds_lq_show_enemies_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnEspMinimap = [self btn:@"VẼ MINIMAP" frame:CGRectMake(x1, 26, colW, btnH) inView:pageEsp italic:NO];
    self.btnEspMinimap.on = [defaults boolForKey:kDSHostedEspMinimapEnabledKey];
    self.btnEspMinimap.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedEspMinimapEnabledKey];
        ds_lq_esp_minimap_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnShowSummoner = [self btn:@"BỔ TRỢ" frame:CGRectMake(x0, 62, colW, btnH) inView:pageEsp italic:NO];
    self.btnShowSummoner.on = [defaults boolForKey:kDSHostedShowSummonerEnabledKey];
    self.btnShowSummoner.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedShowSummonerEnabledKey];
        ds_lq_show_summoner_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnEspHealth = [self btn:@"MÁU" frame:CGRectMake(x1, 62, colW, btnH) inView:pageEsp italic:NO];
    self.btnEspHealth.on = [defaults boolForKey:kDSHostedEspHealthEnabledKey];
    self.btnEspHealth.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedEspHealthEnabledKey];
        ds_lq_esp_health_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnEspHeroIcon = [self btn:@"ICON TƯỚNG" frame:CGRectMake(x0, 98, colW, btnH) inView:pageEsp italic:NO];
    self.btnEspHeroIcon.on = [defaults boolForKey:kDSHostedEspHeroIconEnabledKey];
    self.btnEspHeroIcon.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedEspHeroIconEnabledKey];
        ds_lq_esp_hero_icon_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnEspCooldowns = [self btn:@"COOLDOWNS" frame:CGRectMake(x1, 98, colW, btnH) inView:pageEsp italic:NO];
    self.btnEspCooldowns.on = [defaults boolForKey:kDSHostedEspCooldownsEnabledKey];
    self.btnEspCooldowns.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedEspCooldownsEnabledKey];
        ds_lq_esp_cooldowns_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnEspMonsters = [self btn:@"ESP QUÁI" frame:CGRectMake(x0, 134, colW, btnH) inView:pageEsp italic:NO];
    self.btnEspMonsters.on = [defaults boolForKey:kDSHostedEspMonstersEnabledKey];
    self.btnEspMonsters.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedEspMonstersEnabledKey];
        ds_lq_esp_monsters_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnEspMinimapMonsters = [self btn:@"MINIMAP QUÁI" frame:CGRectMake(x1, 134, colW, btnH) inView:pageEsp italic:NO];
    self.btnEspMinimapMonsters.on = [defaults boolForKey:kDSHostedEspMinimapMonstersEnabledKey];
    self.btnEspMinimapMonsters.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedEspMinimapMonstersEnabledKey];
        ds_lq_esp_minimap_monsters_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnEspHideInSight = [self btn:@"KHÔNG VẼ KHI THẤY" frame:CGRectMake(x0, 170, fullW, btnH) inView:pageEsp italic:NO];
    self.btnEspHideInSight.on = [defaults boolForKey:kDSHostedEspHideInSightEnabledKey];
    self.btnEspHideInSight.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedEspHideInSightEnabledKey];
        ds_lq_esp_hide_in_sight_set(isOn);
        ds_hosted_apply_lq();
    };

    self.headerMinimap = [self addSectionHeader:@"CĂN CHỈNH MINIMAP" atY:210.0 inView:pageEsp];

    CGPoint minimapOffset = ds_hosted_minimap_offset();
    self.sliderMapX = [[MenuSliderRow alloc] initWithFrame:CGRectMake(x0, 232, fullW, 28)
                                                       min:kDSHostedMinimapOffsetMin
                                                       max:kDSHostedMinimapOffsetMax
                                                     value:(float)minimapOffset.x
                                                      name:@"MAP X"];
    self.sliderMapX.displayMode = MenuSliderDisplayRaw;
    self.sliderMapX.onChange = ^(float v) {
        CGPoint cur = ds_hosted_minimap_offset();
        ds_hosted_minimap_set_offset(CGPointMake(v, cur.y));
        ds_hosted_apply_lq();
    };
    [pageEsp addSubview:self.sliderMapX];

    self.sliderMapY = [[MenuSliderRow alloc] initWithFrame:CGRectMake(x0, 266, fullW, 28)
                                                       min:kDSHostedMinimapOffsetMin
                                                       max:kDSHostedMinimapOffsetMax
                                                     value:(float)minimapOffset.y
                                                      name:@"MAP Y"];
    self.sliderMapY.displayMode = MenuSliderDisplayRaw;
    self.sliderMapY.onChange = ^(float v) {
        CGPoint cur = ds_hosted_minimap_offset();
        ds_hosted_minimap_set_offset(CGPointMake(cur.x, v));
        ds_hosted_apply_lq();
    };
    [pageEsp addSubview:self.sliderMapY];

    self.btnResetMap = [self btn:@"ĐẶT LẠI MAP" frame:CGRectMake(x0, 302, colW, btnH) inView:pageEsp italic:NO];
    self.btnResetMap.on = NO;
    self.btnResetMap.onToggle = ^(BOOL isOn) {
        (void)isOn;
        weakSelf.btnResetMap.on = NO;
        ds_hosted_minimap_set_offset(CGPointZero);
        [weakSelf.sliderMapX setSliderValue:0.0f];
        [weakSelf.sliderMapY setSliderValue:0.0f];
        ds_hosted_apply_lq();
    };

    // =========================================================================
    // TAB 1: AIM (Aimbot, Aim Dự Đoán, Lựa Chọn Mục Tiêu Dropdown, Line Aim)
    // =========================================================================
    UIView *pageAim = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pageW, 200.0f)];
    pageAim.backgroundColor = UIColor.clearColor;
    pageAim.hidden = YES;
    [self.scroll addSubview:pageAim];

    self.headerAimElsu = [self addSectionHeader:@"AIMBOT ELSU S2" atY:4.0 inView:pageAim];

    self.btnAimElsu = [self btn:@"AIMBOT" frame:CGRectMake(x0, 26, colW, btnH) inView:pageAim italic:NO];
    self.btnAimElsu.on = [defaults boolForKey:kDSHostedAimElsuEnabledKey];
    self.btnAimElsu.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAimElsuEnabledKey];
        ds_lq_aim_elsu_set(isOn);
    };

    self.btnAimPredict = [self btn:@"AIM DỰ ĐOÁN" frame:CGRectMake(x1, 26, colW, btnH) inView:pageAim italic:NO];
    self.btnAimPredict.on = [defaults boolForKey:kDSHostedAimElsuPredictEnabledKey];
    self.btnAimPredict.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAimElsuPredictEnabledKey];
        ds_lq_aim_elsu_predict_set(isOn);
    };

    self.headerAimOptions = [self addSectionHeader:@"LỰA CHỌN MỤC TIÊU" atY:70.0 inView:pageAim];

    self.btnAimTargetDropdown = [UIButton buttonWithType:UIButtonTypeCustom];
    self.btnAimTargetDropdown.frame = CGRectMake(x0, 94, fullW, 32);
    self.btnAimTargetDropdown.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    self.btnAimTargetDropdown.layer.cornerRadius = 10.0;
    self.btnAimTargetDropdown.layer.cornerCurve = kCACornerCurveContinuous;
    self.btnAimTargetDropdown.layer.borderWidth = 1.0;
    self.btnAimTargetDropdown.layer.borderColor = [UIColor colorWithRed:0.46 green:0.91 blue:1.0 alpha:0.45].CGColor;
    self.btnAimTargetDropdown.titleLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold];
    [self.btnAimTargetDropdown setTitleColor:[UIColor colorWithWhite:0.96 alpha:1.0] forState:UIControlStateNormal];
    self.btnAimTargetDropdown.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    self.btnAimTargetDropdown.contentEdgeInsets = UIEdgeInsetsMake(0, 12, 0, 12);
    [self.btnAimTargetDropdown addTarget:self action:@selector(toggleAimTargetDropdown:) forControlEvents:UIControlEventTouchUpInside];
    [pageAim addSubview:self.btnAimTargetDropdown];

    self.aimTargetDropdownBox = [[UIView alloc] initWithFrame:CGRectMake(x0, 130, fullW, 0)];
    self.aimTargetDropdownBox.backgroundColor = [UIColor colorWithRed:0.06 green:0.10 blue:0.16 alpha:0.65];
    self.aimTargetDropdownBox.layer.cornerRadius = 10.0;
    self.aimTargetDropdownBox.layer.cornerCurve = kCACornerCurveContinuous;
    self.aimTargetDropdownBox.layer.borderWidth = 0.8;
    self.aimTargetDropdownBox.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
    self.aimTargetDropdownBox.clipsToBounds = YES;
    self.aimTargetDropdownBox.hidden = YES;
    [pageAim addSubview:self.aimTargetDropdownBox];

    int32_t aimElsuMode = (int32_t)[defaults integerForKey:kDSHostedAimElsuTargetModeKey];
    CGFloat optW = MAX(80.0f, fullW - 12.0f);
    self.btnAimElsuLowPct = [self btn:@"% MÁU THẤP" frame:CGRectMake(6, 6, optW, 30) inView:self.aimTargetDropdownBox italic:NO];
    self.btnAimElsuLowPct.on = (aimElsuMode == kDSLQAimElsuTargetModeLowestHpPct);
    self.btnAimElsuLowPct.onToggle = ^(BOOL isOn) {
        if (isOn) {
            weakSelf.btnAimElsuLowHp.on = NO;
            weakSelf.btnAimElsuNearAim.on = NO;
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeLowestHpPct);
        } else {
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeDefault);
        }
        [weakSelf refreshAimTargetDropdownTitle];
        if (weakSelf.aimTargetDropdownOpen) [weakSelf toggleAimTargetDropdown:nil];
    };

    self.btnAimElsuLowHp = [self btn:@"MÁU THẤP NHẤT" frame:CGRectMake(6, 41, optW, 30) inView:self.aimTargetDropdownBox italic:NO];
    self.btnAimElsuLowHp.on = (aimElsuMode == kDSLQAimElsuTargetModeLowestHp);
    self.btnAimElsuLowHp.onToggle = ^(BOOL isOn) {
        if (isOn) {
            weakSelf.btnAimElsuLowPct.on = NO;
            weakSelf.btnAimElsuNearAim.on = NO;
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeLowestHp);
        } else {
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeDefault);
        }
        [weakSelf refreshAimTargetDropdownTitle];
        if (weakSelf.aimTargetDropdownOpen) [weakSelf toggleAimTargetDropdown:nil];
    };

    self.btnAimElsuNearAim = [self btn:@"GẦN TIA NGẮM" frame:CGRectMake(6, 76, optW, 30) inView:self.aimTargetDropdownBox italic:NO];
    self.btnAimElsuNearAim.on = (aimElsuMode == kDSLQAimElsuTargetModeNearestAim);
    self.btnAimElsuNearAim.onToggle = ^(BOOL isOn) {
        if (isOn) {
            weakSelf.btnAimElsuLowPct.on = NO;
            weakSelf.btnAimElsuLowHp.on = NO;
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeNearestAim);
        } else {
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeDefault);
        }
        [weakSelf refreshAimTargetDropdownTitle];
        if (weakSelf.aimTargetDropdownOpen) [weakSelf toggleAimTargetDropdown:nil];
    };

    self.btnAimRangeLine = [self btn:@"LINE AIM TRONG TẦM CHIÊU" frame:CGRectMake(x0, 138, fullW, btnH) inView:pageAim italic:NO];
    self.btnAimRangeLine.on = [defaults boolForKey:kDSHostedAimElsuRangeLineEnabledKey];
    self.btnAimRangeLine.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAimElsuRangeLineEnabledKey];
        ds_lq_aim_elsu_range_line_set(isOn);
        ds_hosted_apply_lq();
    };
    [self refreshAimTargetDropdownTitle];

    // =========================================================================
    // TAB 2: MISC (Auto Trừng Trị, Chỉ Rồng / Tà, Cam Xa, Zoom Cam, Mặc Định)
    // =========================================================================
    UIView *pageMisc = [[UIView alloc] initWithFrame:CGRectMake(0, 0, pageW, 274.0f)];
    pageMisc.backgroundColor = UIColor.clearColor;
    pageMisc.hidden = YES;
    [self.scroll addSubview:pageMisc];

    self.headerMisc = [self addSectionHeader:@"HỖ TRỢ & TRỪNG TRỊ" atY:4.0 inView:pageMisc];

    self.btnAutoSmite = [self btn:@"AUTO TRỪNG TRỊ" frame:CGRectMake(x0, 26, colW, btnH) inView:pageMisc italic:NO];
    self.btnAutoSmite.on = [defaults boolForKey:kDSHostedAutoSmiteEnabledKey];
    self.btnAutoSmite.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAutoSmiteEnabledKey];
        ds_lq_auto_smite_set(isOn);
    };

    self.btnBossOnly = [self btn:@"CHỈ RỒNG / TÀ" frame:CGRectMake(x1, 26, colW, btnH) inView:pageMisc italic:NO];
    self.btnBossOnly.on = [defaults boolForKey:kDSHostedAutoSmiteObjectivesOnlyKey];
    self.btnBossOnly.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAutoSmiteObjectivesOnlyKey];
        ds_lq_auto_smite_objectives_only_set(isOn);
    };

    self.btnAutoExecute = [self btn:@"AUTO BỘC PHÁ" frame:CGRectMake(x0, 62, colW, btnH) inView:pageMisc italic:NO];
    self.btnAutoExecute.on = [defaults boolForKey:kDSHostedAutoExecuteEnabledKey];
    self.btnAutoExecute.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAutoExecuteEnabledKey];
        ds_lq_auto_execute_set(isOn);
    };

    id storedOrbHp = [defaults objectForKey:kDSHostedAutoArcticOrbHpPctKey];
    float initialOrbHp = storedOrbHp ? (float)[storedOrbHp doubleValue] : kDSHostedAutoArcticOrbHpDefault;
    if (!isfinite(initialOrbHp)) initialOrbHp = kDSHostedAutoArcticOrbHpDefault;
    initialOrbHp = fminf(fmaxf(initialOrbHp, kDSHostedAutoArcticOrbHpMin), kDSHostedAutoArcticOrbHpMax);

    self.btnAutoArcticOrb = [self btn:@"AUTO BĂNG SƯƠNG" frame:CGRectMake(x1, 62, colW, btnH) inView:pageMisc italic:NO];
    self.btnAutoArcticOrb.on = [defaults boolForKey:kDSHostedAutoArcticOrbEnabledKey];
    self.btnAutoArcticOrb.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAutoArcticOrbEnabledKey];
        id savedHp = [NSUserDefaults.standardUserDefaults objectForKey:kDSHostedAutoArcticOrbHpPctKey];
        float hpPct = savedHp ? (float)[savedHp doubleValue] : kDSHostedAutoArcticOrbHpDefault;
        ds_lq_auto_arctic_orb_set(isOn, hpPct);
    };

    self.sliderArcticOrbHp = [[MenuSliderRow alloc] initWithFrame:CGRectMake(x0, 98, fullW, 28)
                                                              min:kDSHostedAutoArcticOrbHpMin
                                                              max:kDSHostedAutoArcticOrbHpMax
                                                            value:initialOrbHp
                                                             name:@"MÁU BĂNG SƯƠNG"];
    self.sliderArcticOrbHp.displayMode = MenuSliderDisplayPercent;
    self.sliderArcticOrbHp.onChange = ^(float v) {
        float rounded = roundf(v);
        [NSUserDefaults.standardUserDefaults setDouble:rounded forKey:kDSHostedAutoArcticOrbHpPctKey];
        ds_lq_auto_arctic_orb_set(weakSelf.btnAutoArcticOrb.on, rounded);
    };
    [pageMisc addSubview:self.sliderArcticOrbHp];

    self.headerCamera = [self addSectionHeader:@"CAMERA & HỆ THỐNG" atY:136.0 inView:pageMisc];

    self.btnCamZoom = [self btn:@"CAM XA" frame:CGRectMake(x0, 158, colW, btnH) inView:pageMisc italic:NO];
    self.btnCamZoom.on = [defaults boolForKey:kDSHostedCamZoomEnabledKey];
    self.btnCamZoom.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedCamZoomEnabledKey];
        float z = (float)[NSUserDefaults.standardUserDefaults doubleForKey:kDSHostedCamZoomValueKey];
        if (!isfinite(z) || z < kDSHostedCamZoomMin) z = kDSHostedCamZoomMin;
        ds_lq_camera_zoom_set(isOn, z);
    };

    self.btnStreamerMode = [self btn:@"ẨN QUAY MÀN HÌNH" frame:CGRectMake(x1, 158, colW, btnH) inView:pageMisc italic:NO];
    self.btnStreamerMode.on = [defaults boolForKey:kDSHostedStreamerModeEnabledKey];
    self.btnStreamerMode.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedStreamerModeEnabledKey];
        ds_lq_streamer_mode_set(isOn);
    };

    self.btnReportCheck = [self btn:@"KIỂM TRA TỐ CÁO" frame:CGRectMake(x0, 228, colW, btnH) inView:pageMisc italic:NO];
    self.btnReportCheck.on = [defaults boolForKey:kDSHostedReportCheckEnabledKey];
    self.btnReportCheck.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedReportCheckEnabledKey];
        ds_lq_report_check_set(isOn);
        [weakSelf refreshReportCheckUI];
        CGFloat pw = MAX(160.0f, weakSelf.scroll.bounds.size.width);
        CGFloat bh = MAX(140.0f, weakSelf.scroll.bounds.size.height);
        [weakSelf layoutTabPagesForWidth:pw];
        if (weakSelf.selectedTabIndex < weakSelf.tabPages.count) {
            UIView *activePage = weakSelf.tabPages[weakSelf.selectedTabIndex];
            weakSelf.scroll.contentSize = CGSizeMake(pw, MAX(activePage.frame.size.height, bh));
        }
    };

    self.btnResetAll = [self btn:@"MẶC ĐỊNH" frame:CGRectMake(x1, 228, colW, btnH) inView:pageMisc italic:NO];
    self.btnResetAll.on = NO;
    self.btnResetAll.onToggle = ^(BOOL isOn) {
        (void)isOn;
        weakSelf.btnResetAll.on = NO;
        [weakSelf resetToDefaults];
    };

    self.reportStatusBox = [[UIView alloc] initWithFrame:CGRectMake(x0, 264, fullW, 70)];
    self.reportStatusBox.backgroundColor = [UIColor colorWithRed:0.05 green:0.09 blue:0.15 alpha:0.72];
    self.reportStatusBox.layer.cornerRadius = 10.0;
    self.reportStatusBox.layer.cornerCurve = kCACornerCurveContinuous;
    self.reportStatusBox.layer.borderWidth = 1.0;
    self.reportStatusBox.layer.borderColor = [UIColor colorWithRed:0.36 green:0.88 blue:1.0 alpha:0.35].CGColor;
    self.reportStatusBox.hidden = !self.btnReportCheck.on;
    [pageMisc addSubview:self.reportStatusBox];

    self.reportStatusLabel = [[UILabel alloc] initWithFrame:CGRectMake(10, 6, MAX(80.0f, fullW - 20.0f), 58)];
    self.reportStatusLabel.numberOfLines = 4;
    self.reportStatusLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
    self.reportStatusLabel.textColor = [UIColor colorWithWhite:0.94 alpha:1.0];
    self.reportStatusLabel.textAlignment = NSTextAlignmentLeft;
    [self.reportStatusBox addSubview:self.reportStatusLabel];

    id storedZoom = [defaults objectForKey:kDSHostedCamZoomValueKey];
    float initialZoom = storedZoom ? (float)[storedZoom doubleValue] : 1.0f;
    if (!isfinite(initialZoom)) initialZoom = 1.0f;
    initialZoom = fminf(fmaxf(initialZoom, kDSHostedCamZoomMin), kDSHostedCamZoomMax);

    self.sliderCamZoom = [[MenuSliderRow alloc] initWithFrame:CGRectMake(x0, 196, fullW, 28)
                                                          min:kDSHostedCamZoomMin
                                                          max:kDSHostedCamZoomMax
                                                        value:initialZoom
                                                         name:@"ZOOM CAM"];
    self.sliderCamZoom.displayMode = MenuSliderDisplayDecimal1;
    self.sliderCamZoom.onChange = ^(float v) {
        [NSUserDefaults.standardUserDefaults setDouble:v forKey:kDSHostedCamZoomValueKey];
        ds_lq_camera_zoom_set(weakSelf.btnCamZoom.on, v);
    };
    [pageMisc addSubview:self.sliderCamZoom];

    self.tabPages = @[pageEsp, pageAim, pageMisc];
}

- (void)refreshAimTargetDropdownTitle {
    BOOL isVie = [self.currentLang isEqualToString:@"VIE"];
    NSString *modeText = isVie ? @"MẶC ĐỊNH" : @"DEFAULT";
    if (self.btnAimElsuLowPct.on) {
        modeText = isVie ? @"% MÁU THẤP" : @"LOWEST % HP";
    } else if (self.btnAimElsuLowHp.on) {
        modeText = isVie ? @"MÁU THẤP NHẤT" : @"LOWEST HP";
    } else if (self.btnAimElsuNearAim.on) {
        modeText = isVie ? @"GẦN TIA NGẮM" : @"NEAREST AIM";
    }
    NSString *arrow = self.aimTargetDropdownOpen ? @"▲" : @"▼";
    NSString *prefix = isVie ? @"MỤC TIÊU" : @"TARGET";
    [self.btnAimTargetDropdown setTitle:[NSString stringWithFormat:@"%@: %@   %@", prefix, modeText, arrow]
                               forState:UIControlStateNormal];
}

- (void)toggleAimTargetDropdown:(UIButton *)sender {
    if (sender) [self.haptic impactOccurred];
    self.aimTargetDropdownOpen = !self.aimTargetDropdownOpen;
    [self refreshAimTargetDropdownTitle];
    CGFloat pageW = MAX(160.0f, self.scroll.bounds.size.width);
    CGFloat bodyH = MAX(140.0f, self.scroll.bounds.size.height);
    if (self.aimTargetDropdownOpen) {
        self.aimTargetDropdownBox.hidden = NO;
    }
    [UIView animateWithDuration:0.24
                          delay:0
         usingSpringWithDamping:0.84
          initialSpringVelocity:0.4
                        options:UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        [self layoutTabPagesForWidth:pageW];
        if (self.selectedTabIndex < self.tabPages.count) {
            UIView *activePage = self.tabPages[self.selectedTabIndex];
            self.scroll.contentSize = CGSizeMake(pageW, MAX(activePage.frame.size.height, bodyH));
        }
    } completion:^(BOOL finished) {
        (void)finished;
        if (!self.aimTargetDropdownOpen) {
            self.aimTargetDropdownBox.hidden = YES;
        }
    }];
}

#pragma mark - Clock & Contact

- (void)startClock {
    [UIDevice currentDevice].batteryMonitoringEnabled = YES;
    [self tickClock];
    self.clockTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tickClock) userInfo:nil repeats:YES];
}

- (void)refreshReportCheckUI {
    if (!self.reportStatusLabel || !self.reportStatusBox) return;
    self.reportStatusBox.hidden = !self.btnReportCheck.on;
    if (!self.btnReportCheck.on) return;
    BOOL isVie = [self.currentLang isEqualToString:@"VIE"];
    BOOL hasAlert = NO;
    NSString *status = ds_lq_report_check_copy_status(isVie, &hasAlert);
    self.reportStatusLabel.text = status ?: @"";
    if (hasAlert) {
        self.reportStatusBox.layer.borderColor = [UIColor colorWithRed:1.0 green:0.38 blue:0.34 alpha:0.85].CGColor;
        self.reportStatusLabel.textColor = [UIColor colorWithRed:1.0 green:0.82 blue:0.80 alpha:1.0];
    } else {
        self.reportStatusBox.layer.borderColor = [UIColor colorWithRed:0.36 green:0.88 blue:1.0 alpha:0.35].CGColor;
        self.reportStatusLabel.textColor = [UIColor colorWithWhite:0.94 alpha:1.0];
    }
}

- (void)tickClock {
    NSString *ds = [self.ttime stringFromDate:[NSDate date]];
    self.clockLabel.text = ds ?: @"";
    float lvl = [UIDevice currentDevice].batteryLevel;
    if (lvl < 0) lvl = 1.0f;
    self.batteryLabel.text = [NSString stringWithFormat:@"%0.0f%%", lvl * 100.0];
    [self refreshReportCheckUI];
}

- (void)contactTapped {
    [self.haptic impactOccurred];
    NSURL *u = [NSURL URLWithString:@"https://t.me/DLX07"];
    if ([[UIApplication sharedApplication] canOpenURL:u]) {
        [[UIApplication sharedApplication] openURL:u options:@{} completionHandler:nil];
    }
}

- (void)selectEng {
    [self.haptic impactOccurred];
    [self updateLanguage:@"ENG"];
}

- (void)selectVie {
    [self.haptic impactOccurred];
    [self updateLanguage:@"VIE"];
}

- (void)updateLanguageDisplayOnly {
    BOOL isVie = [self.currentLang isEqualToString:@"VIE"];
    UIColor *darkText = [UIColor colorWithRed:0.04 green:0.10 blue:0.16 alpha:1.0];
    if (isVie) {
        self.btnVie.backgroundColor = DSLiquidAccent();
        [self.btnVie setTitleColor:darkText forState:UIControlStateNormal];
        self.btnEng.backgroundColor = UIColor.clearColor;
        [self.btnEng setTitleColor:[UIColor colorWithWhite:0.90 alpha:0.85] forState:UIControlStateNormal];
    } else {
        self.btnEng.backgroundColor = DSLiquidAccent();
        [self.btnEng setTitleColor:darkText forState:UIControlStateNormal];
        self.btnVie.backgroundColor = UIColor.clearColor;
        [self.btnVie setTitleColor:[UIColor colorWithWhite:0.90 alpha:0.85] forState:UIControlStateNormal];
    }
}

- (void)updateLanguage:(NSString *)lang {
    self.currentLang = lang;
    [NSUserDefaults.standardUserDefaults setObject:lang forKey:@"madness_lang"];
    [self updateLanguageDisplayOnly];

    BOOL isVie = [lang isEqualToString:@"VIE"];
    if (isVie) {
        if (self.headerEsp) self.headerEsp.text = @"HIỂN THỊ ESP";
        if (self.headerMinimap) self.headerMinimap.text = @"CĂN CHỈNH MINIMAP";
        if (self.headerAimElsu) self.headerAimElsu.text = @"AIMBOT ELSU S2";
        if (self.headerAimOptions) self.headerAimOptions.text = @"LỰA CHỌN MỤC TIÊU";
        if (self.headerMisc) self.headerMisc.text = @"HỖ TRỢ & TRỪNG TRỊ";
        if (self.headerCamera) self.headerCamera.text = @"CAMERA & HỆ THỐNG";
        if (self.sloganLabel) self.sloganLabel.text = @"DARKSWORD KERNEL • CHÚC BẠN CHƠI VUI VẺ ;)";

        [self.btnShowEnemies setTitle:@"BẬT ESP" forState:UIControlStateNormal];
        [self.btnEspMinimap setTitle:@"VẼ MINIMAP" forState:UIControlStateNormal];
        [self.btnShowSummoner setTitle:@"BỔ TRỢ" forState:UIControlStateNormal];
        [self.btnEspHealth setTitle:@"MÁU" forState:UIControlStateNormal];
        [self.btnEspHeroIcon setTitle:@"ICON TƯỚNG" forState:UIControlStateNormal];
        [self.btnEspCooldowns setTitle:@"COOLDOWNS" forState:UIControlStateNormal];
        [self.btnEspMonsters setTitle:@"ESP QUÁI" forState:UIControlStateNormal];
        [self.btnEspMinimapMonsters setTitle:@"MINIMAP QUÁI" forState:UIControlStateNormal];
        [self.btnEspHideInSight setTitle:@"KHÔNG VẼ KHI THẤY" forState:UIControlStateNormal];
        [self.btnAutoSmite setTitle:@"AUTO TRỪNG TRỊ" forState:UIControlStateNormal];
        [self.btnBossOnly setTitle:@"CHỈ RỒNG / TÀ" forState:UIControlStateNormal];
        [self.btnAutoExecute setTitle:@"AUTO BỘC PHÁ" forState:UIControlStateNormal];
        [self.btnAutoArcticOrb setTitle:@"AUTO BĂNG SƯƠNG" forState:UIControlStateNormal];
        [self.btnStreamerMode setTitle:@"ẨN QUAY MÀN HÌNH" forState:UIControlStateNormal];
        [self.btnReportCheck setTitle:@"KIỂM TRA TỐ CÁO" forState:UIControlStateNormal];
        [self.btnCamZoom setTitle:@"CAM XA" forState:UIControlStateNormal];
        [self.btnAimElsu setTitle:@"AIMBOT" forState:UIControlStateNormal];
        [self.btnAimPredict setTitle:@"AIM DỰ ĐOÁN" forState:UIControlStateNormal];
        [self.btnAimElsuLowPct setTitle:@"% MÁU THẤP" forState:UIControlStateNormal];
        [self.btnAimElsuLowHp setTitle:@"MÁU THẤP NHẤT" forState:UIControlStateNormal];
        [self.btnAimElsuNearAim setTitle:@"GẦN TIA NGẮM" forState:UIControlStateNormal];
        [self.btnAimRangeLine setTitle:@"LINE AIM TRONG TẦM CHIÊU" forState:UIControlStateNormal];
        [self.btnResetMap setTitle:@"ĐẶT LẠI MAP" forState:UIControlStateNormal];
        [self.btnResetAll setTitle:@"MẶC ĐỊNH" forState:UIControlStateNormal];

        if (self.sliderArcticOrbHp) self.sliderArcticOrbHp.name = @"MÁU BĂNG SƯƠNG";
        if (self.sliderCamZoom) self.sliderCamZoom.name = @"ZOOM CAM";
        if (self.sliderMapX) self.sliderMapX.name = @"MAP X";
        if (self.sliderMapY) self.sliderMapY.name = @"MAP Y";
    } else {
        if (self.headerEsp) self.headerEsp.text = @"ESP OVERLAY";
        if (self.headerMinimap) self.headerMinimap.text = @"MINIMAP ALIGNMENT";
        if (self.headerAimElsu) self.headerAimElsu.text = @"AIMBOT ELSU S2";
        if (self.headerAimOptions) self.headerAimOptions.text = @"TARGET SELECTION";
        if (self.headerMisc) self.headerMisc.text = @"UTILITY & SMITE";
        if (self.headerCamera) self.headerCamera.text = @"CAMERA & SYSTEM";
        if (self.sloganLabel) self.sloganLabel.text = @"DARKSWORD KERNEL • ENJOY THE GAME ;)";

        [self.btnShowEnemies setTitle:@"ENABLE ESP" forState:UIControlStateNormal];
        [self.btnEspMinimap setTitle:@"DRAW MINIMAP" forState:UIControlStateNormal];
        [self.btnShowSummoner setTitle:@"SUMMONER" forState:UIControlStateNormal];
        [self.btnEspHealth setTitle:@"HEALTH" forState:UIControlStateNormal];
        [self.btnEspHeroIcon setTitle:@"HERO ICON" forState:UIControlStateNormal];
        [self.btnEspCooldowns setTitle:@"COOLDOWNS" forState:UIControlStateNormal];
        [self.btnEspMonsters setTitle:@"MONSTER ESP" forState:UIControlStateNormal];
        [self.btnEspMinimapMonsters setTitle:@"MINIMAP MOB" forState:UIControlStateNormal];
        [self.btnEspHideInSight setTitle:@"HIDE IN SIGHT" forState:UIControlStateNormal];
        [self.btnAutoSmite setTitle:@"AUTO SMITE" forState:UIControlStateNormal];
        [self.btnBossOnly setTitle:@"BOSS ONLY" forState:UIControlStateNormal];
        [self.btnAutoExecute setTitle:@"AUTO EXECUTE" forState:UIControlStateNormal];
        [self.btnAutoArcticOrb setTitle:@"AUTO ARCTIC ORB" forState:UIControlStateNormal];
        [self.btnStreamerMode setTitle:@"STREAMER MODE" forState:UIControlStateNormal];
        [self.btnReportCheck setTitle:@"REPORT CHECK" forState:UIControlStateNormal];
        [self.btnCamZoom setTitle:@"CAMERA ZOOM" forState:UIControlStateNormal];
        [self.btnAimElsu setTitle:@"AIMBOT" forState:UIControlStateNormal];
        [self.btnAimPredict setTitle:@"AIM PREDICT" forState:UIControlStateNormal];
        [self.btnAimElsuLowPct setTitle:@"LOWEST % HP" forState:UIControlStateNormal];
        [self.btnAimElsuLowHp setTitle:@"LOWEST HP" forState:UIControlStateNormal];
        [self.btnAimElsuNearAim setTitle:@"NEAREST AIM" forState:UIControlStateNormal];
        [self.btnAimRangeLine setTitle:@"RANGE AIM LINE" forState:UIControlStateNormal];
        [self.btnResetMap setTitle:@"RESET MAP" forState:UIControlStateNormal];
        [self.btnResetAll setTitle:@"RESET ALL" forState:UIControlStateNormal];

        if (self.sliderArcticOrbHp) self.sliderArcticOrbHp.name = @"ORB HP %";
        if (self.sliderCamZoom) self.sliderCamZoom.name = @"CAM ZOOM";
        if (self.sliderMapX) self.sliderMapX.name = @"MINIMAP X";
        if (self.sliderMapY) self.sliderMapY.name = @"MINIMAP Y";
    }
    [self refreshAimTargetDropdownTitle];
    [self refreshReportCheckUI];
}

- (void)resetToDefaults {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:kDSHostedShowEnemiesEnabledKey];
    [defaults setBool:YES forKey:kDSHostedShowSummonerEnabledKey];
    [defaults setBool:YES forKey:kDSHostedEspMinimapEnabledKey];
    [defaults setBool:YES forKey:kDSHostedEspHealthEnabledKey];
    [defaults setBool:YES forKey:kDSHostedEspHeroIconEnabledKey];
    [defaults setBool:YES forKey:kDSHostedEspCooldownsEnabledKey];
    [defaults setBool:YES forKey:kDSHostedEspMonstersEnabledKey];
    [defaults setBool:YES forKey:kDSHostedEspMinimapMonstersEnabledKey];
    [defaults setBool:YES forKey:kDSHostedEspHideInSightEnabledKey];
    [defaults setBool:NO forKey:kDSHostedAutoSmiteEnabledKey];
    [defaults setBool:NO forKey:kDSHostedAutoSmiteObjectivesOnlyKey];
    [defaults setBool:NO forKey:kDSHostedAutoExecuteEnabledKey];
    [defaults setBool:NO forKey:kDSHostedStreamerModeEnabledKey];
    [defaults setBool:NO forKey:kDSHostedReportCheckEnabledKey];
    [defaults setBool:NO forKey:kDSHostedAutoArcticOrbEnabledKey];
    [defaults setDouble:kDSHostedAutoArcticOrbHpDefault forKey:kDSHostedAutoArcticOrbHpPctKey];
    [defaults setBool:NO forKey:kDSHostedAimElsuEnabledKey];
    [defaults setBool:YES forKey:kDSHostedAimElsuPredictEnabledKey];
    [defaults setBool:YES forKey:kDSHostedAimElsuRangeLineEnabledKey];
    [defaults setInteger:kDSLQAimElsuTargetModeDefault forKey:kDSHostedAimElsuTargetModeKey];
    [defaults setBool:NO forKey:kDSHostedCamZoomEnabledKey];
    [defaults setDouble:1.0 forKey:kDSHostedCamZoomValueKey];

    self.btnShowEnemies.on = YES;
    self.btnEspMinimap.on = YES;
    self.btnShowSummoner.on = YES;
    self.btnEspHealth.on = YES;
    self.btnEspHeroIcon.on = YES;
    self.btnEspCooldowns.on = YES;
    self.btnEspMonsters.on = YES;
    self.btnEspMinimapMonsters.on = YES;
    self.btnEspHideInSight.on = YES;
    self.btnAutoSmite.on = NO;
    self.btnBossOnly.on = NO;
    self.btnAutoExecute.on = NO;
    self.btnStreamerMode.on = NO;
    self.btnReportCheck.on = NO;
    self.btnAutoArcticOrb.on = NO;
    [self.sliderArcticOrbHp setSliderValue:kDSHostedAutoArcticOrbHpDefault];
    self.btnCamZoom.on = NO;
    self.btnAimElsu.on = NO;
    self.btnAimPredict.on = YES;
    self.btnAimRangeLine.on = YES;
    self.btnAimElsuLowPct.on = NO;
    self.btnAimElsuLowHp.on = NO;
    self.btnAimElsuNearAim.on = NO;
    [self refreshAimTargetDropdownTitle];
    [self.sliderCamZoom setSliderValue:1.0f];
    [self.sliderMapX setSliderValue:0.0f];
    [self.sliderMapY setSliderValue:0.0f];

    ds_lq_show_enemies_set(true);
    ds_lq_show_summoner_set(true);
    ds_lq_esp_minimap_set(true);
    ds_lq_esp_health_set(true);
    ds_lq_esp_hero_icon_set(true);
    ds_lq_esp_cooldowns_set(true);
    ds_lq_esp_monsters_set(true);
    ds_lq_esp_minimap_monsters_set(true);
    ds_lq_esp_hide_in_sight_set(true);
    ds_lq_auto_smite_set(false);
    ds_lq_auto_smite_objectives_only_set(false);
    ds_lq_auto_execute_set(false);
    ds_lq_streamer_mode_set(false);
    ds_lq_report_check_set(false);
    ds_lq_auto_arctic_orb_set(false, kDSHostedAutoArcticOrbHpDefault);
    [self refreshReportCheckUI];
    ds_lq_aim_elsu_set(false);
    ds_lq_aim_elsu_predict_set(true);
    ds_lq_aim_elsu_range_line_set(true);
    ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeDefault);
    ds_lq_camera_zoom_set(false, 1.0f);
    ds_hosted_minimap_set_offset(CGPointZero);
    ds_hosted_apply_lq();
}

- (void)updateRadarWithPlayers:(nullable const void *)players count:(int)count {
    (void)players;
    (void)count;
}

#pragma mark - Open / Close (Liquid Glass spring animation)

- (void)controllview {
    [self.haptic impactOccurred];
    self.asize = YES;
    self.isShowMenu = YES;
    g_hostedMenuExpanded = YES;

    CGFloat maxW = self.superview ? self.superview.bounds.size.width : [UIScreen mainScreen].bounds.size.width;
    CGFloat maxH = self.superview ? self.superview.bounds.size.height : [UIScreen mainScreen].bounds.size.height;
    if (maxW < maxH) { CGFloat tmp = maxW; maxW = maxH; maxH = tmp; }
    CGFloat targetW = MIN(kMadnessPanelW, maxW - 20.0f);
    CGFloat targetH = MIN(kMadnessPanelH, maxH - 20.0f);

    CGRect pf = self.panel.frame;
    if (pf.origin.x + targetW > maxW) pf.origin.x = MAX(10.0f, maxW - targetW - 10.0f);
    if (pf.origin.y + targetH > maxH) pf.origin.y = MAX(10.0f, maxH - targetH - 10.0f);

    self.glassBlurView.hidden = NO;
    self.glassTintView.hidden = NO;
    self.glassTopSpecular.hidden = NO;
    self.titleBox.hidden = NO;
    self.clockLabel.hidden = NO;
    self.batteryLabel.hidden = NO;
    self.sloganLabel.hidden = NO;
    self.sidebarView.hidden = NO;
    self.sidebarDivider.hidden = NO;
    self.scroll.hidden = NO;

    self.panel.backgroundColor = UIColor.clearColor;
    self.panel.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.34].CGColor;
    self.panel.layer.borderWidth = 1.1;
    self.panel.layer.cornerRadius = 22.0;
    self.panel.layer.cornerCurve = kCACornerCurveContinuous;

    self.handle.frame = CGRectMake(8, 6, 26, 26);
    self.handle.layer.cornerRadius = 13.0;
    self.handleIcon.frame = self.handle.bounds;
    self.handleIcon.image = [UIImage systemImageNamed:@"xmark"
                                    withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:11.0
                                                                                                      weight:UIImageSymbolWeightBold]];

    self.titleBox.frame = CGRectMake(40, 6, targetW - 48, 26);
    const CGFloat maxRight = self.titleBox.bounds.size.width - 8.0f;
    const CGFloat chipGap = 6.0f;
    const CGFloat wEng = 28.0f, wVie = 26.0f, wContact = 56.0f;
    const CGFloat wHandle = 54.0f, wKernel = 112.0f;

    CGFloat cursor = 118.0f;

    BOOL showLang = (cursor + wEng + 3.0f + wVie <= maxRight);
    self.btnEng.hidden = !showLang;
    self.btnVie.hidden = !showLang;
    if (showLang) {
        self.btnEng.frame = CGRectMake(cursor, 4, wEng, 18);
        self.btnVie.frame = CGRectMake(cursor + wEng + 3.0f, 4, wVie, 18);
        cursor += wEng + 3.0f + wVie + chipGap;
    }

    BOOL showContact = showLang && (cursor + wContact <= maxRight);
    self.contactBtn.hidden = !showContact;
    if (showContact) {
        self.contactBtn.frame = CGRectMake(cursor, 4, wContact, 18);
        cursor += wContact + chipGap;
    }

    BOOL showHandle = showContact && (cursor + wHandle <= maxRight);
    self.handleMajed.hidden = !showHandle;
    if (showHandle) {
        self.handleMajed.frame = CGRectMake(cursor, 4, wHandle, 18);
        cursor += wHandle + chipGap;
    }

    BOOL showKernel = showHandle && (cursor + wKernel <= maxRight);
    self.handleChan.hidden = !showKernel;
    if (showKernel) {
        self.handleChan.frame = CGRectMake(maxRight - wKernel, 4, wKernel, 18);
        self.handleChan.textAlignment = NSTextAlignmentRight;
    }

    CGFloat sideW = [self currentSidebarWidth];
    CGFloat contentX = sideW + 14.0f;
    CGFloat contentW = targetW - contentX - 8.0f;
    CGFloat bodyH = targetH - kMadnessHeaderH - 8.0f;

    [UIView animateWithDuration:0.30
                          delay:0
         usingSpringWithDamping:0.82
          initialSpringVelocity:0.5
                        options:UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.panel.frame = CGRectMake(pf.origin.x, pf.origin.y, targetW, targetH);
        self.glassTopSpecular.frame = CGRectMake(24, 0.5, targetW - 48, 1.0);
        self.sloganLabel.frame = CGRectMake(200, 35, MAX(100, targetW - 212), 14);
        self.sidebarView.frame = CGRectMake(8, kMadnessHeaderH, sideW, bodyH);
        self.sidebarDivider.frame = CGRectMake(sideW + 11.0f, kMadnessHeaderH + 6.0f, 0.8f, MAX(20, bodyH - 12.0f));
        self.sidebarToggleBtn.frame = CGRectMake(6, bodyH - 34.0f, sideW - 12.0f, 28.0f);
        self.scroll.frame = CGRectMake(contentX, kMadnessHeaderH, contentW, bodyH);
        [self layoutTabPagesForWidth:contentW];
    } completion:nil];

    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.glassAmbientGlow.frame = CGRectMake(0, 0, targetW, targetH);
    self.glassSheenLayer.frame = CGRectMake(0, 0, targetW, targetH);
    [CATransaction commit];

    [self applySidebarStateAnimated:NO];
    [self selectTabIndex:self.selectedTabIndex animated:NO];
}

- (void)controllview1 {
    [self.haptic impactOccurred];
    self.asize = NO;
    self.isShowMenu = NO;
    g_hostedMenuExpanded = NO;

    CGRect pf = self.panel.frame;
    self.glassBlurView.hidden = YES;
    self.glassTintView.hidden = YES;
    self.glassTopSpecular.hidden = YES;
    self.scroll.hidden = YES;
    self.sidebarView.hidden = YES;
    self.sidebarDivider.hidden = YES;
    self.clockLabel.hidden = YES;
    self.batteryLabel.hidden = YES;
    self.sloganLabel.hidden = YES;

    self.titleBox.hidden = YES;
    self.btnEng.hidden = YES;
    self.btnVie.hidden = YES;
    self.contactBtn.hidden = YES;
    self.handleMajed.hidden = YES;
    self.handleChan.hidden = YES;

    self.panel.backgroundColor = UIColor.clearColor;
    self.panel.layer.borderWidth = 0.0;
    self.panel.layer.cornerRadius = 16.0;

    [UIView animateWithDuration:0.22
                          delay:0
                        options:UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionAllowUserInteraction
                     animations:^{
        self.panel.frame = CGRectMake(pf.origin.x, pf.origin.y, 32, 32);
        self.handle.frame = CGRectMake(2, 2, 28, 28);
        self.handle.layer.cornerRadius = 14.0;
        self.handleIcon.frame = self.handle.bounds;
    } completion:nil];

    self.handleIcon.image = [UIImage systemImageNamed:@"chevron.right"
                                    withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:12.0
                                                                                                      weight:UIImageSymbolWeightBold]];
}

- (void)titleBoxTapped:(UITapGestureRecognizer *)gr {
    (void)gr;
    if (!self.asize) {
        [self controllview];
    }
}

- (void)handleTapped:(UIButton *)sender {
    (void)sender;
    if (self.asize) [self controllview1]; else [self controllview];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)gr {
    if (gr.state != UIGestureRecognizerStateBegan) return;
    if (self.asize) [self controllview1]; else [self controllview];
}

#pragma mark - UIGestureRecognizerDelegate & Pan Dragging

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer shouldReceiveTouch:(UITouch *)touch {
    if (gestureRecognizer == self.panGesture || gestureRecognizer == self.titlePan) {
        if (!self.asize) return YES;
        if ([touch.view isDescendantOfView:self.handle]) return NO;
        if ([touch.view isDescendantOfView:self.contactBtn]) return NO;
        if ([touch.view isDescendantOfView:self.btnEng] || [touch.view isDescendantOfView:self.btnVie]) return NO;
        CGPoint loc = [touch locationInView:self.panel];
        return loc.y < kMadnessHeaderH;
    }
    return YES;
}

- (void)handlePanelPan:(UIPanGestureRecognizer *)pan {
    UIView *superView = self.panel.superview ?: self;
    CGPoint translation = [pan translationInView:superView];
    CGPoint c = self.panel.center;
    c.x += translation.x;
    c.y += translation.y;

    CGFloat halfW = self.panel.bounds.size.width * 0.5f;
    CGFloat halfH = self.panel.bounds.size.height * 0.5f;
    CGFloat maxW = superView.bounds.size.width;
    CGFloat maxH = superView.bounds.size.height;
    if (maxW > 100 && maxH > 100) {
        c.x = MIN(MAX(c.x, halfW), maxW - halfW);
        c.y = MIN(MAX(c.y, halfH), maxH - halfH);
    }
    self.panel.center = c;
    [pan setTranslation:CGPointZero inView:superView];

    if (pan.state == UIGestureRecognizerStateEnded || pan.state == UIGestureRecognizerStateCancelled) {
        [NSUserDefaults.standardUserDefaults setDouble:c.x forKey:@"madness_menu_x"];
        [NSUserDefaults.standardUserDefaults setDouble:c.y forKey:@"madness_menu_y"];
    }
}

#pragma mark - Preview hooks

- (void)previewResetUIState { [self resetToDefaults]; }
- (void)previewOpen { [self controllview]; }
- (void)previewClose { [self controllview1]; }
- (void)previewSelectTab:(NSUInteger)index { [self selectTabIndex:index animated:NO]; }
- (void)previewLongPressToggle { if (self.asize) [self controllview1]; else [self controllview]; }
- (void)previewNudgePanel:(CGPoint)delta {
    CGPoint c = self.panel.center;
    self.panel.center = CGPointMake(c.x + delta.x, c.y + delta.y);
}
- (UIView *)menuPanel { return self.panel; }
- (id)previewPageSwitch { return self.sidebarView; }
- (UIScrollView *)previewScroll { return self.scroll; }
- (void)previewSetScrollOffset:(CGPoint)o { self.scroll.contentOffset = o; }
- (void)previewToggleFirstButton {
    [self.btnShowEnemies sendActionsForControlEvents:UIControlEventTouchUpInside];
}
- (void)previewNudgeSlider {
    [self.sliderCamZoom setSliderValue:2.5f];
}

- (void)scrollViewDidScroll:(UIScrollView *)scrollView {
    if (fabs(scrollView.contentOffset.x) > 0.05) {
        scrollView.contentOffset = CGPointMake(0, scrollView.contentOffset.y);
    }
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (hit == self) return nil;
    return hit;
}

+ (instancetype)attachToWindow:(UIWindow *)window {
    for (UIView *sub in window.subviews) {
        if ([sub isKindOfClass:[MadnessMenuView class]]) return (MadnessMenuView *)sub;
    }
    MadnessMenuView *v = [[MadnessMenuView alloc] initWithFrame:window.bounds];
    v.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [window addSubview:v];
    return v;
}
- (void)loadMenu {}

@end
