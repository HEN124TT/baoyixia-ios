//
//  PrepareView.swift
//  抱一下 · iOS
//
//  两步：先选自己（两行横滑：她 / 他 + 神秘人），再选宠物（一格一格）。
//  宠物页顶部那句「带上我，我也想抱抱」，就是它自己开口要跟来。
//

import SwiftUI

struct PrepareView: View {
    @EnvironmentObject private var app: AppState

    private enum Step { case role, pet }
    @State private var step: Step = .role
    @State private var invitationOn = true

    var body: some View {
        VStack(spacing: 0) {
            topBar

            if step == .role {
                rolePage
            } else {
                petPage
            }

            bottomBar
        }
        .background(Theme.pageBackground.ignoresSafeArea())
        .edgeBack { back() }
        .onAppear { invitationOn = true }
        .overlay {
            if app.matching {
                MatchingOverlay()
                    .environmentObject(app)
            }
        }
    }

    private func back() {
        Haptics.tap()
        if step == .pet {
            withAnimation(.easeInOut(duration: 0.22)) { step = .role }
        } else {
            app.goBack()
        }
    }

    // MARK: - 顶部

    private var topBar: some View {
        HStack {
            Button {
                back()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .foregroundStyle(.secondary)
            .accessibilityLabel(step == .pet ? "返回选角色" : "返回首页")

            Spacer()

            Text(step == .role ? "选一个自己" : "带一个宠物")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            Spacer()

            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.horizontal, 8)
        .padding(.top, 4)
    }

    // MARK: - 选角色

    private var rolePage: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 8)
            VStack(spacing: 16) {
                SkinRow(title: "她", skins: app.topRow, selected: app.mySkin, onSelect: app.select)
                SkinRow(title: "他", skins: app.bottomRow, selected: app.mySkin, onSelect: app.select)
            }
            Spacer(minLength: 8)
        }
        .transition(.opacity)
    }

    // MARK: - 选宠物

    private var petPage: some View {
        VStack(spacing: 0) {
            // 它自己开口
            if invitationOn {
                Text("带上我，我也想抱抱")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Color(red: 0.541, green: 0.294, blue: 0.180))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(
                        Capsule()
                            .fill(Color(red: 1.0, green: 0.933, blue: 0.855))
                            .overlay(Capsule().strokeBorder(Color(red: 0.878, green: 0.659, blue: 0.478), lineWidth: 1))
                    )
                    .shadow(color: .black.opacity(0.08), radius: 6, y: 2)
                    .padding(.top, 6)
                    .transition(.opacity)
                    .accessibilityLabel("宠物说：带上我，我也想抱抱")
            }

            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 12) {
                    ForEach(app.pets) { pet in
                        PetCard(pet: pet, isSelected: pet.id == app.myPet.id) {
                            app.selectPet(pet)
                            invitationOn = false
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 8)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .transition(.opacity)
    }

    // MARK: - 底部

    private var bottomBar: some View {
        VStack(spacing: 10) {
            if step == .role {
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) { step = .pet }
                    Haptics.tap()
                } label: {
                    Text("下一步")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 16))
                .tint(Theme.accent)

                Button("就这样，不带宠物") {
                    app.selectPet(Pet.none)
                    Haptics.tap()
                    app.startMatching()
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 34)
            } else {
                Button {
                    Haptics.tap()
                    app.startMatching()
                } label: {
                    Text(app.myPet == Pet.none ? "就这样去抱" : "带上 \(app.myPet.name)，去抱")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.roundedRectangle(radius: 16))
                .tint(Theme.accent)

                Button("先不带") {
                    app.selectPet(Pet.none)
                    Haptics.tap()
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 34)
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }
}

// MARK: - 排队找人（约 8.4 秒没人就本地陪抱）

struct MatchingOverlay: View {
    @EnvironmentObject private var app: AppState

    var body: some View {
        ZStack {
            Color.black.opacity(0.16)
                .ignoresSafeArea()
                .contentShape(Rectangle())
                .onTapGesture { }               // 吃掉点击，别误触底下的按钮

            VStack(spacing: 14) {
                ProgressView()
                    .controlSize(.large)
                    .tint(Theme.accent)

                Text("正在找一个愿意抱你的人…")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)

                Text("等不到的话，会先让一个陪抱伙伴陪你")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button("先不抱了") {
                    Haptics.tap()
                    app.cancelMatching()
                }
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.top, 2)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 22)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Theme.card)
                    .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
            )
            .padding(.horizontal, 44)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("正在找一个愿意抱你的人")
        }
        .transition(.opacity)
    }
}

// MARK: - 一行角色卡

struct SkinRow: View {
    let title: String
    let skins: [Skin]
    let selected: Skin
    let onSelect: (Skin) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 22)
                .accessibilityHidden(true)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(skins) { skin in
                        SkinCard(skin: skin, isSelected: skin.id == selected.id) {
                            onSelect(skin)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 4)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

private struct SkinCard: View {
    let skin: Skin
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isSelected ? Theme.accent.opacity(0.10) : Theme.card)

                if let img = skin.image {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFit()
                        .padding(.top, 6)
                        .padding(.horizontal, 4)
                        .frame(height: 116)
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.quaternary)
                        .frame(height: 116)
                }

                Text(skin.name)
                    .font(.caption2)
                    .foregroundStyle(isSelected ? Theme.accent : .secondary)
                    .padding(.bottom, 5)
                    .lineLimit(1)
            }
            .frame(width: 92, height: 132)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? Theme.accent : Theme.hairline,
                                  lineWidth: isSelected ? 2 : 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(skin.name)
        .accessibilityAddTraits(.isButton)
        .accessibilityAddTraits(isSelected ? AccessibilityTraits.isSelected : AccessibilityTraits())
    }
}

// MARK: - 宠物卡

private struct PetCard: View {
    let pet: Pet
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(isSelected ? Theme.accent.opacity(0.10) : Theme.card)
                    if let img = pet.image {
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .padding(6)
                    }
                }
                .frame(height: 96)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(isSelected ? Theme.accent : Theme.hairline,
                                      lineWidth: isSelected ? 2 : 1)
                )

                Text(pet.name)
                    .font(.caption2)
                    .foregroundStyle(isSelected ? Theme.accent : .secondary)
                    .lineLimit(1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(pet.name)
        .accessibilityAddTraits(isSelected ? AccessibilityTraits.isSelected : AccessibilityTraits())
    }
}
