//
// CreditsView.swift
// uTokenApp
//

import SwiftUI
import uTokenCore

/// Credits 余额卡片组件
public struct CreditsView: View {
    /// Credits 余额 decimal
    public let creditsBalance: Decimal?

    public init(creditsBalance: Decimal?) {
        self.creditsBalance = creditsBalance
    }

    /// 格式化余额字符串
    private var formattedBalance: String {
        guard let balance = creditsBalance else { return "$0.00" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencySymbol = "$"
        return formatter.string(from: balance as NSDecimalNumber) ?? "$\(balance)"
    }

    public var body: some View {
        if let _ = creditsBalance {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(Color.indigo.opacity(0.15))
                        .frame(width: 28, height: 28)

                    Image(systemName: "dollarsign.circle.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.indigo)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Codex Credits 余额")
                        .font(.system(size: 10, weight: .regular))
                        .foregroundColor(.secondary)

                    Text(formattedBalance)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.primary)
                }

                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(.thinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(Color.indigo.opacity(0.15), lineWidth: 1)
                    )
            )
        }
    }
}
