#import "OCLoginViewController.h"
#import "OCTheme.h"

static NSString *trim(NSString *s) {
    if (!s) return @"";
    return [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

// Monta a base igual aos outros clientes: proto://host[:porta]
static NSString *buildBaseURL(NSString *host, NSString *port, NSString *proto) {
    NSString *h = trim(host);
    if ([h hasPrefix:@"http://"]) h = [h substringFromIndex:7];
    else if ([h hasPrefix:@"https://"]) h = [h substringFromIndex:8];
    while ([h hasSuffix:@"/"]) h = [h substringToIndex:[h length] - 1];
    NSString *p = trim(port);
    NSMutableString *url = [NSMutableString stringWithFormat:@"%@://%@", proto, h];
    if ([p length] > 0 && [h rangeOfString:@":"].location == NSNotFound) [url appendFormat:@":%@", p];
    return url;
}

@implementation OCLoginViewController

@synthesize delegate = delegate_;

- (void)dealloc {
    [hostField_ release];
    [portField_ release];
    [protoControl_ release];
    [emailField_ release];
    [enterButton_ release];
    [spinner_ release];
    [super dealloc];
}

- (UITextField *)makeField:(NSString *)placeholder keyboard:(UIKeyboardType)keyboard {
    UITextField *field = [[UITextField alloc] initWithFrame:CGRectMake(18, 0, 284, 36)];
    field.placeholder = placeholder;
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.font = [UIFont systemFontOfSize:16];
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.keyboardType = keyboard;
    field.returnKeyType = UIReturnKeyDone;
    field.delegate = self;
    field.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    field.layer.shadowColor = [UIColor blackColor].CGColor;
    field.layer.shadowOpacity = 0.12f;
    field.layer.shadowRadius = 2.0f;
    field.layer.shadowOffset = CGSizeMake(0, 1);
    return [field autorelease];
}

- (UILabel *)makeLabel:(NSString *)text {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(18, 0, 284, 18)];
    label.text = text;
    label.font = [UIFont boldSystemFontOfSize:13];
    label.textColor = [OCTheme greenDark];
    label.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.7f];
    label.shadowOffset = CGSizeMake(0, 1);
    label.backgroundColor = [UIColor clearColor];
    label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    return [label autorelease];
}

- (void)loadView {
    UIView *root = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 480)];
    [OCTheme applyLinenBackground:root];

    // Logo do projeto (logo.png gerado do logo.svg) ou texto "Old.Chat"
    NSString *logoPath = [[NSBundle mainBundle] pathForResource:@"logo" ofType:@"png"];
    UIImage *logoImage = logoPath ? [UIImage imageWithContentsOfFile:logoPath] : nil;
    UIView *logoView;
    if (logoImage) {
        UIImageView *iv = [[UIImageView alloc] initWithImage:logoImage];
        iv.frame = CGRectMake(60, 60, 200, 200 * logoImage.size.height / logoImage.size.width);
        iv.contentMode = UIViewContentModeScaleAspectFit;
        iv.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
        logoView = iv;
    } else {
        UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(10, 70, 300, 44)];
        label.text = @"Old.Chat";
        label.font = [UIFont boldSystemFontOfSize:32];
        label.textColor = [OCTheme greenDark];
        label.textAlignment = UITextAlignmentCenter;
        label.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.7f];
        label.shadowOffset = CGSizeMake(0, 1);
        label.backgroundColor = [UIColor clearColor];
        label.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        logoView = label;
    }
    [root addSubview:logoView];

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    NSString *savedHost = [defaults stringForKey:@"oc.host"];
    NSString *savedPort = [defaults stringForKey:@"oc.port"];
    NSString *savedProto = [defaults stringForKey:@"oc.proto"];
    NSString *savedEmail = [defaults stringForKey:@"oc.email"];

    hostField_ = [[self makeField:@"192.168.0.10 ou 127.0.0.1" keyboard:UIKeyboardTypeURL] retain];
    hostField_.text = savedHost ? savedHost : @"127.0.0.1";
    portField_ = [[self makeField:@"8000" keyboard:UIKeyboardTypeNumberPad] retain];
    portField_.text = savedPort ? savedPort : @"8000";
    protoControl_ = [[UISegmentedControl alloc] initWithItems:
        [NSArray arrayWithObjects:@"http", @"https", nil]];
    protoControl_.frame = CGRectMake(18, 0, 284, 36);
    protoControl_.segmentedControlStyle = UISegmentedControlStyleBar;
    protoControl_.tintColor = [OCTheme green];
    protoControl_.selectedSegmentIndex = [@"https" isEqualToString:savedProto] ? 1 : 0;
    protoControl_.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    emailField_ = [[self makeField:@"voce@email.com" keyboard:UIKeyboardTypeEmailAddress] retain];
    emailField_.text = savedEmail ? savedEmail : @"";
    emailField_.returnKeyType = UIReturnKeyGo;

    enterButton_ = [[OCTheme glossyButtonWithTitle:@"Entrar" primary:YES] retain];
    enterButton_.frame = CGRectMake(18, 0, 284, 44);
    enterButton_.titleLabel.font = [UIFont boldSystemFontOfSize:19];
    enterButton_.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [enterButton_ addTarget:self action:@selector(enterTapped) forControlEvents:UIControlEventTouchUpInside];

    spinner_ = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    spinner_.hidden = YES;
    spinner_.hidesWhenStopped = YES;

    // Montagem vertical simples (sem Auto Layout: frames + autoresizing)
    CGFloat y = 56 + (logoImage ? (188 * logoImage.size.height / logoImage.size.width) + 8 : 52);
    NSArray *rows = [NSArray arrayWithObjects:
        [self makeLabel:@"Servidor (IP ou endereco)"],
        hostField_,
        [self makeLabel:@"Porta"],
        portField_,
        [self makeLabel:@"Protocolo"],
        protoControl_,
        [self makeLabel:@"Seu email (sem senha)"],
        emailField_,
        enterButton_, nil];
    NSUInteger i;
    for (i = 0; i < [rows count]; i++) {
        UIView *row = [rows objectAtIndex:i];
        CGRect f = row.frame;
        f.origin.y = y;
        row.frame = f;
        [root addSubview:row];
        y += f.size.height + ([row isKindOfClass:[UILabel class]] ? 4 : 12);
    }
    spinner_.center = CGPointMake(160, y + 14);
    [root addSubview:spinner_];

    UILabel *note = [[UILabel alloc] initWithFrame:CGRectMake(18, y + 30, 284, 36)];
    note.text = @"Digite o servidor e seu email para ver quem esta online e conversar.";
    note.font = [UIFont systemFontOfSize:12];
    note.textColor = [UIColor darkGrayColor];
    note.shadowColor = [UIColor colorWithWhite:1.0f alpha:0.6f];
    note.shadowOffset = CGSizeMake(0, 1);
    note.backgroundColor = [UIColor clearColor];
    note.numberOfLines = 2;
    note.textAlignment = UITextAlignmentCenter;
    note.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [root addSubview:note];
    [note release];

    self.view = root;
    [root release];
    [logoView release];
}

- (void)enterTapped {
    if (logging_) return;
    NSString *host = trim(hostField_.text);
    NSString *email = [trim(emailField_.text) lowercaseString];
    if ([host length] == 0 || [email length] == 0) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Old.Chat"
            message:@"Preencha o servidor e seu email."
            delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
        [alert show];
        [alert release];
        return;
    }
    NSString *proto = [protoControl_ selectedSegmentIndex] == 1 ? @"https" : @"http";
    NSString *baseURL = buildBaseURL(host, portField_.text, proto);
    logging_ = YES;
    enterButton_.enabled = NO;
    [spinner_ startAnimating];

    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:host forKey:@"oc.host"];
    [defaults setObject:trim(portField_.text) forKey:@"oc.port"];
    [defaults setObject:proto forKey:@"oc.proto"];
    [defaults setObject:email forKey:@"oc.email"];
    [defaults synchronize];

    OCApiClient *client = [OCApiClient clientWithBaseURL:baseURL delegate:self];
    NSDictionary *body = [NSDictionary dictionaryWithObject:email forKey:@"email"];
    [client postPath:@"/api/login" jsonObject:body action:@selector(loginFinished:) context:baseURL];
}

- (void)loginFinished:(SEL)action withObject:(id)object error:(NSError *)error context:(id)context {
    logging_ = NO;
    enterButton_.enabled = YES;
    [spinner_ stopAnimating];
    if (error || ![object isKindOfClass:[NSDictionary class]]) {
        UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Nao consegui entrar"
            message:(error ? [error localizedDescription] : @"Resposta invalida do servidor.")
            delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
        [alert show];
        [alert release];
        return;
    }
    NSString *email = [trim(emailField_.text) lowercaseString];
    NSString *baseURL = (NSString *)context;
    if ([delegate_ respondsToSelector:@selector(loginViewController:didLoginWithBaseURL:email:)])
        [delegate_ loginViewController:self didLoginWithBaseURL:baseURL email:email];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    if (textField == emailField_) [self enterTapped];
    return YES;
}

- (void)viewDidUnload {
    [super viewDidUnload];
    hostField_ = nil; portField_ = nil; protoControl_ = nil;
    emailField_ = nil; enterButton_ = nil; spinner_ = nil;
}

@end
