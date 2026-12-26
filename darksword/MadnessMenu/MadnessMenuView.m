#import "MadnessMenuView.h"
#import "MADSW.h"
#import "MenuWidgets.h"
#import "MadnessMascotData.h"
#import <QuartzCore/QuartzCore.h>
#import "DSTheme.h"

static const CGFloat kMadnessPanelW = 500.0f;
static const CGFloat kMadnessPanelH = 260.0f;

@interface MadnessMenuView () <UIScrollViewDelegate, UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIButton *panel;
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

// Scrolling & toggling
@property (nonatomic, strong) UIScrollView *scroll;
@property (nonatomic, strong) UIButton *handle;
@property (nonatomic, strong) UIImageView *handleIcon;
@property (nonatomic, strong) UITapGestureRecognizer *handleTap;
@property (nonatomic, strong) UILongPressGestureRecognizer *handleLong;
@property (nonatomic, strong) NSDateFormatter *ttime;
@property (nonatomic, strong) NSTimer *clockTimer;

@property (nonatomic, strong) UIButton *dragMap;
@property (nonatomic) BOOL asize;
@property (nonatomic, strong) UIImpactFeedbackGenerator *haptic;

// DarkLQ live widgets
@property (nonatomic, strong) UILabel *headerEsp;
@property (nonatomic, strong) MenuToggleButton *btnShowEnemies;
@property (nonatomic, strong) MenuToggleButton *btnShowSummoner;
@property (nonatomic, strong) MenuToggleButton *btnAutoSmite;
@property (nonatomic, strong) MenuToggleButton *btnBossOnly;

@property (nonatomic, strong) UILabel *headerAimElsu;
@property (nonatomic, strong) MenuToggleButton *btnAimElsu;
@property (nonatomic, strong) MenuToggleButton *btnAimElsuLowPct;
@property (nonatomic, strong) MenuToggleButton *btnAimElsuLowHp;

@property (nonatomic, strong) UILabel *headerSettings;
@property (nonatomic, strong) MenuToggleButton *btnCamZoom;
@property (nonatomic, strong) MenuToggleButton *btnResetMap;
@property (nonatomic, strong) MenuToggleButton *btnResetAll;
@property (nonatomic, strong) MenuSliderRow *sliderCamZoom;
@property (nonatomic, strong) MenuSliderRow *sliderMapX;
@property (nonatomic, strong) MenuSliderRow *sliderMapY;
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

    BOOL showEnemies = [defaults boolForKey:kDSHostedShowEnemiesEnabledKey];
    BOOL showSummoner = [defaults boolForKey:kDSHostedShowSummonerEnabledKey];
    BOOL autoSmite = [defaults boolForKey:kDSHostedAutoSmiteEnabledKey];
    BOOL bossOnly = [defaults boolForKey:kDSHostedAutoSmiteObjectivesOnlyKey];
    BOOL aimElsu = [defaults boolForKey:kDSHostedAimElsuEnabledKey];
    int32_t aimElsuMode = (int32_t)[defaults integerForKey:kDSHostedAimElsuTargetModeKey];
    BOOL camEnabled = [defaults boolForKey:kDSHostedCamZoomEnabledKey];
    id storedZoom = [defaults objectForKey:kDSHostedCamZoomValueKey];
    float initialZoom = storedZoom ? (float)[storedZoom doubleValue] : 1.0f;
    if (!isfinite(initialZoom)) initialZoom = 1.0f;
    initialZoom = fminf(fmaxf(initialZoom, kDSHostedCamZoomMin), kDSHostedCamZoomMax);

    ds_lq_show_enemies_set(showEnemies);
    ds_lq_show_summoner_set(showSummoner);
    ds_lq_auto_smite_set(autoSmite);
    ds_lq_auto_smite_objectives_only_set(bossOnly);
    ds_lq_aim_elsu_set(aimElsu);
    ds_lq_aim_elsu_target_mode_set(aimElsuMode);
    ds_lq_camera_zoom_set(camEnabled, initialZoom);

    [self buildChrome];
    [self buildHorizontalContent];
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

- (UILabel *)addSectionHeader:(NSString *)title atY:(CGFloat)y {
    UILabel *chev = [[UILabel alloc] initWithFrame:CGRectMake(12, y - 1, 15, 18)];
    chev.text = @"⋗";
    chev.textColor = UIColor.yellowColor;
    chev.font = [UIFont boldSystemFontOfSize:25.0];
    chev.textAlignment = NSTextAlignmentCenter;
    [self.scroll addSubview:chev];

    UILabel *tit = [[UILabel alloc] initWithFrame:CGRectMake(30, y, 260, 18)];
    tit.text = title;
    tit.textColor = UIColor.whiteColor;
    tit.font = [UIFont boldSystemFontOfSize:12.0];
    tit.textAlignment = NSTextAlignmentLeft;
    [self.scroll addSubview:tit];
    return tit;
}

#pragma mark - Chrome (Header & Panels)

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

    // Panel container: start collapsed as compact circle (30 x 30)
    self.panel = [UIButton buttonWithType:UIButtonTypeCustom];
    self.panel.frame = CGRectMake(startX, startY, 30, 30);
    self.panel.backgroundColor = UIColor.clearColor;
    self.panel.layer.cornerRadius = 15.0;
    self.panel.layer.cornerCurve = kCACornerCurveContinuous;
    self.panel.clipsToBounds = YES;
    [self addSubview:self.panel];

    self.panGesture = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelPan:)];
    self.panGesture.delegate = self;
    self.panGesture.cancelsTouchesInView = NO;
    [self.panel addGestureRecognizer:self.panGesture];

    // Collapse / Expand handle button (centered inside 30x30)
    self.handle = [UIButton buttonWithType:UIButtonTypeCustom];
    self.handle.frame = CGRectMake(3, 3, 24, 24);
    self.handle.backgroundColor = MADBlack50();
    self.handle.layer.cornerRadius = 12.0;
    self.handle.layer.masksToBounds = YES;
    self.handle.layer.borderWidth = 1.0;
    self.handle.layer.borderColor = UIColor.darkGrayColor.CGColor;
    [self.panel addSubview:self.handle];

    self.handleTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTapped:)];
    [self.handleTap requireGestureRecognizerToFail:self.panGesture];
    [self.handle addGestureRecognizer:self.handleTap];
    self.handleLong = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
    self.handleLong.minimumPressDuration = 0.5;
    [self.handle addGestureRecognizer:self.handleLong];

    self.handleIcon = [[UIImageView alloc] initWithFrame:self.handle.bounds];
    self.handleIcon.contentMode = UIViewContentModeCenter;
    self.handleIcon.tintColor = UIColor.yellowColor;
    self.handleIcon.userInteractionEnabled = NO;
    self.handleIcon.image = [UIImage systemImageNamed:@"chevron.right"
                                    withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:12.0
                                                                                                      weight:UIImageSymbolWeightBold]];
    [self.handle addSubview:self.handleIcon];

    // Top Dark Header Capsule Bar (hidden when collapsed)
    self.titleBox = [[UIView alloc] initWithFrame:CGRectMake(32, 3, 118, 24)];
    self.titleBox.backgroundColor = MADBlack50();
    self.titleBox.layer.cornerRadius = 12.0;
    self.titleBox.layer.cornerCurve = kCACornerCurveContinuous;
    self.titleBox.layer.borderColor = UIColor.darkGrayColor.CGColor;
    self.titleBox.layer.borderWidth = 1.0;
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
    self.titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(8, 3, 82, 18)];
    self.titleLabel.text = @"DARKSWORD";
    self.titleLabel.textColor = UIColor.yellowColor;
    self.titleLabel.font = [UIFont fontWithName:@"AvenirNextCondensed-HeavyItalic" size:12.0]
                           ?: [UIFont boldSystemFontOfSize:12.0];
    self.titleLabel.textAlignment = NSTextAlignmentLeft;
    self.titleLabel.lineBreakMode = NSLineBreakByClipping;
    self.titleLabel.numberOfLines = 1;
    self.titleLabel.userInteractionEnabled = NO;
    [self.titleBox addSubview:self.titleLabel];

    // 2. Mascot icon
    self.mascotView = [[UIImageView alloc] initWithFrame:CGRectMake(92, 1, 22, 22)];
    self.mascotView.image = MadnessMascotImage();
    self.mascotView.contentMode = UIViewContentModeScaleAspectFit;
    self.mascotView.userInteractionEnabled = NO;
    [self.titleBox addSubview:self.mascotView];

    // 3. Language Selector: [ ENG ] [ VIE ]
    self.btnEng = [UIButton buttonWithType:UIButtonTypeCustom];
    self.btnEng.frame = CGRectMake(120, 3, 30, 18);
    self.btnEng.layer.cornerRadius = 4.5;
    self.btnEng.clipsToBounds = YES;
    [self.btnEng setTitle:@"ENG" forState:UIControlStateNormal];
    self.btnEng.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
    [self.btnEng addTarget:self action:@selector(selectEng) forControlEvents:UIControlEventTouchUpInside];
    self.btnEng.hidden = YES;
    [self.titleBox addSubview:self.btnEng];

    self.btnVie = [UIButton buttonWithType:UIButtonTypeCustom];
    self.btnVie.frame = CGRectMake(154, 3, 28, 18);
    self.btnVie.layer.cornerRadius = 4.5;
    self.btnVie.clipsToBounds = YES;
    [self.btnVie setTitle:@"VIE" forState:UIControlStateNormal];
    self.btnVie.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
    [self.btnVie addTarget:self action:@selector(selectVie) forControlEvents:UIControlEventTouchUpInside];
    self.btnVie.hidden = YES;
    [self.titleBox addSubview:self.btnVie];

    // 4. Contact button: [ Dũng Lê ]
    self.contactBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    self.contactBtn.frame = CGRectMake(188, 3, 56, 18);
    self.contactBtn.backgroundColor = UIColor.yellowColor;
    self.contactBtn.layer.cornerRadius = 9.0;
    self.contactBtn.clipsToBounds = YES;
    [self.contactBtn setTitle:@"Dũng Lê" forState:UIControlStateNormal];
    [self.contactBtn setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
    self.contactBtn.titleLabel.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightMedium];
    [self.contactBtn addTarget:self action:@selector(contactTapped) forControlEvents:UIControlEventTouchUpInside];
    self.contactBtn.hidden = YES;
    [self.titleBox addSubview:self.contactBtn];

    // 5. Handles
    self.handleMajed = [[UILabel alloc] initWithFrame:CGRectMake(250, 3, 72, 18)];
    self.handleMajed.text = @"Dũng Lê";
    self.handleMajed.textColor = UIColor.whiteColor;
    self.handleMajed.font = [UIFont systemFontOfSize:9.5 weight:UIFontWeightRegular];
    self.handleMajed.textAlignment = NSTextAlignmentLeft;
    self.handleMajed.hidden = YES;
    [self.titleBox addSubview:self.handleMajed];

    self.handleChan = [[UILabel alloc] initWithFrame:CGRectMake(328, 3, 130, 18)];
    self.handleChan.text = @"DARKLQ~KERNEL";
    self.handleChan.textColor = [UIColor colorWithWhite:0.85 alpha:1.0];
    self.handleChan.font = [UIFont systemFontOfSize:8.5 weight:UIFontWeightRegular];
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
    self.clockLabel = [[UILabel alloc] initWithFrame:CGRectMake(36, 31, 140, 16)];
    self.clockLabel.backgroundColor = UIColor.clearColor;
    self.clockLabel.textColor = UIColor.whiteColor;
    self.clockLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightRegular];
    self.clockLabel.textAlignment = NSTextAlignmentLeft;
    self.clockLabel.userInteractionEnabled = NO;
    self.clockLabel.hidden = YES;
    [self.panel addSubview:self.clockLabel];

    self.batteryLabel = [[UILabel alloc] initWithFrame:CGRectMake(180, 31, 26, 16)];
    self.batteryLabel.backgroundColor = UIColor.clearColor;
    self.batteryLabel.textColor = UIColor.yellowColor;
    self.batteryLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
    self.batteryLabel.textAlignment = NSTextAlignmentLeft;
    self.batteryLabel.userInteractionEnabled = NO;
    self.batteryLabel.hidden = YES;
    [self.panel addSubview:self.batteryLabel];

    self.sloganLabel = [[UILabel alloc] initWithFrame:CGRectMake(210, 31, 280, 16)];
    self.sloganLabel.backgroundColor = UIColor.clearColor;
    self.sloganLabel.text = @"DARKSWORD KERNEL • CHÚC BẠN CHƠI VUI VẺ ;)";
    self.sloganLabel.textColor = UIColor.yellowColor;
    self.sloganLabel.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightMedium];
    self.sloganLabel.textAlignment = NSTextAlignmentRight;
    self.sloganLabel.userInteractionEnabled = NO;
    self.sloganLabel.hidden = YES;
    [self.panel addSubview:self.sloganLabel];

    // Content Scroll View
    self.scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 50, kMadnessPanelW, kMadnessPanelH - 50)];
    self.scroll.contentSize = CGSizeMake(kMadnessPanelW, 200);
    self.scroll.alwaysBounceHorizontal = YES;
    self.scroll.showsHorizontalScrollIndicator = YES;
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

#pragma mark - Clock & Contact

- (void)startClock {
    [UIDevice currentDevice].batteryMonitoringEnabled = YES;
    [self tickClock];
    self.clockTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 target:self selector:@selector(tickClock) userInfo:nil repeats:YES];
}

- (void)tickClock {
    NSString *ds = [self.ttime stringFromDate:[NSDate date]];
    self.clockLabel.text = ds ?: @"";
    float lvl = [UIDevice currentDevice].batteryLevel;
    if (lvl < 0) lvl = 1.0f;
    self.batteryLabel.text = [NSString stringWithFormat:@"%0.0f", lvl * 100.0];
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
    if (isVie) {
        self.btnVie.backgroundColor = UIColor.yellowColor;
        [self.btnVie setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
        self.btnEng.backgroundColor = UIColor.clearColor;
        [self.btnEng setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    } else {
        self.btnEng.backgroundColor = UIColor.yellowColor;
        [self.btnEng setTitleColor:UIColor.blackColor forState:UIControlStateNormal];
        self.btnVie.backgroundColor = UIColor.clearColor;
        [self.btnVie setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    }
}

- (void)updateLanguage:(NSString *)lang {
    self.currentLang = lang;
    [NSUserDefaults.standardUserDefaults setObject:lang forKey:@"madness_lang"];
    [self updateLanguageDisplayOnly];

    BOOL isVie = [lang isEqualToString:@"VIE"];
    if (isVie) {
        if (self.headerEsp) self.headerEsp.text = @"BẢNG ESP LIÊN QUÂN";
        if (self.headerAimElsu) self.headerAimElsu.text = @"AIM ELSU S2";
        if (self.headerSettings) self.headerSettings.text = @"CÀI ĐẶT CAMERA & MINIMAP";
        if (self.sloganLabel) self.sloganLabel.text = @"DARKSWORD KERNEL • CHÚC BẠN CHƠI VUI VẺ ;)";

        [self.btnShowEnemies setTitle:@"HIỆN ĐỊCH" forState:UIControlStateNormal];
        [self.btnShowSummoner setTitle:@"PHỤ TRỢ" forState:UIControlStateNormal];
        [self.btnAutoSmite setTitle:@"AUTO TRỪNG TRỊ" forState:UIControlStateNormal];
        [self.btnBossOnly setTitle:@"CHỈ RỒNG / TÀ" forState:UIControlStateNormal];

        [self.btnAimElsu setTitle:@"AIM ELSU S2" forState:UIControlStateNormal];
        [self.btnAimElsuLowPct setTitle:@"% MÁU THẤP" forState:UIControlStateNormal];
        [self.btnAimElsuLowHp setTitle:@"MÁU THẤP NHẤT" forState:UIControlStateNormal];

        [self.btnCamZoom setTitle:@"CAM XA" forState:UIControlStateNormal];
        [self.btnResetMap setTitle:@"ĐẶT LẠI MAP" forState:UIControlStateNormal];
        [self.btnResetAll setTitle:@"MẶC ĐỊNH" forState:UIControlStateNormal];

        if (self.sliderCamZoom) self.sliderCamZoom.name = @"ZOOM CAM";
        if (self.sliderMapX) self.sliderMapX.name = @"MAP X";
        if (self.sliderMapY) self.sliderMapY.name = @"MAP Y";
    } else {
        if (self.headerEsp) self.headerEsp.text = @"ESP PANEL";
        if (self.headerAimElsu) self.headerAimElsu.text = @"AIM ELSU S2";
        if (self.headerSettings) self.headerSettings.text = @"CAMERA & MINIMAP SETTINGS";
        if (self.sloganLabel) self.sloganLabel.text = @"DARKSWORD KERNEL • ENJOY THE GAME ;)";

        [self.btnShowEnemies setTitle:@"SHOW ENEMIES" forState:UIControlStateNormal];
        [self.btnShowSummoner setTitle:@"SUMMONER" forState:UIControlStateNormal];
        [self.btnAutoSmite setTitle:@"AUTO SMITE" forState:UIControlStateNormal];
        [self.btnBossOnly setTitle:@"BOSS ONLY" forState:UIControlStateNormal];

        [self.btnAimElsu setTitle:@"AIM ELSU S2" forState:UIControlStateNormal];
        [self.btnAimElsuLowPct setTitle:@"LOWEST % HP" forState:UIControlStateNormal];
        [self.btnAimElsuLowHp setTitle:@"LOWEST HP" forState:UIControlStateNormal];

        [self.btnCamZoom setTitle:@"CAMERA ZOOM" forState:UIControlStateNormal];
        [self.btnResetMap setTitle:@"RESET MAP" forState:UIControlStateNormal];
        [self.btnResetAll setTitle:@"RESET ALL" forState:UIControlStateNormal];

        if (self.sliderCamZoom) self.sliderCamZoom.name = @"CAM ZOOM";
        if (self.sliderMapX) self.sliderMapX.name = @"MINIMAP X";
        if (self.sliderMapY) self.sliderMapY.name = @"MINIMAP Y";
    }
}

#pragma mark - Horizontal Content Grid (4 Columns x Authentic Buttons)

- (void)buildHorizontalContent {
    __weak typeof(self) weakSelf = self;
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;

    const CGFloat colW = 110.0f;
    const CGFloat colGap = 12.0f;
    const CGFloat startX = 12.0f;
    const CGFloat btnH = 20.0f;

    CGFloat x0 = startX + 0 * (colW + colGap); // 12
    CGFloat x1 = startX + 1 * (colW + colGap); // 134
    CGFloat x2 = startX + 2 * (colW + colGap); // 256
    CGFloat x3 = startX + 3 * (colW + colGap); // 378

    // =========================================================================
    // SECTION 1: > ESP PANEL
    // =========================================================================
    self.headerEsp = [self addSectionHeader:@"BẢNG ESP LIÊN QUÂN" atY:4.0];

    self.btnShowEnemies = [self btn:@"HIỆN ĐỊCH" frame:CGRectMake(x0, 26, colW, btnH) inView:self.scroll italic:YES];
    self.btnShowEnemies.on = [defaults boolForKey:kDSHostedShowEnemiesEnabledKey];
    self.btnShowEnemies.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedShowEnemiesEnabledKey];
        ds_lq_show_enemies_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnShowSummoner = [self btn:@"PHỤ TRỢ" frame:CGRectMake(x1, 26, colW, btnH) inView:self.scroll italic:YES];
    self.btnShowSummoner.on = [defaults boolForKey:kDSHostedShowSummonerEnabledKey];
    self.btnShowSummoner.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedShowSummonerEnabledKey];
        ds_lq_show_summoner_set(isOn);
        ds_hosted_apply_lq();
    };

    self.btnAutoSmite = [self btn:@"AUTO TRỪNG TRỊ" frame:CGRectMake(x2, 26, colW, btnH) inView:self.scroll italic:YES];
    self.btnAutoSmite.on = [defaults boolForKey:kDSHostedAutoSmiteEnabledKey];
    self.btnAutoSmite.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAutoSmiteEnabledKey];
        ds_lq_auto_smite_set(isOn);
    };

    self.btnBossOnly = [self btn:@"CHỈ RỒNG / TÀ" frame:CGRectMake(x3, 26, colW, btnH) inView:self.scroll italic:YES];
    self.btnBossOnly.on = [defaults boolForKey:kDSHostedAutoSmiteObjectivesOnlyKey];
    self.btnBossOnly.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAutoSmiteObjectivesOnlyKey];
        ds_lq_auto_smite_objectives_only_set(isOn);
    };

    // =========================================================================
    // SECTION 2: > AIM ELSU S2
    // =========================================================================
    self.headerAimElsu = [self addSectionHeader:@"AIM ELSU S2" atY:56.0];

    self.btnAimElsu = [self btn:@"AIM ELSU S2" frame:CGRectMake(x0, 78, colW, btnH) inView:self.scroll italic:YES];
    self.btnAimElsu.on = [defaults boolForKey:kDSHostedAimElsuEnabledKey];
    self.btnAimElsu.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedAimElsuEnabledKey];
        ds_lq_aim_elsu_set(isOn);
    };

    int32_t aimElsuMode = (int32_t)[defaults integerForKey:kDSHostedAimElsuTargetModeKey];
    self.btnAimElsuLowPct = [self btn:@"% MÁU THẤP" frame:CGRectMake(x1, 78, colW, btnH) inView:self.scroll italic:YES];
    self.btnAimElsuLowPct.on = (aimElsuMode == kDSLQAimElsuTargetModeLowestHpPct);
    self.btnAimElsuLowPct.onToggle = ^(BOOL isOn) {
        if (isOn) {
            weakSelf.btnAimElsuLowHp.on = NO;
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeLowestHpPct);
        } else {
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeDefault);
        }
    };

    self.btnAimElsuLowHp = [self btn:@"MÁU THẤP NHẤT" frame:CGRectMake(x2, 78, colW, btnH) inView:self.scroll italic:YES];
    self.btnAimElsuLowHp.on = (aimElsuMode == kDSLQAimElsuTargetModeLowestHp);
    self.btnAimElsuLowHp.onToggle = ^(BOOL isOn) {
        if (isOn) {
            weakSelf.btnAimElsuLowPct.on = NO;
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeLowestHp);
        } else {
            ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeDefault);
        }
    };

    // =========================================================================
    // SECTION 3: > CAMERA & MINIMAP SETTINGS
    // =========================================================================
    self.headerSettings = [self addSectionHeader:@"CÀI ĐẶT CAMERA & MINIMAP" atY:108.0];

    self.btnCamZoom = [self btn:@"CAM XA" frame:CGRectMake(x0, 130, colW, btnH) inView:self.scroll italic:YES];
    self.btnCamZoom.on = [defaults boolForKey:kDSHostedCamZoomEnabledKey];
    self.btnCamZoom.onToggle = ^(BOOL isOn) {
        [NSUserDefaults.standardUserDefaults setBool:isOn forKey:kDSHostedCamZoomEnabledKey];
        float z = (float)[NSUserDefaults.standardUserDefaults doubleForKey:kDSHostedCamZoomValueKey];
        if (!isfinite(z) || z < kDSHostedCamZoomMin) z = kDSHostedCamZoomMin;
        ds_lq_camera_zoom_set(isOn, z);
    };

    self.btnResetMap = [self btn:@"ĐẶT LẠI MAP" frame:CGRectMake(x1, 130, colW, btnH) inView:self.scroll italic:YES];
    self.btnResetMap.on = NO;
    self.btnResetMap.onToggle = ^(BOOL isOn) {
        (void)isOn;
        weakSelf.btnResetMap.on = NO;
        ds_hosted_minimap_set_offset(CGPointZero);
        [weakSelf.sliderMapX setSliderValue:0.0f];
        [weakSelf.sliderMapY setSliderValue:0.0f];
        ds_hosted_apply_lq();
    };

    self.btnResetAll = [self btn:@"MẶC ĐỊNH" frame:CGRectMake(x2, 130, colW, btnH) inView:self.scroll italic:YES];
    self.btnResetAll.on = NO;
    self.btnResetAll.onToggle = ^(BOOL isOn) {
        (void)isOn;
        weakSelf.btnResetAll.on = NO;
        [weakSelf resetToDefaults];
    };

    id storedZoom = [defaults objectForKey:kDSHostedCamZoomValueKey];
    float initialZoom = storedZoom ? (float)[storedZoom doubleValue] : 1.0f;
    if (!isfinite(initialZoom)) initialZoom = 1.0f;
    initialZoom = fminf(fmaxf(initialZoom, kDSHostedCamZoomMin), kDSHostedCamZoomMax);

    self.sliderCamZoom = [[MenuSliderRow alloc] initWithFrame:CGRectMake(12, 160, 476, 20)
                                                          min:kDSHostedCamZoomMin
                                                          max:kDSHostedCamZoomMax
                                                        value:initialZoom
                                                         name:@"ZOOM CAM"];
    self.sliderCamZoom.displayMode = MenuSliderDisplayDecimal1;
    self.sliderCamZoom.onChange = ^(float v) {
        [NSUserDefaults.standardUserDefaults setDouble:v forKey:kDSHostedCamZoomValueKey];
        ds_lq_camera_zoom_set(weakSelf.btnCamZoom.on, v);
    };
    [self.scroll addSubview:self.sliderCamZoom];

    CGPoint minimapOffset = ds_hosted_minimap_offset();
    self.sliderMapX = [[MenuSliderRow alloc] initWithFrame:CGRectMake(12, 188, 476, 20)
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
    [self.scroll addSubview:self.sliderMapX];

    self.sliderMapY = [[MenuSliderRow alloc] initWithFrame:CGRectMake(12, 216, 476, 20)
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
    [self.scroll addSubview:self.sliderMapY];

    self.scroll.contentSize = CGSizeMake(kMadnessPanelW, 246.0f);
}

- (void)resetToDefaults {
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setBool:YES forKey:kDSHostedShowEnemiesEnabledKey];
    [defaults setBool:YES forKey:kDSHostedShowSummonerEnabledKey];
    [defaults setBool:NO forKey:kDSHostedAutoSmiteEnabledKey];
    [defaults setBool:NO forKey:kDSHostedAutoSmiteObjectivesOnlyKey];
    [defaults setBool:NO forKey:kDSHostedAimElsuEnabledKey];
    [defaults setInteger:kDSLQAimElsuTargetModeDefault forKey:kDSHostedAimElsuTargetModeKey];
    [defaults setBool:NO forKey:kDSHostedCamZoomEnabledKey];
    [defaults setDouble:1.0 forKey:kDSHostedCamZoomValueKey];

    self.btnShowEnemies.on = YES;
    self.btnShowSummoner.on = YES;
    self.btnAutoSmite.on = NO;
    self.btnBossOnly.on = NO;
    self.btnCamZoom.on = NO;
    self.btnAimElsu.on = NO;
    self.btnAimElsuLowPct.on = NO;
    self.btnAimElsuLowHp.on = NO;
    [self.sliderCamZoom setSliderValue:1.0f];
    [self.sliderMapX setSliderValue:0.0f];
    [self.sliderMapY setSliderValue:0.0f];

    ds_lq_show_enemies_set(true);
    ds_lq_show_summoner_set(true);
    ds_lq_auto_smite_set(false);
    ds_lq_auto_smite_objectives_only_set(false);
    ds_lq_aim_elsu_set(false);
    ds_lq_aim_elsu_target_mode_set(kDSLQAimElsuTargetModeDefault);
    ds_lq_camera_zoom_set(false, 1.0f);
    ds_hosted_minimap_set_offset(CGPointZero);
    ds_hosted_apply_lq();
}

- (void)updateRadarWithPlayers:(nullable const void *)players count:(int)count {
    (void)players;
    (void)count;
}

#pragma mark - Open / close (controllview order)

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

    self.panel.backgroundColor = MADPanelFill();
    self.panel.layer.borderColor = UIColor.darkGrayColor.CGColor;
    self.panel.layer.borderWidth = 1.0;
    self.panel.layer.cornerRadius = 18.0;
    self.panel.layer.cornerCurve = kCACornerCurveContinuous;

    self.handle.frame = CGRectMake(5, 4, 24, 24);
    self.handleIcon.frame = self.handle.bounds;
    self.handleIcon.image = [UIImage systemImageNamed:@"xmark"
                                    withConfiguration:[UIImageSymbolConfiguration configurationWithPointSize:11.0
                                                                                                      weight:UIImageSymbolWeightBold]];

    self.titleBox.hidden = NO;
    self.titleBox.frame = CGRectMake(34, 4, targetW - 42, 24);
    const CGFloat maxRight = self.titleBox.bounds.size.width - 8.0f;
    const CGFloat chipGap = 6.0f;
    const CGFloat wEng = 28.0f, wVie = 26.0f, wContact = 56.0f;
    const CGFloat wHandle = 54.0f, wKernel = 112.0f;

    CGFloat cursor = 118.0f;

    BOOL showLang = (cursor + wEng + 3.0f + wVie <= maxRight);
    self.btnEng.hidden = !showLang;
    self.btnVie.hidden = !showLang;
    if (showLang) {
        self.btnEng.frame = CGRectMake(cursor, 3, wEng, 18);
        self.btnVie.frame = CGRectMake(cursor + wEng + 3.0f, 3, wVie, 18);
        cursor += wEng + 3.0f + wVie + chipGap;
    }

    BOOL showContact = showLang && (cursor + wContact <= maxRight);
    self.contactBtn.hidden = !showContact;
    if (showContact) {
        self.contactBtn.frame = CGRectMake(cursor, 3, wContact, 18);
        cursor += wContact + chipGap;
    }

    BOOL showHandle = showContact && (cursor + wHandle <= maxRight);
    self.handleMajed.hidden = !showHandle;
    if (showHandle) {
        self.handleMajed.frame = CGRectMake(cursor, 3, wHandle, 18);
        cursor += wHandle + chipGap;
    }

    BOOL showKernel = showHandle && (cursor + wKernel <= maxRight);
    self.handleChan.hidden = !showKernel;
    if (showKernel) {
        self.handleChan.frame = CGRectMake(maxRight - wKernel, 3, wKernel, 18);
        self.handleChan.textAlignment = NSTextAlignmentRight;
    }

    self.clockLabel.hidden = NO;
    self.batteryLabel.hidden = NO;
    self.sloganLabel.hidden = NO;
    self.scroll.hidden = NO;

    self.panel.frame = CGRectMake(pf.origin.x, pf.origin.y, targetW, targetH);
    self.scroll.frame = CGRectMake(0, 50, targetW, targetH - 50);
    self.scroll.contentSize = CGSizeMake(MAX(kMadnessPanelW, targetW), 198.0f);
}

- (void)controllview1 {
    [self.haptic impactOccurred];
    self.asize = NO;
    self.isShowMenu = NO;
    g_hostedMenuExpanded = NO;

    CGRect pf = self.panel.frame;
    self.panel.frame = CGRectMake(pf.origin.x, pf.origin.y, 30, 30);
    self.panel.backgroundColor = UIColor.clearColor;
    self.panel.layer.borderWidth = 0.0;
    self.panel.layer.cornerRadius = 15.0;
    self.scroll.hidden = YES;
    self.clockLabel.hidden = YES;
    self.batteryLabel.hidden = YES;
    self.sloganLabel.hidden = YES;

    self.titleBox.hidden = YES;
    self.btnEng.hidden = YES;
    self.btnVie.hidden = YES;
    self.contactBtn.hidden = YES;
    self.handleMajed.hidden = YES;
    self.handleChan.hidden = YES;

    self.handle.frame = CGRectMake(3, 3, 24, 24);
    self.handleIcon.frame = self.handle.bounds;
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
        return loc.y < 50.0f;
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
- (void)previewSelectTab:(NSUInteger)index { (void)index; }
- (void)previewLongPressToggle { if (self.asize) [self controllview1]; else [self controllview]; }
- (void)previewNudgePanel:(CGPoint)delta {
    CGPoint c = self.panel.center;
    self.panel.center = CGPointMake(c.x + delta.x, c.y + delta.y);
}
- (UIView *)menuPanel { return self.panel; }
- (id)previewPageSwitch { return nil; }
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
