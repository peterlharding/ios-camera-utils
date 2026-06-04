//
//  AppIconView.swift
//  CameraUtils
//
//  Created by Peter Harding on 2026-06-03.
//

import SwiftUI

struct AppIconView: View {
    var body: some View {
        ZStack {
            Color(red: 0.2, green: 0.8, blue: 0.2)
            
            Image(systemName: "eye")
                .font(.system(size: 200, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(width: 1024, height: 1024)
    }
}

#Preview {
    AppIconView()
}
