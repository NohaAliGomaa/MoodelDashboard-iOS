//
//  Emptyview.swift
//  MoodleGovApp
//
//  Created by Noha Gomaa 97 on 12/06/2026.
//

import SwiftUI

struct SPAEmptyView: View {
    let iconName: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            // Main decorative container circle
            Circle()
                .fill(SPAColor.navyMid.opacity(0.06))
                .frame(width: 80, height: 80)
                .overlay(
                    Image( iconName)
                        .font(.system(size: 32, weight: .medium))
                        .foregroundColor(SPAColor.navyMid)
                )
            
            VStack(spacing: 6) {
                Text(String(localized: String.LocalizationValue(title)))
                    .font(SPFont.titleCard())
                    .foregroundColor(SPAColor.textPrimary)
                    .multilineTextAlignment(.center)
                
                Text(String(localized: String.LocalizationValue(message)))
                    .font(SPFont.bodySecondary())
                    .foregroundColor(SPAColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.01), radius: 4, x: 0, y: 2)
    }
}

#Preview {
    ZStack {
        SPAColor.surface.ignoresSafeArea()
        SPAEmptyView(
            iconName: "doc.text.magnifyingglass",
            title: "No Assignments Found",
            message: "You have no pending assignments at the moment. Excellent work keeping up with your schedule!"
        )
        .padding(20)
    }
}
