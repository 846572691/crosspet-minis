#ifndef MP_PIP_HOST_PRIVATE_H
#define MP_PIP_HOST_PRIVATE_H

#import <UIKit/UIKit.h>
#import "MPHostConstants.h"

// Complete private ivar inventory of MPPipHost. Included once by Pip.m after
// the feature type headers (MPHeartbeat, MPStarBoard, MPStageCell, ...) and
// before @implementation MPPipHost; feature .inc fragments share these ivars.
@interface MPPipHost : NSObject <UIGestureRecognizerDelegate> {
    __weak UIView *_field;
    MPPipActor *_actor;
    CADisplayLink *_screen;
    MPPresentationFrame *_presentationFrame; // borrowed only inside update:
    __weak UIWindow *_insetsWindow;
    CGRect _insetsBounds,_insetsEdge;
    UIEdgeInsets _frameInsets;
    double _insetsAt;
    NSInteger _refreshHz;
    NSTimer *_finder;
    NSInteger _stallCap;
    unsigned _cleanWindows;
    dispatch_source_t _pingTimer;
    double _pingMax;
    dispatch_semaphore_t _pingGate;
    MPHeartbeat _beatSample;
    UIVisualEffectView *_panel;
    UISlider *_slider,*_speed;
    UISegmentedControl *_sections;
    UIScrollView *_sheet;
    UIScrollView *_atlas;
    MPPostOfficeView *_postOffice;
    UIButton *_postReturn;
    UIView *_skyBar;
    UIButton *_atlasButton,*_projectButton,*_redrawButton;
    BOOL _retracing;
    NSArray<UIButton *> *_chartButtons;
    MPStarBoard *_skyBoard;
    UIImageView *_skyBackdrop,*_skyPet,*_meteor,*_projection;
    UILabel *_chartCaption;
    unsigned _chartBits[MPAtlasCount];
    int _chartIndex;
    double _chartEpoch,_chartNext,_projectAt;
    double _autoSkyDue;
    unsigned _skyTurn,_skyPhase;
    int _skyShow;
    BOOL _autoSky;
    int _filmFrame,_filmPage,_cometPage,_cometFrame;
    BOOL _filmRainbow,_cometRainbow,_cometStill;
    UIImageView *_comet;
    double _cometAt;
    CGPoint _cometTail[6];
    UIImageView *_celebration;
    double _celebrationAt;
    int _celebrationFrame;
    BOOL _celebrationStill;
    UIWindow *_fxWindow;
    UIViewController *_fxRoot;
    UIImageView *_fxBack,*_fxArt;
    BOOL _fxActive,_fxStill;
    int _fxKind,_fxFrame;
    double _fxAt,_fxRainDue,_fxCelebDue;
    // Bounded local world-event scheduler. It is advanced only by _screen.
    int _worldEvent;
    unsigned _worldSerial;
    double _worldNextAt,_worldCooldownUntil;
    BOOL _worldHeartRequest;
    int _worldBondSeen;
    BOOL _fxRainEnabled,_fxCelebrationEnabled,_fxMeteorEnabled,_fxFireflyEnabled,_fxHeartEnabled,_autoSkyEnabled;
    // Sending/keyboard layout transitions get a short quiet window so the
    // display link never starts a cold full-screen frame during host reflow.
    BOOL _lastEditorBusy;
    double _effectsQuietUntil;
    NSMutableDictionary<NSString *, UIImage *> *_cometFrames;
    CGRect _panoramaLaneCache,_panoramaLaneBounds,_panoramaLaneComposer,_panoramaLaneDock; CGFloat _panoramaWritingYCache; unsigned _panoramaLaneFrame; __weak UIView *_panoramaLaneSource,*_panoramaLaneEditor;
    UIView *_prefs,*_grid;
    NSArray<MPStageCell *> *_cells;
    NSInteger _pickedPage;
    NSNumber *_cacheRing[MPArtCapacity];
    NSUInteger _cacheNext;
    UILabel *_measure,*_seconds,*_spark;
    CAShapeLayer *_paws[6];
    double _pawBorn[6];
    CGPoint _pawOrigin;
    int _pawNext;
    BOOL _pawLive;
    CAShapeLayer *_cheers[10];
    CGPoint _cheerFrom;
    UILabel *_chirp;
    double _cheerAt;
    int _cheerCount;
    UIButton *_walk,*_autoButton,*_rainButton,*_mischiefButton,*_homeButton,*_homeNameButton,*_dailyMomentButton;
    NSArray<UIButton *> *_worldButtons;
    MPDailyMomentState _dailyMoment;
    NSString *_homeName;
    MPTouches _touch;
    MPBorrow *_borrow;
    MPGlyphRainView *_rain;
    MPComposerDecor *_decor;
    UIImageView *_furniture,*_diorama,*_samplePet;
    __weak UIView *_wallEditor,*_wallHint;
    int _wallRows;
    MPPanoramaView *_panorama;
    int _panoramaCut,_panoramaSky; // metadata of the installed bitmap
    MPBloomState _bloom;
    UIImageView *_garden;
    MPGardenSnapshot _gardenBuildSnapshot,_gardenReadySnapshot;
    UIImage *_gardenReadyImage;
    uint32_t _gardenBuildSerial;
    double _gardenRetryAt;
    BOOL _gardenBuildInFlight,_gardenReady;
    MPKittenState _kittenState;
    MPKittenPixels _kittenPixels;
    MPKittenPlane *_kittenView;
    UIImageView *_kittenSample;
    UIButton *_kittenButton,*_yarnButton;
    UILabel *_bondLabel;
    int _kittenBond;
    BOOL _kittenEnabled,_yarnGrab,_yarnHit;
    CGPoint _yarnPaw;
    int _kittenKicks;
    double _kittenAt,_kittenNext;
    BOOL _panoramaLight,_panoramaDark;
    UIView *_roomPane;
    UISegmentedControl *_stylePicker,*_activityPicker;
    UIButton *_lampButton,*_roomButton,*_sitButton;
    BOOL _furnished,_lightsOn,_sofaActive,_manualSeat;
    BOOL _lifeEnabled,_pickedActivity,_lifeMoved;
    UIButton *_lifeButton;
    UIImageView *_inlineScreen,*_previewScreen;
    unsigned _lifeTurn,_sampleTurn;
    double _lifeFrom,_sampleFrom,_sampleStart,_manualUntil;
    int _lifeJob,_sampleJob;
    MPHomeFrame _lifeFrame;
    UIImageView *_toyArt,*_toyLamp;
    BOOL _toyActive;
    unsigned _toyTurn; int _toyStatus; double _toyLogged;
    int _toyKind,_toyPose,_toyFace,_toyTick;
    double _toyAt,_toyFrom,_toyGoal,_toyWalk,_toyDue;
    CGRect _toyFoundCache[4],_toyScanBounds;
    unsigned _toyScanFrame;
    BOOL _toyScanValid;
    __weak UIView *_toyScanSource,*_toyScanEditor;
    int _style,_seatMode,_sampleMode,_sampleTick,_autoMode;
    double _seatAt,_sofaAfter,_seatDistance,_seatFrom,_seatWalk,_sampleEpoch,_lastSeatLift;
    MPRoute _route;
    MPBeat _beat;
    BOOL _autoVisit,_tryAssistant,_home;
    unsigned _turns;
    double _typingUntil,_visitRoof,_sparkAt,_rainNextAt;
    int _rainPercent,_mischiefPercent,_grabStreak;
    double _grabLastTime,_homeX;
    MPLife _pet;
    CGFloat _size,_gap,_inset,_startX,_grabBase,_fingerBase,_range,_roof,_anchorLeft,_safeTop;
    CGRect _composerRect;
    BOOL _mischiefActive,_mischiefRolled,_mischiefDeleted,_mischiefAutomatic;
    int _trickForce;
    double _mischiefStart,_mischiefUntil;
    __weak UIView *_mischiefView;
    CATransform3D _mischiefOriginal;
    __weak UILabel *_spit;
    NSString *_trickLine;
    CGPoint _spitFrom;
    double _spitAt,_spitVx,_spitVy,_spitSpin;
    MPFrameStats _perf;
    double _lastStamp;
    unsigned _stalls;
    unsigned _sysStalls,_unknownStalls;
    BOOL _measureContact,_measuredHome;
    double _cueRainAt,_cueExpires,_quietUntil;
    BOOL _roam,_drag,_holding,_holdMoved,_greetingDone;
    __weak UIView *_card;
    __weak UIView *_lastSource;
    __weak UIView *_dockSource;
    CGRect _dockShown,_dockBounds;
    MPStunt _stunt;
    MPReveal _gate;
    MPChatter _chat;
    MPPipBubble *_bubble;
    CGRect _lastRect;
    CFTimeInterval _lastTime,_lastScan,_lastProbe,_typed,_lastGood,_invalidSince,_grabAt;
    int _lastA,_lastT,_lastD,_topRow;
    NSMutableDictionary<NSNumber *, UIImage *> *_art;
    NSMutableDictionary<NSNumber *, NSNumber *> *_topRows;
    // Additive maintenance state: independent lane-cache tick and key extras,
    // bitmap retry backoff and panBlock log pacing. No existing ivar renamed.
    unsigned long _panoramaLaneTick;
    CGSize _panoramaLaneRoom;
    CGRect _panoramaLaneHintRect;
    __weak UIView *_panoramaLaneHint;
    double _panoramaRetryAt,_panoramaCutAt,_panoramaStableSince;
    MPPanoramaKey _panoramaWanted,_panoramaInstalled;
    __weak UIView *_panoramaBuildSurface,*_panoramaBuildEditor;
    UIImage *_panoramaReadyPicture;
    uint32_t _panoramaBuildSerial;
    BOOL _panoramaWantsPicture,_panoramaBuildInFlight,_panoramaReady;
#ifdef MP_SEASON_TEST
    BOOL _panoramaTestAsync;
    BOOL (^_panoramaTestAccept)(MPPanoramaKey);
#endif
}
@end

#endif
