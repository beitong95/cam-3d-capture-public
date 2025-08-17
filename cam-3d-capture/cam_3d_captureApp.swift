//
//  cam_3d_captureApp.swift
//  cam-3d-capture
//
//  Created by Beitong Tian on 9/26/23.
//

import SwiftUI

@main
struct CameraApp: App {
    @StateObject var fileController = FileController()
    @StateObject var model = DataModel()
    @StateObject var mqttManager = MQTTManager()


    init() {
        UINavigationBar.applyCustomAppearance()
    }
    
    var body: some Scene {
        WindowGroup {
            NavigationStack {
                CameraView()
            }
            .task {
                await model.camera.start(url: nil)
            }
            .environmentObject(fileController)
            .environmentObject(model)
            .environmentObject(mqttManager)
        }
    }
}

fileprivate extension UINavigationBar {
    
    static func applyCustomAppearance() {
        let appearance = UINavigationBarAppearance()
        appearance.backgroundEffect = UIBlurEffect(style: .dark)
        UINavigationBar.appearance().standardAppearance = appearance // in portrait mode
        UINavigationBar.appearance().compactAppearance = appearance // in landscape mode
        UINavigationBar.appearance().scrollEdgeAppearance = appearance // in scroll view
        // Explaination: Scroll edge appearance is the appearance when a large title navigation bar is used with a scroll view right below it, and when the user haven't scroll it yet. Once user scroll the scrollview, a standard appearance will be used.
    }
}
