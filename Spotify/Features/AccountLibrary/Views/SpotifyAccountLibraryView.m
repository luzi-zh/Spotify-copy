//
//  SpotifyAccountLibraryView.m
//  Spotify
//

#import "SpotifyAccountLibraryView.h"
#import "SpotifyAccountFollowingRowView.h"
#import "SpotifyAccountLibraryHeaderView.h"
#import "SpotifyContentCopy.h"
#import "SpotifyEmptyStateView.h"
#import "SpotifyLibraryRowView.h"
#import "SpotifyTheme.h"
#import <Masonry/Masonry.h>

@interface SpotifyAccountLibraryView ()

@property (nonatomic, assign, readwrite) SpotifyAccountLibraryMode mode;
@property (nonatomic, strong) SpotifyAccountLibraryHeaderView *headerView;
@property (nonatomic, strong) UIStackView *rowsStack;
@property (nonatomic, strong) SpotifyEmptyStateView *emptyStateView;

@end

@implementation SpotifyAccountLibraryView

- (instancetype)initWithMode:(SpotifyAccountLibraryMode)mode {
    self = [super initWithFrame:CGRectZero];
    if (self) {
        _mode = mode;
        [self buildInterface];
    }
    return self;
}

- (void)buildInterface {
    self.backgroundColor = [SpotifyTheme background];

    NSString *title =
        self.mode == SpotifyAccountLibraryModePlaylists ? @"歌单" : @"关注";
    _headerView =
        [[SpotifyAccountLibraryHeaderView alloc]
            initWithTitle:title
                 subtitle:@""
             showsCreate:self.mode == SpotifyAccountLibraryModePlaylists];
    __weak typeof(self) weakSelf = self;
    _headerView.backBlock = ^{
        if (weakSelf.backBlock) weakSelf.backBlock();
    };
    _headerView.createBlock = ^{
        if (weakSelf.createPlaylistBlock) weakSelf.createPlaylistBlock();
    };
    [self addSubview:_headerView];

    UIScrollView *scrollView = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scrollView.showsVerticalScrollIndicator = NO;
    scrollView.alwaysBounceVertical = YES;
    [self addSubview:scrollView];

    _rowsStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    _rowsStack.axis = UILayoutConstraintAxisVertical;
    _rowsStack.spacing = 5.0;
    [scrollView addSubview:_rowsStack];

    _emptyStateView =
        [[SpotifyEmptyStateView alloc] initWithSymbolName:@"music.note.list"
                                                    title:SpotifyCopyNoContentTitle
                                                  message:nil
                                              actionTitle:nil];
    _emptyStateView.hidden = YES;
    _emptyStateView.actionBlock = ^{
        if (weakSelf.emptyActionBlock) {
            weakSelf.emptyActionBlock();
        }
    };
    [scrollView addSubview:_emptyStateView];

    [_headerView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(self.mas_safeAreaLayoutGuideTop).offset(4.0);
        make.left.equalTo(self).offset(20.0);
        make.right.equalTo(self).offset(-20.0);
        make.height.mas_equalTo(88.0);
    }];
    [scrollView mas_makeConstraints:^(MASConstraintMaker *make) {
        make.top.equalTo(_headerView.mas_bottom).offset(13.0);
        make.left.right.bottom.equalTo(self);
    }];
    _rowsStack.translatesAutoresizingMaskIntoConstraints = NO;
    _emptyStateView.translatesAutoresizingMaskIntoConstraints = NO;
    UILayoutGuide *contentGuide = scrollView.contentLayoutGuide;
    UILayoutGuide *frameGuide = scrollView.frameLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [_rowsStack.topAnchor constraintEqualToAnchor:contentGuide.topAnchor],
        [_rowsStack.leadingAnchor constraintEqualToAnchor:frameGuide.leadingAnchor
                                                 constant:16.0],
        [_rowsStack.trailingAnchor constraintEqualToAnchor:frameGuide.trailingAnchor
                                                  constant:-16.0],
        [_rowsStack.bottomAnchor constraintEqualToAnchor:contentGuide.bottomAnchor
                                                constant:-24.0],
        [_emptyStateView.topAnchor constraintEqualToAnchor:contentGuide.topAnchor
                                                  constant:48.0],
        [_emptyStateView.leadingAnchor constraintEqualToAnchor:frameGuide.leadingAnchor
                                                      constant:20.0],
        [_emptyStateView.trailingAnchor constraintEqualToAnchor:frameGuide.trailingAnchor
                                                       constant:-20.0],
        [_emptyStateView.heightAnchor constraintGreaterThanOrEqualToConstant:176.0]
    ]];
}

- (void)configureWithPlaylists:(NSArray<SpotifyTrack *> *)playlists
                       artists:(NSArray<SpotifyTrack *> *)artists
               followedArtists:(NSArray<SpotifyTrack *> *)followedArtists {
    [self configureWithPlaylists:playlists
                         artists:artists
                 followedArtists:followedArtists
                         isGuest:NO
                    errorMessage:nil];
}

- (void)configureWithPlaylists:(NSArray<SpotifyTrack *> *)playlists
                       artists:(NSArray<SpotifyTrack *> *)artists
               followedArtists:(NSArray<SpotifyTrack *> *)followedArtists
                       isGuest:(BOOL)isGuest
                  errorMessage:(nullable NSString *)errorMessage {
    for (UIView *view in self.rowsStack.arrangedSubviews.copy) {
        [self.rowsStack removeArrangedSubview:view];
        [view removeFromSuperview];
    }

    if (self.mode == SpotifyAccountLibraryModePlaylists) {
        [self.headerView updateSubtitle:
            [NSString stringWithFormat:@"%lu 个歌单，包括你创建的收藏",
             (unsigned long)playlists.count]];
        [self populatePlaylists:playlists];
    } else {
        [self.headerView updateSubtitle:
            [NSString stringWithFormat:@"%lu 位已关注艺人",
             (unsigned long)followedArtists.count]];
        [self populateFollowingWithArtists:artists
                           followedArtists:followedArtists
                                   isGuest:isGuest
                              errorMessage:errorMessage];
    }
}

- (void)populatePlaylists:(NSArray<SpotifyTrack *> *)playlists {
    self.emptyStateView.hidden = playlists.count > 0;
    self.rowsStack.hidden = playlists.count == 0;
    if (playlists.count == 0) {
        [self.emptyStateView configureWithSymbolName:@"music.note.list"
                                               title:SpotifyCopyLibraryEmptyPlaylistsTitle
                                             message:SpotifyCopyLibraryEmptyPlaylistsMessage
                                         actionTitle:nil];
        return;
    }

    for (SpotifyTrack *playlist in playlists) {
        SpotifyLibraryRowView *row =
            [[SpotifyLibraryRowView alloc] initWithFrame:CGRectZero];
        NSString *subtitle = playlist.remoteType == SpotifyTrackRemoteTypePlaylist
            ? [NSString stringWithFormat:@"网易云歌单 · %ld 首歌曲", (long)playlist.itemCount]
            : [NSString stringWithFormat:@"自建歌单 · %ld 首歌曲", (long)playlist.itemCount];
        [row configureWithTrack:playlist subtitle:subtitle];
        [row addTarget:self
                action:@selector(collectionTapped:)
      forControlEvents:UIControlEventTouchUpInside];
        [self.rowsStack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(70.0);
        }];
    }
}

- (void)populateFollowingWithArtists:(NSArray<SpotifyTrack *> *)artists
                     followedArtists:(NSArray<SpotifyTrack *> *)followedArtists
                             isGuest:(BOOL)isGuest
                        errorMessage:(nullable NSString *)errorMessage {
    self.emptyStateView.hidden = artists.count > 0;
    self.rowsStack.hidden = artists.count == 0;
    if (artists.count == 0) {
        if (isGuest) {
            [self.emptyStateView configureWithSymbolName:@"person.crop.circle.badge.plus"
                                                   title:SpotifyCopyFollowingGuestTitle
                                                 message:SpotifyCopyFollowingGuestMessage
                                             actionTitle:SpotifyCopyLoginAction];
        } else if (errorMessage.length > 0) {
            [self.emptyStateView configureWithSymbolName:@"wifi.exclamationmark"
                                                   title:SpotifyCopyFollowingErrorTitle
                                                 message:errorMessage
                                             actionTitle:SpotifyCopyRetryAction];
        } else {
            [self.emptyStateView configureWithSymbolName:@"person.2"
                                                   title:SpotifyCopyFollowingEmptyTitle
                                                 message:SpotifyCopyFollowingEmptyMessage
                                             actionTitle:nil];
        }
        return;
    }

    NSMutableSet<NSString *> *followedIDs = [NSMutableSet setWithCapacity:followedArtists.count];
    for (SpotifyTrack *artist in followedArtists) {
        [followedIDs addObject:artist.stableIdentifier];
    }
    __weak typeof(self) weakSelf = self;
    for (SpotifyTrack *artist in artists) {
        SpotifyAccountFollowingRowView *row =
            [[SpotifyAccountFollowingRowView alloc]
                initWithArtist:artist
                      followed:[followedIDs containsObject:artist.stableIdentifier]];
        row.tag = (NSInteger)[artists indexOfObject:artist];
        [row addTarget:self
                action:@selector(collectionTapped:)
      forControlEvents:UIControlEventTouchUpInside];
        row.followToggledBlock = ^(SpotifyTrack *selectedArtist) {
            if (weakSelf.followingToggledBlock) {
                weakSelf.followingToggledBlock(selectedArtist);
            }
        };
        [self.rowsStack addArrangedSubview:row];
        [row mas_makeConstraints:^(MASConstraintMaker *make) {
            make.height.mas_equalTo(62.0);
        }];
    }
}

- (void)collectionTapped:(UIControl *)sender {
    SpotifyTrack *collection = nil;
    if ([sender isKindOfClass:[SpotifyLibraryRowView class]]) {
        collection = ((SpotifyLibraryRowView *)sender).track;
    } else if ([sender isKindOfClass:[SpotifyAccountFollowingRowView class]]) {
        collection =
            ((SpotifyAccountFollowingRowView *)sender).artist;
    }
    if (collection && self.collectionSelectedBlock) {
        self.collectionSelectedBlock(collection);
    }
}

@end
