//
//  MainTabView.swift
//  CameraUtils
//
//  Created by Peter Harding on 2026-06-03.
//

import SwiftUI

struct MainView: View {
    var body: some View {
        TabView {
            CameraView()
                .tabItem {
                    Label("Camera", systemImage: "camera.fill")
                }
            
            PhotosView()
                .tabItem {
                    Label("Photos", systemImage: "photo.stack.fill")
                }
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
    }
}

#Preview {
    MainView()
}
