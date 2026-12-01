//
//  PrimaryButton.swift
//  Rapport
//
//  Created by yena on 11/26/26.
//

import SwiftUI

// 공통 기본 버튼
struct PrimaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppColors.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(AppColors.primary)
                .clipShape(
                    RoundedRectangle(cornerRadius: 14)
                )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    PrimaryButton(title: "모임 찾아보기") {

    }
}
