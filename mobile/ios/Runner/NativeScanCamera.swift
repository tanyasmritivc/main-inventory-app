import Flutter
import UIKit
import AVFoundation
import PhotosUI

/// System camera and Photos picker for the bottom-bar capture action.
final class NativeScanCamera: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate, PHPickerViewControllerDelegate {
  private let channel: FlutterMethodChannel
  private var result: FlutterResult?
  private var token: String?
  private var controller: UIViewController?
  private var presenting = false
  private var finishing = false
  private var deferredDismissal: (() -> Void)?
  private var dark = true
  private var barcodes = false
  #if targetEnvironment(simulator)
  private var previewImage: UIImage?
  #endif
  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "com.findez.app/scan-camera", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, reply in
      guard let self = self else { reply(nil); return }
      let data = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      #if targetEnvironment(simulator)
      case "isSystemPickerVisible":
        let top = findezTopPresenter()
        reply(top is PHPickerViewController || top is UIImagePickerController)
        return
      case "preview":
        guard self.result == nil else { reply(nil); return }
        self.result = reply; self.token = "preview"; self.barcodes = true
        if let bytes = data["image"] as? FlutterStandardTypedData { self.previewImage = UIImage(data: bytes.data) }
        self.showBarcodeCamera()
      #endif
      case "present":
        guard self.result == nil else { reply(FlutterError(code: "busy", message: "Camera is already open.", details: nil)); return }
        self.result = reply; self.token = data["token"] as? String; self.dark = data["dark"] as? Bool == true
        self.barcodes = data["barcodes"] as? Bool == true
        self.start()
      case "dismiss":
        if data["token"] as? String == self.token { self.finish(nil) }
        reply(nil)
      default: reply(FlutterMethodNotImplemented)
      }
    }
  }
  private func start() {
    guard UIImagePickerController.isSourceTypeAvailable(.camera) else { showLibrary(); return }
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized: showCamera()
    case .notDetermined:
      let active = token
      AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
        DispatchQueue.main.async {
          guard let self = self, self.result != nil, self.token == active else { return }
          if allowed { self.showCamera() } else { self.showDenied() }
        }
      }
    default: showDenied()
    }
  }
  private func present(_ view: UIViewController) {
    guard result != nil, let parent = findezTopPresenter(), !parent.isBeingDismissed else { finish(nil); return }
    controller = view
    view.overrideUserInterfaceStyle = dark ? .dark : .light
    if !(view is UIAlertController) { view.modalPresentationStyle = .fullScreen }
    presenting = true
    parent.present(view, animated: !UIAccessibility.isReduceMotionEnabled) { [weak self] in
      guard let self else { return }
      self.presenting = false
      let dismiss = self.deferredDismissal
      self.deferredDismissal = nil
      dismiss?()
    }
  }
  private func showCamera() {
    guard result != nil else { return }
    let camera = UIImagePickerController()
    camera.sourceType = .camera; camera.cameraCaptureMode = .photo; camera.delegate = self
    camera.allowsEditing = false
    camera.accessibilityViewIsModal = true
    camera.showsCameraControls = true
    if UIImagePickerController.isFlashAvailable(for: camera.cameraDevice) {
      camera.cameraFlashMode = .auto
    }
    let overlay = ScanCameraOverlay(frame: camera.view.bounds, showsBarcode: barcodes)
    overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    overlay.photos.addAction(UIAction { [weak self, weak camera] _ in
      self?.switchFrom(camera) { self?.showLibrary() }
    }, for: .touchUpInside)
    overlay.barcode.addAction(UIAction { [weak self, weak camera] _ in
      self?.switchFrom(camera) { self?.showBarcodeCamera() }
    }, for: .touchUpInside)
    camera.cameraOverlayView = overlay
    present(camera)
  }
  private func switchFrom(_ current: UIViewController?, then next: @escaping () -> Void) {
    guard let current = current, current === controller, result != nil, !finishing, !current.isBeingDismissed else { return }
    let active = token
    current.view.isUserInteractionEnabled = false
    current.dismiss(animated: !UIAccessibility.isReduceMotionEnabled) { [weak self] in
      guard let self = self, self.result != nil, self.token == active, self.controller === current else { return }
      self.controller = nil
      next()
    }
  }
  private func showBarcodeCamera() {
    guard result != nil else { return }
    let camera = PhotoBarcodeCameraController()
    #if targetEnvironment(simulator)
    camera.previewImage = previewImage
    previewImage = nil
    #endif
    let active = token
    camera.onPhoto = { [weak self] image in
      guard let self = self, self.token == active else { return }; self.encode(image)
    }
    camera.onBarcode = { [weak self] code in
      guard let self = self, self.token == active else { return }; self.finish(["barcode": code])
    }
    camera.onCancel = { [weak self] in
      guard let self = self, self.token == active else { return }
      self.switchFrom(self.controller) { self.start() }
    }
    camera.onLibrary = { [weak self, weak camera] in
      guard let self = self, self.token == active else { return }
      self.switchFrom(camera) { self.showLibrary() }
    }
    camera.onFailure = { [weak self] in
      guard let self = self, self.token == active else { return }
      self.finish(FlutterError(code: "camera", message: "Could not start the camera. Try again or choose a photo.", details: nil))
    }
    present(camera)
  }
  private func showLibrary() {
    guard result != nil else { return }
    var config = PHPickerConfiguration(); config.filter = .images; config.selectionLimit = 1
    let picker = PHPickerViewController(configuration: config); picker.delegate = self
    present(picker)
  }
  private func showDenied() {
    let alert = UIAlertController(title: "Allow camera access", message: "Enable Camera for FindEZ in Settings, or choose a photo from your library.", preferredStyle: .alert)
    alert.addAction(UIAlertAction(title: "Photos", style: .default) { [weak self] _ in
      guard let self = self else { return }
      self.controller?.dismiss(animated: !UIAccessibility.isReduceMotionEnabled) {
        self.controller = nil; self.showLibrary()
      }
    })
    alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { [weak self] _ in
      self?.finish(nil)
      if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
    })
    alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { [weak self] _ in self?.finish(nil) })
    present(alert)
  }
  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    if controller === picker { finish(nil) }
  }
  func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
    guard controller === picker, result != nil else { return }
    guard let image = info[.originalImage] as? UIImage else { finish(FlutterError(code: "photo", message: "Could not read this photo.", details: nil)); return }
    encode(image)
  }
  func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
    guard controller === picker, result != nil else { return }
    guard let provider = results.first?.itemProvider else {
      if UIImagePickerController.isSourceTypeAvailable(.camera) && AVCaptureDevice.authorizationStatus(for: .video) == .authorized {
        switchFrom(picker) { [weak self] in self?.showCamera() }
      } else { finish(nil) }
      return
    }
    let active = token
    guard provider.canLoadObject(ofClass: UIImage.self) else { finish(FlutterError(code: "photo", message: "Choose a supported photo.", details: nil)); return }
    provider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
      DispatchQueue.main.async {
        guard let self = self, self.result != nil, self.token == active else { return }
        guard let image = object as? UIImage, error == nil else { self.finish(FlutterError(code: "photo", message: "Could not read this photo. Try downloading it from iCloud first.", details: nil)); return }
        self.encode(image)
      }
    }
  }
  private func encode(_ image: UIImage) {
    let active = token
    DispatchQueue.global(qos: .userInitiated).async { [weak self] in
      let ratio = min(1, 2048 / max(image.size.width, image.size.height))
      let size = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
      let format = UIGraphicsImageRendererFormat(); format.scale = 1; format.opaque = true
      let normalized = UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
      let bytes = normalized.jpegData(compressionQuality: 0.92)
      DispatchQueue.main.async {
        guard let self = self, self.result != nil, self.token == active else { return }
        guard let bytes = bytes, bytes.count <= 10 * 1024 * 1024 else { self.finish(FlutterError(code: "photo", message: "Choose a photo smaller than 10 MB.", details: nil)); return }
        self.finish(self.barcodes ? ["photo": FlutterStandardTypedData(bytes: bytes)] : FlutterStandardTypedData(bytes: bytes))
      }
    }
  }
  private func finish(_ value: Any?) {
    guard let reply = result, !finishing else { return }
    finishing = true
    token = nil
    let dismiss = { [weak self] in
      guard let self else { reply(value); return }
      let complete = {
        self.controller = nil
        self.result = nil
        self.finishing = false
        reply(value)
      }
      if let view = self.controller, view.presentingViewController != nil {
        view.dismiss(animated: !UIAccessibility.isReduceMotionEnabled, completion: complete)
      } else {
        complete()
      }
    }
    // Photos can attach its remote view after present() returns. Dismissing
    // before that transition finishes leaves the picker above the next screen.
    if presenting {
      deferredDismissal = dismiss
    } else {
      dismiss()
    }
  }
}

private final class ScanCameraOverlay: UIView {
  let photos = UIButton(type: .system)
  let barcode = UIButton(type: .system)
  private let panel = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterialDark))
  init(frame: CGRect, showsBarcode: Bool) {
    super.init(frame: frame)
    var style = UIButton.Configuration.plain()
    style.titleTextAttributesTransformer = .findezLight(.body)
    style.title = "Photos"; style.image = UIImage(systemName: "photo.on.rectangle"); style.imagePadding = 6
    style.baseForegroundColor = .white
    photos.configuration = style; photos.accessibilityLabel = "Choose from Photos"
    photos.accessibilityIdentifier = "scan.camera.photos"
    style.title = "Scan barcode"; style.image = UIImage(systemName: "barcode.viewfinder")
    barcode.configuration = style; barcode.accessibilityIdentifier = "scan.camera.scanBarcode"
    let row = UIStackView(arrangedSubviews: showsBarcode ? [photos, barcode] : [photos])
    row.spacing = 4; row.alignment = .fill
    panel.layer.cornerRadius = 18; panel.clipsToBounds = true
    addSubview(panel); panel.contentView.addSubview(row)
    panel.translatesAutoresizingMaskIntoConstraints = false; row.translatesAutoresizingMaskIntoConstraints = false
    NSLayoutConstraint.activate([
      panel.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 16),
      panel.trailingAnchor.constraint(lessThanOrEqualTo: safeAreaLayoutGuide.trailingAnchor, constant: -16),
      panel.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 70),
      row.leadingAnchor.constraint(equalTo: panel.contentView.leadingAnchor, constant: 4),
      row.trailingAnchor.constraint(equalTo: panel.contentView.trailingAnchor, constant: -4),
      row.topAnchor.constraint(equalTo: panel.contentView.topAnchor),
      row.bottomAnchor.constraint(equalTo: panel.contentView.bottomAnchor),
      photos.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
    ])
  }
  required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
  override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
    let target = super.hitTest(point, with: event)
    return target === self ? nil : target
  }
}


/// One camera session captures photos and recognizes item/product codes locally.
/// A detected code requires a tap, so labels in a bulk photo never steal capture.
private final class PhotoBarcodeCameraController: UIViewController, AVCaptureMetadataOutputObjectsDelegate, AVCapturePhotoCaptureDelegate {
  var onPhoto: ((UIImage) -> Void)?
  var onBarcode: ((String) -> Void)?
  var onLibrary: (() -> Void)?
  var onCancel: (() -> Void)?
  var onFailure: (() -> Void)?
  #if targetEnvironment(simulator)
  var previewImage: UIImage?
  #endif
  private let session = AVCaptureSession()
  private let queue = DispatchQueue(label: "com.findez.camera.session")
  private let photoOutput = AVCapturePhotoOutput()
  private var preview: AVCaptureVideoPreviewLayer!
  private let shutter = UIButton(type: .system)
  private let flash = UIButton(type: .system)
  private var flashMode: AVCaptureDevice.FlashMode = .auto
  private let codeButton = UIButton(type: .system)
  private let controlShade = CAGradientLayer()
  private var code: String?
  private var finished = false
  private var ready = false
  private var visible = false
  private var lastCodeAt = Date.distantPast
  private var expiry: Timer?

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    preview = AVCaptureVideoPreviewLayer(session: session)
    preview.videoGravity = .resizeAspectFill
    view.layer.addSublayer(preview)
    // Compact camera chrome leaves the live preview unobstructed.
    controlShade.colors = [UIColor.clear.cgColor, UIColor.black.withAlphaComponent(0.72).cgColor]
    controlShade.locations = [0, 1]
    view.layer.addSublayer(controlShade)
    let cancel = UIButton(type: .system)
    cancel.setImage(UIImage(systemName: "chevron.backward", withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)), for: .normal)
    cancel.accessibilityLabel = "Back to photo camera"
    cancel.backgroundColor = UIColor.black.withAlphaComponent(0.35)
    cancel.layer.cornerRadius = 22
    cancel.addAction(UIAction { [weak self] _ in self?.finish { self?.onCancel?() } }, for: .touchUpInside)
    let photos = UIButton(type: .system)
    photos.setImage(UIImage(systemName: "photo.on.rectangle", withConfiguration: UIImage.SymbolConfiguration(pointSize: 25)), for: .normal)
    photos.accessibilityLabel = "Choose from Photos"
    photos.accessibilityIdentifier = "scan.camera.photos"
    photos.backgroundColor = UIColor.black.withAlphaComponent(0.25)
    photos.layer.cornerRadius = 24
    photos.addAction(UIAction { [weak self] _ in self?.finish { self?.onLibrary?() } }, for: .touchUpInside)
    flash.isHidden = true
    flash.accessibilityLabel = "Flash"
    flash.accessibilityIdentifier = "scan.camera.flash"
    flash.showsMenuAsPrimaryAction = true
    flash.backgroundColor = UIColor.black.withAlphaComponent(0.35)
    flash.layer.cornerRadius = 22
    shutter.setImage(UIImage(systemName: "circle.inset.filled", withConfiguration: UIImage.SymbolConfiguration(pointSize: 62)), for: .normal)
    shutter.accessibilityLabel = "Take photo"
    shutter.accessibilityIdentifier = "scan.camera.shutter"
    shutter.isEnabled = false
    shutter.addAction(UIAction { [weak self] _ in self?.takePhoto() }, for: .touchUpInside)
    let hint = UILabel()
    hint.text = "Photo or barcode"
    hint.font = .findezLight(forTextStyle: .caption1)
    hint.adjustsFontForContentSizeCategory = true
    hint.textColor = .white; hint.numberOfLines = 0; hint.textAlignment = .center
    codeButton.isHidden = true
    codeButton.titleLabel?.font = .findezLight(forTextStyle: .subheadline)
    codeButton.titleLabel?.numberOfLines = 2
    codeButton.backgroundColor = UIColor.black.withAlphaComponent(0.6)
    codeButton.layer.cornerRadius = 18
    codeButton.contentEdgeInsets = UIEdgeInsets(top: 10, left: 16, bottom: 10, right: 16)
    codeButton.accessibilityIdentifier = "scan.camera.barcode"
    codeButton.addAction(UIAction { [weak self] _ in
      guard let self = self, let code = self.code, Date().timeIntervalSince(self.lastCodeAt) < 2 else { return }
      self.finish { self.onBarcode?(code) }
    }, for: .touchUpInside)
    let hintStack = UIStackView(arrangedSubviews: [codeButton, hint])
    hintStack.axis = .vertical; hintStack.spacing = 10; hintStack.alignment = .center
    for button in [cancel, shutter, photos, codeButton, flash] {
      button.tintColor = .white
      button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
    }
    for element in [cancel, photos, shutter, hintStack, flash] {
      element.translatesAutoresizingMaskIntoConstraints = false
      view.addSubview(element)
    }
    NSLayoutConstraint.activate([
      cancel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
      cancel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
      cancel.widthAnchor.constraint(equalToConstant: 44), cancel.heightAnchor.constraint(equalToConstant: 44),
      flash.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
      flash.centerYAnchor.constraint(equalTo: cancel.centerYAnchor),
      flash.widthAnchor.constraint(equalToConstant: 44),
      shutter.centerXAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerXAnchor),
      shutter.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -16),
      shutter.widthAnchor.constraint(equalToConstant: 70), shutter.heightAnchor.constraint(equalToConstant: 70),
      photos.centerYAnchor.constraint(equalTo: shutter.centerYAnchor),
      photos.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 30),
      photos.widthAnchor.constraint(equalToConstant: 48), photos.heightAnchor.constraint(equalToConstant: 48),
      hintStack.bottomAnchor.constraint(equalTo: shutter.topAnchor, constant: -18),
      hintStack.centerXAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerXAnchor),
      hintStack.leadingAnchor.constraint(greaterThanOrEqualTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
      hintStack.trailingAnchor.constraint(lessThanOrEqualTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
    ])
    NotificationCenter.default.addObserver(self, selector: #selector(background), name: UIApplication.willResignActiveNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(foreground), name: UIApplication.didBecomeActiveNotification, object: nil)
    #if targetEnvironment(simulator)
    if let image = previewImage {
      shutter.isEnabled = true
      let sample = UIImageView(image: image)
      sample.contentMode = .scaleAspectFill; sample.clipsToBounds = true
      sample.frame = view.bounds; sample.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      view.insertSubview(sample, at: 0)
      // Put the same control gradient above the static preview.
      sample.layer.addSublayer(controlShade)
      return
    }
    #endif
    queue.async { [weak self] in self?.configure() }
  }
  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews(); preview.frame = view.bounds
    CATransaction.begin(); CATransaction.setDisableActions(true)
    controlShade.frame = CGRect(x: 0, y: max(0, view.bounds.height - 220), width: view.bounds.width, height: 220)
    CATransaction.commit()
    updateOrientation()
  }
  private func updateOrientation() {
    let orientation = view.window?.windowScene?.interfaceOrientation ?? .portrait
    let video: AVCaptureVideoOrientation
    switch orientation {
    case .landscapeLeft: video = .landscapeLeft
    case .landscapeRight: video = .landscapeRight
    case .portraitUpsideDown: video = .portraitUpsideDown
    default: video = .portrait
    }
    for connection in [preview.connection, photoOutput.connection(with: .video)].compactMap({ $0 }) {
      if connection.isVideoOrientationSupported { connection.videoOrientation = video }
    }
  }
  override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); visible = true; foreground() }
  override func viewWillDisappear(_ animated: Bool) { super.viewWillDisappear(animated); visible = false; background() }
  deinit { expiry?.invalidate(); NotificationCenter.default.removeObserver(self) }
  @objc private func background() {
    code = nil; codeButton.isHidden = true
    queue.async { [session] in session.stopRunning() }
  }
  @objc private func foreground() {
    guard visible, !finished, ready else { return }
    queue.async { [session] in if !session.isRunning { session.startRunning() } }
  }
  private func configure() {
    session.beginConfiguration(); session.sessionPreset = .photo
    guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
      let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input), session.canAddOutput(photoOutput) else {
      session.commitConfiguration(); DispatchQueue.main.async { [weak self] in self?.onFailure?() }; return
    }
    session.addInput(input); session.addOutput(photoOutput)
    let metadata = AVCaptureMetadataOutput()
    if session.canAddOutput(metadata) {
      session.addOutput(metadata)
      metadata.setMetadataObjectsDelegate(self, queue: .main)
      let formats: [AVMetadataObject.ObjectType] = [.qr, .ean8, .ean13, .upce, .code128, .code39, .code93, .interleaved2of5, .itf14, .pdf417, .dataMatrix, .aztec]
      metadata.metadataObjectTypes = formats.filter { metadata.availableMetadataObjectTypes.contains($0) }
    }
    session.commitConfiguration()
    DispatchQueue.main.async { [weak self] in
      guard let self = self, !self.finished else { return }
      self.flash.isHidden = !device.hasFlash
      if device.hasFlash { self.updateFlashMenu() }
      self.ready = true; self.updateOrientation(); self.shutter.isEnabled = true; self.foreground()
    }
  }
  func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
    guard !finished, shutter.isEnabled, visible else { return }
    let candidates = metadataObjects.compactMap { $0 as? AVMetadataMachineReadableCodeObject }
      .filter { !($0.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true) }
      .sorted { hypot($0.bounds.midX - 0.5, $0.bounds.midY - 0.5) < hypot($1.bounds.midX - 0.5, $1.bounds.midY - 0.5) }
    guard let value = candidates.first?.stringValue, value.count <= 2048 else { return }
    code = value; lastCodeAt = Date()
    codeButton.setTitle("Barcode found. Tap to look up", for: .normal)
    codeButton.isHidden = false
    expiry?.invalidate()
    expiry = Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { [weak self] _ in self?.code = nil; self?.codeButton.isHidden = true }
  }
  private func updateFlashMenu() {
    let modes: [(AVCaptureDevice.FlashMode, String, String)] = [
      (.auto, "Auto", "bolt.badge.a"), (.on, "On", "bolt.fill"), (.off, "Off", "bolt.slash")
    ]
    let available = modes.filter { photoOutput.supportedFlashModes.contains($0.0) }
    guard available.count > 1 else { flash.isHidden = true; return }
    let selected = available.first { $0.0 == flashMode } ?? available[0]
    flashMode = selected.0
    flash.accessibilityValue = selected.1
    flash.setImage(UIImage(systemName: selected.2), for: .normal)
    flash.menu = UIMenu(title: "Flash", children: available.map { mode, title, symbol in
      UIAction(title: title, image: UIImage(systemName: symbol), state: mode == flashMode ? .on : .off) { [weak self] _ in
        self?.flashMode = mode
        self?.updateFlashMenu()
      }
    })
  }
  private func takePhoto() {
    guard ready, !finished, shutter.isEnabled else { return }
    shutter.isEnabled = false; codeButton.isHidden = true
    updateOrientation()
    let settings = AVCapturePhotoSettings()
    if photoOutput.supportedFlashModes.contains(flashMode) { settings.flashMode = flashMode }
    photoOutput.capturePhoto(with: settings, delegate: self)
  }
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self, !self.finished else { return }
      guard error == nil, let bytes = photo.fileDataRepresentation(), let image = UIImage(data: bytes) else {
        self.shutter.isEnabled = true
        let alert = UIAlertController(title: "Could not take photo", message: "Please try again or choose a photo from your library.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        self.present(alert, animated: true)
        return
      }
      self.finish { self.onPhoto?(image) }
    }
  }
  private func finish(_ action: () -> Void) {
    guard !finished else { return }; finished = true; expiry?.invalidate(); background(); action()
  }
}
