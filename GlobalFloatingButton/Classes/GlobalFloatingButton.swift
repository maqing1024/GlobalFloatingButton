import UIKit

@available(iOS 11.0, *)
public final class GlobalFloatingButton: UIButton {

    // MARK: - Snap Edges (更灵活的可组合吸附边)
    /// 可组合的吸附边选项
    public struct SnapEdges: OptionSet {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        
        public static let left   = SnapEdges(rawValue: 1 << 0)
        public static let right  = SnapEdges(rawValue: 1 << 1)
        public static let top    = SnapEdges(rawValue: 1 << 2)
        public static let bottom = SnapEdges(rawValue: 1 << 3)
        
        public static let horizontal: SnapEdges = [.left, .right]
        public static let vertical:   SnapEdges = [.top, .bottom]
        public static let all:        SnapEdges = [.left, .right, .top, .bottom]
    }
    
    // MARK: - Public API
    
    /// 单例模式（也可以创建多个实例）
    public static let shared = GlobalFloatingButton()
    
    /// 点击回调
    public var onTap: (() -> Void)?
    
    /// 支持吸附的边（默认水平左右）
    public var snapEdges: SnapEdges = .horizontal
    
    /// 吸附动画时长（默认 0.25 秒）
    public var snapAnimationDuration: TimeInterval = 0.25
    
    /// 距离安全区的最小边距（默认 8 pt）
    public var snapEdgeInset: CGFloat = 8
    
    /// 拖动与点击判定阈值（pt，默认 6）
    public var dragThreshold: CGFloat = 6
    
    /// 额外边距，除了安全区之外的间距（默认右下 16，顶部左边 8）
    public var additionalMargins = UIEdgeInsets(top: 8, left: 8, bottom: 16, right: 16)
    
    /// 初始位置（nil 时默认右下角）
    public var initialPosition: CGPoint?
    
    /// 宿主视图尺寸或方向变化后是否自动重新布局（默认 true）
    public var autoRelayoutOnBoundsChange: Bool = true
    
    // MARK: - Private Properties
    
    private var buttonSize: CGSize = CGSize(width: 60, height: 60)
    private weak var hostView: UIView?
    private var panGesture: UIPanGestureRecognizer!
    private var initialFrameSet = false
    
    private var panBeganPoint: CGPoint = .zero
    private var panBeganCenter: CGPoint = .zero
    private var didDragBeyondThreshold = false
    
    // MARK: - Initializers
    
    /// 可指定大小的便利构造
    public convenience init(size: CGSize = CGSize(width: 60, height: 60)) {
        self.init(frame: CGRect(origin: .zero, size: size))
        commonInit(size: size)
    }
    
    public override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit(size: frame.size == .zero ? CGSize(width: 60, height: 60) : frame.size)
    }
    
    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit(size: CGSize(width: 60, height: 60))
    }
    
    /// 公共初始化方法
    private func commonInit(size: CGSize) {
        buttonSize = size
        clipsToBounds = true
        layer.cornerRadius = buttonSize.width / 2
        
        // 添加拖动手势
        panGesture = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        addGestureRecognizer(panGesture)
        
        // 添加点击事件
        addTarget(self, action: #selector(handleTap), for: .touchUpInside)
        
        // 监听旋转 / 尺寸变化
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppBoundsChange),
            name: NSNotification.Name.UIDeviceOrientationDidChange,
            object: nil
        )
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    // MARK: - Public Config Methods
    
    /// 配置按钮大小、图片、圆角
    public func configure(size: CGSize? = nil,
                          image: UIImage? = nil,
                          cornerRadius: CGFloat? = nil) {
        if let s = size {
            buttonSize = s
            frame.size = s
        }
        if let r = cornerRadius {
            layer.cornerRadius = r
        } else {
            layer.cornerRadius = buttonSize.width / 2
        }
        if let img = image {
            setImage(img, for: .normal)
        }
    }
    
    /// 设置阴影
    public func setShadow(color: UIColor = .black,
                          opacity: Float = 0.2,
                          radius: CGFloat = 4,
                          offset: CGSize = CGSize(width: 0, height: 2)) {
        layer.shadowColor = color.cgColor
        layer.shadowOpacity = opacity
        layer.shadowRadius = radius
        layer.shadowOffset = offset
        layer.masksToBounds = false
    }
    
    /// 设置不同状态下的背景颜色
    public func setBackgroundColor(_ color: UIColor, for state: UIControl.State) {
        setBackgroundImage(UIColorImage(color: color), for: state)
    }
    
    // MARK: - Show / Hide
    
    /// 显示在 KeyWindow
    public func showInWindow() {
        guard let window = Self.keyWindow() else { return }
        show(in: window)
    }
    
    /// 显示在指定视图
    public func show(in view: UIView) {
        hostView = view
        if superview !== view {
            view.addSubview(self)
        }
        // 提到最前面
        view.bringSubview(toFront: self)
        
        if !initialFrameSet {
            setInitialPositionIfNeeded()
            initialFrameSet = true
        } else {
            clampToSafeArea(animated: false)
        }
        
        isHidden = false
        alpha = 1
    }
    
    /// 隐藏按钮，可带动画
    public func hide(animated: Bool = true) {
        guard !isHidden else { return }
        if animated {
            UIView.animate(withDuration: 0.2, animations: { self.alpha = 0 }) { _ in
                self.isHidden = true
            }
        } else {
            isHidden = true
        }
    }
    
    /// 从宿主视图移除
    public func removeFromHost() {
        removeFromSuperview()
        hostView = nil
        initialFrameSet = false
    }
    
    /// 提到最前面
    public func bringToFront() {
        superview?.bringSubview(toFront: self)
    }
    
    // MARK: - Actions
    
    /// 点击事件处理
    @objc private func handleTap() {
        // 拖动超过阈值，则不触发点击
        if didDragBeyondThreshold {
            didDragBeyondThreshold = false
            return
        }
        onTap?()
    }
    
    /// 拖动手势处理
    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let host = hostView ?? superview else { return }
        
        switch gesture.state {
        case .began:
            panBeganPoint = gesture.location(in: host)
            panBeganCenter = center
            didDragBeyondThreshold = false
            bringToFront()
            
        case .changed:
            let translation = gesture.translation(in: host)
            center = CGPoint(x: panBeganCenter.x + translation.x, y: panBeganCenter.y + translation.y)
            
            // 判断是否超过拖动阈值
            if !didDragBeyondThreshold {
                let dx = translation.x, dy = translation.y
                if sqrt(dx*dx + dy*dy) >= dragThreshold {
                    didDragBeyondThreshold = true
                }
            }
            
        case .ended, .cancelled, .failed:
            snapToNearestAllowedEdge()
            
        default:
            break
        }
    }
    
    // MARK: - Layout / Safe Area
    
    /// 获取宿主 bounds 和安全区
    private func hostBoundsAndInsets() -> (CGRect, UIEdgeInsets)? {
        guard let host = hostView ?? superview else { return nil }
        return (host.bounds, host.safeAreaInsets)
    }
    
    /// 设置初始位置（若 initialPosition 为 nil，则右下角）
    private func setInitialPositionIfNeeded() {
        guard let (bounds, insets) = hostBoundsAndInsets() else { return }
        
        if let initial = initialPosition {
            frame.origin = clamp(point: initial, within: bounds, insets: insets)
        } else {
            let x = bounds.width  - buttonSize.width  - additionalMargins.right - insets.right
            let y = bounds.height - buttonSize.height - additionalMargins.bottom - insets.bottom
            frame.origin = CGPoint(x: x, y: y)
        }
    }
    
    /// 限制按钮在安全区域内，可带动画
    private func clampToSafeArea(animated: Bool) {
        guard let (bounds, insets) = hostBoundsAndInsets() else { return }
        let clamped = clamp(point: frame.origin, within: bounds, insets: insets)
        guard clamped != frame.origin else { return }
        
        let apply = { self.frame.origin = clamped }
        if animated {
            UIView.animate(withDuration: 0.2, animations: apply)
        } else {
            apply()
        }
    }
    
    /// 约束点在安全区域和额外边距内
    private func clamp(point: CGPoint, within bounds: CGRect, insets: UIEdgeInsets) -> CGPoint {
        var x = max(insets.left + snapEdgeInset + additionalMargins.left,
                    min(point.x, bounds.width  - buttonSize.width  - insets.right - snapEdgeInset - additionalMargins.right))
        var y = max(insets.top + snapEdgeInset + additionalMargins.top,
                    min(point.y, bounds.height - buttonSize.height - insets.bottom - snapEdgeInset - additionalMargins.bottom))
        x = max(0, x)
        y = max(0, y)
        return CGPoint(x: x, y: y)
    }
    
    /// 拖动结束后吸附到最近可用边
    private func snapToNearestAllowedEdge() {
        guard let (bounds, insets) = hostBoundsAndInsets() else { return }
        
        // 计算四边距离
        let topDist    = frame.minY - (insets.top    + additionalMargins.top)
        let leftDist   = frame.minX - (insets.left   + additionalMargins.left)
        let bottomDist = (bounds.height - insets.bottom - additionalMargins.bottom) - frame.maxY
        let rightDist  = (bounds.width  - insets.right  - additionalMargins.right) - frame.maxX
        
        // 筛选允许吸附的边
        var candidates: [(SnapEdges, CGFloat)] = []
        if snapEdges.contains(.left)   { candidates.append((.left,   max(leftDist, 0))) }
        if snapEdges.contains(.right)  { candidates.append((.right,  max(rightDist, 0))) }
        if snapEdges.contains(.top)    { candidates.append((.top,    max(topDist, 0))) }
        if snapEdges.contains(.bottom) { candidates.append((.bottom, max(bottomDist, 0))) }
        
        // 找最近边
        let nearest = candidates.min { $0.1 < $1.1 }?.0
        
        var targetOrigin = frame.origin
        let minX = insets.left  + snapEdgeInset + additionalMargins.left
        let maxX = bounds.width - buttonSize.width - insets.right - snapEdgeInset - additionalMargins.right
        let minY = insets.top   + snapEdgeInset + additionalMargins.top
        let maxY = bounds.height - buttonSize.height - insets.bottom - snapEdgeInset - additionalMargins.bottom
        
        // 根据最近边设置目标位置
        switch nearest {
        case .some(.left):   targetOrigin.x = minX
        case .some(.right):  targetOrigin.x = maxX
        case .some(.top):    targetOrigin.y = minY
        case .some(.bottom): targetOrigin.y = maxY
        default:
            targetOrigin.x = max(minX, min(frame.origin.x, maxX))
            targetOrigin.y = max(minY, min(frame.origin.y, maxY))
        }
        
        // 动画吸附
        UIView.animate(withDuration: snapAnimationDuration) {
            self.frame.origin = targetOrigin
        }
    }
    
    // MARK: - Bounds change
    
    /// 监听宿主视图变化（旋转 / 尺寸改变等）
    @objc private func handleAppBoundsChange() {
        guard autoRelayoutOnBoundsChange else { return }
        clampToSafeArea(animated: true)
        snapToNearestAllowedEdge()
    }
    
    public override func didMoveToSuperview() {
        super.didMoveToSuperview()
        if let host = superview {
            hostView = host
        }
    }
    
    // MARK: - Helpers
    
    /// 获取 KeyWindow
    private static func keyWindow() -> UIWindow? {
        if #available(iOS 13.0, *) {
            return UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first { $0.isKeyWindow }
        } else {
            return UIApplication.shared.keyWindow
        }
    }
    
    /// 根据颜色生成纯色 UIImage
    private func UIColorImage(color: UIColor) -> UIImage {
        let rect = CGRect(x: 0, y: 0, width: 1, height: 1)
        UIGraphicsBeginImageContextWithOptions(rect.size, false, 0)
        color.setFill()
        UIRectFill(rect)
        let img = UIGraphicsGetImageFromCurrentImageContext() ?? UIImage()
        UIGraphicsEndImageContext()
        return img
    }
}
