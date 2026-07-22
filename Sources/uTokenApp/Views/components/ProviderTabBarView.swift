//
// ProviderTabBarView.swift
// uTokenApp
//

import SwiftUI
import uTokenCore

/// Provider 顶部切换标签栏组件（支持多 Provider 场景）
public struct ProviderTabBarView: View {
    /// 所有 Provider 列表
    public let providers: [ProviderDescriptor]
    /// 当前选中的 Provider ID
    @Binding public var selectedProviderId: ProviderID
    /// Hover 悬停状态记录
    @State private var hoveredId: ProviderID? = nil

    public init(providers: [ProviderDescriptor], selectedProviderId: Binding<ProviderID>) {
        self.providers = providers
        self._selectedProviderId = selectedProviderId
    }

    public var body: some View {
        HStack(spacing: 6) {
            ForEach(providers, id: \.id) { provider in
                let isSelected = provider.id == selectedProviderId
                let isHovered = hoveredId == provider.id

                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.75)) {
                        selectedProviderId = provider.id
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: provider.iconName)
                            .font(.system(size: 11, weight: .semibold))

                        Text(provider.name)
                            .font(.system(size: 12, weight: isSelected ? .medium : .regular))
                    }
                    .padding(.vertical, 5)
                    .padding(.horizontal, 10)
                    .background(
                        ZStack {
                            if isSelected {
                                Capsule()
                                    .fill(Color.indigo.opacity(0.85))
                                    .shadow(color: Color.indigo.opacity(0.3), radius: 3, x: 0, y: 1)
                            } else if isHovered {
                                Capsule()
                                    .fill(Color.primary.opacity(0.08))
                            }
                        }
                    )
                    .foregroundColor(isSelected ? .white : .primary)
                }
                .buttonStyle(.plain)
                .onHover { hovering in
                    withAnimation(.easeInOut(duration: 0.15)) {
                        hoveredId = hovering ? provider.id : nil
                    }
                }
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
    }
}
