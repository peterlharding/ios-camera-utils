//
//  CameraView.swift
//  CameraUtils
//
//  Created by Peter Harding on 2026-06-03.
//

import SwiftUI
import AVFoundation

struct CameraView: View {
    @StateObject private var cameraManager = CameraManager()
    @State private var showingImagePicker = false
    
    var body: some View {
        NavigationStack {
            ZStack {
                if cameraManager.isAuthorized {
                    CameraPreviewView(session: cameraManager.session, cameraManager: cameraManager)
                        .ignoresSafeArea()
                    
                    // Zoom indicator
                    if cameraManager.currentZoomFactor > 1.01 {
                        VStack {
                            Text(String(format: "%.1fx", cameraManager.currentZoomFactor))
                                .font(.system(size: 17, weight: .medium, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(.black.opacity(0.5))
                                .clipShape(Capsule())
                                .padding(.top, 20)
                            
                            Spacer()
                        }
                        .transition(.opacity)
                        .animation(.easeInOut(duration: 0.2), value: cameraManager.currentZoomFactor)
                    }
                    
                    VStack {
                        Spacer()
                        
                        HStack(spacing: 40) {
                            // Photo library button
                            Button {
                                showingImagePicker = true
                            } label: {
                                Image(systemName: "photo.on.rectangle")
                                    .font(.system(size: 28))
                                    .foregroundStyle(.white)
                                    .frame(width: 60, height: 60)
                            }
                            
                            // Capture button
                            Button {
                                cameraManager.capturePhoto()
                            } label: {
                                Circle()
                                    .stroke(Color.white, lineWidth: 4)
                                    .frame(width: 75, height: 75)
                                    .overlay(
                                        Circle()
                                            .fill(Color.white)
                                            .frame(width: 65, height: 65)
                                    )
                            }
                            
                            // Switch camera button
                            Button {
                                cameraManager.switchCamera()
                            } label: {
                                Image(systemName: "arrow.triangle.2.circlepath.camera")
                                    .font(.system(size: 28))
                                    .foregroundStyle(.white)
                                    .frame(width: 60, height: 60)
                            }
                        }
                        .padding(.bottom, 40)
                    }
                } else {
                    VStack(spacing: 20) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.secondary)
                        
                        Text("Camera Access Required")
                            .font(.title2)
                            .fontWeight(.semibold)
                        
                        Text("Please grant camera access in Settings to use this feature.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal)
                        
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .padding()
                }
            }
            .navigationTitle("Camera")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingImagePicker) {
                ImagePicker()
            }
            .task {
                await cameraManager.checkAuthorization()
            }
        }
    }
}

#Preview {
    CameraView()
}
