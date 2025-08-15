//
//  ViewController.swift
//  GlobalFloatingButton
//
//  Created by 24380239 on 08/15/2025.
//  Copyright (c) 2025 24380239. All rights reserved.
//

import UIKit
import GlobalFloatingButton

class ViewController: UIViewController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        // 获取单例全局悬浮按钮
        let fab = GlobalFloatingButton.shared
        
        // 配置悬浮按钮大小和图片
        fab.configure(size: CGSize(width: 50, height: 50),
                      image: UIImage(named: "customer_service_floating"))
        
        // 设置阴影
        fab.setShadow(opacity: 0.25)
        
        // 设置吸附边，仅吸附左/右/下三边
        fab.snapEdges = [.left, .right, .bottom]
        
        // 初始位置为 nil，表示使用默认右下角位置
        // 也可以手动指定 CGPoint(x: 40, y: 200)
        fab.initialPosition = nil
        
        // 拖动触发的最小位移阈值
        fab.dragThreshold = 8
        
        // 吸附动画持续时间（秒）
        fab.snapAnimationDuration = 0.22
        
        // 吸附边距
        fab.snapEdgeInset = 8
        
        // 额外的安全区边距，可微调按钮与屏幕边缘距离
        fab.additionalMargins = UIEdgeInsets(top: 8, left: 8, bottom: 20, right: 16)
        
        // 点击事件回调
        fab.onTap = {
            print("view Tapped!")
        }
        
        // 添加悬浮按钮到界面
        // 使用 async 保证 window 已创建（尤其在 SceneDelegate 中）
        DispatchQueue.main.async {
            // 添加到全局 window 上
            fab.showInWindow()
            
            // 如果需要，也可以添加到指定 view 上
            // fab.show(in: someView)
        }
        
        
    }
    
    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
}

