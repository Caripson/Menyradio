#import <Cocoa/Cocoa.h>
#import <AVFoundation/AVFoundation.h>

// Template artwork follows the menu bar's light, dark and highlighted appearances.
static NSImage *RadioIcon(void) {
    NSImage *icon = [NSImage imageWithSize:NSMakeSize(18, 18) flipped:NO
                            drawingHandler:^BOOL(NSRect rect) {
        (void)rect;
        [NSColor.blackColor set];
        NSBezierPath *outline = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(1.5, 2.5, 15, 10)
                                                                xRadius:2 yRadius:2];
        outline.lineWidth = 1.5;
        [outline stroke];
        NSBezierPath *antenna = [NSBezierPath bezierPath];
        [antenna moveToPoint:NSMakePoint(3.5, 12.5)];
        [antenna lineToPoint:NSMakePoint(13, 16)];
        antenna.lineWidth = 1.5;
        antenna.lineCapStyle = NSLineCapStyleRound;
        [antenna stroke];
        [[NSBezierPath bezierPathWithOvalInRect:NSMakeRect(4, 5, 5, 5)] fill];
        NSRectFill(NSMakeRect(11, 8.5, 3.5, 1));
        NSRectFill(NSMakeRect(11, 6, 3.5, 1));
        return YES;
    }];
    icon.template = YES;
    return icon;
}

@interface Radio : NSObject <NSApplicationDelegate>
@end

@implementation Radio {
    NSStatusItem *_icon;
    NSMenuItem *_status, *_toggle;
    NSSlider *_volume;
    NSArray<NSDictionary *> *_channels;
    NSMutableArray<NSMenuItem *> *_choices;
    NSDictionary *_channel;
    NSUserDefaults *_prefs;
    AVPlayer *_player;
    NSTimer *_timer;
    NSTimeInterval _waitingSince;
}

- (NSMenuItem *)add:(NSString *)title to:(NSMenu *)menu action:(SEL)action {
    NSMenuItem *entry = [menu addItemWithTitle:title action:action keyEquivalent:@""];
    entry.target = self;
    return entry;
}

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    _prefs = NSUserDefaults.standardUserDefaults;
    [_prefs registerDefaults:@{@"volume":@0.65, @"channel":@"P1"}];
    _channels = [NSArray arrayWithContentsOfURL:[NSBundle.mainBundle URLForResource:@"Kanaler" withExtension:@"plist"]];
    if (!_channels.count) {
        NSAlert *alert = [[NSAlert alloc] init];
        alert.messageText = @"Kanallistan saknas";
        alert.informativeText = @"Packa upp appen på nytt och öppna Menyradio igen.";
        [alert runModal];
        [NSApp terminate:nil];
        return;
    }
    _icon = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    _icon.button.image = RadioIcon();
    [_icon.button setAccessibilityLabel:@"Menyradio"];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Menyradio"];
    menu.autoenablesItems = NO;
    _status = [self add:@"" to:menu action:NULL];
    _status.enabled = NO;
    [menu addItem:NSMenuItem.separatorItem];

    NSMenu *stationMenu = [[NSMenu alloc] initWithTitle:@"Kanal"];
    [self add:@"Kanal" to:menu action:NULL].submenu = stationMenu;
    NSMutableDictionary *groups = [NSMutableDictionary dictionary];
    _choices = [NSMutableArray array];
    _channel = _channels.firstObject;
    for (NSDictionary *entry in _channels) {
        NSString *group = entry[@"group"];
        NSMenu *parent = stationMenu;
        if (group.length) {
            if (!groups[group]) groups[group] = [[NSMenu alloc] initWithTitle:group];
            parent = groups[group];
        }
        NSMenuItem *choice = [self add:entry[@"name"] to:parent action:@selector(selectChannel:)];
        choice.representedObject = entry;
        [_choices addObject:choice];
        if ([entry[@"name"] isEqual:[_prefs stringForKey:@"channel"]]) _channel = entry;
    }
    [stationMenu addItem:NSMenuItem.separatorItem];
    for (NSString *group in @[@"P4 lokalt", @"Övriga kanaler"]) {
        [self add:group to:stationMenu action:NULL].submenu = groups[group];
    }
    _toggle = [self add:@"" to:menu action:@selector(toggle:)];
    [menu addItem:NSMenuItem.separatorItem];
    [self add:@"Kanalinställningar…" to:menu action:@selector(settings:)];
    [self add:@"Avsluta Menyradio" to:menu action:@selector(quit:)];
    [menu addItem:NSMenuItem.separatorItem];

    NSView *box = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 230, 32)];
    _volume = [[NSSlider alloc] initWithFrame:NSMakeRect(14, 5, 202, 22)];
    _volume.minValue = 0;
    _volume.maxValue = 1;
    _volume.doubleValue = [_prefs doubleForKey:@"volume"];
    _volume.continuous = YES;
    _volume.target = self;
    _volume.action = @selector(changeVolume:);
    _volume.toolTip = @"Radiovolym";
    [_volume setAccessibilityLabel:@"Radiovolym"];
    _volume.autoresizingMask = NSViewWidthSizable;
    [box addSubview:_volume];
    [self add:@"" to:menu action:NULL].view = box;
    _icon.menu = menu;
    [self updateChecks];
    [self finish:@"Stoppad"];
}

- (void)updateChecks {
    for (NSMenuItem *entry in _choices) entry.state = [entry.representedObject isEqual:_channel] ? NSControlStateValueOn : NSControlStateValueOff;
}

- (void)display:(NSString *)state {
    NSString *label = [NSString stringWithFormat:@"%@ · %@", state, _channel[@"name"]];
    if ([_status.title isEqualToString:label]) return;
    _status.title = label;
    _icon.button.toolTip = label;
}

- (void)tearDownPlayer {
    [_timer invalidate];
    _timer = nil;
    if (_player.currentItem) {
        [NSNotificationCenter.defaultCenter removeObserver:self name:nil object:_player.currentItem];
    }
    [_player pause];
    [_player replaceCurrentItemWithPlayerItem:nil];
    _player = nil;
}

- (void)finish:(NSString *)state {
    [self tearDownPlayer];
    _toggle.title = [@"Spela " stringByAppendingString:_channel[@"name"]];
    [self display:state];
}

- (NSString *)streamAddress {
    NSDictionary *custom = [_prefs dictionaryForKey:@"streams"];
    return custom[_channel[@"name"]] ?: _channel[@"url"];
}

- (void)play {
    [self tearDownPlayer];
    [self display:@"Ansluter"];
    _toggle.title = @"Stoppa";
    _waitingSince = NSProcessInfo.processInfo.systemUptime;
    AVPlayerItem *item = [AVPlayerItem playerItemWithURL:[NSURL URLWithString:self.streamAddress]];
    _player = [AVPlayer playerWithPlayerItem:item];
    _player.volume = _volume.floatValue;
    for (NSString *name in @[AVPlayerItemDidPlayToEndTimeNotification, AVPlayerItemFailedToPlayToEndTimeNotification]) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(streamEnded:) name:name object:item];
    }
    [_player play];
    _timer = [NSTimer timerWithTimeInterval:0.5 target:self selector:@selector(checkPlayback:) userInfo:nil repeats:YES];
    _timer.tolerance = 0.1;
    [NSRunLoop.mainRunLoop addTimer:_timer forMode:NSRunLoopCommonModes];
}

- (void)streamEnded:(NSNotification *)note {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (note.object == self->_player.currentItem) [self finish:@"Sändningen avbröts"];
    });
}

- (void)checkPlayback:(NSTimer *)timer {
    if (timer != _timer) return;
    if (_player.status == AVPlayerStatusFailed || _player.currentItem.status == AVPlayerItemStatusFailed) {
        [self finish:@"Kunde inte spela"];
        return;
    }
    if (_player.timeControlStatus == AVPlayerTimeControlStatusPlaying) {
        _waitingSince = 0;
        [self display:@"Spelar"];
        return;
    }
    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (!_waitingSince) _waitingSince = now;
    if (now - _waitingSince > 30) [self finish:@"Inget ljud från kanalen"];
    else [self display:@"Ansluter"];
}

- (void)toggle:(id)sender {
    if (_player) [self finish:@"Stoppad"];
    else [self play];
}

- (void)selectChannel:(NSMenuItem *)sender {
    _channel = sender.representedObject;
    [_prefs setObject:_channel[@"name"] forKey:@"channel"];
    [self updateChecks];
    [self play];
}

- (void)changeVolume:(NSSlider *)sender {
    _player.volume = sender.floatValue;
    [_prefs setDouble:sender.doubleValue forKey:@"volume"];
}

- (void)settings:(id)sender {
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = _channel[@"name"];
    alert.informativeText = @"Ljudströmmens adress. Om kanalen byter adress kan du ange den nya HTTPS-länken här.";
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 360, 24)];
    field.stringValue = self.streamAddress;
    [field setAccessibilityLabel:@"Ljudströmmens adress"];
    alert.accessoryView = field;
    [alert addButtonWithTitle:@"Spara"];
    [alert addButtonWithTitle:@"Avbryt"];
    [alert addButtonWithTitle:@"Återställ till standard"];
    [NSApp activateIgnoringOtherApps:YES];
    [alert.window setInitialFirstResponder:field];
    while (YES) {
        NSModalResponse result = [alert runModal];
        if (result != NSAlertFirstButtonReturn && result != NSAlertThirdButtonReturn) return;
        NSMutableDictionary *custom = [[_prefs dictionaryForKey:@"streams"] mutableCopy] ?: [NSMutableDictionary dictionary];
        if (result == NSAlertThirdButtonReturn) {
            [custom removeObjectForKey:_channel[@"name"]];
        } else {
            NSString *value = [field.stringValue stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            NSURL *url = [NSURL URLWithString:value];
            if (![url.scheme.lowercaseString isEqualToString:@"https"] || !url.host.length) {
                alert.informativeText = @"Ange en fullständig HTTPS-adress, exempelvis https://live1.sr.se/p1-aac-128.";
                continue;
            }
            custom[_channel[@"name"]] = value;
        }
        [_prefs setObject:custom forKey:@"streams"];
        if (_player) [self play];
        return;
    }
}

- (void)quit:(id)sender {
    [self tearDownPlayer];
    [NSApp terminate:nil];
}
@end

int main(void) {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        Radio * __attribute__((objc_precise_lifetime)) radio = [Radio new];
        app.delegate = radio;
        [app run];
    }
    return 0;
}
