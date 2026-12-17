import Flutter
import UIKit
import CoreImage
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var assistantNetwork: AssistantNetwork?
  private var assistantCompletion: (() -> Void)?
  private var nativeNotifications: NativeNotifications?
  private var nativeScanCamera: NativeScanCamera?
  private var nativePresentation: NativePresentation?
  private var nativeMotion: NativeMotionPreferences?
  private let labelRoll = LabelRoll()
  private var pushResult: FlutterResult?
  private var pushDartReady = false
  private var pushChannel: FlutterMethodChannel?
  private var pendingNotification: [AnyHashable: Any]?
  private var pushGeneration = 0
  private var pushTimeout: DispatchWorkItem?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // iOS needs this delegate before launch finishes to deliver foreground
    // presentation and notification-tap callbacks to the handlers below.
    UNUserNotificationCenter.current().delegate = self
    UNUserNotificationCenter.current().getNotificationCategories { categories in
      var updated = categories
      updated.insert(UNNotificationCategory(identifier: "PERSONALIZATION", actions: [], intentIdentifiers: [], options: [.customDismissAction]))
      UNUserNotificationCenter.current().setNotificationCategories(updated)
    }
    if let notification = launchOptions?[.remoteNotification] as? [AnyHashable: Any] {
      pendingNotification = notification
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // UIScene creates the implicit engine after application launch. Register
  // plugins and custom channels on that engine, not the pre-scene registry.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let registrar = engineBridge.applicationRegistrar
    registrar.register(InboxRowFactory(messenger: registrar.messenger()), withId: "com.findez.app/inbox-row")
    registrar.register(ChatMenuFactory(messenger: registrar.messenger()), withId: "com.findez.app/chat-menu")
    registrar.register(NativeScanProgressFactory(messenger: registrar.messenger()), withId: "com.findez.app/scan-progress")
    registrar.register(ScrollMaterialFactory(), withId: "com.findez.app/scroll-material")
    registrar.register(NativeTabsFactory(messenger: registrar.messenger()), withId: "com.findez.app/native-tabs")
    registrar.register(ToolbarCapsuleFactory(), withId: "com.findez.app/toolbar-capsule")
    registrar.register(NativeControlFactory(messenger: registrar.messenger()), withId: "com.findez.app/toolbar-control")
    assistantNetwork = AssistantNetwork(messenger: registrar.messenger())
    assistantNetwork?.backgroundCompletion = assistantCompletion
    assistantCompletion = nil
    nativePresentation = NativePresentation(messenger: registrar.messenger())
    nativeNotifications = NativeNotifications(messenger: registrar.messenger())
    nativeScanCamera = NativeScanCamera(messenger: registrar.messenger())
    nativeMotion = NativeMotionPreferences(messenger: registrar.messenger())
    let labels = FlutterMethodChannel(name: "com.findez.app/item-labels", binaryMessenger: registrar.messenger())
    labels.setMethodCallHandler { [labelRoll] call, reply in
      guard call.method == "print" else { reply(FlutterMethodNotImplemented); return }
      guard UIPrintInteractionController.isPrintingAvailable,
            let args = call.arguments as? [String: Any],
            let view = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
            .first(where: { $0.activationState == .foregroundActive })?.windows.first(where: { $0.isKeyWindow }) else {
        reply(FlutterError(code: "print_unavailable", message: "Printing is unavailable on this device.", details: nil))
        return
      }
      let preferred = args["printer_id"] as? String
      let rows = args["labels"] as? [[String: String]] ?? []
      let bin = (args["bin_image"] as? FlutterStandardTypedData).flatMap { UIImage(data: $0.data) }
      guard !rows.isEmpty || bin != nil,
            let space = args["space"] as? String else {
        reply(FlutterError(code: "empty", message: "Choose items to print.", details: nil))
        return
      }
      let controller = UIPrintInteractionController.shared
      let info = UIPrintInfo(dictionary: nil)
      info.jobName = space + " labels"
      let usesRoll = args["paper"] as? String != "sheet"
      let explicitSheet = args["sheet_size"] as? String
      if let explicitSheet {
        _ = labelRoll.setSize(widthMM: explicitSheet == "a4" ? 210 : 215.9, heightMM: explicitSheet == "a4" ? 297 : 279.4)
      }
      if usesRoll {
        guard let width = args["width_mm"] as? Double, let height = args["height_mm"] as? Double,
              labelRoll.setSize(widthMM: width, heightMM: height) else {
          reply(FlutterError(code: "invalid_size", message: "Enter valid label dimensions.", details: nil))
          return
        }
      }
      info.outputType = usesRoll ? .grayscale : .general
      info.printerID = preferred
      controller.printInfo = info
      controller.delegate = usesRoll || explicitSheet != nil ? labelRoll : nil
      if let document = args["document"] as? FlutterStandardTypedData {
        controller.printingItem = document.data
      } else if let bin = bin {
        if usesRoll { controller.printingItem = labelRoll.document(image: bin) }
        else { controller.printingItem = bin }
      } else if usesRoll {
        guard let document = labelRoll.document(rows: rows, space: space) else {
          reply(FlutterError(code: "label_failed", message: "Could not create a QR label for the selected items.", details: nil))
          return
        }
        controller.printingItem = document
      } else {
        controller.printPageRenderer = SpaceLabelRenderer(rows: rows, space: space)
      }
      let completion: UIPrintInteractionController.CompletionHandler = { job, completed, error in
        if let error = error {
          reply(FlutterError(code: "print_failed", message: error.localizedDescription, details: nil))
        } else {
          if completed, let id = job.printInfo?.printerID,
             let url = URL(string: id), ["ipp","ipps"].contains(url.scheme?.lowercased() ?? "") {
            let printer = UIPrinter(url: url)
            reply(["name": printer.displayName, "printer_id": id])
          } else { reply(completed ? ["completed": true] : nil) }
        }
      }
      let presented: Bool
      if UIDevice.current.userInterfaceIdiom == .pad {
        presented = controller.present(from: CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1),
                                       in: view, animated: true, completionHandler: completion)
      } else {
        presented = controller.present(animated: true, completionHandler: completion)
      }
      if !presented { reply(FlutterError(code: "print_unavailable", message: "Could not open AirPrint.", details: nil)) }
    }
    let channel = FlutterMethodChannel(name: "com.findez.app/push", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "requestPermission":
        // Permission belongs to this installation, not an account or APNs token.
        // Keep launch authorization independent of network registration/timeouts.
        UNUserNotificationCenter.current().getNotificationSettings { settings in
          guard settings.authorizationStatus == .notDetermined else {
            let allowed = settings.authorizationStatus == .authorized ||
              settings.authorizationStatus == .provisional ||
              settings.authorizationStatus == .ephemeral
            DispatchQueue.main.async { result(allowed) }
            return
          }
          UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            DispatchQueue.main.async {
              if let error = error {
                result(FlutterError(code: "permission_error", message: error.localizedDescription, details: nil))
              } else {
                result(granted)
              }
            }
          }
        }
      case "register":
        self?.registerForPush(result: result)
      case "authorizationStatus":
        UNUserNotificationCenter.current().getNotificationSettings { settings in
          let status: String
          switch settings.authorizationStatus {
          case .authorized: status = "authorized"
          case .denied: status = "denied"
          case .provisional: status = "provisional"
          case .ephemeral: status = "ephemeral"
          case .notDetermined: status = "notDetermined"
          @unknown default: status = "notDetermined"
          }
          DispatchQueue.main.async { result(status) }
        }
      case "unregister":
        self?.pushGeneration += 1
        self?.pushTimeout?.cancel()
        self?.pushTimeout = nil
        self?.pushResult?(FlutterError(code: "registration_cancelled", message: "Registration was cancelled.", details: nil))
        self?.pushResult = nil
        self?.pendingNotification = nil
        self?.pushDartReady = false
        UIApplication.shared.unregisterForRemoteNotifications()
        UIApplication.shared.applicationIconBadgeNumber = 0
        UNUserNotificationCenter.current().removeAllDeliveredNotifications()
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        result(nil)
      case "getInitialNotification":
        self?.pushDartReady = true
        result(self?.pendingNotification)
        self?.pendingNotification = nil
      case "setBadgeCount":
        let arguments = call.arguments as? [String: Any]
        let count = arguments?["count"] as? Int ?? 0
        UIApplication.shared.applicationIconBadgeNumber = max(0, count)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    pushChannel = channel
  }

  override func application(_ application: UIApplication, handleEventsForBackgroundURLSession identifier: String, completionHandler: @escaping () -> Void) {
    if identifier == AssistantNetwork.identifier {
      if let network = assistantNetwork { network.backgroundCompletion = completionHandler }
      else { assistantCompletion = completionHandler }
    } else {
      super.application(application, handleEventsForBackgroundURLSession: identifier, completionHandler: completionHandler)
    }
  }

  private func registerForPush(result: @escaping FlutterResult) {
    guard pushResult == nil else {
      result(FlutterError(code: "registration_busy", message: "Registration is already in progress.", details: nil))
      return
    }
    pushGeneration += 1
    let generation = pushGeneration
    pushResult = result
    let timeout = DispatchWorkItem { [weak self] in
      guard let self = self, self.pushGeneration == generation else { return }
      self.pushGeneration += 1
      self.finishPushRegistration(FlutterError(code: "registration_timeout", message: "Phone alerts could not connect. Try again.", details: nil))
    }
    pushTimeout = timeout
    DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: timeout)
    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
      DispatchQueue.main.async {
        guard self.pushGeneration == generation else { return }
        if let error = error {
          self.finishPushRegistration(FlutterError(code: "permission_error", message: error.localizedDescription, details: nil))
        } else if !granted {
          self.finishPushRegistration(FlutterError(code: "permission_denied", message: "Notifications are disabled.", details: nil))
        } else {
          UIApplication.shared.registerForRemoteNotifications()
        }
      }
    }
  }

  private func finishPushRegistration(_ value: Any?) {
    pushTimeout?.cancel()
    pushTimeout = nil
    let result = pushResult
    pushResult = nil
    result?(value)
  }

  private func apnsEnvironment() -> String {
    guard let path = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision"),
          let profile = try? String(contentsOfFile: path, encoding: .isoLatin1) else {
      return "production"
    }
    let marker = "<key>aps-environment</key>"
    guard let markerRange = profile.range(of: marker) else { return "production" }
    let remainder = profile[markerRange.upperBound...]
    return remainder.range(of: "<string>development</string>") != nil &&
      (remainder.range(of: "<string>development</string>")!.lowerBound <
       (remainder.range(of: "</dict>")?.lowerBound ?? remainder.endIndex))
      ? "sandbox" : "production"
  }

  override func application(_ application: UIApplication, didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
    let token = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
    let environment = apnsEnvironment()
    finishPushRegistration(["deviceToken": token, "environment": environment])
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
  }

  override func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
    finishPushRegistration(FlutterError(code: "registration_error", message: error.localizedDescription, details: nil))
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    pushChannel?.invokeMethod("notificationReceived", arguments: notification.request.content.userInfo)
    completionHandler([.banner, .list, .sound, .badge])
  }

  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    didReceive response: UNNotificationResponse,
    withCompletionHandler completionHandler: @escaping () -> Void
  ) {
    let userInfo = response.notification.request.content.userInfo
    if response.actionIdentifier == UNNotificationDismissActionIdentifier {
      if pushChannel == nil || !pushDartReady {
        var feedback = userInfo
        feedback["findez_feedback"] = "dismissed"
        pendingNotification = feedback
      } else {
        pushChannel?.invokeMethod("notificationDismissed", arguments: userInfo)
      }
      completionHandler()
      return
    }
    if pushChannel == nil || !pushDartReady {
      pendingNotification = userInfo
    } else {
      pushChannel?.invokeMethod("notificationTapped", arguments: userInfo)
    }
    completionHandler()
  }
}


// Flutter owns the scrollable content. UIKit samples that live content behind
// the floating controls using its adaptive material, with opposite edge masks.
private final class ScrollMaterialFactory: NSObject, FlutterPlatformViewFactory {
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    ScrollMaterialView(frame: frame, settings: args as? [String: Any] ?? [:])
  }
}

private final class ScrollMaterialView: UIView, FlutterPlatformView {
  private let material = UIVisualEffectView()
  private let fade = CAGradientLayer()
  private let style: UIBlurEffect.Style

  private let darkCanvas: UIColor?

  init(frame: CGRect, settings: [String: Any]) {
    style = settings["tint"] as? Bool == true ? .systemMaterial : .systemThinMaterial
    if let color = settings["darkCanvas"] as? NSNumber {
      let rgb = color.uint32Value
      darkCanvas = UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
    } else {
      darkCanvas = nil
    }
    super.init(frame: frame)
    overrideUserInterfaceStyle = darkCanvas == nil ? .light : .dark
    isUserInteractionEnabled = false
    accessibilityElementsHidden = true
    addSubview(material)
    let top = settings["top"] as? Bool != false
    fade.startPoint = CGPoint(x: 0.5, y: top ? 0 : 1)
    fade.endPoint = CGPoint(x: 0.5, y: top ? 1 : 0)
    fade.colors = [UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]
    fade.locations = [0, 0.25, 1]
    updateMaterial()
    NotificationCenter.default.addObserver(self, selector: #selector(updateMaterial),
      name: UIAccessibility.reduceTransparencyStatusDidChangeNotification, object: nil)
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }

  override func layoutSubviews() {
    super.layoutSubviews()
    material.frame = bounds
    fade.frame = material.bounds
  }

  @objc private func updateMaterial() {
    let opaque = UIAccessibility.isReduceTransparencyEnabled
    // Tint the effect's content so the same edge mask fades both tint and blur.
    // Matching the page canvas prevents a gray band over an empty dark list.
    material.contentView.backgroundColor = opaque ? .clear : darkCanvas?.withAlphaComponent(0.65)
    if opaque {
      material.effect = nil
      material.backgroundColor = darkCanvas ?? .systemBackground
      material.layer.mask = nil
    } else {
      material.backgroundColor = .clear
      material.effect = UIBlurEffect(style: style)
      material.layer.mask = fade
    }
  }

  func view() -> UIView { self }
}

// A real UIKit menu anchored to the composer plus button. The OS controls
// spacing, material, submenu navigation, VoiceOver and outside-tap dismissal.
private final class ChatMenuFactory: NSObject, FlutterPlatformViewFactory {
  let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    ChatMenuView(frame: frame, id: viewId, messenger: messenger, args: args)
  }
}

private final class ChatMenuView: NSObject, FlutterPlatformView {
  let button = UIButton(type: .system)
  let channel: FlutterMethodChannel
  init(frame: CGRect, id: Int64, messenger: FlutterBinaryMessenger, args: Any?) {
    channel = FlutterMethodChannel(name: "com.findez.app/chat-menu/\(id)", binaryMessenger: messenger)
    super.init()
    button.frame = frame
    button.backgroundColor = .clear
    button.tintColor = .label
    button.accessibilityLabel = "Attach"
    button.accessibilityHint = "Photo Library, Take Photo, or Choose Files"
    button.showsMenuAsPrimaryAction = true
    if #available(iOS 16.0, *) { button.preferredMenuElementOrder = .fixed }
    func action(_ id: String, _ title: String, _ icon: String) -> UIAction {
      UIAction(title: title, image: UIImage(systemName: icon)) { [weak self] _ in
        self?.channel.invokeMethod("selected", arguments: id)
      }
    }
    button.menu = UIMenu(children: [
      action("library", "Photo Library", "photo.on.rectangle"),
      action("camera", "Take Photo", "camera"),
      action("file", "Choose Files", "folder")
    ])
    configure(args)
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "configure" { self?.configure(call.arguments); result(nil) }
      else { result(FlutterMethodNotImplemented) }
    }
  }
  private func configure(_ args: Any?) {
    let values = args as? [String: Any] ?? [:]
    button.isEnabled = values["enabled"] as? Bool ?? true
    button.overrideUserInterfaceStyle = values["dark"] as? Bool == true ? .dark : .light
    // Flutter paints the row consistently with the surrounding FindEZ menu.
    button.setImage(nil, for: .normal)
  }
  func view() -> UIView { button }
  deinit { channel.setMethodCallHandler(nil) }
}

// UIKit owns the tab bar material, selection animation and accessibility.
// Linking against iOS 26 adopts Liquid Glass without custom bar appearances.
private final class NativeTabsFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger
  init(messenger: FlutterBinaryMessenger) { self.messenger = messenger }
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol { FlutterStandardMessageCodec.sharedInstance() }
  func create(withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?) -> FlutterPlatformView {
    NativeTabsView(frame: frame, id: viewId, messenger: messenger, args: args)
  }
}

private final class NativeTabsContainer: UIView {
  let bar = UITabBar()
  override init(frame: CGRect) {
    super.init(frame: frame)
    addSubview(bar)
  }
  required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
  func updateLabelFonts() {
    let font = UIFont.findezLight(forTextStyle: .caption2, size: 10, compatibleWith: traitCollection)
    func applyFont(to appearance: UITabBarAppearance) {
      for layout in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance,
                     appearance.compactInlineLayoutAppearance] {
        for state in [layout.normal, layout.selected, layout.disabled] {
          state.titleTextAttributes[.font] = font
        }
      }
    }
    let appearance = bar.standardAppearance
    applyFont(to: appearance)
    bar.standardAppearance = appearance
    if let scrollEdge = bar.scrollEdgeAppearance {
      applyFont(to: scrollEdge)
      bar.scrollEdgeAppearance = scrollEdge
    }
  }
  override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    if previousTraitCollection?.preferredContentSizeCategory != traitCollection.preferredContentSizeCategory {
      updateLabelFonts()
    }
  }
  override func layoutSubviews() {
    super.layoutSubviews()
    bar.frame = bounds
  }
}

private final class NativeTabsView: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let container = NativeTabsContainer()
  private var bar: UITabBar { container.bar }
  private let channel: FlutterMethodChannel
  private var reduceMotion = false
  private var selectedIndex = 0
  init(frame: CGRect, id: Int64, messenger: FlutterBinaryMessenger, args: Any?) {
    channel = FlutterMethodChannel(name: "com.findez.app/native-tabs/\(id)", binaryMessenger: messenger)
    super.init()
    container.frame = frame
    container.updateLabelFonts()
    bar.items = [("Ask", "bubble.left", "bubble.left", 0),
                 ("", "plus", "plus", -1),
                 ("Spaces", "square.grid.2x2", "square.grid.2x2.fill", 1)].map { tab in
      let item = UITabBarItem(title: tab.0.isEmpty ? nil : tab.0,
        image: UIImage(systemName: tab.1), selectedImage: UIImage(systemName: tab.2))
      item.tag = tab.3
      item.accessibilityIdentifier = tab.3 == -1 ? "findez.scan.menu" : "findez.tab.\(tab.0.lowercased())"
      if tab.3 == -1 {
        item.accessibilityLabel = "Add"
        item.accessibilityHint = "Take a photo to add items, or choose from Photos"
        item.imageInsets = UIEdgeInsets(top: 6, left: 0, bottom: -6, right: 0)
      }
      return item
    }
    bar.delegate = self
    bar.tintColor = .label
    configure(args)
    NotificationCenter.default.addObserver(self, selector: #selector(updateMotion),
      name: UIAccessibility.reduceMotionStatusDidChangeNotification, object: nil)
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "configure" { self?.configure(call.arguments); result(nil) }
      else { result(FlutterMethodNotImplemented) }
    }
  }
  private func configure(_ args: Any?) {
    let values = args as? [String: Any] ?? [:]
    reduceMotion = values["reduceMotion"] as? Bool ?? false
    updateMotion()
    container.overrideUserInterfaceStyle = values["dark"] as? Bool == true ? .dark : .light
    bar.items?.first(where: { $0.tag == -1 })?.isEnabled = values["scanEnabled"] as? Bool == true
    if let index = values["selected"] as? Int,
       let item = bar.items?.first(where: { $0.tag == index }), item.tag >= 0,
       bar.selectedItem !== item {
      selectedIndex = index
      bar.selectedItem = item
    }
  }
  // Keep UIKit's highlight timing while Flutter switches the page immediately.
  @objc private func updateMotion() {
    let speed: Float = 1
    let layer = bar.layer
    guard layer.speed != speed else { return }
    let now = CACurrentMediaTime()
    let localTime = layer.convertTime(now, from: nil)
    let parentTime = layer.superlayer?.convertTime(now, from: nil) ?? now
    layer.speed = speed
    layer.timeOffset = localTime
    layer.beginTime = parentTime
  }
  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    if item.tag == -1 {
      // The center item is an action, never a retained destination.
      tabBar.selectedItem = tabBar.items?.first(where: { $0.tag == selectedIndex })
      channel.invokeMethod("scan", arguments: nil)
      return
    }
    selectedIndex = item.tag
    channel.invokeMethod("selected", arguments: item.tag)
  }
  func view() -> UIView { container }
  deinit {
    NotificationCenter.default.removeObserver(self)
    channel.setMethodCallHandler(nil)
    bar.delegate = nil
  }
}

// UIKit is the source of truth; Flutter also receives changes while running.
private final class NativeMotionPreferences {
  private let channel: FlutterMethodChannel
  private var observers: [NSObjectProtocol] = []
  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "com.findez.app/motion", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, reply in
      guard call.method == "preferences" else { reply(FlutterMethodNotImplemented); return }
      reply(self?.preferences())
    }
    for notification in [UIAccessibility.reduceMotionStatusDidChangeNotification,
                         UIAccessibility.prefersCrossFadeTransitionsStatusDidChange,
                         UIAccessibility.reduceTransparencyStatusDidChangeNotification,
                         UIApplication.didBecomeActiveNotification] {
      observers.append(NotificationCenter.default.addObserver(forName: notification,
        object: nil, queue: .main) { [weak self] _ in
          guard let self = self else { return }
          self.channel.invokeMethod("changed", arguments: self.preferences())
        })
    }
  }
  private func preferences() -> [String: Bool] {
    ["reduceMotion": UIAccessibility.isReduceMotionEnabled,
     "preferCrossFade": UIAccessibility.prefersCrossFadeTransitions,
     "reduceTransparency": UIAccessibility.isReduceTransparencyEnabled]
  }
  deinit { for observer in observers { NotificationCenter.default.removeObserver(observer) } }
}

private func labelQR(_ url: String?, using images: CIContext) -> CGImage? {
  guard let filter = CIFilter(name: "CIQRCodeGenerator"),
        let data = url?.data(using: .utf8), !data.isEmpty else { return nil }
  filter.setValue(data, forKey: "inputMessage")
  filter.setValue("M", forKey: "inputCorrectionLevel")
  guard let code = filter.outputImage else { return nil }
  return images.createCGImage(code, from: code.extent)
}

final class LabelRoll: NSObject, UIPrintInteractionControllerDelegate {
  private static let pointsPerMM: CGFloat = 72 / 25.4
  private var size = CGSize.zero
  func setSize(widthMM: Double, heightMM: Double) -> Bool {
    guard (1...5000).contains(widthMM), (1...5000).contains(heightMM) else { return false }
    size = CGSize(width: widthMM * Self.pointsPerMM, height: heightMM * Self.pointsPerMM)
    return true
  }
  private let images = CIContext()

  func printInteractionController(_ controller: UIPrintInteractionController,
                                 choosePaper paperList: [UIPrintPaper]) -> UIPrintPaper {
    if let exact = paperList.first(where: { abs($0.paperSize.width - size.width) < 1 && abs($0.paperSize.height - size.height) < 1 }) { return exact }
    if let rotated = paperList.first(where: { abs($0.paperSize.width - size.height) < 1 && abs($0.paperSize.height - size.width) < 1 }) { return rotated }
    // Continuous stock can advertise a long default length. Match the roll width first.
    let matchingWidth = paperList.filter { abs($0.paperSize.width - self.size.width) < 1 }
    return matchingWidth.min {
      abs($0.paperSize.height - self.size.height) < abs($1.paperSize.height - self.size.height)
    } ?? UIPrintPaper.bestPaper(forPageSize: size, withPapersFrom: paperList)
  }

  func printInteractionController(_ controller: UIPrintInteractionController,
                                 cutLengthFor paper: UIPrintPaper) -> CGFloat { abs(paper.paperSize.width - size.height) < 1 ? size.width : size.height }

  func document(image: UIImage) -> Data {
    let page = CGRect(origin: .zero, size: size)
    let inset = min(2 * Self.pointsPerMM, min(size.width, size.height) * 0.04)
    let bounds = page.insetBy(dx: inset, dy: inset)
    let scale = min(bounds.width / image.size.width, bounds.height / image.size.height)
    let fit = CGSize(width: image.size.width * scale, height: image.size.height * scale)
    return UIGraphicsPDFRenderer(bounds: page).pdfData { pdf in
      pdf.beginPage()
      pdf.cgContext.interpolationQuality = .none
      image.draw(in: CGRect(x: bounds.midX - fit.width / 2, y: bounds.midY - fit.height / 2,
                            width: fit.width, height: fit.height))
    }
  }

  func document(rows: [[String: String]], space: String) -> Data? {
    let page = CGRect(origin: .zero, size: size)
    let inset = min(2 * Self.pointsPerMM, min(size.width, size.height) * 0.04)
    let content = page.insetBy(dx: inset, dy: inset)
    let stacked = content.width < content.height
    let qrLimit = stacked ? min(content.width, content.height * 0.60) : min(content.height, content.width * 0.48)
    var complete = !rows.isEmpty
    let data = UIGraphicsPDFRenderer(bounds: page).pdfData { pdf in
      for row in rows {
        guard let image = labelQR(row["url"], using: images) else { complete = false; break }
        pdf.beginPage()
        let modules = CGFloat(image.width)
        let dot: CGFloat = 72.0 / 300.0
        let module = floor(qrLimit / (modules + 8) / dot) * dot
        guard module >= dot else { complete = false; break }
        let side = modules * module
        let qr = CGRect(x: stacked ? content.midX - side / 2 : content.minX + 4 * module,
                        y: stacked ? content.minY + 4 * module : content.midY - side / 2,
                        width: side, height: side)
        pdf.cgContext.interpolationQuality = .none
        UIImage(cgImage: image).draw(in: qr)
        let left = stacked ? content.minX : qr.maxX + 4 * module + inset / 2
        let top = stacked ? qr.maxY + 4 * module + inset / 2 : content.minY
        let fontSize = max(5, min(32, min(content.width, content.height) * 0.15))
        let text = NSMutableAttributedString(string: row["name"] ?? "", attributes: [
          .font: UIFont.boldSystemFont(ofSize: fontSize), .foregroundColor: UIColor.black])
        text.append(NSAttributedString(string: "\n" + space, attributes: [
          .font: UIFont.systemFont(ofSize: fontSize * 0.8), .foregroundColor: UIColor.black]))
        let options: NSStringDrawingOptions = [.usesLineFragmentOrigin, .truncatesLastVisibleLine]
        let limit = CGSize(width: content.maxX - left, height: content.maxY - top)
        let height = min(limit.height, ceil(text.boundingRect(with: limit, options: options, context: nil).height))
        text.draw(with: CGRect(x: left, y: stacked ? top : content.midY - height / 2, width: limit.width, height: height),
                  options: options, context: nil)
      }
    }
    return complete ? data : nil
  }
}

/// Lay labels out in a grid on full sheets.
private final class SpaceLabelRenderer: UIPrintPageRenderer {
  private let rows: [[String: String]]
  private let space: String
  private let images = CIContext()
  init(rows: [[String: String]], space: String) {
    self.rows = rows
    self.space = space
    super.init()
  }
  private var columns: Int { max(1, Int(printableRect.width / 180)) }
  private var bands: Int { max(1, Int(printableRect.height / 84)) }
  override var numberOfPages: Int { (rows.count + columns * bands - 1) / (columns * bands) }
  override func drawContentForPage(at pageIndex: Int, in contentRect: CGRect) {
    let w = contentRect.width / CGFloat(columns)
    let h = min(108, contentRect.height / CGFloat(bands))
    let start = pageIndex * columns * bands
    guard start < rows.count else { return }
    for index in start..<min(rows.count, start + columns * bands) {
      let slot = index - start
      let box = CGRect(x: contentRect.minX + CGFloat(slot % columns) * w,
                       y: contentRect.minY + CGFloat(slot / columns) * h,
                       width: w, height: h).insetBy(dx: 3, dy: 3)
      let row = rows[index]
      guard let image = labelQR(row["url"], using: images) else { continue }
      let side = min(box.height, box.width * 0.43)
      let quiet = side * 4 / (CGFloat(image.width) + 8)
      let qr = CGRect(x: box.minX, y: box.midY - side/2, width: side, height: side)
      UIColor.white.setFill()
      UIRectFill(box)
      UIGraphicsGetCurrentContext()?.interpolationQuality = .none
      UIImage(cgImage: image).draw(in: qr.insetBy(dx: quiet, dy: quiet))
      let text = NSMutableAttributedString(string: row["name"] ?? "", attributes: [
        .font: UIFont.boldSystemFont(ofSize: 11), .foregroundColor: UIColor.black])
      text.append(NSAttributedString(string: "\n" + space, attributes: [
        .font: UIFont.systemFont(ofSize: 9), .foregroundColor: UIColor.darkGray]))
      text.draw(with: CGRect(x: qr.maxX + 3, y: box.minY + 2, width: max(1, box.maxX - qr.maxX - 3),
                             height: box.height - 2), options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine], context: nil)
    }
  }
}
