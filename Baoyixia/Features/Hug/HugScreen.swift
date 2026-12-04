//
//  HugScreen.swift
//  抱一下 · iOS
//
//  拥抱页：全屏画布 + 顶部那句旁白 + 底部两个动作。
//  文字用真正的 SwiftUI Text（不是画在画布上），这样支持 Dynamic Type、VoiceOver 与复制。
//

import SwiftUI

struct HugScreen: View {
    @EnvironmentObject private var app: AppState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showCaption = false
    @State private var showEnding = false
    @State private var chosenScene: Int = 1

    private var spec: SceneSpec { SceneTable.spec(chosenScene) }

    var body: some View {
        ZStack {
            // 画布
            HugCanvas(scene: chosenScene,
                      me: UIImage(named: app.mySkin.id),
                      partner: UIImage(named: app.partnerSkin.id),
                      meSit: UIImage(named: app.mySkin.id + "_sit"),
                      partnerSit: UIImage(named: app.partnerSkin.id + "_sit"))
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // 顶部旁白
                captionBlock
                    .padding(.top, 4)

                Spacer(minLength: 0)

                // 底部动作
                bottomBar
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 10)

            if showEnding {
                endingOverlay
                    .transition(.opacity)
            }

            // 顶部关闭（系统惯用的 ×）
            VStack {
                HStack {
                    Spacer()
                    Button {
                        close()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(Circle().fill(.black.opacity(0.28)))
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("关闭")
                }
                .padding(.trailing, 6)
                Spacer()
            }
            .padding(.top, 2)
        }
        .statusBarHidden(false)
        .onAppear { enter() }
    }

    // MARK: - 顶部旁白

    private var captionBlock: some View {
        VStack(spacing: 6) {
            Text(spec.caption.isEmpty ? "（就这样站了一会儿。）" : spec.caption)
                .font(.system(.title3, design: .serif))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .shadow(color: .black.opacity(0.45), radius: 6, y: 1)
                .opacity(showCaption ? 1 : 0)
                .offset(y: showCaption ? 0 : -6)

            Text("第 \(chosenScene) 幕")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.55))
                .opacity(showCaption ? 1 : 0)
        }
        .padding(.horizontal, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(spec.caption)
    }

    // MARK: - 底部

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                app.nextHug()
                withAnimation(.easeInOut(duration: 0.35)) {
                    chosenScene = app.currentScene
                    showCaption = false
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    withAnimation(.easeOut(duration: 0.6)) { showCaption = true }
                }
                AudioPlayer.shared.startBGMScene()
                Haptics.tap()
            } label: {
                Text("换一幕")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(
                Capsule().fill(.black.opacity(0.30))
                    .overlay(Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 1))
            )

            Button {
                finish()
            } label: {
                Text("抱完了")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)
            .background(Capsule().fill(Theme.accent))
        }
        .padding(.bottom, 6)
    }

    // MARK: - 结束遮罩

    private var endingOverlay: some View {
        ZStack {
            Color.black.opacity(0.42).ignoresSafeArea()

            VStack(spacing: 16) {
                Text("抱完了")
                    .font(.system(.title, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)

                Text(endingLine)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)

                VStack(spacing: 10) {
                    Button {
                        showEnding = false
                        app.nextHug()
                        chosenScene = app.currentScene
                        AudioPlayer.shared.startBGMScene()
                        Haptics.tap()
                        withAnimation(.easeInOut(duration: 0.4)) { showCaption = true }
                    } label: {
                        Text("再抱一个")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 50)
                    }
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.capsule)
                    .tint(Theme.accent)

                    Button("回去") { close() }
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .padding(.top, 4)
            }
            .padding(24)
            .frame(maxWidth: 340)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(.white.opacity(0.18), lineWidth: 1)
                    )
            )
            .padding(.horizontal, 28)
        }
    }

    private var endingLine: String {
        var lines = ["各走各的", "谁也没说话", "就这样吧"]
        if app.partnerSkin.isSpecial { lines.append("刚才那个人，没看清脸") }
        if chosenScene == 96 || chosenScene == 98 || chosenScene == 101 { lines.append("坐了一会儿，谁也没先起身") }
        return lines.randomElement()!
    }

    // MARK: - 行为

    private func enter() {
        chosenScene = app.currentScene == 0 ? SceneTable.randomScene() : app.currentScene
        if reduceMotion {
            showCaption = true
        } else {
            withAnimation(.easeOut(duration: 0.8).delay(0.25)) { showCaption = true }
        }
    }

    private func finish() {
        Haptics.success()
        withAnimation(.easeInOut(duration: 0.3)) { showEnding = true }
    }

    private func close() {
        AudioPlayer.shared.startBGMMenu()
        dismiss()
    }
}
