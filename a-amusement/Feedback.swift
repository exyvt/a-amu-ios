//
//  Feedback.swift
//  a-amusement
//

import SwiftUI
import UIKit

enum FeedbackTiming {
    /// Speed multiplier: 0.6 fast, 1.0 normal, 1.5 slow.
    static var speed: Double {
        let s = UserDefaults.standard.double(forKey: "animationSpeed")
        return s > 0 ? s : 1
    }
}

/// A brief icon burst shown over a card after a like or repost.
struct BurstOverlay: View {
    let icon: String
    let color: Color
    let trigger: Int
    let enabled: Bool
    @State private var scale: CGFloat = 0.4
    @State private var opacity: Double = 0
    @State private var rotation: Double = -24
    @State private var ringScale: CGFloat = 0.3
    @State private var ringOpacity: Double = 0

    var body: some View {
        ZStack {
            if ringOpacity > 0 {
                Circle()
                    .strokeBorder(color.opacity(0.75), lineWidth: 4)
                    .frame(width: 76, height: 76)
                    .scaleEffect(ringScale)
                    .opacity(ringOpacity)
                    .allowsHitTesting(false)
            }
            if opacity > 0 {
                Image(systemName: icon)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
                    .background(Circle().fill(color.gradient))
                    .shadow(color: color.opacity(0.45), radius: 14, y: 4)
                    .scaleEffect(scale)
                    .rotationEffect(.degrees(rotation))
                    .opacity(opacity)
                    .allowsHitTesting(false)
            }
        }
        .onChange(of: trigger) { _, _ in
            guard enabled else { return }
            let speed = FeedbackTiming.speed
            scale = 0.35
            opacity = 0
            rotation = -28
            ringScale = 0.25
            ringOpacity = 0

            withAnimation(.spring(response: 0.26 * speed, dampingFraction: 0.58)) {
                scale = 1.12
                opacity = 1
                rotation = 0
            }
            withAnimation(.easeOut(duration: 0.5 * speed)) {
                ringScale = 1.55
                ringOpacity = 0.9
            }
            withAnimation(.spring(response: 0.2 * speed, dampingFraction: 0.7).delay(0.1 * speed)) {
                scale = 0.95
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5 * speed) {
                withAnimation(.easeOut(duration: 0.32 * speed)) {
                    opacity = 0
                    rotation = 12
                }
                withAnimation(.easeOut(duration: 0.4 * speed)) {
                    ringOpacity = 0
                }
            }
        }
    }
}

/// A light spring press effect for small action buttons.
struct BouncyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.86 : 1)
            .opacity(configuration.isPressed ? 0.75 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

extension View {
    /// Adds a bounce symbol effect when enabled.
    @ViewBuilder
    func bounce<Value: Equatable>(_ enabled: Bool, value: Value) -> some View {
        if enabled {
            self.symbolEffect(.bounce, value: value)
        } else {
            self
        }
    }
}

enum Haptics {
    static var enabled: Bool {
        if UserDefaults.standard.object(forKey: "hapticsEnabled") == nil { return true }
        return UserDefaults.standard.bool(forKey: "hapticsEnabled")
    }

    static var strength: Double {
        let value = UserDefaults.standard.double(forKey: "hapticStrength")
        return value > 0 ? value : 1.0
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard enabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred(intensity: CGFloat(strength))
    }
}
