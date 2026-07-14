import SwiftUI
import PhotosUI
import SafariServices

struct SettingsSection: View {
    @Binding var notificationsEnabled: Bool
    @Binding var selectedLanguage: String
    @ObservedObject var profileVM: ProfileViewModel
    @EnvironmentObject private var connectivityMonitor: ConnectivityMonitor

    @State private var showLanguageSheet = false

    private var languageDisplayLabel: String {
        selectedLanguage == "ar" ? "العربية" : "English"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionTitleOnly(title: "Settings")

            VStack(spacing: 0) {
                NavigationLink {
                    EditProfileView(profileVM: profileVM)
                        .environment(\.locale, Locale(identifier: selectedLanguage))
                        .environment(\.layoutDirection, selectedLanguage == "ar" ? .rightToLeft : .leftToRight)
                        .id(selectedLanguage)
                } label: {
                    SettingRowLayout(
                        systemIcon: "person",
                        title:LocalizedStringKey( "Edit Profile"),
                        value: "",
                        showChevron: true
                    )
                }
                .buttonStyle(.plain)

                Divider().padding(.leading, 68)

//                Button {
//                    showLanguageSheet = true
//                } label: {
//                    SettingRowLayout(
//                        systemIcon: "globe",
//                        title: "Language",
//                        value: languageDisplayLabel,
//                        showChevron: false
//                    )
//                }
//                .buttonStyle(.plain)
//                Divider().padding(.leading, 68)

                Toggle(isOn: $notificationsEnabled) {
                    SettingRowLayout(
                        systemIcon: "bell",
                        title: "Notifications",
                        value: "",
                        showChevron: false
                    )
                }
                .tint(SPAColor.navyMid)
                .padding(.trailing, 14)

                #if DEBUG
                #if targetEnvironment(simulator)
                Divider().padding(.leading, 68)

                Toggle(isOn: $connectivityMonitor.isOfflineSimulationEnabled) {
                    SettingRowLayout(
                        systemIcon: "wifi.slash",
                        title: "Simulate Offline",
                        value: "",
                        showChevron: false
                    )
                }
                .tint(.red)
                .padding(.trailing, 14)

                Divider().padding(.leading, 68)

                VStack(alignment: .leading, spacing: 8) {
                    networkStateRow(
                        title: "Real Network",
                        isOnline: connectivityMonitor.actualIsOnline
                    )
                    networkStateRow(
                        title: "App Network",
                        isOnline: connectivityMonitor.isOnline
                    )
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                #endif
                #endif

            }
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.07), radius: 8, x: 0, y: 3)
            .padding(.horizontal, 20)
        }
        .sheet(isPresented: $showLanguageSheet) {
            LanguageSelectionSheet(selectedLanguage: $selectedLanguage, profileVM: profileVM)
                .presentationDetents([.height(240)])
                .presentationDragIndicator(.visible)
        }
    }

    #if DEBUG
    #if targetEnvironment(simulator)
    private func networkStateRow(title: LocalizedStringKey, isOnline: Bool) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(SPAColor.textSecondary)
            Spacer()
            Text(isOnline ? LocalizedStringKey("Online") : LocalizedStringKey("Offline"))
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(isOnline ? SPAColor.success : .red)
        }
    }
    #endif
    #endif
}
