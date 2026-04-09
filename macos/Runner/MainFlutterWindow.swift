import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// Must match Flutter card `BorderRadius.circular(28)` in chime_card_view.dart.
  private static let contentCornerRadius: CGFloat = 28

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame

    // Required for frameless + rounded Flutter UI over desktop:
    // without this, the rectangular NSWindow shows black outside the clip.
    self.isOpaque = false
    self.backgroundColor = NSColor.clear
    self.titlebarAppearsTransparent = true
    self.styleMask.insert(.fullSizeContentView)

    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    flutterViewController.view.wantsLayer = true
    // Ensure the backing layer doesn't paint an opaque default color.
    flutterViewController.view.layer?.backgroundColor = NSColor.clear.cgColor
    self.contentView?.wantsLayer = true
    self.contentView?.layer?.backgroundColor = NSColor.clear.cgColor

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }

  /// After macos_window_utils swaps in `MacOSWindowUtilsViewController`, the
  /// root `NSVisualEffectView` is still rectangular; clip it so transparent
  /// pixels outside the card do not reveal a second dark rounded layer.
  private func applyContentViewRoundedClip() {
    guard let view = contentView else { return }
    view.wantsLayer = true
    guard let layer = view.layer else { return }
    layer.cornerRadius = Self.contentCornerRadius
    layer.masksToBounds = true
  }

  override func makeKeyAndOrderFront(_ sender: Any?) {
    super.makeKeyAndOrderFront(sender)
    scheduleContentViewRoundedClip()
  }

  override func orderFront(_ sender: Any?) {
    super.orderFront(sender)
    scheduleContentViewRoundedClip()
  }

  /// Defer one turn so `macos_window_utils` can finish swapping the content VC.
  private func scheduleContentViewRoundedClip() {
    DispatchQueue.main.async { [weak self] in
      self?.applyContentViewRoundedClip()
    }
  }
}
