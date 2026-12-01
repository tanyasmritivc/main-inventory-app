#import <Cocoa/Cocoa.h>
#import <ApplicationServices/ApplicationServices.h>
#import <cups/cups.h>
#import <cups/pwg.h>

// Only query the local scheduler. Configured printers remain available offline.
static NSArray *printers(void) {
    CFArrayRef list = NULL;
    if (PMServerCreatePrinterList(kPMServerLocal, &list) != noErr || !list) return @[];
    return CFBridgingRelease(list);
}
static NSNumber *millimeters(double points) { return @(round(points * 25.4 / 72 * 100) / 100); }
static NSDictionary *profile(PMPrinter printer) {
    NSString *identifier = (__bridge NSString *)PMPrinterGetID(printer);
    NSMutableSet *ready = [NSMutableSet set];
    NSString *defaultPaper = nil;
    // Driver defaults and loaded media are different IPP attributes.
    http_t *http = httpConnect2(cupsServer(), ippPort(), NULL, AF_UNSPEC, cupsEncryption(), 1, 1800, NULL);
    if (http) {
        httpSetTimeout(http, 2, NULL, NULL);
        NSString *resource = [@"/printers/" stringByAppendingString:identifier];
        ipp_t *q = ippNewRequest(IPP_OP_GET_PRINTER_ATTRIBUTES);
        NSString *uri = [@"ipp://localhost" stringByAppendingString:resource];
        ippAddString(q, IPP_TAG_OPERATION, IPP_TAG_URI, "printer-uri", NULL, uri.UTF8String);
        const char *attrs[] = {"media-default","media-ready","media-col-ready"};
        ippAddStrings(q,IPP_TAG_OPERATION,IPP_TAG_KEYWORD,"requested-attributes",3,NULL,attrs);
        ipp_t *reply = cupsDoRequest(http,q,resource.UTF8String);
        if (reply) {
            ipp_attribute_t *d = ippFindAttribute(reply,"media-default",IPP_TAG_ZERO);
            const char *v = d ? ippGetString(d,0,NULL) : NULL;
            if (v) defaultPaper = @(v);
            ipp_attribute_t *r = ippFindAttribute(reply,"media-ready",IPP_TAG_ZERO);
            for (int i=0;r && i<ippGetCount(r);i++) {
                const char *key=ippGetString(r,i,NULL); if(key) [ready addObject:@(key)];
            }
            ipp_attribute_t *collections=ippFindAttribute(reply,"media-col-ready",IPP_TAG_BEGIN_COLLECTION);
            for(int i=0;collections && i<ippGetCount(collections);i++) {
                ipp_t *col=ippGetCollection(collections,i);
                ipp_attribute_t *size=ippFindAttribute(col,"media-size",IPP_TAG_BEGIN_COLLECTION);
                if (!size) continue;
                ipp_t *dim=ippGetCollection(size,0);
                ipp_attribute_t *x=ippFindAttribute(dim,"x-dimension",IPP_TAG_INTEGER), *y=ippFindAttribute(dim,"y-dimension",IPP_TAG_INTEGER);
                if(x && y) [ready addObject:[NSString stringWithFormat:@"%d/%d",ippGetInteger(x,0),ippGetInteger(y,0)]];
            }
            ippDelete(reply);
        }
        httpClose(http);
    }
    cups_dest_t *dest=cupsGetNamedDest(CUPS_HTTP_DEFAULT,identifier.UTF8String,NULL);
    NSString *ppdDefault=nil;
    if(dest) {
        const char *v=cupsGetOption("PageSize",dest->num_options,dest->options);
        if(!v) v=cupsGetOption("media",dest->num_options,dest->options);
        if(v) ppdDefault=@(v);
        cupsFreeDests(1,dest);
    }
    CFArrayRef list=NULL; PMPrinterGetPaperList(printer,&list);
    NSMutableArray *sizes=[NSMutableArray array];
    for(id obj in (__bridge NSArray *)list) {
        PMPaper p=(__bridge PMPaper)obj; double w=0,h=0; PMPaperMargins m={0};
        if(PMPaperGetWidth(p,&w) || PMPaperGetHeight(p,&h) || w<=0 || h<=0) continue;
        CFStringRef paperID=NULL, ppd=NULL, localized=NULL;
        PMPaperGetID(p,&paperID); PMPaperGetPPDPaperName(p,&ppd); PMPaperCreateLocalizedName(p,printer,&localized);
        NSString *key=(__bridge NSString *)paperID ?: (__bridge NSString *)ppd;
        if(!key) { if(localized) CFRelease(localized); continue; }
        NSString *name=CFBridgingRelease(localized) ?: key;
        NSString *alias=(__bridge NSString *)ppd ?: key;
        // PWG and PPD names can differ. Compare their standard media dimensions too.
        const pwg_media_t *media=pwgMediaForPPD(alias.UTF8String);
        NSString *pwg=media && media->pwg ? @(media->pwg) : key;
        NSNumber *width=millimeters(w), *height=millimeters(h);
        NSString *dimensions=[NSString stringWithFormat:@"%ld/%ld",lround(w*2540/72),lround(h*2540/72)];
        NSMutableDictionary *s=[@{@"id":key,@"name":name,@"width":width,@"height":height,
            @"ready":@([ready containsObject:key]||[ready containsObject:alias]||[ready containsObject:pwg]||[ready containsObject:dimensions]),
            @"preferred":@([@[key,alias,pwg] containsObject:ppdDefault ?: defaultPaper ?: @""])} mutableCopy];
        if(PMPaperGetMargins(p,&m)==noErr) s[@"margins"]=@[millimeters(m.top),millimeters(m.right),millimeters(m.bottom),millimeters(m.left)];
        [sizes addObject:s];
    }
    return @{@"version":@1,@"id":identifier,@"name":(__bridge NSString *)PMPrinterGetName(printer) ?: identifier,@"sizes":sizes};
}
static void message(NSString *text) { NSAlert *a=[NSAlert new]; a.messageText=text; [a runModal]; }
@interface Setup : NSObject <NSApplicationDelegate>
@property (copy) NSString *request;
@end
@implementation Setup
- (void)application:(NSApplication *)app openURLs:(NSArray<NSURL *> *)urls { self.request=urls.firstObject.absoluteString; }
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    dispatch_async(dispatch_get_main_queue(), ^{ [self choose]; [NSApp terminate:nil]; });
}
- (void)choose {
    [NSApp activateIgnoringOtherApps:YES];
    NSArray *list=printers();
    if(!list.count){message(@"Add a printer in System Settings, then try again.");return;}
    NSPopUpButton *picker=[[NSPopUpButton alloc] initWithFrame:NSMakeRect(0,0,340,30) pullsDown:NO];
    for(id obj in list) [picker addItemWithTitle:(__bridge NSString *)PMPrinterGetName((__bridge PMPrinter)obj)];
    NSAlert *alert=[NSAlert new]; alert.messageText=@"Choose a printer for FindEZ";
    alert.informativeText=@"Share this printer’s supported paper sizes and printable margins with your label editor.";
    alert.accessoryView=picker; [alert addButtonWithTitle:@"Use printer"]; [alert addButtonWithTitle:@"Cancel"];
    if([alert runModal]!=NSAlertFirstButtonReturn)return;
    NSDictionary *result=profile((__bridge PMPrinter)list[picker.indexOfSelectedItem]);
    if(![result[@"sizes"] count]){message(@"The driver did not report any paper sizes. Check the printer in System Settings.");return;}
    NSData *json=[NSJSONSerialization dataWithJSONObject:result options:0 error:nil];
    NSString *data=[json base64EncodedStringWithOptions:0];
    NSString *pattern=@"^findez-print://connect/([a-f0-9]{32})/(www|root)/(safari|chrome|edge|firefox|other)/?$";
    NSTextCheckingResult *match=self.request ? [[NSRegularExpression regularExpressionWithPattern:pattern options:0 error:nil] firstMatchInString:self.request options:0 range:NSMakeRange(0,self.request.length)] : nil;
    if(match && data.length<85000) {
        NSString *ticket=[self.request substringWithRange:[match rangeAtIndex:1]], *origin=[self.request substringWithRange:[match rangeAtIndex:2]], *browser=[self.request substringWithRange:[match rangeAtIndex:3]];
        NSString *host=[origin isEqual:@"root"]?@"findez.ai":@"www.findez.ai";
        NSURL *url=[NSURL URLWithString:[NSString stringWithFormat:@"https://%@/printer-setup#%@.%@",host,ticket,data]];
        NSString *bundle=@{@"safari":@"com.apple.Safari",@"chrome":@"com.google.Chrome",@"edge":@"com.microsoft.edgemac",@"firefox":@"org.mozilla.firefox"}[browser];
        NSURL *app=bundle ? [[NSWorkspace sharedWorkspace] URLForApplicationWithBundleIdentifier:bundle] : nil;
        if(app && [[NSWorkspace sharedWorkspace] openURLs:@[url] withAppBundleIdentifier:bundle options:NSWorkspaceLaunchDefault additionalEventParamDescriptor:nil launchIdentifiers:nil]) return;
        if([[NSWorkspace sharedWorkspace] openURL:url]) return;
    }
    {
        NSPasteboard *pb=[NSPasteboard generalPasteboard]; [pb clearContents]; [pb setString:[@"FindEZPrinter1." stringByAppendingString:data] forType:NSPasteboardTypeString];
        message(@"Printer settings copied. In FindEZ, choose Paste printer settings.");
    }
}
@end
int main(int argc,const char **argv){@autoreleasepool{
    if(argc==2 && !strcmp(argv[1],"--check-drivers")){
        for(id obj in printers()){NSDictionary *d=profile((__bridge PMPrinter)obj); printf("%s\n",[[[NSString alloc] initWithData:[NSJSONSerialization dataWithJSONObject:d options:0 error:nil] encoding:NSUTF8StringEncoding] UTF8String]);}return 0;
    }
    NSApplication *app=[NSApplication sharedApplication]; [app setActivationPolicy:NSApplicationActivationPolicyAccessory]; Setup *delegate=[Setup new];app.delegate=delegate;[app run];
}return 0;}
