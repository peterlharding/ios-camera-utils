//
//  SettingsView.swift
//  CameraUtils
//
//  Created by Peter Harding on 2026-06-03.
//

import SwiftUI

struct SettingsView: View {
    var body: some View {
        NavigationStack {
            List {
                Section("Camera") {
                    HStack {
                        Text("Resolution")
                        Spacer()
                        Text("High")
                            .foregroundStyle(.secondary)
                    }
                    
                    Toggle("Grid Lines", isOn: .constant(false))
                    Toggle("Location Services", isOn: .constant(false))
                }
                
                Section("About") {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("1.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}

#Preview {
    SettingsView()
}
