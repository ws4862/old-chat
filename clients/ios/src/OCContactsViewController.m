#import "OCContactsViewController.h"
#import "OCTheme.h"

@implementation OCContactsViewController

@synthesize delegate = delegate_;

- (id)initWithBaseURL:(NSString *)baseURL email:(NSString *)email {
    self = [super init];
    if (self) {
        baseURL_ = [baseURL copy];
        email_ = [email copy];
        online_ = [[NSArray alloc] init];
        self.title = @"Online";
    }
    return self;
}

- (void)dealloc {
    [refreshTimer_ invalidate];
    [tableView_ release];
    [online_ release];
    [baseURL_ release];
    [email_ release];
    [super dealloc];
}

- (void)loadView {
    UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 480)];
    [OCTheme applyLinenBackground:root];

    tableView_ = [[UITableView alloc] initWithFrame:root.bounds style:UITableViewStyleGrouped];
    tableView_.delegate = self;
    tableView_.dataSource = self;
    tableView_.backgroundColor = [UIColor clearColor];
    tableView_.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [root addSubview:tableView_];

    // Barra de navegacao estilo iOS 6 sera aplicada pelo AppDelegate (tint verde).
    UIBarButtonItem *refresh = [[UIBarButtonItem alloc] initWithTitle:@"Atualizar"
        style:UIBarButtonItemStyleBordered target:self action:@selector(refreshNow)];
    self.navigationItem.rightBarButtonItem = refresh;
    [refresh release];
    UIBarButtonItem *logout = [[UIBarButtonItem alloc] initWithTitle:@"Sair"
        style:UIBarButtonItemStyleBordered target:self action:@selector(logoutTapped)];
    self.navigationItem.leftBarButtonItem = logout;
    [logout release];

    self.view = root;
    [root release];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self refreshNow];
    [refreshTimer_ invalidate];
    refreshTimer_ = [NSTimer scheduledTimerWithTimeInterval:3.0 target:self
        selector:@selector(refreshNow) userInfo:nil repeats:YES];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [refreshTimer_ invalidate];
    refreshTimer_ = nil;
}

- (void)logoutTapped {
    if ([delegate_ respondsToSelector:@selector(contactsViewControllerDidLogout:)])
        [delegate_ contactsViewControllerDidLogout:self];
}

- (void)refreshNow {
    OCApiClient *client = [OCApiClient clientWithBaseURL:baseURL_ delegate:self];
    [client getPath:@"/api/online" timeout:10 action:@selector(onlineFinished:) context:nil];
}

- (void)onlineFinished:(SEL)action withObject:(id)object error:(NSError *)error context:(id)context {
    if (error || ![object isKindOfClass:[NSDictionary class]]) return;
    NSArray *list = [(NSDictionary *)object objectForKey:@"online"];
    if (![list isKindOfClass:[NSArray class]]) return;
    NSMutableArray *emails = [NSMutableArray array];
    NSUInteger i;
    for (i = 0; i < [list count]; i++) {
        id item = [list objectAtIndex:i];
        NSString *email = nil;
        if ([item isKindOfClass:[NSDictionary class]])
            email = [(NSDictionary *)item objectForKey:@"email"];
        else if ([item isKindOfClass:[NSString class]])
            email = (NSString *)item;
        if (email && ![email isEqualToString:email_]) [emails addObject:email];
    }
    [online_ release];
    online_ = [[NSArray alloc] initWithArray:emails];
    self.title = [NSString stringWithFormat:@"Online (%d)",
        (int)[online_ count]];
    [tableView_ reloadData];
}

// -- UITableView --

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 1;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return [online_ count] > 0 ? (NSInteger)[online_ count] : 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return [NSString stringWithFormat:@"Voce: %@", email_];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cellId = @"OldChatContact";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellId];
    if (!cell) {
        cell = [[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle
            reuseIdentifier:cellId] autorelease];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleBlue;
    }
    if ([online_ count] == 0) {
        cell.textLabel.text = @"Ninguem online ainda";
        cell.detailTextLabel.text = @"Peca para a pessoa abrir o Old.Chat e entrar";
        cell.textLabel.textColor = [UIColor grayColor];
        cell.accessoryType = UITableViewCellAccessoryNone;
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.imageView.image = nil;
    } else {
        cell.textLabel.text = [online_ objectAtIndex:indexPath.row];
        cell.detailTextLabel.text = @"(online)";
        cell.detailTextLabel.textColor = [OCTheme green];
        cell.textLabel.textColor = [UIColor blackColor];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        cell.selectionStyle = UITableViewCellSelectionStyleBlue;
        // bolinha verde estilo MSN a esquerda do email (imagem gerada uma vez)
        static UIImage *dotImage = nil;
        if (!dotImage) {
            UIGraphicsBeginImageContext(CGSizeMake(14, 14));
            CGContextRef ctx = UIGraphicsGetCurrentContext();
            [[OCTheme green] setFill];
            CGContextFillEllipseInRect(ctx, CGRectMake(1, 1, 12, 12));
            [[UIColor colorWithWhite:1.0f alpha:0.45f] setFill]; // brilho skeuomorfico
            CGContextFillEllipseInRect(ctx, CGRectMake(4, 3, 5, 4));
            [[OCTheme greenDark] setStroke];
            CGContextStrokeEllipseInRect(ctx, CGRectMake(1.5f, 1.5f, 11, 11));
            dotImage = [UIGraphicsGetImageFromCurrentImageContext() retain];
            UIGraphicsEndImageContext();
        }
        cell.imageView.image = dotImage;
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if ([online_ count] == 0) return;
    NSString *other = [online_ objectAtIndex:indexPath.row];
    if ([delegate_ respondsToSelector:@selector(contactsViewController:openChatWith:)])
        [delegate_ contactsViewController:self openChatWith:other];
}

- (void)viewDidUnload {
    [super viewDidUnload];
    tableView_ = nil;
}

@end
